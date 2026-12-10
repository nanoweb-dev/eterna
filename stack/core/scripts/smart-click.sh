#!/bin/bash
# ETERNA Smart Click Handler
# Universal DoubleClick1Pane handler across tmux panes.
# Pure Bash implementation honoring README.md Open Engine architecture.
# For NNN:
# - Double-click on filename/directory hitbox: navigates directory or opens file in micro.
# - Double-click on empty space (right of filename or empty rows below): toggles pane zoom.
# For all other panes: double-click toggles pane zoom.

PANE_ID="$1"
REL_X="$2"
REL_Y="$3"
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"

STACK_DIR="$(cd "$(dirname "$0")/.." && pwd)"
. "$STACK_DIR/scripts/nnn-parse.sh"

# Fallback to current active pane if not supplied by tmux format
[ -z "$PANE_ID" ] && PANE_ID="$(tmux display-message -p '#{pane_id}' 2>/dev/null)"
PANE_TITLE="$(tmux display-message -t "$PANE_ID" -p '#{@custom_pane_title}' 2>/dev/null)"

# Cancel any pending 1x-LMB action from MouseDown1Pane immediately
rm -f /tmp/nnn-lmb-pending 2>/dev/null

# GUARD: For all non-NNN panes, double-click toggles pane zoom
if [[ "$PANE_TITLE" != *NNN* ]]; then
    tmux resize-pane -Z -t "$PANE_ID" 2>/dev/null
    exit 0
fi

# GUARD: Ignore negative coordinates (e.g. clicks on pane borders)
if [ -z "$REL_Y" ] || [ "$REL_Y" -lt 0 ] 2>/dev/null; then
    exit 0
fi

# GUARD: Ignore clicks on header and separator rows (row 0: tabs 1 2 3 4 /path, row 1: blank)
if [ "$REL_Y" -le 1 ] 2>/dev/null; then
    exit 0
fi

PANE_HEIGHT=$(tmux display-message -t "$PANE_ID" -p '#{pane_height}' 2>/dev/null || echo 17)

# GUARD: Ignore clicks on footer rows (scroll/filter bar & status line)
if [ -n "$PANE_HEIGHT" ] && [ "$REL_Y" -ge "$(( PANE_HEIGHT - 2 ))" ] 2>/dev/null; then
    exit 0
fi

# WHY: NNN curses handles fast (<166ms) double-clicks natively. If it already navigated,
# capturing the clicked row would read the NEW directory layout (potentially an empty row,
# causing false zoom) or send a redundant Enter (causing child directory double-entry).
# GUARD: If NNN already changed directory natively within the last 450ms, do nothing
NOW=$(nnn_now_ms)
if [ -f /tmp/nnn-last-dir-change ]; then
    LAST_CHANGE=$(cat /tmp/nnn-last-dir-change 2>/dev/null || echo 0)
    DIFF=$(( NOW - LAST_CHANGE ))
    if [ "$DIFF" -ge 0 ] 2>/dev/null && [ "$DIFF" -lt 450 ] 2>/dev/null; then
        exit 0
    fi
fi

# GUARD: Do not send j/k/C-m or open items while nnn is in filter/input prompt
CURSOR_FLAG=$(tmux display-message -t "$PANE_ID" -p '#{cursor_flag}' 2>/dev/null)
[ "$CURSOR_FLAG" = "1" ] && exit 0

# Resolve NNN process and current directory from procfs
nnn_resolve_cwd "$PANE_ID" || CWD="$HOME"

# Capture line under cursor in NNN
LINE=$(tmux capture-pane -t "$PANE_ID" -p -S "$REL_Y" -E "$REL_Y" 2>/dev/null)
LINE_TRIMMED=$(echo "$LINE" | sed 's/[[:space:]]*$//')
TEXT_LEN=${#LINE_TRIMMED}

# Determine if click is in empty space:
# 1. Row is completely blank (empty area below file list).
# 2. Click column is strictly to the right of the item text with a safe 2-char margin (REL_X > TEXT_LEN + 2).
IS_EMPTY_SPACE=0
if [ -z "$LINE_TRIMMED" ] || [ "$TEXT_LEN" -eq 0 ]; then
    IS_EMPTY_SPACE=1
elif [ -n "$REL_X" ] && [ "$REL_X" -gt "$(( TEXT_LEN + 2 ))" ] 2>/dev/null; then
    IS_EMPTY_SPACE=1
fi

# Empty space click: mini-browser mode (fullscreen zoom disabled for NNN)
# Double-click in empty space exits cleanly without accidental zoom
if [ "$IS_EMPTY_SPACE" -eq 1 ]; then
    # tmux resize-pane -Z -t "$PANE_ID" 2>/dev/null
    exit 0
fi

# Ignore scroll indicators
if [ "$LINE_TRIMMED" = "v" ] || [ "$LINE_TRIMMED" = "^" ]; then
    exit 0
fi

# Extract filename from detail line (YYYY-MM-DD ...) or compact line
nnn_extract_file "$CWD" "$LINE_TRIMMED"

if [[ "$FILENAME" == */ ]] || [ "${LINE_TRIMMED: -1}" = "/" ] || [ -d "$FILE_PATH" ]; then
    # Double-check that NNN has not navigated yet
    if [ -n "$NNN_PID" ] && [ -d "/proc/$NNN_PID/cwd" ]; then
        CURRENT_CHECK=$(readlink "/proc/$NNN_PID/cwd" 2>/dev/null)
        if [ "$CURRENT_CHECK" != "$CWD" ]; then
            exit 0
        fi
    fi
    # Ensure cursor in NNN is positioned on the clicked item row before sending Enter
    CUR_ROW_INDEX=$(tmux capture-pane -t "$PANE_ID" -p 2>/dev/null | grep -n '^>' | head -n 1 | cut -d: -f1)
    if [ -n "$CUR_ROW_INDEX" ]; then
        CUR_Y=$(( CUR_ROW_INDEX - 1 ))
        DIFF_Y=$(( REL_Y - CUR_Y ))
        if [ "$DIFF_Y" -gt 0 ]; then
            KEYS=$(printf '%0.s j' $(seq 1 "$DIFF_Y"))
            tmux send-keys -t "$PANE_ID" $KEYS
        elif [ "$DIFF_Y" -lt 0 ]; then
            DIFF_POS=$(( -DIFF_Y ))
            KEYS=$(printf '%0.s k' $(seq 1 "$DIFF_POS"))
            tmux send-keys -t "$PANE_ID" $KEYS
        fi
    fi
    # Mark directory change timestamp and enter directory
    echo "$NOW" > /tmp/nnn-last-dir-change 2>/dev/null
    tmux send-keys -t "$PANE_ID" C-m
    exit 0
fi

# Double-click on file hitbox: open in micro wrapper
if [ -e "$FILE_PATH" ]; then
    TMUX_PANE="$PANE_ID" bash "$STACK_DIR/wrappers/micro_wrapper.sh" "$FILE_PATH"
    # Clear stale "empty! edit/open with" footer if MouseDown1Pane triggered nnn's native double-click
    if tmux capture-pane -t "$PANE_ID" -p 2>/dev/null | grep -q 'empty! edit/open with'; then
        tmux send-keys -t "$PANE_ID" C-l
    fi
else
    # Fallback to NNN default opener
    tmux send-keys -t "$PANE_ID" e
fi
