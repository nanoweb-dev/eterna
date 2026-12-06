#!/bin/bash
# i-menu: direct
# Admin notes editor — direct launch
# CRITICAL: This frame is strictly English-only and unified across all setups.
# Do NOT split into locale subdirectories (ru/en) or add translations.
# Note: Provisioned on install; template: config/notes/notes.template.md.

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

USER_DIR="$HOME/.config/eterna/user"
NOTES_FILE="$USER_DIR/notes.md"  # Provisioned on install from config/notes/notes.template.md

# Reset terminal state helper
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

# Ignore SIGTSTP (Ctrl+Z)
trap '' SIGTSTP

while true; do
  _reset_tty
  clear

  # Ensure notes file exists (auto-healed from config/notes/notes.sh if missing)
  if [ ! -f "$NOTES_FILE" ]; then
    _notes_helper="$HOME/.config/eterna/config/notes/notes.sh"
    [ -f "$_notes_helper" ] && bash "$_notes_helper" 2>/dev/null || true
  fi
  if [ ! -f "$NOTES_FILE" ]; then
    echo ""
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 ADMIN NOTES (MICRO) ${C_RESET}"
    echo ""
    echo -e "  ${C_RED}❌ Notes file not found:${C_RESET} ${C_BOLD}$NOTES_FILE${C_RESET}"
    echo -e "  ${C_GRAY}Failed to initialize from config/notes/notes.template.md.${C_RESET}"
    echo ""
    read -e -p "Press Enter to retry... " -r
    continue
  fi
  chmod 600 "$NOTES_FILE" 2>/dev/null || true

  # Ensure micro is installed
  if ! command -v micro &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "micro" "bin" "micro" || { sleep 2; continue; }
    else
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 ADMIN NOTES (MICRO) ${C_RESET}"
      echo ""
      echo -e "  ${C_RED}micro utility is not installed.${C_RESET}"
      echo ""
      read -e -p "Press Enter to retry... " -r
      continue
    fi
  fi

  # While micro is running:
  # Allow SIGINT (Ctrl+C) to terminate micro and move cleanly to pause screen
  trap '_reset_tty' SIGINT

  # Direct TUI launch: starts target application immediately
  micro -keymenu false "$NOTES_FILE"
  _reset_tty

  # When user exits micro (Ctrl+Q or Ctrl+C), pause until Enter
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 ADMIN NOTES (MICRO) ${C_RESET}"
  echo ""
  echo -e "  ${C_GREEN}✔${C_RESET} ${C_GRAY}Notes file:${C_RESET} ${C_BOLD}~/.config/eterna/user/notes.md${C_RESET}"
  echo -e "  ${C_GRAY}🔒 Security: owner only (chmod 600)${C_RESET}"
  echo ""
  echo -e "  ${C_YELLOW}Editor closed.${C_RESET}"
  echo -e "  ${C_GRAY}• To open notes again: press [Enter]${C_RESET}"
  echo -e "  ${C_GRAY}• To switch window: click another pane with mouse${C_RESET}"
  echo ""

  # During pause screen: trap SIGINT to prevent dropping to bare shell
  trap '' SIGINT
  while true; do
    read -e -p "Press Enter to open notes... " -r && break
  done
done
