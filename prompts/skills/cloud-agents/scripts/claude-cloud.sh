#!/usr/bin/env bash
# claude-cloud.sh: start a Claude Code cloud session (claude.ai/code) without
# opening a tmux window or any other visible terminal.
#
# Why this exists: `claude --cloud "<prompt>"` refuses --print and insists on a
# terminal, but it only creates the cloud session, prints its URL and exits
# within seconds. A hidden pseudo-terminal from script(1) satisfies it, so
# no tmux session is needed (those clutter the user's workspace).
#
# Usage: claude-cloud.sh <prompt-file> [repo-dir]
#   prompt-file  the self-contained prompt for the cloud agent
#   repo-dir     checkout whose GitHub remote and pushed branch the session
#                starts from (default: current directory)
#
# Prints "session_id<TAB>url" on stdout. Exits non-zero when no session was
# created, e.g. because claude stopped at its folder-trust prompt: trust the
# folder once interactively (run `claude` there) and retry.
set -euo pipefail

# Creating a session takes a few seconds; CLAUDE_CLOUD_TIMEOUT overrides (tests).
readonly LAUNCH_TIMEOUT=${CLAUDE_CLOUD_TIMEOUT:-90}

# Temp file for script's capture; global so the EXIT trap still sees it after
# main returns.
raw=""

main() {
    local prompt_file repo_dir clean
    prompt_file=$(realpath -e "${1:?usage: claude-cloud.sh <prompt-file> [repo-dir]}")
    repo_dir=${2:-.}
    cd "$repo_dir"

    raw=$(mktemp)
    trap 'rm -f "$raw"' EXIT

    # The prompt travels through an environment variable so that no quoting
    # of its text is needed inside script's command string; the single quotes
    # are deliberate (the inner shell expands it).
    # shellcheck disable=SC2016
    CLAUDE_CLOUD_PROMPT=$(<"$prompt_file") \
        timeout "$LAUNCH_TIMEOUT" script -qec \
        'claude --cloud "$CLAUDE_CLOUD_PROMPT"' /dev/null \
        </dev/null >"$raw" 2>&1 || true

    # Strip terminal escape sequences and carriage returns from the capture.
    clean=$(sed -E 's/\x1b\[[0-9;?]*[a-zA-Z]//g; s/\x1b\][^\a]*\a//g' "$raw" | tr -d '\r')

    local url id
    url=$(grep -aoE 'https://claude\.ai/code/session_[A-Za-z0-9]+' <<<"$clean" | head -n1 || true)
    if [[ -z $url ]]; then
        echo "claude-cloud: no cloud session created; last output:" >&2
        tail -n 15 <<<"$clean" >&2
        return 1
    fi
    id=${url##*/}
    printf '%s\t%s\n' "$id" "$url"
}

main "$@"
