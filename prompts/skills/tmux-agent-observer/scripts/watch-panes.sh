#!/usr/bin/env bash
# watch-panes.sh — wait until another agent pane in this tmux session needs
# attention, or until the check interval ends, then report why and exit.
#
# It is meant to run as a background command: its exit is what wakes the
# observing agent. It only reads panes and never sends keys.
#
# Usage:
#   watch-panes.sh [-m MINUTES] [-p PANE]... [-H PANE]... [-n]
#
#   -m MINUTES  check interval (default 20)
#   -p PANE     pane to watch, e.g. %1 (default: every other pane of the
#               session that $TMUX_PANE belongs to)
#   -H PANE     this pane holds a dialog left for the user: wake when the
#               dialog is gone instead of waking on it at once
#   -n          do not print the Claude usage block
#
# Environment: AI_USAGE overrides the path of the ai-usage script.

set -euo pipefail

readonly DIALOG_RE='Enter to select|Do you want to|Would you like to proceed|❯ [0-9]+\. '
readonly AI_USAGE=${AI_USAGE:-$HOME/git/dotfiles/scripts/ai-usage}

minutes=20
show_usage=1
panes=()
held=()

die() {
    printf 'watch-panes: %s\n' "$*" >&2
    exit 2
}

parse_args() {
    local opt
    while getopts 'm:p:H:nh' opt; do
        case $opt in
            m) minutes=$OPTARG ;;
            p) panes+=("$OPTARG") ;;
            H) held+=("$OPTARG") ;;
            n) show_usage=0 ;;
            h) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
            *) die 'unknown option (see -h)' ;;
        esac
    done
    [[ $minutes =~ ^[1-9][0-9]*$ ]] || die '-m needs a positive number'
}

# Fill $panes with every pane of our own session except the one we run in.
default_panes() {
    [[ -n ${TMUX_PANE:-} ]] || die 'not inside tmux; name panes with -p'
    local id
    while read -r id; do
        [[ $id == "$TMUX_PANE" ]] || panes+=("$id")
    done < <(tmux list-panes -s -t "$TMUX_PANE" -F '#{pane_id}')
    ((${#panes[@]})) || die 'no other pane in this session'
}

pane_exists() {
    tmux list-panes -a -F '#{pane_id}' | grep -qx -- "$1"
}

# Only the bottom of the screen counts: an open dialog is drawn there, while
# the same words higher up are usually old output.
has_dialog() {
    tmux capture-pane -p -t "$1" | tail -n 30 | grep -Eq -- "$DIALOG_RE"
}

is_held() {
    [[ " ${held[*]-} " == *" $1 "* ]]
}

# Print the reason to wake up, if there is one.
wake_reason() {
    local p
    for p in "${panes[@]}"; do
        if ! pane_exists "$p"; then
            echo "pane $p is gone"
        elif is_held "$p"; then
            has_dialog "$p" && continue
            echo "held dialog gone in pane $p"
        else
            has_dialog "$p" || continue
            echo "dialog in pane $p"
        fi
        return 0
    done
    return 1
}

# Print only the "Claude usage" block of ai-usage: its heading and the lines
# below it, up to the next blank line.
claude_usage() {
    [[ -x $AI_USAGE ]] || { echo "no ai-usage at $AI_USAGE"; return; }
    # Capture first: awk stops reading early, which under pipefail would make
    # a successful ai-usage look failed.
    local out
    out=$(timeout 60 "$AI_USAGE" --color never 2>&1) ||
        { echo 'ai-usage failed'; return; }
    awk '/^Claude/ { on = 1 } on && /^$/ { exit } on' <<<"$out"
}

finish() {
    printf '%s %s\n' "$(date +%T)" "$1"
    ((show_usage)) && claude_usage
    exit 0
}

main() {
    parse_args "$@"
    ((${#panes[@]})) || default_panes
    local i reason
    for ((i = 0; i < minutes; i++)); do
        sleep 60
        if reason=$(wake_reason); then
            finish "$reason"
        fi
    done
    finish "$minutes minutes elapsed"
}

main "$@"
