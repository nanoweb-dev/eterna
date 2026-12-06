#!/bin/bash
# i-menu: combined
# System logs viewer (lnav) — Russian locale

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

_detect_syslog() {
  local p log_dir="${LOGDIR:-/var/log}"
  for p in "$log_dir/syslog" "$log_dir/messages" "$log_dir/system.log"; do
    [ -f "$p" ] && [ -r "$p" ] && echo "$p" && return 0
  done
  if command -v journalctl &>/dev/null && journalctl -n 1 &>/dev/null; then
    echo "journalctl" && return 0
  fi
  echo "auto"
  return 0
}

_pick_syslog() {
  local sel=""
  if command -v fzf &>/dev/null; then
    local raw_choice
    raw_choice=$( _eterna_build_syslog_list "ru" | fzf --prompt="Лог > " || true )
    sel=$(_eterna_parse_fzf_choice "$raw_choice")
    if [ -z "$sel" ]; then
      return 1
    elif [ "$sel" = "__MANUAL__" ]; then
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 ЛОГИ (LNAV SYSLOG) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Ручной ввод пути к системному логу:${C_RESET}"
      echo -e "  ${C_GRAY}Введите путь (например: /var/log/messages)${C_RESET}"
      echo ""
      read -e -p "  Путь: " CURRENT_SYSLOG
    else
      CURRENT_SYSLOG="$sel"
    fi
  else
    clear
    echo ""
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 ЛОГИ (LNAV SYSLOG) ${C_RESET}"
    echo ""
    echo -e "  ${C_YELLOW}Ручной ввод пути к системному логу:${C_RESET}"
    echo -e "  ${C_GRAY}Введите путь (например: /var/log/messages)${C_RESET}"
    echo ""
    read -e -p "  Путь: " CURRENT_SYSLOG
  fi
  [ -z "$CURRENT_SYSLOG" ] && return 1
  CURRENT_SYSLOG="${CURRENT_SYSLOG/#\~/$HOME}"
  if [ ! -f "$CURRENT_SYSLOG" ]; then
    echo ""
    echo -e "  ${C_RED}❌ Файл не найден: $CURRENT_SYSLOG${C_RESET}"
    CURRENT_SYSLOG=""
    sleep 2
    return 1
  fi
  return 0
}

_run_lnav_syslog() {
  local target="$1"
  trap '_reset_tty' SIGINT
  clear
  if [ "$target" = "journalctl" ]; then
    journalctl -f -n 1000 2>/dev/null | lnav -t -q -I "$LNAV_CONFIG_DIR"
  elif [ "$target" = "auto" ]; then
    lnav -q -I "$LNAV_CONFIG_DIR"
  elif [ -n "$target" ] && [ -r "$target" ]; then
    lnav -q -I "$LNAV_CONFIG_DIR" "$target"
  else
    lnav -q -I "$LNAV_CONFIG_DIR"
  fi
  _reset_tty
}

CURRENT_SYSLOG=""

while true; do
  _reset_tty
  clear

  # Ensure lnav is installed
  if ! command -v lnav &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lnav" "bin" "lnav" || { sleep 2; continue; }
    else
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 ЛОГИ (LNAV SYSLOG) ${C_RESET}"
      echo ""
      echo -e "  ${C_RED}Утилита lnav не установлена.${C_RESET}"
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для повторной попытки... ${C_RESET}" && read -e -r
      continue
    fi
  fi

  # Auto-detect if not explicitly selected
  if [ -z "$CURRENT_SYSLOG" ]; then
    CURRENT_SYSLOG="$(_detect_syslog)"
  elif [ "$CURRENT_SYSLOG" != "journalctl" ] && [ "$CURRENT_SYSLOG" != "auto" ] && [ ! -f "$CURRENT_SYSLOG" ]; then
    CURRENT_SYSLOG="$(_detect_syslog)"
  fi

  LABEL="$CURRENT_SYSLOG"
  [ "$CURRENT_SYSLOG" = "journalctl" ] && LABEL="systemd journal (journalctl -f)"
  [ "$CURRENT_SYSLOG" = "auto" ] && LABEL="автосканирование lnav (/var/log)"

  # Educational / launch screen
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 ЛОГИ (LNAV SYSLOG) ${C_RESET}"
  echo ""
  echo -e "  ${C_GREEN}✔${C_RESET} ${C_GRAY}Журнал:${C_RESET} ${C_BOLD}$LABEL${C_RESET}"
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
  echo -e "  ${C_GRAY}[j]                 — Журнал systemd (journalctl)${C_RESET}"
  echo -e "  ${C_GRAY}[a]                 — Все логи (/var/log)${C_RESET}"
  echo -e "  ${C_GRAY}[f]                 — Выбрать файл лога${C_RESET}"
  echo ""

  trap '' SIGINT
  CHOICE=""
  while true; do
    read -e -p "Ваш выбор [Enter / j / a / f]: " -r CHOICE && break
  done

  case "$CHOICE" in
    j|J)
      _run_lnav_syslog "journalctl"
      continue
      ;;
    a|A)
      _run_lnav_syslog "auto"
      continue
      ;;
    f|F)
      _pick_syslog || true
      continue
      ;;
    *)
      _run_lnav_syslog "$CURRENT_SYSLOG"
      ;;
  esac
done
