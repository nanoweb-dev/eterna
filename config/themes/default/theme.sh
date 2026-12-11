#!/bin/bash
# ETERNA Theme — default

# Installer and uninstaller CLI palette (single source of truth for brand colors)
export NEON_GREEN="\033[38;2;35;209;139m"
export DARK_GRAY="\033[38;5;236m"
export GRAY="\033[38;5;244m"
export VIOLET="\033[38;5;99m"
export CYAN="\033[38;5;117m"
export RED="\033[38;2;205;49;49m"
export YELLOW="\033[38;2;229;229;16m"
export GREEN="\033[38;2;13;188;121m"
export BOLD="\033[1m"
export RESET="\033[0m"

# TMUX colors (hex supported in tmux >= 3.2; pane background matches web panel #1e1e1e)
export TMUX_WINDOW_BG="#1e1e1e"
export TMUX_WINDOW_FG="#d4d4d4"
export TMUX_STATUS_BG="#23D18B"
export TMUX_STATUS_FG="#000000"
export TMUX_ACTIVE_WIN_BG="#000000"
export TMUX_ACTIVE_WIN_FG="#23D18B"
export TMUX_ACTIVE_BORDER_FG="#23D18B"
export TMUX_INACTIVE_BORDER_FG="colour240"
export TMUX_MESSAGE_BG="#ff5555"
export TMUX_MESSAGE_FG="#ffffff"

# i-menu: Interactive menu palette (bash menus, headers, prompts)
export C_TITLE_BG="\033[48;5;63m"
export C_TITLE_FG="\033[38;5;228m"
export C_BOLD="\033[1m"
export C_RESET="\033[0m"
export C_GRAY="\033[38;5;244m"
export C_CODE_FG="\033[38;5;203m"
export C_CODE_BG="\033[48;5;236m"
export C_RED="\033[38;2;205;49;49m"
export C_YELLOW="\033[1;38;2;245;245;67m"
export C_GREEN="\033[1;38;2;35;209;139m"
export C_WHITE="\033[38;2;229;229;229m"
export C_RED_BOLD="\033[1;38;2;241;76;76m"
export C_WHITE_BOLD="\033[1;38;2;229;229;229m"
export C_CYAN="\033[1;38;2;41;184;219m"
export C_VIOLET="\033[38;5;99m"
export C_NEON_GREEN="\033[38;2;35;209;139m"

# FZF: Unified styling and options across all i-menu frames
export FZF_DEFAULT_OPTS="--height=50% --layout=reverse --border=rounded --margin=0,1 --color=bg+:-1,fg+:white,hl:yellow,hl+:yellow,pointer:bright-green,prompt:cyan,header:bright-black,info:bright-black,marker:green"

# Markdown: Glow theme path (JSON, relative to BASE_DIR)
export THEME_MD_FILE="config/themes/default/markdown/default.json"
