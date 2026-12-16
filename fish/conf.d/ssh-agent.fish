# Point shells at the desktop's SSH agent (gcr-ssh-agent) when nothing else
# set SSH_AUTH_SOCK. tmux started or attached from a terminal without the
# variable removes it from its session, so every pane, and every coding agent
# started in one, saw no keys and its SSH logins were refused (2026-12-16).
# An existing value wins, so a forwarded agent is never overridden, and hosts
# without the gcr socket are unaffected.
if not set -q SSH_AUTH_SOCK
    set -l gcr_sock /run/user/(id -u)/gcr/ssh
    if test -S $gcr_sock
        set -gx SSH_AUTH_SOCK $gcr_sock
    end
end
