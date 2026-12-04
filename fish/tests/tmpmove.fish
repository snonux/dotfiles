#!/usr/bin/env fish

set -gx TEST_ROOT (mktemp -d)
or exit 1
set -gx HOME "$TEST_ROOT/home"
mkdir -p "$HOME"

function remove_test_root --on-event fish_exit
    cd /
    command rm -r -- "$TEST_ROOT"
end

function fail
    echo "tmpmove: $argv" >&2
    exit 1
end

source (dirname (status filename))/../conf.d/tmputils.fish >/dev/null
or fail "could not source tmputils"

# Stub tmux exactly like the tmpmv test: sessions adhoc and T-adhoc exist,
# each with an idle fish pane (%1) and a vim pane (%2). Everything logged.
set -g tmux_log ""

function tmux
    if not test -z "$tmux_log"
        set -g tmux_log "$tmux_log
"
    end
    set -g tmux_log "$tmux_log(tmux $argv)"

    switch "$argv[1]"
        case has-session
            if contains -- "=adhoc" $argv; or contains -- "=T-adhoc" $argv
                return 0
            end
            return 1
        case rename-session
            return 0
        case list-panes
            if test "$argv[2]" = -a
                printf '%s\n' "%9 other $TMPUTILS_DIR/adhoc/stuff"
            else
                printf '%s\n' "%1 fish" "%2 vim"
            end
        case send-keys
            return 0
    end
    return 0
end

# no current tmp directory
cd $TEST_ROOT
tmpmove >/dev/null 2>&1
and fail "tmpmove outside a tmp directory did not fail"

# without argument: keeps the name, moves to ~/Notes/tmp/<name>
tmpdir adhoc
cd "$TMPUTILS_DIR/adhoc"
touch file
tmpmove
or fail "tmpmove without argument failed"
test -d "$HOME/Notes/tmp/adhoc"
or fail "directory was not moved into ~/Notes/tmp/adhoc"
test ! -d "$TMPUTILS_DIR/adhoc"
or fail "source directory still exists"
test (pwd) = "$HOME/Notes/tmp/adhoc"
or fail "shell was not left in the destination directory"
test -f "$HOME/Notes/tmp/adhoc/file"
or fail "directory content was not moved"

# tmux followed the move and shells were pushed into the new path
set -l needle "rename-session -t =adhoc adhoc"
string match -q -- "*$needle*" "$tmux_log"
or fail "tmux log is missing: $needle"
set -l needle "rename-session -t =T-adhoc T-adhoc"
string match -q -- "*$needle*" "$tmux_log"
or fail "tmux log is missing: $needle"
set -l needle "send-keys -t %1 cd \"$HOME/Notes/tmp/adhoc\""
string match -q -- "*$needle*" "$tmux_log"
or fail "tmux log is missing: $needle"

# with argument: renames while moving
tmpdir adhoc
cd "$TMPUTILS_DIR/adhoc"
touch file2
tmpmove renamed
or fail "tmpmove with a new name failed"
test -d "$HOME/Notes/tmp/renamed"
or fail "directory was not moved into ~/Notes/tmp/renamed"
test (pwd) = "$HOME/Notes/tmp/renamed"
or fail "shell was not left inside the renamed destination"
test -f "$HOME/Notes/tmp/renamed/file2"
or fail "directory content was not moved"
test ! -d "$HOME/Notes/tmp/renamed/renamed"
or fail "destination was not nested inside itself: the old mv bug"

# destination must not already exist (this was the nesting bug: mv would
# silently move the source into an existing directory)
tmpdir adhoc
cd "$TMPUTILS_DIR/adhoc"
tmpmove renamed >/dev/null 2>&1
and fail "tmpmove onto an existing destination did not fail"
test -d "$TMPUTILS_DIR/adhoc"
or fail "destination-exists error removed the source directory"
test (pwd) = "$TMPUTILS_DIR/adhoc"
or fail "shell changed directory after rejecting an existing destination"

echo "tmpmove tests passed"
