#!/bin/bash
# i-menu: command
# HTTPie client — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Block exit on Ctrl+C and pause on Ctrl+Z
trap 'exec bash "$0"' SIGINT
trap '' SIGTSTP

mkdir -p ~/Downloads
cd ~/Downloads || cd ~

while true; do
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌐 HTTP КЛИЕНТ (HTTPIE) ${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Обычный GET-запрос ${C_GRAY}(Чтение данных)${C_RESET}"
  echo -e "     ${C_GRAY}Вывод HTML или подсвеченного JSON-ответа.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Только заголовки ${C_GRAY}(Без скачивания тела)${C_RESET}"
  echo -e "     ${C_GRAY}Служебная информация сервера.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Отправить JSON-данные ${C_GRAY}(POST)${C_RESET}"
  echo -e "     ${C_GRAY}Форматирование данных в JSON для тестов API.${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Отправить веб-форму ${C_GRAY}(Эмуляция браузера)${C_RESET}"
  echo -e "     ${C_GRAY}Классическая отправка HTML-формы.${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Запрос с токеном ${C_GRAY}(Авторизация)${C_RESET}"
  echo -e "     ${C_GRAY}Запрос к защищенному API с передачей токена.${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Скачать файл ${C_GRAY}(в ~/Downloads)${C_RESET}"
  echo -e "     ${C_GRAY}Загрузка файла по ссылке.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3|4|5|6) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # httpie — System Package (BSD-3-Clause) → *System Package* in THIRD_PARTY_LICENSES.md
  eterna_install_tool "http" "pkg" "httpie" "httpie" || continue

  # Build command based on choice
  CMD=""
  CMD_ARGS=()
  case "$CHOICE" in
    1|2|6)
      echo ""
      echo -e "${C_YELLOW}Введите URL ${C_GRAY}(например, api.github.com):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue

      case "$CHOICE" in
        1) CMD="http GET $TARGET"; CMD_ARGS=(GET "$TARGET") ;;
        2) CMD="http -h GET $TARGET"; CMD_ARGS=(-h GET "$TARGET") ;;
        6) CMD="http -d GET $TARGET"; CMD_ARGS=(-d GET "$TARGET") ;;
      esac
      ;;
    3|4)
      echo ""
      echo -e "${C_YELLOW}Введите URL ${C_GRAY}(например, api.example.com/login):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue

      echo ""
      echo -e "${C_YELLOW}Введите данные ${C_GRAY}(например: name=admin password=123):${C_RESET}"
      DATA=""; read -e -p "> " DATA
      read -ra _data_args <<< "$DATA"

      case "$CHOICE" in
        3) CMD="http POST $TARGET $DATA"; CMD_ARGS=(POST "$TARGET" "${_data_args[@]}") ;;
        4) CMD="http -f POST $TARGET $DATA"; CMD_ARGS=(-f POST "$TARGET" "${_data_args[@]}") ;;
      esac
      ;;
    5)
      echo ""
      echo -e "${C_YELLOW}Введите URL ${C_GRAY}(например, api.example.com/users):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue

      echo ""
      echo -e "${C_YELLOW}Введите токен ${C_GRAY}(без слова Bearer):${C_RESET}"
      TOKEN=""; read -e -p "> " TOKEN
      [[ -z "$TOKEN" || "$TOKEN" == "clear" ]] && continue

      CMD="http -A bearer -a \"$TOKEN\" GET $TARGET"
      CMD_ARGS=(-A bearer -a "$TOKEN" GET "$TARGET")
      ;;
  esac

  clear
  echo -e "${C_CYAN}Выполнение: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Чтобы остановить, нажмите Ctrl+C${C_RESET}"
  echo ""

  http "${CMD_ARGS[@]}"

  echo ""
  if [ "$CHOICE" == "6" ]; then
    echo -e "  ${C_GRAY}ℹ Файл скачан в папку ~/Downloads/${C_RESET}"
  fi
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
