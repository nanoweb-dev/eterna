#!/bin/bash
# i-menu: descriptive
# Bandwhich bandwidth monitor — Russian locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📊 МОНИТОР ТРАФИКА (BANDWHICH) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} bandwhich ${C_RESET} ${C_GRAY}— сетевой трафик по процессам и соединениям.${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}ℹ Двойной клик по фрейму открывает все 3 таблицы трафика.${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[Tab]               — Переключение таблиц${C_RESET}"
  echo -e "  ${C_GRAY}[Space]             — Пауза${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Выход${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Нажмите Enter для запуска... " -r CHOICE

  # Lazy install check
  if ! command -v bandwhich &>/dev/null; then
    _ARCH=$(uname -m)
    [ "$_ARCH" = "aarch64" ] && _ARCH_LABEL="aarch64" || _ARCH_LABEL="x86_64"
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "bandwhich" "bin" "bandwhich" \
        "https://github.com/imsnif/bandwhich/releases/download/v0.23.1/bandwhich-v0.23.1-${_ARCH_LABEL}-unknown-linux-musl.tar.gz" \
        "bandwhich" || { sleep 2; continue; }
    fi
  fi

  BANDWHICH_BIN="$(command -v bandwhich)"
  CMD="sudo $BANDWHICH_BIN"

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📊 МОНИТОР ТРАФИКА (BANDWHICH) ${C_RESET}"
  echo ""
  echo -e "  ${C_CYAN}Запуск: $CMD${C_RESET}"
  echo -e "  ${C_GRAY}ℹ Для выхода нажмите [q] или [Ctrl+C]${C_RESET}"
  echo ""
  sleep 1

  sudo "$BANDWHICH_BIN"
  _reset_tty
done
