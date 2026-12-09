#!/usr/bin/env bash
# find-self-waits.sh — find shell wait loops that can never end because
# their `pgrep -f PATTERN` matches the loop's own command line.
#
# An agent that writes `until ! pgrep -f "foo run"; do sleep 5; done` starts
# a shell whose arguments contain "foo run", so pgrep always finds it and the
# agent waits for ever. The pane looks busy, never broken.
#
# Read-only: it reports, it never signals a process.
#
# Usage: find-self-waits.sh [MIN_AGE_SECONDS]   (default 900)
#
# Output: one block per suspect. "SELF ONLY" means every current match is a
# shell that itself runs a pgrep loop; verify before telling its owner.

set -euo pipefail

min_age=${1:-900}
[[ $min_age =~ ^[0-9]+$ ]] || { echo 'usage: find-self-waits.sh [SECONDS]' >&2; exit 2; }

# The command line of a process on one line. Harness shells wrap the script in
# eval '...', which spells each single quote as '"'"'; undo that.
cmdline() {
    # The process may be gone by now, so silence the failing redirect too.
    { tr '\0\n' '  ' <"/proc/$1/cmdline"; } 2>/dev/null |
        sed "s/'\"'\"'/'/g"
}

# Print each pattern given to `pgrep -f` in the text, one per line.
patterns() {
    grep -oE "pgrep( +-[a-eg-z]+)* +-[a-z]*f[a-z]*( +--)? +(\"[^\"]+\"|'[^']+'|[^ ;|&>)\"']+)" <<<"$1" |
        sed -E "s/^pgrep( +-[a-z]+)+( +--)? +//; s/^[\"']//; s/[\"']$//"
}

# True when every process matching the pattern is itself a pgrep loop, or is
# this script. No match at all means the loop is about to end by itself.
only_self() {
    local pid found=1
    while read -r pid; do
        [[ $pid == "$$" || $pid == "$BASHPID" ]] && continue
        [[ -r /proc/$pid/cmdline ]] || continue
        [[ $(cmdline "$pid") == *pgrep* ]] || return 1
        found=0
    done < <(pgrep -f -- "$2" || true)
    [[ $found -eq 0 ]] && pgrep -f -- "$2" | grep -qx -- "$1"
}

report() {
    local pid=$1 age=$2 pat=$3 script=$4
    printf 'SELF ONLY pid=%s age=%ss cwd=%s\n  pattern: %s\n  command: %.300s\n' \
        "$pid" "$age" "$(readlink "/proc/$pid/cwd" || echo '?')" "$pat" "$script"
}

main() {
    local pid age cmd pat script
    while read -r pid age; do
        ((age >= min_age)) || continue
        [[ $pid != "$$" ]] || continue
        cmd=$(cmdline "$pid")
        # Harness shells begin with a library-path preamble that has its own
        # `while`; look only at the script after `eval '`.
        script=${cmd#*eval \'}
        [[ $script =~ (until|while)[[:space:]].*pgrep ]] || continue
        while read -r pat; do
            only_self "$pid" "$pat" && report "$pid" "$age" "$pat" "$script"
        done < <(patterns "$script" || true)
    done < <(ps -u "$(id -u)" -o pid=,etimes=)
}

main
