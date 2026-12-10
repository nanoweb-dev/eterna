#!/bin/bash
# ETERNA Universal Clipboard Manager
# Handles cross-platform clipboard synchronization between tmux panes and host OS.
# Invoked on mouse selection release (MouseDragEnd1Pane/MouseDragEnd1Border) for copy,
# and right mouse click (MouseDown3Pane) for paste across Wayland, X11, macOS, and WSL.

[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"

# 1. Paste (RMB / MouseDown3Pane)
if [ "$1" = "paste" ]; then
    PANE_ID="${2:-%1}"
    TEXT=""

    if [ -n "$WAYLAND_DISPLAY" ] && command -v wl-paste >/dev/null 2>&1; then
        TEXT=$(wl-paste 2>/dev/null)
    elif [ -n "$DISPLAY" ] && command -v xclip >/dev/null 2>&1; then
        TEXT=$(xclip -selection clipboard -o 2>/dev/null)
    elif command -v pbpaste >/dev/null 2>&1; then
        TEXT=$(pbpaste 2>/dev/null)
    elif command -v powershell.exe >/dev/null 2>&1; then
        TEXT=$(timeout 2 powershell.exe -STA -NoProfile -Command "Get-Clipboard" 2>/dev/null | sed 's/\r$//')
    fi

    # Load external text into tmux buffer if received
    if [ -n "$TEXT" ]; then
        printf '%s' "$TEXT" | tmux load-buffer - 2>/dev/null
    fi

    # Paste buffer into the target pane
    tmux paste-buffer -p -t "$PANE_ID" 2>/dev/null
    exit 0
fi

# 2. Copy (Selection release / MouseDragEnd1Pane)
PANE_ID="$1"
MOUSE_X="$2"
MOUSE_Y="$3"

TEXT=$(cat)

if [ -z "$TEXT" ]; then
    # If selection is empty at live prompt, exit copy-mode to prevent stuck states
    SCROLL_POS=$(tmux display-message -t "$PANE_ID" -p "#{scroll_position}" 2>/dev/null)
    if [ -z "$SCROLL_POS" ] || [ "$SCROLL_POS" -eq 0 ] 2>/dev/null; then
        tmux send-keys -t "$PANE_ID" -X cancel 2>/dev/null
    fi
    exit 0
fi

# Centered quick popup notification (with fallback to display-message)
(
    tmux display-popup -t "$PANE_ID" -x C -y C -w 30 -h 3 -E "echo '✅ Скопировано в буфер!'; sleep 0.3" 2>/dev/null || \
    tmux display-message -t "$PANE_ID" -d 1200 "✅ Скопировано в буфер" 2>/dev/null
) &

# Asynchronously copy to system clipboard (Wayland / X11 / macOS / Windows)
(
    if [ -n "$WAYLAND_DISPLAY" ] && command -v wl-copy >/dev/null 2>&1; then
        printf '%s' "$TEXT" | wl-copy 2>/dev/null
    elif [ -n "$DISPLAY" ] && command -v xclip >/dev/null 2>&1; then
        printf '%s' "$TEXT" | xclip -selection clipboard -i 2>/dev/null
    elif command -v pbcopy >/dev/null 2>&1; then
        printf '%s' "$TEXT" | pbcopy 2>/dev/null
    elif command -v powershell.exe >/dev/null 2>&1; then
        printf '%s' "$TEXT" | base64 -w 0 | powershell.exe -NoProfile -command "\$b64 = \$input -join ''; [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String(\$b64)) | Set-Clipboard" 2>/dev/null
    elif command -v clip.exe >/dev/null 2>&1; then
        printf '%s' "$TEXT" | clip.exe 2>/dev/null
    fi
) &

# If selection was made at the live prompt (bottom), exit copy-mode so user can type immediately
SCROLL_POS=$(tmux display-message -t "$PANE_ID" -p "#{scroll_position}" 2>/dev/null)
if [ -z "$SCROLL_POS" ] || [ "$SCROLL_POS" -eq 0 ] 2>/dev/null; then
    tmux send-keys -t "$PANE_ID" -X cancel 2>/dev/null
fi

