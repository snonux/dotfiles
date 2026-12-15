#!/usr/bin/env bash
# Sets a random desktop wallpaper from image files in a given directory.
# GNOME reads the picture URI from dconf. COSMIC's cosmic-bg watches
# com.system76.CosmicBackground and redraws when the "all" entry changes.
# Both are updated when that desktop is present, so switching session does
# not put the previous image back. The hourly timer does not inherit
# XDG_CURRENT_DESKTOP, so COSMIC is also detected from its config file and
# from a running cosmic-bg.
set -euo pipefail

WALLPAPER_DIR="$HOME/Pictures/Pixel7ProDCIM/Irregular Ninja/irregular.ninja"

if [[ ! -d "$WALLPAPER_DIR" ]]; then
    printf 'Directory not found: %s\n' "$WALLPAPER_DIR" >&2
    exit 1
fi

# Pick a random image file (common extensions). Null-delimited find into a
# temp file so find failures fail closed under set -e (process substitution
# would mask them). mapfile keeps spaces-in-path safe without head/SIGPIPE.
image_list="$(mktemp)"
trap 'rm -f "$image_list"' EXIT

find "$WALLPAPER_DIR" -maxdepth 1 -type f \
    \( \
    -iname '*.jpg' -o \
    -iname '*.jpeg' -o \
    -iname '*.png' -o \
    -iname '*.bmp' -o \
    -iname '*.webp' -o \
    -iname '*.gif' \
    \) -print0 >"$image_list"

mapfile -d '' -t images <"$image_list"
rm -f "$image_list"
trap - EXIT

