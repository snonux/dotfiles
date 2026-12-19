# greetd starts the COSMIC session via `fish -l -c start-cosmic`, so anything
# exported here (login shell) is inherited by the whole desktop session:
# cosmic-comp, terminals, apps, and any tmux server started from it.
# Since COSMIC (unlike GNOME/Plasma) does not import the systemd user manager
# environment, SSH_AUTH_SOCK of the running gcr-ssh-agent would otherwise
# never reach the session (2026-12-17). `not set -q` keeps sshd's
# agent-forwarding socket when logging into earth via ssh -A.
if not set -q SSH_AUTH_SOCK; and test -S /run/user/(id -u)/gcr/ssh
    set -gx SSH_AUTH_SOCK /run/user/(id -u)/gcr/ssh
end

# tmux started or attached from a terminal without SSH_AUTH_SOCK removes it
# from its session, so every pane, and every coding agent started in one, saw
# no keys and its SSH logins were refused (2026-12-16). Run this in such a
# shell before starting SSH work or an agent.
function ssh_agent_desktop --description "Use the desktop's SSH agent (gcr-ssh-agent) in this shell"
    set -l gcr_sock /run/user/(id -u)/gcr/ssh
    if not test -S $gcr_sock
        echo "ssh_agent_desktop: no agent socket at $gcr_sock" >&2
        return 1
    end
    # Called on purpose, so it replaces any existing value.
    set -gx SSH_AUTH_SOCK $gcr_sock
end
