#!/bin/bash
# i-menu: command
# DUF Interactive UI — English locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 DISK USAGE (DUF) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} duf ${C_RESET} ${C_GRAY}— disk and partition free space overview (df).${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select display mode:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Main physical disks"
  echo -e "     ${C_GRAY}Physical drives without virtual mounts (Docker, Snap, WSL).${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Local devices${C_RESET}"
  echo -e "     ${C_GRAY}Standard view grouping all local physical drives.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Show all ${C_GRAY}(-all)${C_RESET}"
  echo -e "     ${C_GRAY}Complete list (virtual FS, tmpfs)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Live monitoring ${C_GRAY}(10 sec)${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3|4) ;;
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # duf — static binary (MIT) from vendor bundle or GitHub release.
  eterna_install_tool "duf" "bin" "duf" \
    "https://github.com/muesli/duf/releases/download/v0.9.1/duf_0.9.1_linux_${A_DUF}.tar.gz" "duf" || continue

  # Clean screen on action selection (requested for duf)
  clear
  echo ""

  CMD=()
  case "$CHOICE" in
    1)
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 DISK USAGE (DUF) ${C_RESET}"
      echo ""
      echo -e "${C_YELLOW}Primary physical partitions:${C_RESET}"
      echo ""
      CMD=(duf -hide special -hide-fs overlay,tmpfs,devtmpfs,squashfs,fuse.snapfuse,none -hide-mp '*/wslg*,*/wsl*,/snap*,/var/lib/docker*')
      ;;
    2)
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 DISK USAGE (DUF) ${C_RESET}"
      echo ""
      echo -e "${C_YELLOW}Local devices (-hide special):${C_RESET}"
      echo ""
      CMD=(duf -hide special)
      ;;
    3)
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 DISK USAGE (DUF) ${C_RESET}"
      echo ""
      echo -e "${C_YELLOW}All filesystems and mount points (-all):${C_RESET}"
      echo ""
      CMD=(duf -all)
      ;;
    4)
      while true; do
        clear
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 DISK USAGE (DUF) ${C_RESET}"
        echo ""
        duf -hide special -hide-fs overlay,tmpfs,devtmpfs,squashfs,fuse.snapfuse,none -hide-mp '*/wslg*,*/wsl*,/snap*,/var/lib/docker*' 2>/dev/null || true
        echo -e "\n${C_GRAY}-----------------------------------------${C_RESET}"
        echo -e "  ${C_GRAY}Live monitoring (every 10 sec). Press Enter to return to menu...${C_RESET}"
        read -t 10 -s -n 1 key && break
      done
      continue
      ;;
  esac

  "${CMD[@]}"

  echo -e "\n${C_GRAY}-----------------------------------------${C_RESET}"
  echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
done
