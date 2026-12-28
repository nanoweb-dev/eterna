#!/bin/bash
# i-menu: combined
# ATAC REST API client — Russian locale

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

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ⚡ API КЛИЕНТ (ATAC) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} atac ${C_RESET} ${C_GRAY}— TUI-клиент для тестирования REST API.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Запуск"
  echo -e "  ${C_GREEN}2)${C_RESET} Тестовый GET-запрос           ${C_GRAY}(curl к httpbin.org)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Директория коллекций          ${C_GRAY}(~/.config/atac)${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[Tab]               — Сменить панель (коллекции / запрос)${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Выбрать / открыть запрос${C_RESET}"
  echo -e "  ${C_GRAY}[Space]             — Отправить запрос (Send)${C_RESET}"
  echo -e "  ${C_GRAY}[n] / [r] / [d]     — Создать / Переименовать / Удалить${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+D]            — Дублировать элемент${C_RESET}"
  echo -e "  ${C_GRAY}[u] / [m]           — Изменить URL / Метод${C_RESET}"
  echo -e "  ${C_GRAY}[c] / [l]           — Показать куки / логи${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+H]            — Встроенная справка${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Выход${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v atac &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "atac" "bin" "atac" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      TERM=xterm-256color atac
      _reset_tty
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ТЕСТОВЫЙ ЗАПРОС К HTTPBIN ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Запрос: curl -s -i https://httpbin.org/get${C_RESET}"
      echo ""
      curl -s -i --connect-timeout 5 https://httpbin.org/get | head -n 35
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} КОЛЛЕКЦИИ ATAC ${C_RESET}"
      echo ""
      ATAC_DIR="$HOME/.config/atac"
      if [ -d "$ATAC_DIR" ]; then
        echo -e "  ${C_CYAN}Каталог:${C_RESET} $ATAC_DIR"
        echo ""
        ls -lh "$ATAC_DIR"/*.json 2>/dev/null || ls -la "$ATAC_DIR"
      else
        echo -e "  ${C_YELLOW}Каталог пока не создан.${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;
  esac
done
