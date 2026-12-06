#!/bin/bash
# Shared nnn FIFO setup — sourced by scripts/nnn-sync.sh and wrappers/nnn_launcher.sh.
#
# The FIFO lives under ~/.cache/eterna, never in shared /tmp: one session run as
# root used to leave a root-owned /tmp/nnn.fifo behind, and the sticky bit then
# blocked the user from removing it — nnn died on startup with
# "9066: Permission denied". Self-heal: drop anything that is not a FIFO owned
# by us and (re)create it, so the file manager just works after any incident.
FIFO_PATH="$HOME/.cache/eterna/nnn.fifo"
mkdir -p "$HOME/.cache/eterna" 2>/dev/null

if [ -e "$FIFO_PATH" ] && { [ ! -p "$FIFO_PATH" ] || [ ! -O "$FIFO_PATH" ]; }; then
    rm -f "$FIFO_PATH" 2>/dev/null || echo "ETERNA: cannot heal $FIFO_PATH — remove it manually" >&2
fi
if [ ! -p "$FIFO_PATH" ]; then
    mkfifo "$FIFO_PATH" 2>/dev/null || true
    [ -p "$FIFO_PATH" ] || echo "ETERNA: cannot create $FIFO_PATH" >&2
fi
