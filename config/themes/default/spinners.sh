#!/bin/bash
# ETERNA Spinners — shared animation utilities for i-menu frames
# Usage: source this file, then call run_with_spinner "Message" command [args...]

# Load theme colors if not already loaded
if [ -z "$C_GRAY" ]; then
    THEME_FILE="$HOME/.config/eterna/config/theme.sh"
    [ -f "$THEME_FILE" ] && source "$THEME_FILE"
fi

# run_with_spinner "Installing nmap" pkg_install nmap
# Runs a command in background while displaying an animated Braille spinner (⠋ ⠙ ⠹ ...).
# Neon green accent, 0.08s delay. Format: 2-space indent + spinner + 1 space + message.
run_with_spinner() {
    local msg="$1"
    shift

    # Start spinner in a subshell (background)
    (
        local delay=0.08
        local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
        local i=0
        tput civis 2>/dev/null
        while true; do
            local frame="${frames[i]}"
            i=$(( (i + 1) % 10 ))
            printf "\r\033[K  %b%s%b %b%s%b" "${C_NEON_GREEN:-\033[38;2;35;209;139m}" "$frame" "${C_RESET:-\033[0m}" "${C_GRAY:-\033[38;5;244m}" "$msg" "${C_RESET:-\033[0m}"
            sleep "$delay"
        done
    ) &
    local _spinner_pid=$!

    local _cmd_code=0
    "$@" >/dev/null 2>&1 || _cmd_code=$?

    # Stop spinner and clear the line
    kill -9 "$_spinner_pid" 2>/dev/null || true
    wait "$_spinner_pid" 2>/dev/null || true
    printf "\r\033[K"
    tput cnorm 2>/dev/null || true
    return "$_cmd_code"
}

# Alias for backward compatibility
run_with_braille_spinner() {
    run_with_spinner "$@"
}
