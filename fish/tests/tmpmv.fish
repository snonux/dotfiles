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
    echo "tmpmv: $argv" >&2
    exit 1
end

source (dirname (status filename))/../conf.d/tmputils.fish >/dev/null
or fail "could not source tmputils"

# Stub tmux so the tmux handling of tmpmv can be exercised without a live
# server. Sessions adhoc and T-adhoc exist and each has two panes: an idle
# fish shell (%1) and a pane running vim (%2). Session `other` has one pane
# (%9) whose cwd sits inside the current tmp dir. Every action is logged.
set -g tmux_log ""

function tmux
    if not test -z "$tmux_log"
        set -g tmux_log "$tmux_log
"
    end
    set -g tmux_log "$tmux_log(tmux $argv)"

    switch "$argv[1]"
        case has-session
            if contains -- "=adhoc" $argv; or contains -- "=T-adhoc" $argv; or contains -- "=other" $argv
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

# no arguments
tmpmv >/dev/null 2>&1
and fail "tmpmv without arguments did not fail"

# not inside a tmp directory
cd $TEST_ROOT
tmpmv renamed >/dev/null 2>&1
and fail "tmpmv outside a tmp directory did not fail"

tmpmv >/dev/null 2>&1
and fail stale

# destination already exists
mkdir -p "$TMPUTILS_DIR/taken"
tmpdir adhoc
cd "$TMPUTILS_DIR/adhoc"
tmpmv taken >/dev/null 2>&1
and fail "tmpmv onto an existing destination did not fail"
test -d "$TMPUTILS_DIR/adhoc"
or fail "destination-exists error removed the source directory"

# happy path: move adhoc -> moved
touch "$TMPUTILS_DIR/adhoc/file"
set -l out (tmpmv moved)
test $status -eq 0
or fail "happy path tmpmv failed"

test -d "$TMPUTILS_DIR/moved"
or fail "destination directory was not created"
test ! -d "$TMPUTILS_DIR/adhoc"
or fail "source directory was not removed"
test (pwd) = "$TMPUTILS_DIR/moved"
or fail "shell was not moved into the destination"
test -f "$TMPUTILS_DIR/moved/file"
or fail "directory content was not moved"

# tmux log assertions
set -l log (string split '
' -- "$tmux_log")

function assert_log --argument pattern
    string match -q -- "*$pattern*" "$tmux_log"
    or fail "tmux log is missing: $pattern"
end

assert_log "rename-session -t =adhoc moved"
assert_log "rename-session -t =T-adhoc T-moved"
assert_log "send-keys -t %1 cd \"$TMPUTILS_DIR/moved\""

# the vim pane (%2, in both sessions) must not receive send-keys
for sent in (string match -r --all 'send-keys -t %2.*' "$tmux_log")
    fail "keys were sent to the vim pane: $sent"
end

# the vim panes and the foreign-session pane are reported for manual cd
string match -q --all -- "*$TMPUTILS_DIR/adhoc —*" "$out"
or fail "stale panes were not reported: $out"
string match -q --all -- '*pane %9*session other*' "$out"
or fail "foreign-session pane was not reported: $out"

echo "tmpmv tests passed"
