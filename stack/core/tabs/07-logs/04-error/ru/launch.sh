#!/bin/bash
# i-menu: combined
# Web error logs viewer (lnav) — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

LNAV_CONFIG_DIR="$HOME/.config/eterna/config/lnav"

# Reset terminal state helper
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

# Ignore SIGTSTP (Ctrl+Z)
trap '' SIGTSTP

_detect_error_log() {
  local p
  # Nginx
  for p in /var/log/nginx/*error*.log /var/log/nginx/error.log; do
    [ -f "$p" ] && [ -r "$p" ] && echo "$p" && return 0
  done
  # Apache
  for p in /var/log/apache2/*error*.log /var/log/httpd/*error*.log; do
    [ -f "$p" ] && [ -r "$p" ] && echo "$p" && return 0
  done
  # Caddy
  for p in /var/log/caddy/*error*.log /var/log/caddy/error.log; do
    [ -f "$p" ] && [ -r "$p" ] && echo "$p" && return 0
  done
  # Traefik
  for p in /var/log/traefik/*error*.log /var/log/traefik/error.log; do
    [ -f "$p" ] && [ -r "$p" ] && echo "$p" && return 0
  done
  # Generic error logs
  for p in /var/log/*error*.log; do
    [ -f "$p" ] && [ -r "$p" ] && echo "$p" && return 0
  done
  return 1
}

_pick_error_log() {
  local sel=""
  if command -v fzf &>/dev/null; then
    local raw_choice
    raw_choice=$( _eterna_build_error_log_list "ru" | fzf --prompt="Error-лог > " || true )
    sel=$(_eterna_parse_fzf_choice "$raw_choice")
    if [ -z "$sel" ]; then
      return 1
    elif [ "$sel" = "__MANUAL__" ]; then
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚨 ЛОГИ (LNAV ERROR) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Ручной ввод пути к error-логу:${C_RESET}"
      echo -e "  ${C_GRAY}Введите путь (например: /var/log/nginx/error.log)${C_RESET}"
      echo ""
      read -e -p "  Путь: " CURRENT_ERROR_LOG
    else
      CURRENT_ERROR_LOG="$sel"
    fi
  else
    clear
    echo ""
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚨 ЛОГИ (LNAV ERROR) ${C_RESET}"
    echo ""
    echo -e "  ${C_YELLOW}Ручной ввод пути к error-логу:${C_RESET}"
    echo -e "  ${C_GRAY}Введите путь (например: /var/log/nginx/error.log)${C_RESET}"
    echo ""
    read -e -p "  Путь: " CURRENT_ERROR_LOG
  fi
  [ -z "$CURRENT_ERROR_LOG" ] && return 1
  CURRENT_ERROR_LOG="${CURRENT_ERROR_LOG/#\~/$HOME}"
  if [ ! -f "$CURRENT_ERROR_LOG" ]; then
    echo ""
    echo -e "  ${C_RED}❌ Файл не найден: $CURRENT_ERROR_LOG${C_RESET}"
    CURRENT_ERROR_LOG=""
    sleep 2
    return 1
  fi
  return 0
}

CURRENT_ERROR_LOG=""

while true; do
  _reset_tty
  clear

  # Ensure lnav is installed
  if ! command -v lnav &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lnav" "bin" "lnav" || { sleep 2; continue; }
    else
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚨 ЛОГИ (LNAV ERROR) ${C_RESET}"
      echo ""
      echo -e "  ${C_RED}Утилита lnav не установлена.${C_RESET}"
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для повторной попытки... ${C_RESET}" && read -e -r
      continue
    fi
  fi

  # Auto-detect if not explicitly selected
  if [ -z "$CURRENT_ERROR_LOG" ] || [ ! -f "$CURRENT_ERROR_LOG" ]; then
    CURRENT_ERROR_LOG="$(_detect_error_log)"
  fi

  # If logs are not found, display TUI menu
  if [ -z "$CURRENT_ERROR_LOG" ]; then
    echo ""
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚨 ЛОГИ (LNAV ERROR) ${C_RESET}"
    echo ""
    echo -e "  ${C_YELLOW}⚠️ Стандартные error-логи веб-сервера не найдены.${C_RESET}"
    echo -e "  ${C_GRAY}Проверены каталоги: nginx, apache2, caddy, traefik.${C_RESET}"
    echo ""
    echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
    echo -e "  ${C_GREEN}1)${C_RESET} Выбрать лог из списка доступных файлов"
    echo -e "  ${C_GREEN}2)${C_RESET} Ввести путь к логу вручную"
    echo -e "  ${C_GREEN}3)${C_RESET} Повторить поиск стандартных логов"
    echo ""

    TUI_CHOICE=""
    trap '_reset_tty; continue' SIGINT
    read -e -p "Ваш выбор: " TUI_CHOICE

    case "$TUI_CHOICE" in
      clear|c)
        continue
        ;;
      1)
        _pick_error_log || continue
        ;;
      2)
        clear
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚨 ЛОГИ (LNAV ERROR) ${C_RESET}"
        echo ""
        echo -e "  ${C_YELLOW}Ручной ввод пути к error-логу:${C_RESET}"
        echo -e "  ${C_GRAY}Введите путь (например: /var/log/nginx/error.log)${C_RESET}"
        echo ""
        read -e -p "  Путь: " CURRENT_ERROR_LOG
        [ -z "$CURRENT_ERROR_LOG" ] && continue
        CURRENT_ERROR_LOG="${CURRENT_ERROR_LOG/#\~/$HOME}"
        if [ ! -f "$CURRENT_ERROR_LOG" ]; then
          echo ""
          echo -e "  ${C_RED}❌ Файл не найден: $CURRENT_ERROR_LOG${C_RESET}"
          CURRENT_ERROR_LOG=""
          sleep 2
          continue
        fi
        ;;
      3)
        CURRENT_ERROR_LOG="$(_detect_error_log)"
        if [ -z "$CURRENT_ERROR_LOG" ]; then
          echo ""
          echo -e "  ${C_RED}❌ Стандартные error-логи все еще не обнаружены.${C_RESET}"
          sleep 2
          continue
        fi
        ;;
      *)
        continue
        ;;
    esac
  fi

  [ -z "$CURRENT_ERROR_LOG" ] && continue
  [ ! -f "$CURRENT_ERROR_LOG" ] && { CURRENT_ERROR_LOG=""; continue; }

  # Educational / launch screen
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚨 ЛОГИ (LNAV ERROR) ${C_RESET}"
  echo ""
  echo -e "  ${C_GREEN}✔${C_RESET} ${C_GRAY}Журнал:${C_RESET} ${C_BOLD}$CURRENT_ERROR_LOG${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[g] / [G]           — В начало лога (0%) / в конец (100%)${C_RESET}"
  echo -e "  ${C_GRAY}[e] / [E]           — Ошибки: вперед / назад${C_RESET}"
  echo -e "  ${C_GRAY}[w] / [W]           — Предупреждения: вперед / назад${C_RESET}"
  echo -e "  ${C_GRAY}[Space] / [b]       — Страница вниз / вверх${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Поиск по regex (n / N — вперед / назад)${C_RESET}"
  echo -e "  ${C_GRAY}[i]                 — График пиков${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Выход${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Действия:${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Открыть журнал${C_RESET}"
  echo -e "  ${C_GRAY}[f]                 — Выбрать файл лога${C_RESET}"
  echo ""

  trap '' SIGINT
  CHOICE=""
  while true; do
    read -e -p "Ваш выбор [Enter / f]: " -r CHOICE && break
  done

  case "$CHOICE" in
    f|F)
      _pick_error_log || true
      continue
      ;;
    *)
      ;;
  esac

  # While lnav is running:
  trap '_reset_tty' SIGINT
  clear
  lnav -q -I "$LNAV_CONFIG_DIR" "$CURRENT_ERROR_LOG"
  _reset_tty
done
