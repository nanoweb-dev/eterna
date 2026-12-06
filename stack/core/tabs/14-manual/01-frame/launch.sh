#!/bin/bash
# i-menu: pager-reader
# Manual viewer frame 01 — direct launch

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

FRAME_DIR="$(cd "$(dirname "$0")" && pwd)"
LOCALE="${1:-}"
BASE_DIR="${2:-$HOME/.config/eterna}"

if [ -z "$LOCALE" ]; then
  for _s in "$BASE_DIR/config/settings.sh" "$HOME/.config/eterna/config/settings.sh"; do
    [ -n "$_s" ] && [ -f "$_s" ] || continue
    LOCALE="$(sed -n 's/^LOCALE="\(.*\)".*/\1/p' "$_s" | head -n1)"
    break
  done
fi

CONTENT_FILE=""
for _c in "$LOCALE" "ru" "en"; do
  if [ -n "$_c" ] && [ -f "$FRAME_DIR/$_c/content.md" ]; then
    CONTENT_FILE="$FRAME_DIR/$_c/content.md"
    break
  fi
done

[ -z "$CONTENT_FILE" ] && { echo "Manual not found: $FRAME_DIR"; sleep 2; exec bash "$0" "$@"; }

_MD_THEME="$BASE_DIR/${THEME_MD_FILE:-config/themes/default/markdown/default.json}"
[ -f "$_MD_THEME" ] || _MD_THEME="dark"

_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '' SIGINT SIGQUIT SIGTSTP

export PAGER="less"
export LESS="-r --mouse -+F -~ +g"

while true; do
  clear
  if command -v glow &>/dev/null; then
    glow -s "$_MD_THEME" -w 75 -p "$CONTENT_FILE"
  else
    cat "$CONTENT_FILE"
    read -r
  fi
  sleep 0.1
done

