#!/bin/bash
# i-menu: command
# OHA Load Tester Interactive UI — English locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Reset terminal state helper
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

# Block exit on Ctrl+C and pause on Ctrl+Z
trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚀 LOAD TESTER (OHA) ${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select test mode:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Local test ${C_GRAY}(http://127.0.0.1/)${C_RESET}"
  echo -e "     ${C_GRAY}Safe simulation without internet traffic.${C_RESET}"
  echo -e "  ${C_RED}2)${C_RESET} Remote URL ${C_GRAY}(Any website)${C_RESET}"
  echo -e "     ${C_GRAY}ℹ Warning: ISP may treat this as DDoS and block IP!${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # oha — static binary (MIT) from vendor bundle or GitHub release.
  _ARCH=$(uname -m)
  [ "$_ARCH" = "aarch64" ] && _OHA_ARCH="arm64" || _OHA_ARCH="amd64"
  eterna_install_tool "oha" "bin" "oha" \
    "https://github.com/hatoo/oha/releases/download/v1.17.0/oha-linux-${_OHA_ARCH}" || continue

  # Build target URL based on choice
  TARGET_URL=""
  case "$CHOICE" in
    1)
      TARGET_URL="http://127.0.0.1/"
      ;;
    2)
      echo ""
      echo -e "${C_YELLOW}Enter site URL to test ${C_GRAY}(including http:// or https://):${C_RESET}"
      TARGET_URL=""; read -e -p "> " TARGET_URL
      [[ -z "$TARGET_URL" || "$TARGET_URL" == "clear" ]] && continue
      if [[ ! "$TARGET_URL" =~ ^https?:// ]]; then
        echo -e "${C_RED}Error: URL must begin with http:// or https://${C_RESET}"
        echo ""
        sleep 2
        continue
      fi
      ;;
  esac

  echo ""
  echo -e "${C_YELLOW}Number of requests ${C_GRAY}(default: 1000):${C_RESET}"
  echo -e "  ${C_GRAY}ℹ 10,000 — quick, 1,000,000 — stress test (Ctrl+C).${C_RESET}"
  REQ_COUNT=""; read -e -p "> " REQ_COUNT
  [[ "$REQ_COUNT" == "clear" || "$REQ_COUNT" == "c" ]] && continue
  REQ_COUNT=${REQ_COUNT:-1000}

  echo ""
  echo -e "${C_YELLOW}Concurrency level ${C_GRAY}(default: 50):${C_RESET}"
  echo -e "  ${C_GRAY}ℹ Recommended: 100–200. Above 1024 hits open file limit.${C_RESET}"
  CONC_COUNT=""; read -e -p "> " CONC_COUNT
  [[ "$CONC_COUNT" == "clear" || "$CONC_COUNT" == "c" ]] && continue
  CONC_COUNT=${CONC_COUNT:-50}

  CMD="oha -n $REQ_COUNT -c $CONC_COUNT $TARGET_URL"

  clear
  echo -e "${C_CYAN}Running: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Press Ctrl+C to stop${C_RESET}"
  echo ""

  oha -n "$REQ_COUNT" -c "$CONC_COUNT" "$TARGET_URL"
  _reset_tty

  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
done

