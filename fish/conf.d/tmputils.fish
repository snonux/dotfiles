set -gx TMPUTILS_DIR ~/data/tmp
set -gx TMPUTILS_TMPFILE ~/.tmpfile

function tmpdir::make
    set -l name $argv[1]
    set -l dir "$TMPUTILS_DIR/$name"
    if not test -d $dir
        mkdir -p $dir
        cd $dir
        git init
        tmpdir::agents_md
        cd -
    end
end

function tmpdir::agents_md
    set -l iq_dir "$HOME/git/iq"
    if not test -d "$iq_dir"
        return
    end
    printf '%s\n' \
        '# Scratch' \
        '' \
        'Temporary scratch directory.' \
        '' \
        "See also the personal knowledge base at $iq_dir/AGENTS.md — follow its table of contents and load context progressively." >AGENTS.md
end

function tmpdir
    set -l name $argv[1]
    set -l dir "$TMPUTILS_DIR/$name"
    tmpdir::make $name
    cd $dir
end

function tmpnew
    set -l name $argv[1]
    if test -z "$name"
        set -l names_file "$HOME/.tmpnewnames"
        if not command -q fzf
            echo "tmpnew: fzf is not installed" >&2
            return 1
        end

        set -l candidates
        if test -f "$names_file"
            while read -l candidate
                if test -n "$candidate"; and not contains -- "$candidate" $candidates
                    set -a candidates "$candidate"
                end
            end <"$names_file"
        end

        for dir in "$TMPUTILS_DIR"/*
            test -d "$dir"; or continue
            set -l candidate (basename "$dir")
            if not contains -- "$candidate" $candidates
                set -a candidates "$candidate"
            end
        end

        if test (count $candidates) -eq 0
            echo "tmpnew: no names in $names_file and no directories in $TMPUTILS_DIR" >&2
            return 1
        end

        set -l selection (for candidate in $candidates
            if test -d "$TMPUTILS_DIR/$candidate"
                printf '[existing] %s\n' "$candidate"
            else
                printf '[new]      %s\n' "$candidate"
            end
        end | fzf --prompt='tmpnew name> ')
        set -l fzf_status $status
        if test $fzf_status -ne 0; or test -z "$selection"
            return 1
        end
        set name (string replace -r '^\[(existing|new)\] +' '' -- "$selection")
    end

    tmpdir "$name"
    or return
    tmux::attach $name
end

function tmpls
    if not test -d $TMPUTILS_DIR
        return
    end
    ls $TMPUTILS_DIR
end

function tmptee
    set -l name $argv[1]
    if test -z "$name"
        set name (date +%s)
    else
        set -e argv[1]
    end
    set -l file "$TMPUTILS_DIR/$name"
    if not test -d $TMPUTILS_DIR
        mkdir -p $TMPUTILS_DIR
    end
    tee $argv $file
    echo $file >$TMPUTILS_TMPFILE
end

function tmpcat
    set -l name $argv[1]
    if test -z "$name"
        cat (tmpfile)
        return
    end
    cat "$TMPUTILS_DIR/$name"
end

function tmpedit
    set -l name $argv[1]
    if test -z "$name"
        $EDITOR (tmpfile)
        return
    end
    $EDITOR "$TMPUTILS_DIR/$name"
end

function tmpgrep
    set -l name $argv[1]
    set -e argv[1]
    tmpcat $name | grep $argv
end

function tmpfile
    cat $TMPUTILS_TMPFILE
end

function tmpmove
    set -l name (basename (pwd))
    set -l src (pwd)

    # Optional argument renames the dir on its way into ~/Notes/tmp;
    # without it the dir keeps its current name.
    set -l dest_name $name
    if test (count $argv) -ge 1; and test -n "$argv[1]"
        set dest_name $argv[1]
    end
    set -l dest ~/Notes/tmp/$dest_name

    if test "$src" != "$TMPUTILS_DIR/$name"
        echo "tmpmove: not inside a tmp directory ($TMPUTILS_DIR/<name>)"
        return 1
    end
    if test -e "$dest"
        echo "tmpmove: destination already exists: $dest"
        return 1
    end

    mkdir -p ~/Notes/tmp
    tmputils::migrate $name $src $dest_name $dest
end

function tmpmv
    if test (count $argv) -ne 1; or test -z "$argv[1]"
        echo "usage: tmpmv <newname>  (run from inside $TMPUTILS_DIR/<name>)"
        return 1
    end

    set -l name (basename (pwd))
    set -l src (pwd)
    set -l dest_name $argv[1]
    set -l dest "$TMPUTILS_DIR/$dest_name"

    if test "$src" != "$TMPUTILS_DIR/$name"
        echo "tmpmv: not inside a tmp directory ($TMPUTILS_DIR/<name>)"
        return 1
    end
    if test "$dest_name" = "$name"
        echo "tmpmv: destination equals the current name ($name)"
        return 1
    end
    if test -e "$dest"
        echo "tmpmv: destination already exists: $dest"
        return 1
    end

    tmputils::migrate $name $src $dest_name $dest
end

# Shared body of tmpmv/tmpmove: move the directory into place and follow it
# with the tmux sessions that were rooted there.
function tmputils::migrate --argument-names name src dest_name dest
    mv $src $dest
    or return 1
    cd $dest

    # Follow the moved dir with same-named tmux sessions: rename them and
    # push idle shells into the new path. Panes running a foreground program
    # (vim, htop, ...) are reported instead of being disturbed.
    set -l stale
    for session in $name "T-$name"
        set -l new_name "$dest_name"
        if test "$session" = "T-$name"
            set new_name "T-$dest_name"
        end
        if not tmux has-session -t =$session 2>/dev/null
            continue
        end
        set -l target $session
        if tmux rename-session -t =$session "$new_name" 2>/dev/null
            set target $new_name
            echo "tmpmv: renamed tmux session $session -> $new_name"
        else
            echo "tmpmv: could not rename tmux session $session -> $new_name (name taken?)"
        end
        for pane in (tmux list-panes -t =$target -F '#{pane_id} #{pane_current_command}' 2>/dev/null)
            set -l parts (string split ' ' -- $pane)
            set -l pane_id $parts[1]
            set -l pane_cmd $parts[2]
            if contains -- $pane_cmd fish bash zsh sh
                tmux send-keys -t $pane_id "cd \"$dest\"" Enter
            else
                set -a stale "pane $pane_id (session $target): $pane_cmd still running in $src — cd \"$dest\" when done"
            end
        end
    end

    # Note panes in other sessions whose cwd is under the old dir
    set -l own_sessions $name "T-$name" $dest_name "T-$dest_name"
    for pane in (tmux list-panes -a -F '#{pane_id} #{session_name} #{pane_current_path}' 2>/dev/null)
        set -l parts (string split ' ' -- $pane)
        set -l pane_id $parts[1]
        set -l session $parts[2]
        set -l path (string join ' ' $parts[3..-1])
        contains -- $session $own_sessions
        and continue
        if string match -q -- "$src" $path; or string match -q -- "$src/*" $path
            set -a stale "pane $pane_id (session $session): cwd still under $src — cd \"$dest\""
        end
    end

    echo "Moved $src -> $dest"
    if test (count $stale) -gt 0
        echo "tmpmove: panes that need manual attention:"
        for line in $stale
            echo "  $line"
        end
    end
end

function tmputils::__stat_mtime --argument file
    # Portable file mtime in seconds since epoch (Linux vs macOS)
    if test (uname) = Darwin
        stat -f %m "$file" 2>/dev/null
    else
        stat -c %Y "$file" 2>/dev/null
    end
end

function tmputils::clean
    if not test -d "$TMPUTILS_DIR"
        echo "tmputils::clean: TMPUTILS_DIR ($TMPUTILS_DIR) does not exist"
        return 1
    end

    set -l old_dir "$TMPUTILS_DIR/OLD"
    mkdir -p $old_dir
    or return 1

    set -l datestamp (date +%Y%m%d)
    or return 1
    set -l threshold 31
    set -l now (date +%s)
    or return 1
    set -l failed 0

    for folder in $TMPUTILS_DIR/*
        # Skip the OLD directory itself and non-directories
        test "$folder" = "$old_dir"; and continue
        test -d "$folder"; or continue

        # Find the most recently modified file inside the folder (including subdirs)
        set -l newest
        if test (uname) = Darwin
            set newest (find "$folder" -type f -exec stat -f %m {} + 2>/dev/null | sort -rn | sed -n '1p')
        else
            set newest (find "$folder" -type f -printf '%T@\n' 2>/dev/null | sort -rn | sed -n '1p')
        end
        set -l scan_statuses $pipestatus
        set -l scan_failed 0
        for pipe_status in $scan_statuses
            if test $pipe_status -ne 0
                set scan_failed 1
            end
        end
        if test $scan_failed -ne 0
            set failed 1
            continue
        end

        # Determine mtime: newest file, or folder mtime if empty
        set -l mtime
        if test -n "$newest"
            set mtime (math floor "$newest")
        else
            set mtime (tmputils::__stat_mtime "$folder")
        end

        # Skip if we couldn't determine mtime
        if test -z "$mtime"
            echo "tmputils::clean: skipping $folder (could not read mtime)"
            set failed 1
            continue
        end

        set -l age_days (math \( $now - $mtime \) / 86400)
        if test $status -ne 0
            set failed 1
            continue
        end

        if test -n "$age_days"; and test "$age_days" -ge $threshold
            set -l basename (basename "$folder")
            set -l dest "$old_dir/$basename.$datestamp"
            echo "Moving $folder -> $dest (stale $age_days days)"
            mv "$folder" "$dest"
            or set failed 1
        end
    end
    return $failed
end

tmpdir::make adhoc

abbr -a cdtmp "cd $TMPUTILS_DIR"
abbr -a tmpn tmpnew
abbr -a tpnew tmpnew
abbr -a temp tmpnew
abbr -a tmp tmpnew
