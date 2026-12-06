#!/bin/bash
# i-menu: direct
# Btop system monitor — direct launch

BTOP_CONF="$HOME/.config/btop/btop.conf"
if [ -f "$BTOP_CONF" ]; then
    grep -q '^shown_boxes = ""' "$BTOP_CONF" 2>/dev/null \
        && sed -i 's/^shown_boxes = .*/shown_boxes = "cpu mem net proc"/' "$BTOP_CONF"
fi

trap '' SIGINT SIGQUIT SIGTSTP

while true; do
  \btop --preset 0
  sleep 0.2
done
