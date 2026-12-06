#!/bin/bash
# Interceptor wrapper for btop.
# Switches focus to the top-right pane where btop is running instead of launching a new instance.
# Only "Terminal" and "Main/Home" tabs redirect focus. Others open inline.

RAW_NAME=$(tmux display-message -p '#{@raw_name}' 2>/dev/null)
WIN_DIR=$(tmux display-message -p '#{@dir}' 2>/dev/null)
CURRENT_WIN=$(tmux display-message -p '#{window_name}' 2>/dev/null)
CURRENT_PANE_ID=$(tmux display-message -p '#{pane_id}' 2>/dev/null)

if [[ "$RAW_NAME" == "terminal" || "$RAW_NAME" == "main" || \
      "$WIN_DIR" == "01-terminal" || "$WIN_DIR" == "02-main" || \
      "$CURRENT_WIN" =~ ^(Терминал|Главная|Terminal|Home)$ ]]; then
    TMUX_INFO=$(tmux list-panes -s -F "#{window_id}|#{window_name}|#{pane_id}|#{@custom_pane_title}" | grep -i "BTOP" | grep -iv -E "(РУКОВОДСТВО|MANUAL)" | head -n 1)
else
    TMUX_INFO=""
fi
if [ -z "$TMUX_INFO" ]; then
    # No btop pane found: run inline with the standard layout (all boxes).
    # btop 1.4.6 has no --boxes flag; --preset 0 = default all-boxes preset.
    \btop --preset 0 "$@"
    exit $?
fi

WIN_ID=$(echo "$TMUX_INFO" | awk -F'|' '{print $1}')
PANE=$(echo "$TMUX_INFO" | awk -F'|' '{print $3}')

# If called from inside the target btop pane itself:
if [ "$CURRENT_PANE_ID" = "$PANE" ]; then
    \btop --preset 0 "$@"
    exit $?
fi

# Check whether btop is currently running in the target pane
PANE_PID=$(tmux display-message -p -t "$PANE" '#{pane_pid}' 2>/dev/null)
CURRENT_CMD=$(tmux display-message -p -t "$PANE" '#{pane_current_command}' 2>/dev/null)
IS_BTOP_RUNNING=0
if [ "$CURRENT_CMD" = "btop" ]; then
    IS_BTOP_RUNNING=1
elif [ -n "$PANE_PID" ]; then
    if pstree "$PANE_PID" 2>/dev/null | grep -q "btop"; then
        IS_BTOP_RUNNING=1
    elif pgrep -P "$PANE_PID" -a 2>/dev/null | grep -q "btop"; then
        IS_BTOP_RUNNING=1
    fi
fi

if [ "$IS_BTOP_RUNNING" -eq 0 ]; then
    tmux send-keys -t "$PANE" C-u "\btop --preset 0" C-m
fi

tmux select-window -t "$WIN_ID" 2>/dev/null
tmux select-pane -t "$PANE" 2>/dev/null
