#!/bin/bash
# Wrapper to launch or switch to the startup menu

# If inside tmux, switch to Terminal window (Window 0)
if [ -n "$TMUX" ]; then
  CURRENT_PANE_ID="${TMUX_PANE:-$(tmux display-message -p '#{pane_id}' 2>/dev/null)}"
  RAW_NAME=$(tmux display-message -t "${CURRENT_PANE_ID:-.}" -p '#{@raw_name}' 2>/dev/null)
  WIN_DIR=$(tmux display-message -t "${CURRENT_PANE_ID:-.}" -p '#{@dir}' 2>/dev/null)
  CURRENT_WIN=$(tmux display-message -t "${CURRENT_PANE_ID:-.}" -p '#{window_name}' 2>/dev/null)

  # If not in Terminal window, switch to it
  if [[ "$RAW_NAME" != "terminal" && "$WIN_DIR" != "01-terminal" && ! "$CURRENT_WIN" =~ ^(Терминал|Terminal)$ ]]; then
    TMUX_INFO=$(tmux list-panes -s -t "${CURRENT_PANE_ID:-.}" -F "#{window_id}|#{window_name}|#{pane_id}|#{@custom_pane_title}" 2>/dev/null | grep -iE "(ТЕРМИНАЛ|TERMINAL)" | head -n 1)
    if [ -n "$TMUX_INFO" ]; then
      TARGET_WIN=$(echo "$TMUX_INFO" | awk -F'|' '{print $1}')
      TARGET_PANE=$(echo "$TMUX_INFO" | awk -F'|' '{print $3}')
      tmux select-window -t "$TARGET_WIN" 2>/dev/null
      tmux select-pane -t "$TARGET_PANE" 2>/dev/null
      exit 0
    fi
  fi
fi

_h_script="$HOME/.config/eterna/stack/core/tabs/01-terminal/01-bash/launch.sh"
[ -f "$_h_script" ] || _h_script="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/tabs/01-terminal/01-bash/launch.sh"
exec bash "$_h_script" "$@"
