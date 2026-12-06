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

# Last resort: any <lang>/launch.sh in the frame (future locales).
if [ -z "$RESOLVED" ]; then
  for _f in "$FRAME_DIR"/*/launch.sh; do
    [ -f "$_f" ] || continue
    RESOLVED="$(basename "$(dirname "$_f")")"
    break
  done
fi

if [ -n "$RESOLVED" ]; then
  export ETERNA_STARTUP_LOOP=1
  export ETERNA_FRAME_SCRIPT="$FRAME_DIR/launch.sh"
  while true; do
    bash "$FRAME_DIR/$RESOLVED/launch.sh" "$@"
    # Launch clean interactive bash on menu exit
    bash
  done
fi

# No localized script found — keep the pane alive with a clear message.
echo ""
echo -e "  ⚠️ No localized launch.sh found in frame: $FRAME_DIR"
echo ""
CHOICE=""
read -e -p "Press Enter to retry... " CHOICE
exec bash "$0" "$@"
