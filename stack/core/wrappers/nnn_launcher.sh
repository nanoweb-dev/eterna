#!/bin/bash
unset VISUAL
STACK_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export EDITOR="$STACK_DIR/wrappers/micro_wrapper.sh"
export NNN_OPENER="$STACK_DIR/wrappers/micro_wrapper.sh"
export NNN_BMS="\`:$HOME;/:/;w:/var/www;o:/opt;n:/etc/nginx;l:/var/log;e:/etc;c:$HOME/.config"
# FIFO path + ownership self-heal (shared with scripts/nnn-sync.sh)
. "$STACK_DIR/scripts/nnn-fifo.sh"
export NNN_FIFO="$FIFO_PATH"
export NNN_PLUG='t:nnn-to-term.sh'
# Pin xterm-256 colors so directories and contexts match across CLI and Web
export NNN_COLORS="#21212121"
export NNN_FCOLORS="c1e2212900602df7c6d6abc4"
exec nnn -d /
