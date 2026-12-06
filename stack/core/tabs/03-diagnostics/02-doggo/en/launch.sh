#!/bin/bash
# i-menu: command
# DOGGO Interactive UI — English locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔍 DNS CLIENT (DOGGO) ${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select DNS query type:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Basic IP address ${C_GRAY}(A record)${C_RESET}"
  echo -e "     ${C_GRAY}Server IP address of the website.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Security records ${C_GRAY}(TXT, SPF, DMARC)${C_RESET}"
  echo -e "     ${C_GRAY}Domain anti-spoofing and authentication records.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Mail servers ${C_GRAY}(MX record)${C_RESET}"
  echo -e "     ${C_GRAY}Mail exchange servers handling domain emails.${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Domain by IP address ${C_GRAY}(Reverse DNS)${C_RESET}"
  echo -e "     ${C_GRAY}Hostname associated with an IP address.${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Authoritative servers ${C_GRAY}(NS record)${C_RESET}"
  echo -e "     ${C_GRAY}Name servers delegating the domain zone.${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Query via Google DNS ${C_GRAY}(Bypass ISP)${C_RESET}"
  echo -e "     ${C_GRAY}Direct query to 8.8.8.8 bypassing local filters.${C_RESET}"
  echo -e "  ${C_GREEN}7)${C_RESET} Encrypted query ${C_GRAY}(DoH)${C_RESET}"
  echo -e "     ${C_GRAY}Encrypted DNS-over-HTTPS tunnel via Cloudflare.${C_RESET}"
  echo -e "  ${C_GREEN}8)${C_RESET} IP address only ${C_GRAY}(Raw Output)${C_RESET}"
  echo -e "     ${C_GRAY}Clean IP values without extra metadata.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3|4|5|6|7|8) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # doggo — static binary (GPL-3.0) from official GitHub release.
  _ARCH=$(uname -m)
  case "$_ARCH" in aarch64|arm64) _DOGGO_ARCH="aarch64" ;; *) _DOGGO_ARCH="x86_64" ;; esac
  eterna_install_tool "doggo" "bin" "doggo" \
    "https://github.com/mr-karan/doggo/releases/download/v1.4.2/doggo-linux-${_DOGGO_ARCH}.tar.gz" "doggo" || continue

  # Build command based on choice
  CMD=""
  CMD_ARGS=()
  case "$CHOICE" in
    4)
      echo ""
      echo -e "${C_YELLOW}Enter IP address to lookup ${C_GRAY}(e.g. 8.8.8.8):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="doggo --reverse $TARGET"
      CMD_ARGS=(--reverse "$TARGET")
      ;;
    *)
      echo ""
      echo -e "${C_YELLOW}Enter domain ${C_GRAY}(e.g. google.com):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue

      case "$CHOICE" in
        1) CMD="doggo $TARGET"; CMD_ARGS=("$TARGET") ;;
        2) CMD="doggo $TARGET TXT"; CMD_ARGS=("$TARGET" TXT) ;;
        3) CMD="doggo $TARGET MX"; CMD_ARGS=("$TARGET" MX) ;;
        5) CMD="doggo $TARGET NS"; CMD_ARGS=("$TARGET" NS) ;;
        6) CMD="doggo $TARGET @8.8.8.8"; CMD_ARGS=("$TARGET" @8.8.8.8) ;;
        7) CMD="doggo $TARGET @https://1.1.1.1/dns-query"; CMD_ARGS=("$TARGET" @https://1.1.1.1/dns-query) ;;
        8) CMD="doggo $TARGET --short"; CMD_ARGS=("$TARGET" --short) ;;
      esac
      ;;
  esac

  clear
  echo -e "${C_CYAN}Running: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Press Ctrl+C to stop${C_RESET}"
  echo ""

  doggo "${CMD_ARGS[@]}"

  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
done

