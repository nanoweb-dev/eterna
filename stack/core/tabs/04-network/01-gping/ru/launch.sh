#!/bin/bash
# i-menu: command
# Gping visual ping client — Russian locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🏓 ICMP КЛИЕНТ (GPING) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} gping ${C_RESET} ${C_GRAY}— графический пинг с визуализацией задержек.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Пинг хоста ${C_GRAY}(Один адрес)${C_RESET}"
  echo -e "     ${C_GRAY}График задержки до конкретного сайта или IP.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Сравнение серверов ${C_GRAY}(Несколько адресов)${C_RESET}"
  echo -e "     ${C_GRAY}Одновременный график задержек для нескольких хостов.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Тест DNS-серверов ${C_GRAY}(1.1.1.1 и 8.8.8.8)${C_RESET}"
  echo -e "     ${C_GRAY}Сравнение скорости отклика Cloudflare и Google.${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Пинг по IPv4${C_RESET}"
  echo -e "     ${C_GRAY}Принудительная проверка связи через протокол IPv4.${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Пинг по IPv6${C_RESET}"
  echo -e "     ${C_GRAY}Проверка доступности хоста через протокол IPv6.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c)
      continue
      ;;
    1|2|3|4|5)
      ;;
    *)
      continue
      ;;
  esac

  # Lazy install check
  if ! command -v gping &>/dev/null; then
    _ARCH=$(uname -m)
    [ "$_ARCH" = "aarch64" ] && _ARCH_LABEL="aarch64" || _ARCH_LABEL="x86_64"
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "gping" "bin" "gping" \
        "https://github.com/orf/gping/releases/download/gping-v1.21.0/gping-Linux-musl-${_ARCH_LABEL}.tar.gz" \
        "gping" || { sleep 2; continue; }
    fi
  fi

  CMD=""
  CMD_ARGS=()
  case "$CHOICE" in
    1)
      echo ""
      echo -e "${C_YELLOW}Введите адрес ${C_GRAY}(например: google.com или 8.8.8.8):${C_RESET}"
      TARGET=""
      read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="gping $TARGET"
      CMD_ARGS=("$TARGET")
      ;;
    2)
      echo ""
      echo -e "${C_YELLOW}Введите адреса через пробел ${C_GRAY}(например: google.com cloudflare.com):${C_RESET}"
      TARGET=""
      read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="gping $TARGET"
      read -ra CMD_ARGS <<< "$TARGET"
      ;;
    3)
      CMD="gping 1.1.1.1 8.8.8.8"
      CMD_ARGS=("1.1.1.1" "8.8.8.8")
      ;;
    4)
      echo ""
      echo -e "${C_YELLOW}Введите адрес для IPv4 ${C_GRAY}(например: google.com или 8.8.8.8):${C_RESET}"
      TARGET=""
      read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="gping -4 $TARGET"
      CMD_ARGS=("-4" "$TARGET")
      ;;
    5)
      echo ""
      echo -e "${C_YELLOW}Введите адрес IPv6 ${C_GRAY}(например: google.com):${C_RESET}"
      TARGET=""
      read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="gping -6 $TARGET"
      CMD_ARGS=("-6" "$TARGET")
      ;;
  esac

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🏓 ICMP КЛИЕНТ (GPING) ${C_RESET}"
  echo ""
  echo -e "  ${C_CYAN}Запуск: $CMD${C_RESET}"
  echo -e "  ${C_GRAY}ℹ Для выхода из графика нажмите [q] или [Ctrl+C]${C_RESET}"
  echo ""
  sleep 1

  gping "${CMD_ARGS[@]}"
  _reset_tty
done
