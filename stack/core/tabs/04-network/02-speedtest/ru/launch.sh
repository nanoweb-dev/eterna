#!/bin/bash
# i-menu: command
# Speedtest network benchmark — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Reset terminal state helper
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚀 ТЕСТ СКОРОСТИ (SPEEDTEST) ${C_RESET}"
  echo ""
  # KEEP-LENGTH: LOCAL
  echo -e "  ${C_CODE_BG}${C_CODE_FG} speedtest-go ${C_RESET} ${C_GRAY}— тест скорости канала (Download, Upload, Ping).${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Быстрый тест${C_RESET}"
  echo -e "     ${C_GRAY}Автоматический выбор наилучшего сервера по задержке.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Найти сервер${C_RESET}"
  echo -e "     ${C_GRAY}Отображение списка доступных серверов с их ID.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Ручной тест ${C_GRAY}(По ID сервера)${C_RESET}"
  echo -e "     ${C_GRAY}Тестирование соединения с конкретным выбранным узлом.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c)
      continue
      ;;
    1|2|3)
      ;;
    *)
      continue
      ;;
  esac

  # Lazy install check
  if ! command -v speedtest-go &>/dev/null; then
    _ARCH=$(uname -m)
    [ "$_ARCH" = "aarch64" ] && _ARCH_LABEL="Linux_arm64" || _ARCH_LABEL="Linux_x86_64"
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "speedtest-go" "bin" "speedtest-go" \
        "https://github.com/showwin/speedtest-go/releases/download/v1.8.3/speedtest-go_1.8.3_${_ARCH_LABEL}.tar.gz" \
        "speedtest-go" || { sleep 2; continue; }
    fi
  fi

  CMD=""
  CMD_ARGS=()
  case "$CHOICE" in
    1)
      CMD="speedtest-go"
      ;;
    2)
      CMD="speedtest-go --list"
      CMD_ARGS=("--list")
      ;;
    3)
      echo ""
      echo -e "${C_YELLOW}Введите ID сервера ${C_GRAY}(например: 1234):${C_RESET}"
      SERVER_ID=""
      read -e -p "> " SERVER_ID
      [[ -z "$SERVER_ID" || "$SERVER_ID" == "clear" ]] && continue
      CMD="speedtest-go --server $SERVER_ID"
      CMD_ARGS=("--server" "$SERVER_ID")
      ;;
  esac

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚀 ТЕСТ СКОРОСТИ (SPEEDTEST) ${C_RESET}"
  echo ""
  echo -e "  ${C_CYAN}Запуск: $CMD${C_RESET}"
  echo -e "  ${C_GRAY}ℹ Чтобы остановить, нажмите [Ctrl+C]${C_RESET}"
  echo ""

  speedtest-go "${CMD_ARGS[@]}"
  _reset_tty

  echo ""
  echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
