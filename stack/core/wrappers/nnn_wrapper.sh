#!/bin/bash
# Interceptor wrapper for nnn.
# Switches focus to the bottom-left pane where the file manager is running.
# Only "Terminal" and "Main/Home" tabs redirect focus. Others open inline.

RAW_NAME=$(tmux display-message -p '#{@raw_name}' 2>/dev/null)
WIN_DIR=$(tmux display-message -p '#{@dir}' 2>/dev/null)
CURRENT_WIN=$(tmux display-message -p '#{window_name}' 2>/dev/null)
CURRENT_PANE_ID=$(tmux display-message -p '#{pane_id}' 2>/dev/null)

STACK_DIR="$(cd "$(dirname "$0")/.." && pwd)"

if [[ "$RAW_NAME" == "terminal" || "$RAW_NAME" == "main" || \
      "$WIN_DIR" == "01-terminal" || "$WIN_DIR" == "02-main" || \
      "$CURRENT_WIN" =~ ^(Терминал|Главная|Terminal|Home)$ ]]; then
    TMUX_INFO=$(tmux list-panes -s -F "#{window_id}|#{window_name}|#{pane_id}|#{@custom_pane_title}" | grep -i "NNN" | grep -iv -E "(РУКОВОДСТВО|MANUAL)" | head -n 1)
else
    TMUX_INFO=""
fi
if [ -z "$TMUX_INFO" ]; then
    "$STACK_DIR/wrappers/nnn_launcher.sh" "$@"
    exit $?
fi

WIN_ID=$(echo "$TMUX_INFO" | awk -F'|' '{print $1}')
PANE=$(echo "$TMUX_INFO" | awk -F'|' '{print $3}')

# If called from inside the target nnn pane itself:
if [ "$CURRENT_PANE_ID" = "$PANE" ]; then
    "$STACK_DIR/wrappers/nnn_launcher.sh" "$@"
    exit $?
fi

# Check whether nnn is currently running in the target pane
PANE_PID=$(tmux display-message -p -t "$PANE" '#{pane_pid}' 2>/dev/null)
CURRENT_CMD=$(tmux display-message -p -t "$PANE" '#{pane_current_command}' 2>/dev/null)
IS_NNN_RUNNING=0
if [ "$CURRENT_CMD" = "nnn" ]; then
    IS_NNN_RUNNING=1
elif [ -n "$PANE_PID" ]; then
    if pstree "$PANE_PID" 2>/dev/null | grep -q "nnn"; then
        IS_NNN_RUNNING=1
    elif pgrep -P "$PANE_PID" -a 2>/dev/null | grep -q "nnn"; then
        IS_NNN_RUNNING=1
    fi
fi

if [ "$IS_NNN_RUNNING" -eq 0 ]; then
    tmux send-keys -t "$PANE" C-u "bash $STACK_DIR/wrappers/nnn_launcher.sh" C-m
fi

tmux select-window -t "$WIN_ID" 2>/dev/null
tmux select-pane -t "$PANE" 2>/dev/null
