#!/bin/bash
# i-menu: command
# Doggo DNS client — Russian locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔍 DNS КЛИЕНТ (DOGGO) ${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите тип DNS-запроса:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Базовый IP-адрес ${C_GRAY}(A-запись)${C_RESET}"
  echo -e "     ${C_GRAY}Физическое расположение сервера сайта.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Настройки безопасности ${C_GRAY}(TXT, SPF, DMARC)${C_RESET}"
  echo -e "     ${C_GRAY}Проверка защиты домена от подделки писем и спама.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Почтовые серверы ${C_GRAY}(MX-запись)${C_RESET}"
  echo -e "     ${C_GRAY}Серверы, принимающие email для этого домена.${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Домен по IP-адресу ${C_GRAY}(Reverse DNS)${C_RESET}"
  echo -e "     ${C_GRAY}Буквенное имя, закрепленное за цифрами IP.${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Корневые DNS-серверы ${C_GRAY}(NS-запись)${C_RESET}"
  echo -e "     ${C_GRAY}Авторитетные серверы, управляющие зоной домена.${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Запрос через Google DNS ${C_GRAY}(Обход провайдера)${C_RESET}"
  echo -e "     ${C_GRAY}Прямой запрос к 8.8.8.8 в обход локальных фильтров.${C_RESET}"
  echo -e "  ${C_GREEN}7)${C_RESET} Зашифрованный запрос ${C_GRAY}(DoH)${C_RESET}"
  echo -e "     ${C_GRAY}Скрытный туннель через Cloudflare для защиты от перехвата.${C_RESET}"
  echo -e "  ${C_GREEN}8)${C_RESET} Только IP-адрес ${C_GRAY}(Raw Output)${C_RESET}"
  echo -e "     ${C_GRAY}Только цифры без лишней информации.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3|4|5|6|7|8) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # doggo — static binary (GPL-3.0) from official GitHub release.
  _ARCH=$(uname -m)
  case "$_ARCH" in aarch64|arm64) _DOGGO_ARCH="aarch64" ;; *) _DOGGO_ARCH="x86_64" ;; esac
  eterna_install_tool "doggo" "bin" "doggo" \
    "https://github.com/mr-karan/doggo/releases/download/v1.4.2/doggo-linux-${_DOGGO_ARCH}.tar.gz" "doggo" || continue

  # Build command based on choice
  CMD=""
  CMD_ARGS=()
  case "$CHOICE" in
    4)
      echo ""
      echo -e "${C_YELLOW}Введите IP-адрес для проверки ${C_GRAY}(например, 8.8.8.8):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="doggo --reverse $TARGET"
      CMD_ARGS=(--reverse "$TARGET")
      ;;
    *)
      echo ""
      echo -e "${C_YELLOW}Введите домен ${C_GRAY}(например, google.com):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue

      case "$CHOICE" in
        1) CMD="doggo $TARGET"; CMD_ARGS=("$TARGET") ;;
        2) CMD="doggo $TARGET TXT"; CMD_ARGS=("$TARGET" TXT) ;;
        3) CMD="doggo $TARGET MX"; CMD_ARGS=("$TARGET" MX) ;;
        5) CMD="doggo $TARGET NS"; CMD_ARGS=("$TARGET" NS) ;;
        6) CMD="doggo $TARGET @8.8.8.8"; CMD_ARGS=("$TARGET" @8.8.8.8) ;;
        7) CMD="doggo $TARGET @https://1.1.1.1/dns-query"; CMD_ARGS=("$TARGET" @https://1.1.1.1/dns-query) ;;
        8) CMD="doggo $TARGET --short"; CMD_ARGS=("$TARGET" --short) ;;
      esac
      ;;
  esac

  clear
  echo -e "${C_CYAN}Выполнение: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Чтобы остановить, нажмите Ctrl+C${C_RESET}"
  echo ""

  doggo "${CMD_ARGS[@]}"

  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
