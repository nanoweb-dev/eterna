#!/usr/bin/env bash
# ETERNA typing trainer (tt) bootstrap — quiet by design.
#
# Installs:
#   1. the tt binary into /usr/local/bin (vendor bundle first, URL fallback)
#   2. language dictionaries (en, ru, es, de, pt) into ~/.config/eterna/config/tt/
#   3. an idempotent source line for config/tt/aliases.sh in ~/.bashrc / ~/.zshrc
#
# All output is suppressed so the install screen stays clean.
# Exit code 0 = everything is in place, 1 = something failed (logged by caller).
set -u

TT_BIN_DIR="${ETERNA_BIN_DIR:-/usr/local/bin}"
TT_SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TT_DATA_DIR="$HOME/.config/eterna/config/tt"
TT_LEGACY_DIR="$HOME/.config/tt"
TT_URL="https://github.com/lemnos/tt/releases/download/v0.4.2/tt-linux"
TT_ALIASES_MARKER="ETERNA: config/tt/aliases.sh"
TT_INSTALLED_ALIASES="$HOME/.config/eterna/config/tt/aliases.sh"

# Scratch file for the download — removed on any exit (success or failure)
TT_TMP="$(mktemp "${TMPDIR:-/tmp}/eterna_tt.XXXXXX")"
trap 'rm -f "$TT_TMP"' EXIT

# 1. Binary: unpacked vendor home first (offline), then the release URL.
#    Vendor binaries live in ~/.config/eterna/vendor/<ver>/bin and are exposed
#    via symlinks in ~/.local/bin — no root needed for the vendor path.
if ! command -v tt &>/dev/null; then
    bundled=""
    # Preferred: the unpacked vendor home (same pin as install.sh)
    for dir in \
        "$HOME/.config/eterna/vendor/"*/bin \
        "$TT_SRC_DIR/../../.releases" \
        "$HOME/.config/eterna/.releases"; do
        [ -d "$dir" ] || continue
        found=$(find "$dir" -maxdepth 3 -type f -name tt 2>/dev/null | head -1)
        [ -n "$found" ] && bundled="$found" && break
    done

    if [ -n "$bundled" ]; then
        # Vendor path: user-level symlink (no sudo)
        mkdir -p "$HOME/.local/bin"
        ln -sf "$bundled" "$HOME/.local/bin/tt" \
            || { echo "[tt] cannot link bundled binary" >&2; exit 1; }
    else
        _s=""; [ "${EUID:-$(id -u)}" -ne 0 ] && _s="sudo"
        curl -fsSL --connect-timeout 10 --max-time 120 --retry 3 --retry-delay 2 "$TT_URL" -o "$TT_TMP" 2>/dev/null \
            && ${_s:+$_s }install -m 0755 "$TT_TMP" "$TT_BIN_DIR/tt" 2>/dev/null \
            || { echo "[tt] download failed: $TT_URL" >&2; exit 1; }
    fi
fi

# 2. Dictionaries: shipped inside the repository (config/tt/*.txt).
mkdir -p "$TT_DATA_DIR"
tt_src_real=$(cd "$TT_SRC_DIR" 2>/dev/null && pwd -P || true)
tt_dst_real=$(cd "$TT_DATA_DIR" 2>/dev/null && pwd -P || true)
if [ -n "$tt_src_real" ] && [ "$tt_src_real" != "$tt_dst_real" ]; then
    for lang in en ru es de pt; do
        if [ -f "$TT_SRC_DIR/${lang}.txt" ]; then
            cp "$TT_SRC_DIR/${lang}.txt" "$TT_DATA_DIR/${lang}.txt" 2>/dev/null \
                || { echo "[tt] cannot install dictionary: $lang" >&2; exit 1; }
        fi
    done
fi

# Migrate stats and clean up legacy ~/.config/tt from earlier installs
if [ -d "$TT_LEGACY_DIR" ]; then
    if [ -f "$TT_LEGACY_DIR/stats.csv" ] && [ ! -f "$TT_DATA_DIR/stats.csv" ]; then
        mv "$TT_LEGACY_DIR/stats.csv" "$TT_DATA_DIR/stats.csv" 2>/dev/null || true
    fi
    for lang in en ru es de pt; do
        rm -f "$TT_LEGACY_DIR/${lang}.txt" 2>/dev/null || true
    done
    rmdir "$TT_LEGACY_DIR" 2>/dev/null || true
fi

# 3. Shell hook: one source line, appended only once per rc file.
#    Prefer the installed copy of ETERNA; fall back to this repository checkout.
aliases_path="$TT_INSTALLED_ALIASES"
[ -f "$aliases_path" ] || aliases_path="$TT_SRC_DIR/aliases.sh"
[ -f "$aliases_path" ] || { echo "[tt] aliases.sh not found" >&2; exit 1; }

hook="[ -f \"$aliases_path\" ] && source \"$aliases_path\"  # $TT_ALIASES_MARKER"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [ -f "$rc" ] || continue
    grep -qF "$TT_ALIASES_MARKER" "$rc" 2>/dev/null || printf '%s\n' "$hook" >> "$rc"
done

exit 0
