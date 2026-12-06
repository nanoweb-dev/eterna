#!/bin/bash
# Wrapper to redirect micro calls to the bottom-right tmux pane

# If not inside tmux, run micro inline
if [ -z "$TMUX" ]; then
    \micro "$@"
    exit $?
fi

# Run inline for synchronous temp files (e.g. nnn batch rename /tmp/.nnnXXXXXX)
# so the calling program waits for save/exit instead of redirecting to the MICRO pane.
for arg in "$@"; do
    case "$arg" in
        "${TMPDIR:-/tmp}/.nnn"??????|/tmp/.nnn??????)
            \micro "$@"
            exit $?
            ;;
    esac
done

# Only "Terminal" and "Main/Home" tabs redirect focus. Others open inline.
CURRENT_PANE_ID="${TMUX_PANE:-$(tmux display-message -p '#{pane_id}' 2>/dev/null)}"
RAW_NAME=$(tmux display-message -t "${CURRENT_PANE_ID:-.}" -p '#{@raw_name}' 2>/dev/null)
WIN_DIR=$(tmux display-message -t "${CURRENT_PANE_ID:-.}" -p '#{@dir}' 2>/dev/null)
CURRENT_WIN=$(tmux display-message -t "${CURRENT_PANE_ID:-.}" -p '#{window_name}' 2>/dev/null)
CURRENT_WIN_ID=$(tmux display-message -t "${CURRENT_PANE_ID:-.}" -p '#{window_id}' 2>/dev/null)

if [[ "$RAW_NAME" == "terminal" || "$RAW_NAME" == "main" || \
      "$WIN_DIR" == "01-terminal" || "$WIN_DIR" == "02-main" || \
      "$CURRENT_WIN" =~ ^(Терминал|Главная|Terminal|Home)$ ]]; then
    # Look for MICRO pane in current window first, then session-wide
    TMUX_INFO=$(tmux list-panes -t "$CURRENT_WIN_ID" -F "#{window_id}|#{window_name}|#{pane_id}|#{@custom_pane_title}" 2>/dev/null | grep -i "MICRO" | grep -iv -E "(РУКОВОДСТВО|MANUAL)" | head -n 1)
    if [ -z "$TMUX_INFO" ]; then
        ALL_PANES=$(tmux list-panes -s -t "${CURRENT_PANE_ID:-.}" -F "#{window_id}|#{window_name}|#{pane_id}|#{@custom_pane_title}" 2>/dev/null)
        TMUX_INFO=$(echo "$ALL_PANES" | grep -i "MICRO" | grep -iv -E "(РУКОВОДСТВО|MANUAL)" | head -n 1)
    fi
else
    TMUX_INFO=""
fi

if [ -z "$TMUX_INFO" ]; then
    \micro "$@"
    exit $?
fi

WIN_ID=$(echo "$TMUX_INFO" | awk -F'|' '{print $1}')
PANE=$(echo "$TMUX_INFO" | awk -F'|' '{print $3}')

# If called from inside the target editor pane itself:
if [ "$CURRENT_PANE_ID" = "$PANE" ]; then
    \micro "$@"
    exit $?
fi

# Serialize tab operations to prevent race conditions from concurrent clicks / openers
mkdir -p "$HOME/.cache/eterna"
exec 200>"$HOME/.cache/eterna/micro_wrapper.lock"
flock -w 2 200 || true

# Check whether micro is currently running in the target pane
PANE_PID=$(tmux display-message -p -t "$PANE" '#{pane_pid}' 2>/dev/null)
CURRENT_CMD=$(tmux display-message -p -t "$PANE" '#{pane_current_command}' 2>/dev/null)
IS_MICRO_RUNNING=0
if [ "$CURRENT_CMD" = "micro" ]; then
    IS_MICRO_RUNNING=1
elif [ -n "$PANE_PID" ]; then
    if pstree "$PANE_PID" 2>/dev/null | grep -q "micro"; then
        IS_MICRO_RUNNING=1
    elif pgrep -P "$PANE_PID" -a 2>/dev/null | grep -q "micro"; then
        IS_MICRO_RUNNING=1
    fi
fi

if [ "$IS_MICRO_RUNNING" -eq 1 ]; then
    # Micro is already running. Open files in new tabs if arguments provided.
    if [ "$#" -gt 0 ]; then
        for file in "$@"; do
            if [[ ! "$file" == -* ]]; then
                # Convert to absolute path so it does not depend on pane working directory
                ABS_PATH=$(realpath "$file")
                FILE_BASE=$(basename "$ABS_PATH")

                # Check if this file is already open in one of micro's tabs
                OPEN_TABS=$(tmux capture-pane -t "$PANE" -p 2>/dev/null | head -n 1)
                ESC_PATH=$(printf '%s\n' "$ABS_PATH" | sed 's/[][\/.^$*]/\\&/g')
                ESC_BASE=$(printf '%s\n' "$FILE_BASE" | sed 's/[][\/.^$*]/\\&/g')
                if echo "$OPEN_TABS" | grep -E -q "(^|[[:space:]]+)(\[?($ESC_PATH|$ESC_BASE)([[:space:]]*\+)?\]?)($|[[:space:]]+)"; then
                    # Already open! Switch to existing tab instead of creating a duplicate
                    tmux send-keys -t "$PANE" C-e
                    sleep 0.05
                    tmux send-keys -t "$PANE" -l "tabswitch $ABS_PATH"
                    tmux send-keys -t "$PANE" C-m
                else
                    # Not open yet. Open in a new tab
                    tmux send-keys -t "$PANE" C-e
                    sleep 0.05
                    tmux send-keys -t "$PANE" -l "tab $ABS_PATH"
                    tmux send-keys -t "$PANE" C-m
                fi
            fi
        done
    fi
else
    # Micro is not running in target pane: launch it with arguments
    ARGS=""
    for file in "$@"; do
        if [[ ! "$file" == -* ]]; then
            ARGS="$ARGS $(printf '%q' "$(realpath "$file")")"
        else
            ARGS="$ARGS $(printf '%q' "$file")"
        fi
    done
    # Clear line (Ctrl+U) and launch original micro (bypass alias with backslash)
    tmux send-keys -t "$PANE" C-u "\micro$ARGS" C-m
fi

# Always switch focus to the target window and editor pane
tmux select-window -t "$WIN_ID" 2>/dev/null
tmux select-pane -t "$PANE" 2>/dev/null
