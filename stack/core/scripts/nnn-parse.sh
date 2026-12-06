#!/bin/bash
# Shared NNN pane inspection helpers sourced by nnn-open.sh and smart-click.sh.

# Resolve the active nnn PID and working directory for a tmux pane.
# Sets NNN_PID and CWD; returns 1 if nnn is not running in the pane.
nnn_resolve_cwd() {
    local pane_id="$1"
    local pane_pid

    NNN_PID=""
    CWD=""
    pane_pid=$(tmux display-message -t "$pane_id" -p '#{pane_pid}' 2>/dev/null)
    [ -n "$pane_pid" ] || return 1

    if [ "$(ps -p "$pane_pid" -o comm= 2>/dev/null)" = "nnn" ]; then
        NNN_PID="$pane_pid"
    else
        NNN_PID=$(pgrep -P "$pane_pid" nnn 2>/dev/null | head -n 1)
        [ -z "$NNN_PID" ] && NNN_PID=$(pstree -p "$pane_pid" 2>/dev/null | grep -o 'nnn([0-9]*)' | grep -o '[0-9]*' | head -n 1)
    fi
    [ -n "$NNN_PID" ] || return 1

    CWD=$(readlink "/proc/$NNN_PID/cwd" 2>/dev/null)
    [ -n "$CWD" ] && [ -d "$CWD" ]
}

# Parse a filename from an nnn detail (-d) or compact row and resolve FILE_PATH.
# Sets FILENAME, CLEAN_NAME, and FILE_PATH.
nnn_extract_file() {
    local cwd="$1"
    local line_trimmed="$2"

    FILENAME=$(printf '%s\n' "$line_trimmed" | sed -E 's/^[ >*+]*[0-9]{4}-[0-9]{2}-[0-9]{2}[[:space:]]+[0-9]{2}:[0-9]{2}[[:space:]]+[^[:space:]]+[[:space:]]+[^[:space:]]+[[:space:]]+(.*)$/\1/')
    if [ -z "$FILENAME" ] || [ "$FILENAME" = "$line_trimmed" ]; then
        FILENAME=$(printf '%s\n' "$line_trimmed" | sed -E 's/^[ >*+]+(.*)$/\1/')
    fi
    FILENAME=$(printf '%s\n' "$FILENAME" | sed 's/[[:space:]]*$//')

    CLEAN_NAME="${FILENAME%[\*@|=]}"
    FILE_PATH="${cwd%/}/$FILENAME"
    [ ! -e "$FILE_PATH" ] && [ -e "${cwd%/}/$CLEAN_NAME" ] && FILE_PATH="${cwd%/}/$CLEAN_NAME"
}

# Portable millisecond epoch timestamp (avoids uutils date %3N width quirks).
nnn_now_ms() {
    local sec nsec
    read -r sec nsec <<< "$(date '+%s %N' 2>/dev/null)"
    nsec="${nsec//[^0-9]/}"
    if [ -n "$sec" ] && [ "${#nsec}" -ge 3 ]; then
        echo "$(( sec * 1000 + 10#${nsec:0:3} ))"
    else
        echo "$(( $(date +%s) * 1000 ))"
    fi
}
