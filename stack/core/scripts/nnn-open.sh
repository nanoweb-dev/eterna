#!/bin/bash
# ETERNA NNN Empty-File Open Handler
# WORKAROUND: Upstream nnn refuses to run NNN_OPENER on 0-byte files ("empty! edit/open with").
# Intercepts Enter/Right in NNN panes and sends 'e' (SEL_EDIT -> $EDITOR) for empty files.

PANE_ID="$1"
KEY="$2"
MOUSE_Y="$3"
WAS_ACTIVE="$4"

[ -z "$PANE_ID" ] && PANE_ID="$(tmux display-message -p '#{pane_id}' 2>/dev/null)"
[ -z "$KEY" ] && KEY="Enter"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$SCRIPT_DIR/nnn-parse.sh"
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"

forward_key() {
    [ "$KEY" = "Mouse" ] || [ "$KEY" = "Back" ] || [ "$KEY" = "LMB" ] && exit 0
    tmux send-keys -t "$PANE_ID" "$KEY"
    exit 0
}

# For single LMB: only act in NNN file list rows (skip non-NNN panes, header, footer, prompts),
# and wait past tmux's 300ms double-click window so DoubleClick1Pane can override it.
if [ "$KEY" = "LMB" ]; then
    PANE_TITLE=$(tmux display-message -t "$PANE_ID" -p '#{@custom_pane_title}' 2>/dev/null)
    [[ "$PANE_TITLE" == *NNN* ]] || exit 0
    # First LMB on an unfocused NNN pane only activates focus; require active pane to open.
    [ "$WAS_ACTIVE" = "1" ] || exit 0
    [ "$(tmux display-message -t "$PANE_ID" -p '#{pane_in_mode}' 2>/dev/null)" = "0" ] || exit 0
    [ "$(tmux display-message -t "$PANE_ID" -p '#{cursor_flag}' 2>/dev/null)" = "0" ] || exit 0
    if [ -n "$MOUSE_Y" ]; then
        PANE_H=$(tmux display-message -t "$PANE_ID" -p '#{pane_height}' 2>/dev/null || echo 17)
        if [ "$MOUSE_Y" -lt 2 ] 2>/dev/null || [ "$MOUSE_Y" -ge "$(( PANE_H - 2 ))" ] 2>/dev/null; then
            exit 0
        fi
    fi
    _CLICK_MS=$(nnn_now_ms)
    TOKEN="$$-$_CLICK_MS"
    printf '%s\n' "$TOKEN" > /tmp/nnn-lmb-pending 2>/dev/null
    sleep 0.38
    [ "$(cat /tmp/nnn-lmb-pending 2>/dev/null)" = "$TOKEN" ] || exit 0
    rm -f /tmp/nnn-lmb-pending 2>/dev/null
    [ "$(tmux display-message -t "$PANE_ID" -p '#{pane_in_mode}' 2>/dev/null)" = "0" ] || exit 0
    if [ -f /tmp/nnn-last-dir-change ]; then
        _LC=$(cat /tmp/nnn-last-dir-change 2>/dev/null || echo 0)
        _DIFF=$(( _CLICK_MS - _LC ))
        if [ "$_DIFF" -ge -450 ] 2>/dev/null && [ "$_DIFF" -lt 350 ] 2>/dev/null; then
            exit 0
        fi
    fi
    KEY="Enter"
fi

# GUARD: Forward key when nnn is in filter mode or a readline prompt (visible cursor)
CURSOR_FLAG=$(tmux display-message -t "$PANE_ID" -p '#{cursor_flag}' 2>/dev/null)
[ "$CURSOR_FLAG" = "1" ] && forward_key

# Right-click in NNN listing mode navigates to parent directory immediately
if [ "$KEY" = "Back" ]; then
    tmux send-keys -t "$PANE_ID" Left
    exit 0
fi

nnn_resolve_cwd "$PANE_ID" || forward_key

# For mouse clicks, briefly await nnn's render after send -M for "empty! edit/open with"
SCREEN=""
if [ "$KEY" = "Mouse" ]; then
    for _wait in 0.04 0.06 0.08; do
        sleep "$_wait"
        SCREEN=$(tmux capture-pane -t "$PANE_ID" -p 2>/dev/null)
        [[ "$SCREEN" == *"empty! edit/open with"* ]] && break
    done
    [[ "$SCREEN" == *"empty! edit/open with"* ]] || exit 0
else
    SCREEN=$(tmux capture-pane -t "$PANE_ID" -p 2>/dev/null)
fi

# GUARD: Only intercept inside normal directory listing view (context bar on row 0)
FIRST_LINE=$(printf '%s\n' "$SCREEN" | head -n 1)
[[ "$FIRST_LINE" =~ ^[[:space:]]*1\ 2\ 3\ 4\  ]] || forward_key

# GUARD: Forward key if bottom line displays an interactive single-key or input prompt
LAST_LINE=$(printf '%s\n' "$SCREEN" | sed '/^[[:space:]]*$/d' | tail -n 1 | sed 's/[[:space:]]*$//')
if [[ ! "$LAST_LINE" =~ ^[0-9]+/[0-9]+ ]] && [[ "$LAST_LINE" == *\? || "$LAST_LINE" == *: ]]; then
    forward_key
fi

HOVER_LINE=$(printf '%s\n' "$SCREEN" | grep '^>' | head -n 1 | sed 's/[[:space:]]*$//')
[ -n "$HOVER_LINE" ] || forward_key

nnn_extract_file "$CWD" "$HOVER_LINE"
[ -n "$FILENAME" ] || forward_key

# Directories always navigate natively
if [[ "$FILENAME" == */ ]] || [ -d "$FILE_PATH" ]; then
    nnn_now_ms > /tmp/nnn-last-dir-change 2>/dev/null
    forward_key
fi

# Open 0-byte regular files directly via micro_wrapper.sh (avoids nnn SEL_EDIT F_CLI endwin() flash)
if [ -f "$FILE_PATH" ] && [ ! -s "$FILE_PATH" ]; then
    TMUX_PANE="$PANE_ID" bash "$SCRIPT_DIR/../wrappers/micro_wrapper.sh" "$FILE_PATH"
    exit 0
fi

# Fallback when a long filename is truncated on screen, using the 0B column in detail mode
if [ ! -e "$FILE_PATH" ] && printf '%s\n' "$HOVER_LINE" | grep -Eq '^[ >*+]*[0-9]{4}-[0-9]{2}-[0-9]{2}[[:space:]]+[0-9]{2}:[0-9]{2}[[:space:]]+[^[:space:]]+[[:space:]]+0B[[:space:]]+'; then
    tmux send-keys -t "$PANE_ID" e
    exit 0
fi

forward_key
