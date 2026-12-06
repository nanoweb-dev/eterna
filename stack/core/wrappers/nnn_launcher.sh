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
exec nnn -d /
