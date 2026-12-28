#!/bin/bash
# i-menu: direct
# Terminal Text Tool (ttt) IDE — direct launch with pre-install info badge

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

LOCALE="${1:-}"
if [ -z "$LOCALE" ] && [ -f "$HOME/.config/eterna/config/settings.sh" ]; then
  LOCALE="$(sed -n 's/^LOCALE="\(.*\)".*/\1/p' "$HOME/.config/eterna/config/settings.sh" | head -n1)"
fi

_reset_tty() {
  [ -t 0 ] && stty sane iutf8 2>/dev/null || true
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '' SIGTSTP

while true; do
  _reset_tty
  clear

  if ! command -v ttt &>/dev/null; then
    echo ""
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🧩 IDE (TTT) ${C_RESET}"
    echo ""
    if [ "$LOCALE" = "en" ]; then
      echo -e "  ${C_CODE_BG}${C_CODE_FG} ttt ${C_RESET} ${C_GRAY}— lightweight terminal code IDE.${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Status:${C_RESET} ${C_GRAY}not installed${C_RESET}"
      echo ""
      CHOICE=""
      read -e -p "Press Enter to install and launch... " CHOICE
    else
      echo -e "  ${C_CODE_BG}${C_CODE_FG} ttt ${C_RESET} ${C_GRAY}— лёгкая терминальная IDE для кода.${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Статус:${C_RESET} ${C_GRAY}не установлена${C_RESET}"
      echo ""
      CHOICE=""
      read -e -p "Нажмите Enter для установки и запуска... " CHOICE
    fi

    if [ -f "$INSTALLER_FILE" ]; then
      clear
      echo ""
      eterna_install_tool "ttt" "bin" "ttt" || {
        echo ""
        read -e -p "Press Enter to retry... " -r
        continue
      }
    else
      echo ""
      echo -e "  ${C_RED}ttt utility is not installed.${C_RESET}"
      echo ""
      read -e -p "Press Enter to retry... " -r
      continue
    fi
  fi

  # Seed default vscode-dark-plus theme once without clobbering user settings
  TTT_CONF="$HOME/.config/ttt/settings.json"
  TTT_TEMPLATE="$HOME/.config/eterna/config/ttt/settings.json"
  if [ ! -f "$TTT_CONF" ] && [ -f "$TTT_TEMPLATE" ]; then
    mkdir -p "$HOME/.config/ttt"
    cp "$TTT_TEMPLATE" "$TTT_CONF"
  fi

  trap '_reset_tty' SIGINT
  (cd "$HOME" && TERM=xterm-256color ttt --welcome)
  _reset_tty

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🧩 IDE (TTT) ${C_RESET}"
  echo ""
  echo -e "  ${C_GREEN}✔${C_RESET} ${C_GRAY}Default theme:${C_RESET} ${C_BOLD}vscode-dark-plus${C_RESET}"
  echo ""
  echo -e "  ${C_YELLOW}IDE closed.${C_RESET}"
  echo -e "  ${C_GRAY}• To open IDE again: press [Enter]${C_RESET}"
  echo -e "  ${C_GRAY}• To switch window: click another pane with mouse${C_RESET}"
  echo ""

  trap '' SIGINT
  echo -e -n "${C_GRAY}Press Enter to launch...${C_RESET}" && read -e -r
done
