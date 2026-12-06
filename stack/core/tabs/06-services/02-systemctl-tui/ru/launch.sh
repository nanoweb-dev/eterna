#!/bin/bash
# i-menu: descriptive
# Systemctl-tui service manager — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Block exit on Ctrl+C and pause on Ctrl+Z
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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ⚙ СЛУЖБЫ (SYSTEMCTL-TUI) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} systemctl-tui ${C_RESET} ${C_GRAY}— интерфейс управления службами systemd.${C_RESET}"
  echo ""

  # Pre-flight check: systemd & architecture
  IS_SUPPORTED=1
  ERR_REASON=""
  ARCH=$(uname -m 2>/dev/null)
  if ! command -v systemctl &>/dev/null || [ ! -d /run/systemd/system ]; then
    IS_SUPPORTED=0
    ERR_REASON="в текущей системе отсутствует инициализатор systemd"
  elif [ "$ARCH" != "x86_64" ] && [ "$ARCH" != "aarch64" ]; then
    IS_SUPPORTED=0
    ERR_REASON="архитектура ${ARCH} не поддерживается (требуется x86_64 или aarch64)"
  fi

  if [ "$IS_SUPPORTED" -eq 1 ]; then
    echo -e "  ${C_GRAY}Мышь: ЛКМ — выбор служб, скролл списков${C_RESET}"
    echo ""
    echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
    echo -e "  ${C_GRAY}[↑] [↓]             — Навигация${C_RESET}"
    echo -e "  ${C_GRAY}[g] / [G]           — В начало / в конец списка${C_RESET}"
    echo -e "  ${C_GRAY}[/]                 — Поиск${C_RESET}"
    echo -e "  ${C_GRAY}[f]                 — Фильтр по статусу${C_RESET}"
    echo -e "  ${C_GRAY}[Enter] / [Space]   — Меню действий (Start, Stop...)${C_RESET}"
    echo -e "  ${C_GRAY}[e]                 — Редактировать файл юнита${C_RESET}"
    echo -e "  ${C_GRAY}[o]                 — Логи юнита (в пейджере)${C_RESET}"
    echo -e "  ${C_GRAY}[PgUp] / [PgDn]     — Прокрутка логов${C_RESET}"
    echo -e "  ${C_GRAY}[Ctrl+P]            — Палитра всех команд${C_RESET}"
    echo -e "  ${C_GRAY}[q]                 — Выйти${C_RESET}"
  else
    echo -e "  ${C_GRAY}⚠️ Недоступно: ${ERR_REASON}.${C_RESET}"
  fi
  echo ""

  CHOICE=""
  read -e -p "Нажмите Enter для запуска... " -r CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
  esac

  [ "$IS_SUPPORTED" -eq 0 ] && continue

  # Lazy install: fires only when user triggers launch
  # systemctl-tui — static binary (MIT) from vendor bundle or GitHub release.
  eterna_install_tool "systemctl-tui" "bin" "systemctl-tui" \
    "https://github.com/rgwood/systemctl-tui/releases/download/v0.8.0/systemctl-tui-${A_X86}-unknown-linux-musl.tar.gz" "systemctl-tui" || continue

  clear
  systemctl-tui
  _reset_tty
done
