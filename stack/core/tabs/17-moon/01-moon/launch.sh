#!/bin/bash
# i-menu: direct
# eterna-moon timeline radar — direct launch

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

LOCALE="${1:-}"
if [ -z "$LOCALE" ] && [ -f "$HOME/.config/eterna/config/settings.sh" ]; then
  LOCALE="$(sed -n 's/^LOCALE="\(.*\)".*/\1/p' "$HOME/.config/eterna/config/settings.sh" | head -n1)"
fi

_print_badge() {
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} TIMELINE (ETERNA-MOON) ${C_RESET}"
  echo ""
  if [ "$LOCALE" = "ru" ]; then
    echo -e "  ${C_CODE_BG}${C_CODE_FG} eterna-moon ${C_RESET} ${C_GRAY}— история работы ноды с алертами.${C_RESET}"
  else
    echo -e "  ${C_CODE_BG}${C_CODE_FG} eterna-moon ${C_RESET} ${C_GRAY}— node timeline with alerts.${C_RESET}"
  fi
  echo ""
}

_reset_tty() {
  [ -t 0 ] && stty sane iutf8 2>/dev/null || true
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '' SIGTSTP

CSV_PATH="${ETERNA_MOON_CSV:-$HOME/.local/share/eterna-moon/metrics.csv}"
ALERTS_LOG="${ETERNA_MOON_ALERTS:-$HOME/.local/share/eterna-moon/alerts.log}"
FRAME_DIR="$(cd "$(dirname "$0")" && pwd)"
COLLECT_DST="$HOME/.local/share/eterna-moon/collect.sh"

# Ensure the 1-minute collector script is installed on fresh hosts.
if [ ! -x "$COLLECT_DST" ] && [ -f "$FRAME_DIR/collect.sh" ]; then
  mkdir -p "$HOME/.local/share/eterna-moon"
  install -m 0755 "$FRAME_DIR/collect.sh" "$COLLECT_DST"
fi

while true; do
  _reset_tty
  clear

  if ! command -v eterna-moon &>/dev/null; then
    _print_badge
    echo -e "  ${C_RED}eterna-moon binary is not installed.${C_RESET}"
    echo -e "  ${C_GRAY}Build and install from the eterna-moon repo: make install${C_RESET}"
    echo ""
    read -e -p "Press Enter to retry... " -r
    continue
  fi

  trap '_reset_tty' SIGINT
  TERM=xterm-256color eterna-moon \
    --csv "$CSV_PATH" \
    --alerts-log "$ALERTS_LOG" \
    --layout 9 \
    --range 24h
  _reset_tty

  clear
  _print_badge
  if [ "$LOCALE" = "ru" ]; then
    echo -e "  ${C_YELLOW}Статус:${C_RESET} ${C_GRAY}таймлайн закрыт${C_RESET}"
    echo -e "  ${C_GRAY}• Открыть снова: нажми [Enter]${C_RESET}"
    echo -e "  ${C_GRAY}• Переключить вкладку: кликни мышкой сверху/снизу${C_RESET}"
  else
    echo -e "  ${C_YELLOW}Status:${C_RESET} ${C_GRAY}timeline closed${C_RESET}"
    echo -e "  ${C_GRAY}• To open again: press [Enter]${C_RESET}"
    echo -e "  ${C_GRAY}• To switch tab: click another tab with mouse${C_RESET}"
  fi
  echo ""

  trap '' SIGINT
  echo -e -n "${C_GRAY}Press Enter to launch...${C_RESET}" && read -e -r
done
