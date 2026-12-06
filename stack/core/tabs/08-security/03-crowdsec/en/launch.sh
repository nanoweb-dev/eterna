#!/bin/bash
# i-menu: combined
# CROWDSEC Interactive UI (English)
# Intrusion detection, log parsing, automated IP blocking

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

_is_crowdsec_active() {
  systemctl is-active --quiet crowdsec 2>/dev/null || pgrep -x crowdsec >/dev/null 2>&1
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🛡️ INTRUSION MONITOR (CROWDSEC) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} crowdsec ${C_RESET} ${C_GRAY}— automated log analysis and network attack blocking.${C_RESET}"
  echo ""

  # Status toggle
  if _is_crowdsec_active; then
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_GREEN}Active (Running)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_RED}Inactive (Stopped)${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Active decisions              ${C_GRAY}(list banned IP addresses)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Security alerts & incidents   ${C_GRAY}(threat history: alerts)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Detection & traffic metrics   ${C_GRAY}(cscli metrics summary)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Block IP manually             ${C_GRAY}(add ban to decisions)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Unblock IP address            ${C_GRAY}(remove ban by IP)${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Protection scenarios & parsers${C_GRAY}(attack detection rules)${C_RESET}"
  if _is_crowdsec_active; then
    echo -e "  ${C_GREEN}7)${C_RESET} Stop CrowdSec service         ${C_GRAY}(disable daemon)${C_RESET}"
  else
    echo -e "  ${C_GREEN}7)${C_RESET} Start CrowdSec service        ${C_GRAY}(enable daemon)${C_RESET}"
  fi
  echo -e "  ${C_GRAY}8) Logs${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6|7|8) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v cscli &>/dev/null; then
    echo ""
    echo -e "  ${C_RED}CrowdSec tool (cscli) is not installed on this host.${C_RESET}"
    echo -e "  ${C_GRAY}To install, add the official PackageCloud repo:${C_RESET}"
    echo -e "  ${C_CYAN}curl -s https://packagecloud.io/install/repositories/\\${C_RESET}"
    echo -e "  ${C_CYAN}crowdsec/crowdsec/script.deb.sh | sudo bash${C_RESET}"
    echo -e "  ${C_CYAN}sudo apt install -y crowdsec crowdsec-firewall-bouncer${C_RESET}"
    echo ""
    echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
    continue
  fi

  case "$CHOICE" in
    1)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} CURRENT DECISIONS (BANNED IPS) ${C_RESET}"
      echo ""
      sudo cscli decisions list
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} SECURITY ALERTS & INCIDENTS ${C_RESET}"
      echo ""
      sudo cscli alerts list -l 25
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ATTACK & LOG PROCESSING METRICS ${C_RESET}"
      echo ""
      sudo cscli metrics
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} MANUAL IP BLOCK ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Enter IP address to block:${C_RESET}"
      IP_TO_BAN=""
      read -e -p "> " IP_TO_BAN
      if [ -n "$IP_TO_BAN" ]; then
        echo ""
        sudo cscli decisions add -i "$IP_TO_BAN" -r "Manual ban via Eterna TUI"
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      fi
      ;;

    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} UNBLOCK IP ADDRESS ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Enter IP address to unban:${C_RESET}"
      IP_TO_UNBAN=""
      read -e -p "> " IP_TO_UNBAN
      if [ -n "$IP_TO_UNBAN" ]; then
        echo ""
        sudo cscli decisions delete -i "$IP_TO_UNBAN"
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      fi
      ;;

    6)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} INSTALLED PARSERS & SCENARIOS ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Log parsers:${C_RESET}"
      sudo cscli parsers list
      echo ""
      echo -e "  ${C_CYAN}Attack detection scenarios:${C_RESET}"
      sudo cscli scenarios list
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    7)
      echo ""
      if _is_crowdsec_active; then
        echo -e "  ${C_YELLOW}Stopping CrowdSec service...${C_RESET}"
        sudo systemctl stop crowdsec 2>/dev/null || sudo pkill -x crowdsec
        echo -e "  ${C_GREEN}Service stopped.${C_RESET}"
      else
        echo -e "  ${C_CYAN}Starting CrowdSec service...${C_RESET}"
        sudo systemctl start crowdsec 2>/dev/null
        echo -e "  ${C_GREEN}✔ Service started.${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    8)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} CROWDSEC SERVICE LOGS ${C_RESET}"
      echo ""
      if [ -f "/var/log/crowdsec.log" ]; then
        if command -v lnav &>/dev/null; then
          lnav /var/log/crowdsec*.log
        else
          tail -n 25 /var/log/crowdsec.log
        fi
      elif sudo journalctl -u crowdsec -n 1 &>/dev/null; then
        sudo journalctl -u crowdsec -n 25 --no-pager
      else
        echo -e "  ${C_GRAY}Logs are empty (CrowdSec has not run yet).${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;
  esac
done
