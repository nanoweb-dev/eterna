#!/bin/bash
# i-menu: command
# Duf disk usage utility — Russian locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 ДИСКИ (DUF) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} duf ${C_RESET} ${C_GRAY}— анализ свободного места на дисках и разделах.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите детализацию:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Основные диски"
  echo -e "     ${C_GRAY}Физические разделы без виртуальных точек (Docker, Snap, WSL).${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Локальные устройства${C_RESET}"
  echo -e "     ${C_GRAY}Стандартный вывод с группировкой локальных накопителей.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Показать всё ${C_GRAY}(-all)${C_RESET}"
  echo -e "     ${C_GRAY}Полный список (виртуальные FS, tmpfs)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Live-мониторинг ${C_GRAY}(10 сек)${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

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
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 ТОМА И ДИСКИ (DUF) ${C_RESET}"
      echo ""
      echo -e "${C_YELLOW}Основные физические разделы:${C_RESET}"
      echo ""
      CMD=(duf -hide special -hide-fs overlay,tmpfs,devtmpfs,squashfs,fuse.snapfuse,none -hide-mp '*/wslg*,*/wsl*,/snap*,/var/lib/docker*')
      ;;
    2)
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 ТОМА И ДИСКИ (DUF) ${C_RESET}"
      echo ""
      echo -e "${C_YELLOW}Локальные устройства (-hide special):${C_RESET}"
      echo ""
      CMD=(duf -hide special)
      ;;
    3)
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 ТОМА И ДИСКИ (DUF) ${C_RESET}"
      echo ""
      echo -e "${C_YELLOW}Все файловые системы и точки монтирования (-all):${C_RESET}"
      echo ""
      CMD=(duf -all)
      ;;
    4)
      while true; do
        clear
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 💾 ТОМА И ДИСКИ (DUF) ${C_RESET}"
        echo ""
        duf -hide special -hide-fs overlay,tmpfs,devtmpfs,squashfs,fuse.snapfuse,none -hide-mp '*/wslg*,*/wsl*,/snap*,/var/lib/docker*' 2>/dev/null || true
        echo -e "\n${C_GRAY}-----------------------------------------${C_RESET}"
        echo -e "  ${C_GRAY}Live-мониторинг (10 сек). Нажмите Enter для возврата в меню...${C_RESET}"
        read -t 10 -s -n 1 key && break
      done
      continue
      ;;
  esac

  "${CMD[@]}"

  echo -e "\n${C_GRAY}-----------------------------------------${C_RESET}"
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
