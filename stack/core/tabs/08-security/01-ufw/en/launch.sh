#!/bin/bash
# i-menu: combined
# UFW Interactive UI (English)
# Simple firewall management, port rules, and status toggle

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

_is_ufw_active() {
  if grep -qs "^ENABLED=yes" /etc/ufw/ufw.conf; then
    return 0
  fi
  sudo ufw status 2>/dev/null | grep -qw "active"
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🧱 FIREWALL (UFW) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} ufw ${C_RESET} ${C_GRAY}— server protection and open network port management.${C_RESET}"
  echo ""

  # Status toggle
  if _is_ufw_active; then
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_GREEN}Active (Enabled)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_RED}Inactive (Disabled)${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} List firewall rules and ports ${C_GRAY}(ufw status verbose)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Allow port or service         ${C_GRAY}(e.g. 80, 443, 22/tcp)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Block IP or subnet            ${C_GRAY}(ufw deny from IP)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Delete rule by number         ${C_GRAY}(from ufw status numbered)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Baseline hardening profile    ${C_GRAY}(deny all, allow SSH)${C_RESET}"
  if _is_ufw_active; then
    echo -e "  ${C_GREEN}6)${C_RESET} Disable firewall              ${C_GRAY}(stop UFW filtering)${C_RESET}"
  else
    echo -e "  ${C_GREEN}6)${C_RESET} Enable firewall               ${C_GRAY}(with safe SSH check)${C_RESET}"
  fi
  echo -e "  ${C_GRAY}7) Logs${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6|7) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v ufw &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "ufw" "pkg" "ufw" "ufw" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} UFW FIREWALL RULES ${C_RESET}"
      echo ""
      sudo ufw status verbose
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ALLOW PORT OR SERVICE ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Enter port or protocol:${C_RESET}"
      echo -e "  ${C_GRAY}Examples: 80, 443, 8080/tcp, 53/udp, ssh, wireguard${C_RESET}"
      PORT_TO_OPEN=""
      read -e -p "> " PORT_TO_OPEN
      if [ -n "$PORT_TO_OPEN" ]; then
        echo ""
        sudo ufw allow "$PORT_TO_OPEN"
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      fi
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} BLOCK IP OR SUBNET ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Enter IP address or subnet to block:${C_RESET}"
      echo -e "  ${C_GRAY}Examples: 203.0.113.5, 192.168.1.100, 10.0.0.0/24${C_RESET}"
      IP_TO_BLOCK=""
      read -e -p "> " IP_TO_BLOCK
      if [ -n "$IP_TO_BLOCK" ]; then
        echo ""
        sudo ufw deny from "$IP_TO_BLOCK"
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      fi
      ;;

    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} DELETE RULE BY NUMBER ${C_RESET}"
      echo ""
      sudo ufw status numbered
      echo ""
      echo -e "  ${C_YELLOW}Enter rule number to delete:${C_RESET}"
      RULE_NUM=""
      read -e -p "> " RULE_NUM
      if [ -n "$RULE_NUM" ]; then
        if [[ "$RULE_NUM" =~ ^[0-9]+$ ]]; then
          echo ""
          sudo ufw --force delete "$RULE_NUM"
        else
          echo -e "  ${C_RED}Error: please enter a numeric rule number.${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      fi
      ;;

    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} BASELINE HARDENING PROFILE ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}The following security settings will be applied:${C_RESET}"
      echo -e "    1. Deny all incoming traffic ${C_GRAY}(default deny incoming)${C_RESET}"
      echo -e "    2. Allow all outgoing traffic ${C_GRAY}(default allow outgoing)${C_RESET}"
      echo -e "    3. Allow SSH port ${C_GRAY}(22/tcp)${C_RESET}"
      echo -e "    4. Enable UFW firewall"
      echo ""
      CONFIRM=""
      read -e -p "Apply hardening profile? [Y/n]: " CONFIRM
      CONFIRM="${CONFIRM:-y}"
      if [[ "$CONFIRM" =~ ^[yY] ]]; then
        echo ""
        sudo ufw default deny incoming
        sudo ufw default allow outgoing
        sudo ufw allow 22/tcp
        sudo ufw --force enable
        echo ""
        echo -e "  ${C_GREEN_BOLD}✔ Hardening profile successfully applied!${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    6)
      echo ""
      if _is_ufw_active; then
        echo -e "  ${C_YELLOW}Disabling UFW firewall...${C_RESET}"
        sudo ufw disable
        echo -e "  ${C_GREEN}Firewall disabled.${C_RESET}"
      else
        echo -e "  ${C_YELLOW}Checking SSH availability before enabling...${C_RESET}"
        sudo ufw allow 22/tcp >/dev/null 2>&1
        echo -e "  ${C_GREEN}✔ SSH port (22/tcp) allowed to prevent lockout.${C_RESET}"
        echo -e "  ${C_CYAN}Enabling firewall...${C_RESET}"
        sudo ufw --force enable
        echo -e "  ${C_GREEN}✔ Firewall successfully enabled!${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    7)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} UFW FIREWALL LOGS ${C_RESET}"
      echo ""
      if [ -f "/var/log/ufw.log" ] && [ -r "/var/log/ufw.log" ]; then
        if command -v lnav &>/dev/null; then
          lnav /var/log/ufw.log
        else
          tail -n 25 /var/log/ufw.log
        fi
      elif sudo dmesg 2>/dev/null | grep -q '\[UFW'; then
        echo -e "  ${C_YELLOW}UFW events from kernel log (dmesg):${C_RESET}"
        sudo dmesg | grep '\[UFW' | tail -n 25
      else
        echo -e "  ${C_GRAY}Logs are empty (no UFW block events logged yet).${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;
  esac
done