if ((${#images[@]} == 0)); then
    printf 'No images found in %s\n' "$WALLPAPER_DIR" >&2
    exit 1
fi

IMAGE="${images[RANDOM % ${#images[@]}]}"

# GNOME Shell caches wallpaper textures keyed by URI. A stable path is not
# reloaded when the bytes change. A new filename each run changes the URI.
# COSMIC loads whatever path the background entry names, so the same unique
# file is the image both desktops are pointed at.
CLEAN_DIR="$HOME/.local/share/wallpapers"
UNIQUE="random-wallpaper-$(date +%s)"
CLEAN_PATH="$CLEAN_DIR/$UNIQUE.jpg"

mkdir -p "$CLEAN_DIR"
cp "$IMAGE" "$CLEAN_PATH"

# Clean up old copies to avoid filling the directory.
# Keep the last 5 wallpapers around (newest by mtime).
find "$CLEAN_DIR" -maxdepth 1 -type f -name 'random-wallpaper-*.jpg' \
    -printf '%T@ %p\0' \
    | sort -z -rn \
    | sed -z -n '6,$p' \
    | cut -z -d' ' -f2- \
    | xargs -0 -r rm -f

_ron_string() {
    local value=$1
    value=${value//\\/\\\\}
    value=${value//\"/\\\"}
    printf '"%s"' "$value"
}

_cosmic_config_dir() {
    printf '%s' "${XDG_CONFIG_HOME:-$HOME/.config}"
    printf '%s' "/cosmic/com.system76.CosmicBackground/v1"
}

# True when this user is on COSMIC or already has its background config.
# The config file covers the systemd timer, which has no session desktop
# variables. pgrep covers a COSMIC session that has not saved an entry yet.
_cosmic_wanted() {
    local dir
    dir="$(_cosmic_config_dir)"
    if [[ ${XDG_CURRENT_DESKTOP:-} == *COSMIC* ]]; then
        return 0
    fi
    if [[ ${XDG_SESSION_DESKTOP:-} == cosmic ]]; then
        return 0
    fi
    if [[ -f "$dir/all" ]]; then
        return 0
    fi
    pgrep -x -u "$UID" cosmic-bg >/dev/null 2>&1
}

_gnome_wanted() {
    command -v dconf >/dev/null 2>&1
}

# dconf-service on Fedora 50 keeps gsettings writes in memory and never
# syncs them. GNOME Shell reads the on-disk database, so dconf write is
# what actually changes the wallpaper.
_set_gnome_wallpaper() {
    local path=$1
    local uri="'file://$path'"
    dconf write /org/gnome/desktop/background/picture-uri "$uri"
    dconf write /org/gnome/desktop/background/picture-uri-dark "$uri"
}

# Replace the single-line source field. cosmic-config writes one field per
# line; a rename in this directory is the change cosmic-bg already watches.
_replace_cosmic_source() {
    local dest=$1
    local quoted=$2
    local tmp=$3
    local replaced=no
    local line indent
    # One field per line, as cosmic-config writes it. A wrapped source
    # would be rejected rather than rewritten into a broken entry.
    local source_re
    source_re='^([[:space:]]*)source:[[:space:]]+'
    source_re+='(Path|Color)\(.*\),?[[:space:]]*$'
    while IFS= read -r line || [[ -n "$line" ]]; do
        if [[ "$line" =~ $source_re ]]; then
            indent="${BASH_REMATCH[1]}"
            printf '%ssource: Path(%s),\n' "$indent" "$quoted"
            replaced=yes
        else
            printf '%s\n' "$line"
        fi
    done <"$dest" >"$tmp"
    if [[ "$replaced" == no ]]; then
        printf 'COSMIC background entry has no source field: %s\n' \
            "$dest" >&2
        return 1
    fi
}

_write_default_cosmic_entry() {
    local quoted=$1
    local tmp=$2
    printf '%s\n' \
        "(" \
        "    output: \"all\"," \
        "    source: Path($quoted)," \
        "    filter_by_theme: true," \
        "    rotation_frequency: 3600," \
        "    filter_method: Lanczos," \
        "    scaling_mode: Zoom," \
        "    sampling_method: Alphanumeric," \
        ")" \
        >"$tmp"
}

_write_cosmic_entry() {
    local dest=$1
    local path=$2
    local quoted tmp
    quoted="$(_ron_string "$path")"
    tmp="$(mktemp "${dest}.XXXXXX")"
    if [[ -f "$dest" ]]; then
        # The status is checked and handled explicitly (rm tmp; return
        # 1); the callee's designed failure (no source field) is reported
        # through its own return status, so the masked set -e hides nothing
        # the caller does not already check.
        # shellcheck disable=SC2310
        if ! _replace_cosmic_source "$dest" "$quoted" "$tmp"; then
            rm -f "$tmp"
            return 1
        fi
    else
        _write_default_cosmic_entry "$quoted" "$tmp"
    fi
    mv -f "$tmp" "$dest"
}

# There is no wallpaper CLI. cosmic-bg's maintainer points at this config
# file (the Wallpaper portal is not implemented for COSMIC), and cosmic-bg
# redraws when it changes. same-on-all mode only displays "all"; per-output
# files matter when that mode is off.
_set_cosmic_wallpaper() {
    local path=$1
    local dir extra
    dir="$(_cosmic_config_dir)"
    mkdir -p "$dir"
    _write_cosmic_entry "$dir/all" "$path"
    for extra in "$dir"/output.*; do
        [[ -f "$extra" ]] || continue
        _write_cosmic_entry "$extra" "$path"
    done
}

_apply_wallpaper() {
    local path=$1
    local applied=no
    # shellcheck disable=SC2310 # pure predicate: a failure means "no session"
    if _gnome_wanted; then
        _set_gnome_wallpaper "$path"
        applied=yes
    fi
    # shellcheck disable=SC2310 # pure predicate: a failure means "no session"
    if _cosmic_wanted; then
        _set_cosmic_wallpaper "$path"
        applied=yes
    fi
    if [[ "$applied" == no ]]; then
        printf 'No GNOME or COSMIC session to update\n' >&2
        return 1
    fi
}

_apply_wallpaper "$CLEAN_PATH"

printf 'Set wallpaper to: %s (copied from %s)\n' "$CLEAN_PATH" "$IMAGE"
