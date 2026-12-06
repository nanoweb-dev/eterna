#!/bin/bash
# i-menu: command
# Croc secure file transfer — Russian locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔄 ОБМЕН ФАЙЛАМИ (CROC) ${C_RESET}"
  echo ""
  # KEEP-LENGTH: LOCAL
  echo -e "  ${C_CODE_BG}${C_CODE_FG} croc ${C_RESET} ${C_GRAY}— безопасный P2P-обмен данными между двумя машинами (E2E-шифрование).${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Отправить файл или папку"
  echo -e "     ${C_GRAY}Генерация секретной кодовой фразы для получателя.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Принять данные по кодовой фразе"
  echo -e "     ${C_GRAY}Сохранение файлов в ~/Downloads или просмотр текста.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Передать текст"
  echo -e "     ${C_GRAY}Передача пароля или секретного текста без создания файла.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # croc — static binary (MIT) from vendor bundle or GitHub release.
  eterna_install_tool "croc" "bin" "croc" \
    "https://github.com/schollz/croc/releases/download/v11.6.7/croc_v11.6.7_${A_CROC:-Linux-64bit}.tar.gz" "croc" || continue

  # Clean screen on action selection (requested for croc)
  clear
  echo ""

  # Build command based on choice
  CMD=""
  case "$CHOICE" in
    1)
      FILE_PATH=""
      if command -v fzf &>/dev/null; then
        echo -e "${C_YELLOW}Выберите файл или папку для отправки:${C_RESET}"
        echo -e "${C_GRAY}ℹ Стрелками выберите файл, Enter — подтвердить, Esc — отмена.${C_RESET}"
        echo ""
        RAW_CHOICE=$( _eterna_build_file_list "ru" | fzf --prompt="Файл или папка > " || true )
        SELECTED=$(_eterna_parse_fzf_choice "$RAW_CHOICE")
        if [ "$SELECTED" = "__MANUAL__" ]; then
          echo ""
          echo -e "${C_YELLOW}Введите путь к файлу или папке ${C_GRAY}(например, ~/archive.tar.gz):${C_RESET}"
          read -e -p "> " FILE_PATH
        elif [ -n "$SELECTED" ]; then
          FILE_PATH="$SELECTED"
        else
          # Esc or cancel in fzf
          continue
        fi
      else
        echo -e "${C_YELLOW}Введите путь к файлу или папке ${C_GRAY}(например, ~/archive.tar.gz):${C_RESET}"
        read -e -p "> " FILE_PATH
      fi

      [[ -z "$FILE_PATH" || "$FILE_PATH" == "clear" ]] && continue

      # Expand leading tilde
      FILE_PATH="${FILE_PATH/#\~/$HOME}"

      if [ ! -e "$FILE_PATH" ]; then
        echo ""
        echo -e "  ${C_RED}[!] Ошибка: Файл или папка «$FILE_PATH» не найдены.${C_RESET}"
        echo ""
        sleep 2
        continue
      fi

      CMD="croc send $(printf '%q' "$FILE_PATH")"
      ;;
    2)
      echo -e "${C_YELLOW}Введите кодовую фразу ${C_GRAY}(например, 1234-code-word или Enter для запроса):${C_RESET}"
      CODE=""; read -e -p "> " CODE
      [[ "$CODE" == "clear" ]] && continue

      mkdir -p "$HOME/Downloads"
      if [ -n "$CODE" ]; then
        CMD="cd \"$HOME/Downloads\" && CROC_SECRET=$(printf '%q' "$CODE") croc"
      else
        CMD="cd \"$HOME/Downloads\" && croc"
      fi
      ;;
    3)
      echo -e "${C_YELLOW}Введите текст или пароль для отправки:${C_RESET}"
      TEXT_MSG=""; read -e -p "> " TEXT_MSG
      [[ -z "$TEXT_MSG" || "$TEXT_MSG" == "clear" ]] && continue

      CMD="croc send --text $(printf '%q' "$TEXT_MSG")"
      ;;
  esac

  clear
  echo -e "${C_CYAN}Выполнение: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Чтобы остановить, нажмите Ctrl+C${C_RESET}"
  echo ""

  case "$CHOICE" in
    1) croc send "$FILE_PATH" ;;
    2) (cd "$HOME/Downloads" && if [ -n "$CODE" ]; then CROC_SECRET="$CODE" croc; else croc; fi) ;;
    3) croc send --text "$TEXT_MSG" ;;
  esac

  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
