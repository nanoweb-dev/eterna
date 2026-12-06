#!/bin/bash
# i-menu: command
# HTTPIE Interactive UI — English locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Block exit on Ctrl+C and pause on Ctrl+Z
trap 'exec bash "$0"' SIGINT
trap '' SIGTSTP

mkdir -p ~/Downloads
cd ~/Downloads || cd ~

while true; do
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌐 HTTP CLIENT (HTTPIE) ${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Standard GET request ${C_GRAY}(Read data)${C_RESET}"
  echo -e "     ${C_GRAY}Display formatted HTML or highlighted JSON response.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Headers only ${C_GRAY}(Without body download)${C_RESET}"
  echo -e "     ${C_GRAY}Inspect server response headers and metadata.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Send JSON data ${C_GRAY}(POST)${C_RESET}"
  echo -e "     ${C_GRAY}Automatic JSON payload formatting for API testing.${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Submit web form ${C_GRAY}(Browser emulation)${C_RESET}"
  echo -e "     ${C_GRAY}Classic HTML form submission (URL-encoded).${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Authenticated request ${C_GRAY}(Bearer token)${C_RESET}"
  echo -e "     ${C_GRAY}Query protected APIs with an authorization token.${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Download file ${C_GRAY}(to ~/Downloads)${C_RESET}"
  echo -e "     ${C_GRAY}Download remote file with a progress bar.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3|4|5|6) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # httpie — System Package (BSD-3-Clause) → *System Package* in THIRD_PARTY_LICENSES.md
  eterna_install_tool "http" "pkg" "httpie" "httpie" || continue

  # Build command based on choice
  CMD=""
  CMD_ARGS=()
  case "$CHOICE" in
    1|2|6)
      echo ""
      echo -e "${C_YELLOW}Enter URL ${C_GRAY}(e.g. api.github.com):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue

      case "$CHOICE" in
        1) CMD="http GET $TARGET"; CMD_ARGS=(GET "$TARGET") ;;
        2) CMD="http -h GET $TARGET"; CMD_ARGS=(-h GET "$TARGET") ;;
        6) CMD="http -d GET $TARGET"; CMD_ARGS=(-d GET "$TARGET") ;;
      esac
      ;;
    3|4)
      echo ""
      echo -e "${C_YELLOW}Enter URL ${C_GRAY}(e.g. api.example.com/login):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue

      echo ""
      echo -e "${C_YELLOW}Enter data ${C_GRAY}(e.g. name=admin password=123):${C_RESET}"
      DATA=""; read -e -p "> " DATA
      read -ra _data_args <<< "$DATA"

      case "$CHOICE" in
        3) CMD="http POST $TARGET $DATA"; CMD_ARGS=(POST "$TARGET" "${_data_args[@]}") ;;
        4) CMD="http -f POST $TARGET $DATA"; CMD_ARGS=(-f POST "$TARGET" "${_data_args[@]}") ;;
      esac
      ;;
    5)
      echo ""
      echo -e "${C_YELLOW}Enter URL ${C_GRAY}(e.g. api.example.com/users):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue

      echo ""
      echo -e "${C_YELLOW}Enter token ${C_GRAY}(without Bearer prefix):${C_RESET}"
      TOKEN=""; read -e -p "> " TOKEN
      [[ -z "$TOKEN" || "$TOKEN" == "clear" ]] && continue

      CMD="http -A bearer -a \"$TOKEN\" GET $TARGET"
      CMD_ARGS=(-A bearer -a "$TOKEN" GET "$TARGET")
      ;;
  esac

  clear
  echo -e "${C_CYAN}Running: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Press Ctrl+C to stop${C_RESET}"
  echo ""

  http "${CMD_ARGS[@]}"

  echo ""
  if [ "$CHOICE" == "6" ]; then
    echo -e "  ${C_GRAY}ℹ File downloaded to ~/Downloads/${C_RESET}"
  fi
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
done

