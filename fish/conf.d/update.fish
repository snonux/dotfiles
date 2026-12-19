function update::record_status --argument-names status_file
    set -e argv[1]
    $argv
    set -l result $status
    printf '%s\n' $result >"$status_file"
end

# Warn when the command name found in PATH is not the file a package manager
# just installed, e.g. a stale copy under another prefix that comes first.
function update::warn_shadowed --argument-names name installed
    set -l found (command -s $name)
    test -n "$found"; or return 0
    if test (realpath $found) != (realpath $installed 2>/dev/null)
        echo "WARNING: $name in PATH is $found, not the updated $installed; remove the stale copy" >&2
    end
end

function update::tools
    set -l status_dir (mktemp -d)
    or return 1
    set -l status_files
    set -l pids
    set -l failed 0

    echo "Installing/updating gofumpt"
    update::record_status "$status_dir/gofumpt" go install mvdan.cc/gofumpt@latest &
    set -a pids $last_pid
    set -a status_files "$status_dir/gofumpt"

    echo "Installing/updating mage"
    update::record_status "$status_dir/mage" go install github.com/magefile/mage@latest &
    set -a pids $last_pid
    set -a status_files "$status_dir/mage"

    echo "Installing/updating golangci-lint"
    update::record_status "$status_dir/golangci-lint" go install github.com/golangci/golangci-lint/v2/cmd/golangci-lint@latest &
    set -a pids $last_pid
    set -a status_files "$status_dir/golangci-lint"

    echo "Installing/updating goimports"
    update::record_status "$status_dir/goimports" go install golang.org/x/tools/cmd/goimports@latest &
    set -a pids $last_pid
    set -a status_files "$status_dir/goimports"

    set -l has_hexai 0
    if command -q hexai; or test -x "$HOME/go/bin/hexai"
        set has_hexai 1
    end
    for prog in hexai hexai-lsp-server hexai-tmux-action hexai-mcp-server ask nask
        if test $has_hexai -eq 0; and not test -x "$HOME/go/bin/$prog"
            echo "Skipping $prog (no binary in $HOME/go/bin and hexai is not installed)"
            continue
        end
        echo "Installing/updating $prog from git.buetow.org/hexai/cmd/$prog@latest"
        update::record_status "$status_dir/$prog" go install git.buetow.org/hexai/cmd/$prog@latest &
        set -a pids $last_pid
        set -a status_files "$status_dir/$prog"
    end

    for prog in tasksamurai timesamurai gt loadbars foostore gonf assistants
        if not test -x $HOME/go/bin/$prog
            echo "Skipping $prog (no binary in $HOME/go/bin)"
            continue
        end
        echo "Installing/updating $prog from git.buetow.org/$prog/cmd/$prog@latest"
        update::record_status "$status_dir/$prog" go install git.buetow.org/$prog/cmd/$prog@latest &
        set -a pids $last_pid
        set -a status_files "$status_dir/$prog"
    end

    if command -q cursor-agent
        echo 'Updating cursor-agent'
        update::record_status "$status_dir/cursor-agent" cursor-agent update &
        set -a pids $last_pid
        set -a status_files "$status_dir/cursor-agent"
    else
        echo 'Skipping cursor-agent (not installed)'
    end

    if command -q claude
        echo 'Updating claude'
        update::record_status "$status_dir/claude" claude update &
        set -a pids $last_pid
        set -a status_files "$status_dir/claude"
    else
        echo 'Skipping claude (not installed)'
    end

    # Same background path as claude and cursor-agent. grok update ignores a
    # config sandbox profile, so no --sandbox off is needed here.
    if command -q grok
        echo 'Updating grok'
        update::record_status "$status_dir/grok" grok update &
        set -a pids $last_pid
        set -a status_files "$status_dir/grok"
    else
        echo 'Skipping grok (not installed)'
    end

    if test (uname) = Linux
        if command -q doas; and command -q npm
            echo "Installing/updating @openai/codex globally via npm"
            # doas npm uninstall -g @openai/codex
            doas npm install -g @openai/codex
            or set failed 1

            echo "installing/updating pi-coding-agent globally via npm"
            doas npm install -g @earendil-works/pi-coding-agent
            or set failed 1
            # A pi left over from an older install under another prefix
            # (it once sat in /usr/local, ahead of /usr/bin in PATH) keeps
            # running even though the update above succeeded, so warn when
            # the pi in PATH is not the one npm just updated.
            update::warn_shadowed pi (doas npm prefix -g)/bin/pi
        else
            echo 'Skipping global npm installs (no doas or no npm)'
        end

        # echo "Installing/updating @google/gemini-cli globally via npm"
        # # doas npm uninstall -g @google/gemini-cli
        # doas npm install -g @google/gemini-cli

        if command -q yarn
            echo "Installing/updating @ampcode/cli via yarn"
            yarn global add @ampcode/cli
            or set failed 1
        else
            echo 'Skipping @ampcode/cli (no yarn)'
        end

        # echo "Installing/updating opencode-ai globally via npm"
        # # doas npm uninstall -g opencode-ai
        # doas npm install -g opencode-ai
    end

    for pid in $pids
        wait $pid
        or set failed 1
    end
    for status_file in $status_files
        set -l job_status
        read -l job_status <"$status_file"
        if test $status -ne 0; or test "$job_status" != 0
            set failed 1
        end
    end
    rm -rf "$status_dir"
    or set failed 1
    return $failed
end
