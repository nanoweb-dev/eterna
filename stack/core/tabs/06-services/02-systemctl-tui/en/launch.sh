#!/bin/bash
# i-menu: descriptive
# Systemctl-tui service manager — English locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ⚙ SERVICES (SYSTEMCTL-TUI) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} systemctl-tui ${C_RESET} ${C_GRAY}— terminal UI for systemd services.${C_RESET}"
  echo ""

  # Pre-flight check: systemd & architecture
  IS_SUPPORTED=1
  ERR_REASON=""
  ARCH=$(uname -m 2>/dev/null)
  if ! command -v systemctl &>/dev/null || [ ! -d /run/systemd/system ]; then
    IS_SUPPORTED=0
    ERR_REASON="system is not running systemd init"
  elif [ "$ARCH" != "x86_64" ] && [ "$ARCH" != "aarch64" ]; then
    IS_SUPPORTED=0
    ERR_REASON="architecture ${ARCH} is not supported (requires x86_64 or aarch64)"
  fi

  if [ "$IS_SUPPORTED" -eq 1 ]; then
    echo -e "  ${C_GRAY}Mouse: Left click — select services, scroll${C_RESET}"
    echo ""
    echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
    echo -e "  ${C_GRAY}[↑] [↓]             — Navigation${C_RESET}"
    echo -e "  ${C_GRAY}[g] / [G]           — Top / bottom of list${C_RESET}"
    echo -e "  ${C_GRAY}[/]                 — Search${C_RESET}"
    echo -e "  ${C_GRAY}[f]                 — Filter by status${C_RESET}"
    echo -e "  ${C_GRAY}[Enter] / [Space]   — Action menu (Start, Stop...)${C_RESET}"
    echo -e "  ${C_GRAY}[e]                 — Edit unit file${C_RESET}"
    echo -e "  ${C_GRAY}[o]                 — Unit logs (in pager)${C_RESET}"
    echo -e "  ${C_GRAY}[PgUp] / [PgDn]     — Scroll logs${C_RESET}"
    echo -e "  ${C_GRAY}[Ctrl+P]            — Command palette${C_RESET}"
    echo -e "  ${C_GRAY}[q]                 — Quit${C_RESET}"
  else
    echo -e "  ${C_GRAY}⚠️ Unavailable: ${ERR_REASON}.${C_RESET}"
  fi
  echo ""

  CHOICE=""
  read -e -p "Press Enter to launch... " -r CHOICE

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
