#!/bin/bash
# i-menu: direct
# NNN file manager — direct launch

STACK_DIR="$(cd "$(dirname "$0")/../../.." && pwd)"
[ -d "$STACK_DIR/wrappers" ] || STACK_DIR="${2:-$HOME/.config/eterna}/stack/core"

trap '' SIGINT SIGQUIT SIGTSTP

printf '\033[2J\033[H\033[3J'
while true; do
  printf '\033[2J\033[H\033[3J'
  "$STACK_DIR/wrappers/nnn_launcher.sh"
  sleep 0.2
done
