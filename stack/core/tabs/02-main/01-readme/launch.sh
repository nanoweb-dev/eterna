#!/bin/bash
# i-menu: pager-bash
# Readme markdown viewer — interactive pager with bash prompt

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
# Render README without less pager, then drop into bash

LANG_DIR="${1:-}"
BASE_DIR="${2:-$HOME/.config/eterna}"
FRAME_DIR="$(cd "$(dirname "$0")" && pwd)"

if [ -z "$LANG_DIR" ] || [ ! -f "$FRAME_DIR/$LANG_DIR/content.md" ]; then
  for _s in "$BASE_DIR/config/settings.sh" "$HOME/.config/eterna/config/settings.sh"; do
    [ -f "$_s" ] && LANG_DIR="$(sed -n 's/^LOCALE="\(.*\)".*/\1/p' "$_s" | head -n1)" && break
  done
  [ -f "$FRAME_DIR/$LANG_DIR/content.md" ] || LANG_DIR="en"
  [ -f "$FRAME_DIR/$LANG_DIR/content.md" ] || LANG_DIR="ru"
fi

CONTENT_FILE="$FRAME_DIR/$LANG_DIR/content.md"
WELCOME_MARKER="$HOME/.config/eterna/.welcome_seen"
_MD_THEME="$BASE_DIR/${THEME_MD_FILE:-config/themes/default/markdown/default.json}"

# First launch: open welcome guide from the top; pressing 'q' drops to bash.
if [ ! -f "$WELCOME_MARKER" ] && command -v glow &> /dev/null; then
  mkdir -p "$HOME/.config/eterna"
  touch "$WELCOME_MARKER"
  clear
  PAGER="less -r --mouse -+F -~ +g -PsScroll\\:wheel\\|\\[q\\]Terminal" glow -s "$_MD_THEME" -w 75 -p "$CONTENT_FILE"
fi

# Buffer rendered markdown in memory to prevent streaming scroll flicker
if command -v glow &> /dev/null; then
  _BUFFER=$(glow -s "$_MD_THEME" -w 75 "$CONTENT_FILE")
else
  _BUFFER=$(cat "$CONTENT_FILE")
fi

# Atomic single-frame render: hide cursor -> clear -> print -> restore cursor
printf '\033[?25l'
clear
printf '%s\n' "$_BUFFER"
echo ""
# NOTE: Strictly English across all locales (intentional design feature — do not localize)
echo -e "${C_GRAY}The terminal is ready. (To return: 'menu')${C_RESET}"
printf '\033[?25h'

# Launch interactive bash shell; exiting triggers supervisor reload
set -o ignoreeof 2>/dev/null || true
export IGNOREEOF=1000
export ETERNA_FRAME_SCRIPT="$FRAME_DIR/launch.sh"
export ETERNA_FRAME_RELOADABLE=1
bash
