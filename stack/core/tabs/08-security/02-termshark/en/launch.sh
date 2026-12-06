#!/bin/bash
# i-menu: combined
# TERMSHARK Interactive UI (English)
# Interactive packet analyzer with auto-detected interfaces and hotkey guide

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

_get_default_iface() {
  local iface
  iface=$(ip route show default 2>/dev/null | awk '/default/ {print $5}' | head -n1)
  if [ -z "$iface" ]; then
    iface=$(ls /sys/class/net 2>/dev/null | grep -v '^lo$' | head -n1)
  fi
  echo "${iface:-eth0}"
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🦈 TRAFFIC ANALYZER (TERMSHARK) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} termshark ${C_RESET} ${C_GRAY}— terminal packet capture and traffic analysis.${C_RESET}"
  echo ""

  DEF_IFACE=$(_get_default_iface)

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Default interface ${C_GRAY}($DEF_IFACE)${C_RESET}        ${C_GRAY}(full packet capture)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Safe mode without SSH            ${C_GRAY}(filter: not port 22)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Preset network filters           ${C_GRAY}(Web 80/443, DNS 53)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Local traffic                    ${C_GRAY}(loopback lo / 127.0.0.1)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Analyze capture file             ${C_GRAY}(load .pcap / .pcapng)${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Select interface from list       ${C_GRAY}(Docker, VPN, veth)${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Mouse: click panes, select packets, menu${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Navigation${C_RESET}"
  echo -e "  ${C_GRAY}[Tab]               — Switch pane (list/tree/hex)${C_RESET}"
  # echo -e "  ${C_GRAY}[Enter]             — Expand packet details${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Display filter (Wireshark)${C_RESET}"
  # echo -e "  ${C_GRAY}[\\]                 — Toggle pane zoom${C_RESET}"
  echo -e "  ${C_GRAY}[Esc]               — Top menu (streams, sessions)${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Exit${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v termshark &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "termshark" "pkg" "termshark" "termshark" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      clear
      echo -e "  ${C_GRAY}Starting Termshark on $DEF_IFACE... Press [q] to exit${C_RESET}"
      sleep 0.5
      sudo termshark -i "$DEF_IFACE"
      _reset_tty
      ;;

    2)
      clear
      echo -e "  ${C_GRAY}Starting Termshark without SSH traffic... Press [q] to exit${C_RESET}"
      sleep 0.5
      sudo termshark -i "$DEF_IFACE" -f "not port 22"
      _reset_tty
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} PRESET NETWORK FILTERS ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Interface [$DEF_IFACE]:${C_RESET}"
      read -e -p "> " USER_IFACE
      USER_IFACE="${USER_IFACE:-$DEF_IFACE}"
      echo ""
      echo -e "${C_YELLOW}Select filter profile:${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} All Web traffic            ${C_GRAY}(port 80 & 443: HTTP/HTTPS)${C_RESET}"
      echo -e "  ${C_GREEN}2)${C_RESET} DNS queries and replies    ${C_GRAY}(port 53: UDP/TCP)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} TCP errors and resets      ${C_GRAY}(flags: RST / FIN)${C_RESET}"
      echo -e "  ${C_GREEN}4)${C_RESET} Custom BPF capture filter  ${C_GRAY}(enter manually)${C_RESET}"
      echo ""
      read -e -p "Your choice [1-4]: " F_CHOICE
      case "$F_CHOICE" in
        1) BPF_FILTER="tcp port 80 or tcp port 443" ;;
        2) BPF_FILTER="port 53" ;;
        3) BPF_FILTER="tcp[tcpflags] & (tcp-rst|tcp-fin) != 0" ;;
        4)
          echo ""
          echo -e "  ${C_YELLOW}Enter BPF filter (e.g. not port 22 and host 1.1.1.1):${C_RESET}"
          read -e -p "> " BPF_FILTER
          ;;
        *) continue ;;
      esac
      if [ -n "$BPF_FILTER" ]; then
        clear
        echo -e "  ${C_GRAY}Starting Termshark with filter: $BPF_FILTER...${C_RESET}"
        sleep 0.5
        sudo termshark -i "$USER_IFACE" -f "$BPF_FILTER"
        _reset_tty
      fi
      ;;

    4)
      clear
      echo -e "  ${C_GRAY}Starting Termshark on lo (localhost)... Press [q] to exit${C_RESET}"
      sleep 0.5
      sudo termshark -i "lo"
      _reset_tty
      ;;

    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ANALYZE CAPTURE FILE (PCAP) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Enter capture file path (.pcap / .pcapng):${C_RESET}"
      read -e -p "> " PCAP_FILE
      if [ -n "$PCAP_FILE" ]; then
        if [ -f "$PCAP_FILE" ]; then
          clear
          echo -e "  ${C_GRAY}Loading $PCAP_FILE in Termshark... Press [q] to exit${C_RESET}"
          sleep 0.5
          termshark -r "$PCAP_FILE"
          _reset_tty
        else
          echo ""
          echo -e "  ${C_RED}File not found: $PCAP_FILE${C_RESET}"
          read -p "Press Enter to return..." dummy
        fi
      fi
      ;;

    6)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} AVAILABLE INTERFACES ${C_RESET}"
      echo ""
      ip -o link show 2>/dev/null | awk -F': ' '{print "  " $1 ") " $2}'
      echo ""
      echo -e "  ${C_YELLOW}Enter interface name:${C_RESET}"
      read -e -p "> " SEL_IFACE
      if [ -n "$SEL_IFACE" ]; then
        clear
        echo -e "  ${C_GRAY}Starting Termshark on $SEL_IFACE... Press [q] to exit${C_RESET}"
        sleep 0.5
        sudo termshark -i "$SEL_IFACE"
        _reset_tty
      fi
      ;;
  esac
done
