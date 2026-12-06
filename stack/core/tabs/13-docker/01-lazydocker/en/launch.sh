#!/bin/bash
# i-menu: combined
# LAZYDOCKER Interactive UI (English)
# Terminal UI for Docker containers, logs, and monitoring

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

_is_docker_running() {
  docker info >/dev/null 2>&1
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🐳 DOCKER (LAZYDOCKER) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} lazydocker ${C_RESET} ${C_GRAY}— TUI monitor for Docker containers.${C_RESET}"
  echo ""

  # Status toggle
  if _is_docker_running; then
    _RUNNING_COUNT=$(docker ps -q 2>/dev/null | wc -l)
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_GREEN}Active (Running)${C_RESET} ${C_GRAY}(containers: $_RUNNING_COUNT)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_YELLOW}Inactive (Service stopped)${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Launch"
  echo -e "  ${C_GREEN}2)${C_RESET} List all containers          ${C_GRAY}(docker ps -a: status/ports)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Resource usage (RAM/CPU)     ${C_GRAY}(docker stats: usage snapshot)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Prune unused resources       ${C_GRAY}(docker system prune -f)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Restart Docker daemon        ${C_GRAY}(systemctl restart docker)${C_RESET}"
  echo -e "  ${C_GRAY}6) Logs${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Mouse: click menus, tabs, panes, scroll${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Navigation${C_RESET}"
  echo -e "  ${C_GRAY}[Tab]               — Switch pane${C_RESET}"
  echo -e "  ${C_GRAY}[1-6]               — Focus panel (projects..networks)${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Expand${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Filter list${C_RESET}"
  echo -e "  ${C_GRAY}[+] / [_]           — Screen mode${C_RESET}"
  echo -e "  ${C_GRAY}[d] / [s] / [r]     — Remove / Stop / Restart${C_RESET}"
  echo -e "  ${C_GRAY}[m]                 — Container logs${C_RESET}"
  echo -e "  ${C_GRAY}[E]                 — Shell inside container${C_RESET}"
  echo -e "  ${C_GRAY}[x]                 — Actions menu${C_RESET}"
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
  if ! command -v lazydocker &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lazydocker" "bin" "lazydocker" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      TERM=xterm-256color lazydocker
      _reset_tty
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ALL CONTAINERS (DOCKER PS -A) ${C_RESET}"
      echo ""
      docker ps -a --format "table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}"
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} CONTAINER RESOURCE USAGE ${C_RESET}"
      echo ""
      docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}"
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} PRUNE UNUSED RESOURCES ${C_RESET}"
      echo ""
      docker system prune -f
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    5)
      echo ""
      echo -e "  ${C_YELLOW}Restarting Docker service...${C_RESET}"
      sudo systemctl restart docker
      echo -e "  ${C_GREEN}Command completed.${C_RESET}"
      sleep 1.5
      ;;

    6)
      if ! command -v lnav &>/dev/null; then
        if [ -f "$INSTALLER_FILE" ]; then
          eterna_install_tool "lnav" "bin" "lnav" || { sleep 2; continue; }
        fi
      fi
      clear
      echo -e "  ${C_GRAY}Collecting Docker service logs for lnav...${C_RESET}"
      journalctl -u docker -n 1000 --no-pager > /tmp/docker.log 2>/dev/null || sudo journalctl -u docker -n 1000 --no-pager > /tmp/docker.log 2>/dev/null
      if [ -s "/tmp/docker.log" ]; then
        lnav -q -I "$HOME/.config/eterna/config/lnav" /tmp/docker.log 2>/dev/null || lnav /tmp/docker.log
        _reset_tty
      else
        echo ""
        echo -e "  ${C_YELLOW}Docker service logs are currently empty.${C_RESET}"
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      fi
      ;;
  esac
done
