#!/bin/bash
# i-menu: command
# Oha load tester — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Reset terminal state helper
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

# Block exit on Ctrl+C and pause on Ctrl+Z
trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚀 НАГРУЗОЧНОЕ ТЕСТИРОВАНИЕ (OHA) ${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите режим тестирования:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Локальный тест ${C_GRAY}(http://127.0.0.1/)${C_RESET}"
  echo -e "     ${C_GRAY}Безопасная симуляция без выхода в интернет.${C_RESET}"
  echo -e "  ${C_RED}2)${C_RESET} Внешний URL ${C_GRAY}(Любой сайт)${C_RESET}"
  echo -e "     ${C_GRAY}ℹ Внимание: риск блокировки IP за DDoS-активность.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # oha — static binary (MIT) from vendor bundle or GitHub release.
  _ARCH=$(uname -m)
  [ "$_ARCH" = "aarch64" ] && _OHA_ARCH="arm64" || _OHA_ARCH="amd64"
  eterna_install_tool "oha" "bin" "oha" \
    "https://github.com/hatoo/oha/releases/download/v1.17.0/oha-linux-${_OHA_ARCH}" || continue

  # Build target URL based on choice
  TARGET_URL=""
  case "$CHOICE" in
    1)
      TARGET_URL="http://127.0.0.1/"
      ;;
    2)
      echo ""
      echo -e "${C_YELLOW}Введите URL сайта для теста ${C_GRAY}(включая http:// или https://):${C_RESET}"
      TARGET_URL=""; read -e -p "> " TARGET_URL
      [[ -z "$TARGET_URL" || "$TARGET_URL" == "clear" ]] && continue
      if [[ ! "$TARGET_URL" =~ ^https?:// ]]; then
        echo -e "${C_RED}Ошибка: URL должен начинаться с http:// или https://${C_RESET}"
        echo ""
        sleep 2
        continue
      fi
      ;;
  esac

  echo ""
  echo -e "${C_YELLOW}Количество запросов ${C_GRAY}(по умолчанию 1000):${C_RESET}"
  echo -e "  ${C_GRAY}ℹ 10 000 — быстрый, 1 000 000 — стресс-тест (Ctrl+C).${C_RESET}"
  REQ_COUNT=""; read -e -p "> " REQ_COUNT
  [[ "$REQ_COUNT" == "clear" || "$REQ_COUNT" == "c" ]] && continue
  REQ_COUNT=${REQ_COUNT:-1000}

  echo ""
  echo -e "${C_YELLOW}Параллельные потоки ${C_GRAY}(по умолчанию 50):${C_RESET}"
  echo -e "  ${C_GRAY}ℹ Оптимально: 100–200. Более 1024 упрётся в лимит файлов.${C_RESET}"
  CONC_COUNT=""; read -e -p "> " CONC_COUNT
  [[ "$CONC_COUNT" == "clear" || "$CONC_COUNT" == "c" ]] && continue
  CONC_COUNT=${CONC_COUNT:-50}

  CMD="oha -n $REQ_COUNT -c $CONC_COUNT $TARGET_URL"

  clear
  echo -e "${C_CYAN}Выполнение: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Чтобы остановить, нажмите Ctrl+C${C_RESET}"
  echo ""

  oha -n "$REQ_COUNT" -c "$CONC_COUNT" "$TARGET_URL"
  _reset_tty

  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
