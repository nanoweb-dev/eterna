#!/bin/bash
# Frame dispatcher: routes the frame to its locale-specific launch script.
# $1 = LANG_DIR (locale) passed by _launch_frame, $2 = BASE_DIR.
# Resolution: $1 -> LOCALE from settings.sh -> fallback (ru -> en -> first found).

FRAME_DIR="$(cd "$(dirname "$0")" && pwd)"
LOCALE="${1:-}"

# Manual run (no args): read LOCALE from settings.sh (installed copy first).
if [ -z "$LOCALE" ]; then
  for _s in "${2:-}/config/settings.sh" "$HOME/.config/eterna/config/settings.sh"; do
    [ -n "$_s" ] && [ -f "$_s" ] || continue
    LOCALE="$(sed -n 's/^LOCALE="\(.*\)".*/\1/p' "$_s" | head -n1)"
    break
  done
fi

# Pick the first existing candidate: requested locale -> ru -> en.
RESOLVED=""
for _c in "$LOCALE" "ru" "en"; do
  [ -n "$_c" ] && [ -f "$FRAME_DIR/$_c/launch.sh" ] && RESOLVED="$_c" && break
done

# Last resort: any <lang>/launch.sh in the frame.
if [ -z "$RESOLVED" ]; then
  for _d in "$FRAME_DIR"/*/; do
    [ -f "${_d}launch.sh" ] && RESOLVED="$(basename "$_d")" && break
  done
fi

# Hand over to the localized launch.sh if present.
if [ -n "$RESOLVED" ] && [ -f "$FRAME_DIR/$RESOLVED/launch.sh" ]; then
  exec bash "$FRAME_DIR/$RESOLVED/launch.sh" "$@"
fi

# Fallback: display localized content.md or content.txt if available.
for _c in "$LOCALE" "ru" "en"; do
  if [ -n "$_c" ] && [ -f "$FRAME_DIR/$_c/content.md" ]; then
    command -v glow &>/dev/null && exec glow -p "$FRAME_DIR/$_c/content.md"
  fi
  if [ -n "$_c" ] && [ -f "$FRAME_DIR/$_c/content.txt" ]; then
    exec cat "$FRAME_DIR/$_c/content.txt"
  fi
done

# No localized script found — keep the pane alive with a clear message.
echo ""
echo -e "  ⚠️ No localized launch.sh found in frame: $FRAME_DIR"
echo ""
CHOICE=""
read -e -p "Press Enter to retry... " CHOICE
exec bash "$0" "$@"
