#!/bin/bash
# i-menu: descriptive
# YAZI Interactive UI — English locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Block exit on Ctrl+C and pause on Ctrl+Z
trap 'exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📁 FILE MANAGER (YAZI) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} yazi ${C_RESET} ${C_GRAY}— fast and powerful file manager.${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Mouse: LMB — open, RMB — back, scroll${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Navigation${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Open (in micro)${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+O]            — Open (choose application)${C_RESET}"
  echo -e "  ${C_GRAY}[a]                 — Create file (folder with /)${C_RESET}"
  echo -e "  ${C_GRAY}[r]                 — Rename${C_RESET}"
  echo -e "  ${C_GRAY}[c] / [x] / [v]     — Copy / Cut / Paste${C_RESET}"
  echo -e "  ${C_GRAY}[Space]             — Select file / folder${C_RESET}"
  echo -e "  ${C_GRAY}[Delete] / [u]      — Move to trash / Restore${C_RESET}"
  echo -e "  ${C_GRAY}[.]                 — Hidden files${C_RESET}"
  echo -e "  ${C_GRAY}[/] / [f]           — Search / Filter${C_RESET}"
  echo -e "  ${C_GRAY}[t] / [T]           — Tabs: Create / Close (select: 1-9 or [-])${C_RESET}"
  echo -e "  ${C_GRAY}[g] + [t/h/c/e]     — Jump: t-Trash, h-Home, c-Config, e-Eterna${C_RESET}"
  echo -e "  ${C_GRAY}[H] / [L]           — History: H-back / L-forward${C_RESET}"
  echo -e "  ${C_GRAY}[z] / [Z]           — Directory jump (zoxide / fzf)${C_RESET}"
  echo -e "  ${C_GRAY}[,] + [m/s/a/e]     — Sort: m-date, s-size, a-name, e-type${C_RESET}"
  echo -e "  ${C_GRAY}[:] / [;]           — Bash command (with output / in background)${C_RESET}"
  # echo -e "  ${C_GRAY}[Tab]               — File properties${C_RESET}"
  # echo -e "  ${C_GRAY}[~]                 — Help${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Quit${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Press Enter to launch... " -r CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
  esac

  # Lazy install: fires only when user triggers launch
  # yazi — static binary (MIT) from vendor bundle or GitHub release.
  eterna_install_tool "yazi" "bin" "yazi" \
    "https://github.com/sxyazi/yazi/releases/download/v26.9.1/yazi-${A_X86}-unknown-linux-gnu.zip" "yazi-${A_X86}-unknown-linux-gnu/yazi" || continue

  # Companion CLI tool 'ya' if available
  if ! command -v ya &>/dev/null && [ -f "$HOME/.config/eterna/vendor/${ETERNA_VENDOR_VERSION:-v26.12.0}/bin/ya" ]; then
    sudo cp "$HOME/.config/eterna/vendor/${ETERNA_VENDOR_VERSION:-v26.12.0}/bin/ya" /usr/local/bin/ya 2>/dev/null || true
  fi

  # chafa — terminal graphics generator for image previews
  eterna_install_tool "chafa" "pkg" "chafa" "chafa" || true

  # WHY: YAZI_CONFIG_HOME isolates ETERNA presets without clobbering user ~/.config/yazi
  # Unset GUI display variables so Yazi doesn't try Überzug++ (fails in WSL/tmux) and uses Chafa
  unset WAYLAND_DISPLAY DISPLAY
  YAZI_CONFIG_HOME="$HOME/.config/eterna/config/yazi" yazi
done
