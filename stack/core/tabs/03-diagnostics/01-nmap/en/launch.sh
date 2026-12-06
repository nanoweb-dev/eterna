#!/bin/bash
# i-menu: command
# NMAP Interactive UI — English locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📡 PORT SCANNER (NMAP) ${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Choose a scan mode:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Quick scan"
  echo -e "     ${C_GRAY}Top-1000 most common ports.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Full scan"
  echo -e "     ${C_GRAY}Full range 1–65535.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Port selection"
  echo -e "     ${C_GRAY}Custom list of ports.${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Services and versions ${C_GRAY}(-sV)${C_RESET}"
  echo -e "     ${C_GRAY}Software versions on open ports.${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Host discovery ${C_GRAY}(-sn)${C_RESET}"
  echo -e "     ${C_GRAY}Find devices on the local network.${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} SYN scan ${C_GRAY}(-sS)${C_RESET}"
  echo -e "     ${C_GRAY}Stealth scan.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3|4|5|6) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # nmap — System Package (NPSL/GPL) → *System Package* in THIRD_PARTY_LICENSES.md
  eterna_install_tool "nmap" "pkg" "nmap" "nmap" || continue

  # Build command based on choice
  CMD=""
  CMD_ARGS=()
  USE_SUDO=0
  case "$CHOICE" in
    1)
      echo ""
      echo -e "${C_YELLOW}Enter an IP address or domain ${C_GRAY}(e.g., scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="nmap -T4 $TARGET"
      CMD_ARGS=(-T4 "$TARGET")
      ;;
    2)
      echo ""
      echo -e "${C_YELLOW}Enter an IP address or domain ${C_GRAY}(e.g., scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="nmap -T4 -p- --stats-every 3s $TARGET"
      CMD_ARGS=(-T4 -p- --stats-every 3s "$TARGET")
      ;;
    3)
      echo ""
      echo -e "${C_YELLOW}Enter an IP address or domain ${C_GRAY}(e.g., scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      echo ""
      echo -e "${C_YELLOW}Enter ports comma-separated ${C_GRAY}(e.g., 80,443,22):${C_RESET}"
      PORTS=""; read -e -p "> " PORTS
      [[ -z "$PORTS" || "$PORTS" == "clear" ]] && continue
      CMD="nmap -T4 -p $PORTS $TARGET"
      CMD_ARGS=(-T4 -p "$PORTS" "$TARGET")
      ;;
    4)
      echo ""
      echo -e "${C_YELLOW}Enter an IP address or domain ${C_GRAY}(e.g., scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="nmap -T4 -sV --stats-every 3s $TARGET"
      CMD_ARGS=(-T4 -sV --stats-every 3s "$TARGET")
      ;;
    5)
      echo ""
      echo -e "${C_YELLOW}Enter a subnet ${C_GRAY}(e.g., 192.168.1.0/24):${C_RESET}"
      SUBNET=""; read -e -p "> " SUBNET
      [[ -z "$SUBNET" || "$SUBNET" == "clear" ]] && continue
      CMD="nmap -sn $SUBNET"
      CMD_ARGS=(-sn "$SUBNET")
      ;;
    6)
      echo ""
      echo -e "${C_YELLOW}Enter an IP address or domain ${C_GRAY}(e.g., scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="sudo nmap -sS -T4 $TARGET"
      USE_SUDO=1
      CMD_ARGS=(-sS -T4 "$TARGET")
      ;;
  esac

  clear
  echo -e "${C_CYAN}Running: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Press Ctrl+C to stop${C_RESET}"
  echo ""

  {
    if [ "$USE_SUDO" -eq 1 ]; then
      sudo nmap "${CMD_ARGS[@]}"
    else
      nmap "${CMD_ARGS[@]}"
    fi
  } | awk '{
    if ($0 ~ /^Stats:/) {
      next
    } else if ($0 ~ /Timing: About/) {
      sub(/.*Timing: /, "")
      printf "\r\033[2K  \033[36mℹ Progress: %s\033[0m", $0
      fflush()
      progress = 1
    } else {
      if (progress) {
        printf "\r\033[2K"
        progress = 0
      }
      if ($1 == "PORT" && $2 == "STATE") {
        printf "\033[1;37m%s\033[0m\n", $0
      } else if ($1 ~ /^[0-9]+\/(tcp|udp)/) {
        line = $0
        sub(/^[0-9]+\/(tcp|udp)/, "\033[38;5;75m&\033[0m", line)
        if ($2 == "open") {
          sub(/[ \t]open[ \t]/, " \033[32mopen\033[0m ", line)
        } else if ($2 == "filtered") {
          sub(/[ \t]filtered[ \t]/, " \033[33mfiltered\033[0m ", line)
        } else if ($2 == "closed") {
          sub(/[ \t]closed[ \t]/, " \033[31mclosed\033[0m ", line)
        }
        print line
      } else {
        print $0
      }
      fflush()
    }
  } END { if (progress) printf "\r\033[2K" }'

  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
done
