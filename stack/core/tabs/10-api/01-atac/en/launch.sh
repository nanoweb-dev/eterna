#!/bin/bash
# i-menu: combined
# ATAC REST API client — English locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ⚡ API CLIENT (ATAC) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} atac ${C_RESET} ${C_GRAY}— TUI client for testing REST APIs.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Launch"
  echo -e "  ${C_GREEN}2)${C_RESET} Test GET request              ${C_GRAY}(curl to httpbin.org)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Collections directory         ${C_GRAY}(~/.config/atac)${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Navigation${C_RESET}"
  echo -e "  ${C_GRAY}[Tab]               — Switch panel (collections / req)${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Select / open request${C_RESET}"
  echo -e "  ${C_GRAY}[Space]             — Send request${C_RESET}"
  echo -e "  ${C_GRAY}[n] / [r] / [d]     — Create / Rename / Delete${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+D]            — Duplicate element${C_RESET}"
  echo -e "  ${C_GRAY}[u] / [m]           — Edit URL / Method${C_RESET}"
  echo -e "  ${C_GRAY}[c] / [l]           — Display cookies / logs${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+H]            — Built-in help${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Quit${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v atac &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "atac" "bin" "atac" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      TERM=xterm-256color atac
      _reset_tty
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} TEST HTTPBIN REQUEST ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Request: curl -s -i https://httpbin.org/get${C_RESET}"
      echo ""
      curl -s -i --connect-timeout 5 https://httpbin.org/get | head -n 35
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ATAC COLLECTIONS ${C_RESET}"
      echo ""
      ATAC_DIR="$HOME/.config/atac"
      if [ -d "$ATAC_DIR" ]; then
        echo -e "  ${C_CYAN}Directory:${C_RESET} $ATAC_DIR"
        echo ""
        ls -lh "$ATAC_DIR"/*.json 2>/dev/null || ls -la "$ATAC_DIR"
      else
        echo -e "  ${C_YELLOW}Directory not created yet.${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;
  esac
done
