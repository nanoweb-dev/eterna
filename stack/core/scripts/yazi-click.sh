#!/bin/bash
# Yazi LMB / Double-click handler (mirrors NNN click-vs-double-click behavior).

PANE_ID="$1"
ACTION="$2"
WAS_ACTIVE="$3"

[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"
[ -z "$PANE_ID" ] && exit 0

_yazi_ready() {
    [ "$(tmux display-message -t "$PANE_ID" -p '#{pane_in_mode}' 2>/dev/null)" = "0" ] || return 1
    [ "$(tmux display-message -t "$PANE_ID" -p '#{cursor_flag}' 2>/dev/null)" = "0" ] || return 1
    [ "$(tmux display-message -t "$PANE_ID" -p '#{alternate_on}' 2>/dev/null)" = "1" ] || return 1
    return 0
}

if [ "$ACTION" = "lmb" ]; then
    [ "$WAS_ACTIVE" = "1" ] || exit 0
    _yazi_ready || exit 0
    TOKEN="$$-$(date +%s%N 2>/dev/null || date +%s)"
    printf '%s\n' "$TOKEN" > /tmp/yazi-lmb-pending 2>/dev/null
    sleep 0.38
    [ "$(cat /tmp/yazi-lmb-pending 2>/dev/null)" = "$TOKEN" ] || exit 0
    rm -f /tmp/yazi-lmb-pending 2>/dev/null
    _yazi_ready || exit 0
    tmux send-keys -t "$PANE_ID" Enter
elif [ "$ACTION" = "dbl" ]; then
    rm -f /tmp/yazi-lmb-pending 2>/dev/null
    sleep 0.05
    _yazi_ready || exit 0
    tmux send-keys -t "$PANE_ID" Enter
fi
