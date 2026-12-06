#!/bin/bash
# i-menu: combined
# System Logs Viewer (lnav) — English locale
# Universal system logs viewer for multi-Linux distros (syslog/messages/journal/auto)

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
    raw_choice=$( _eterna_build_syslog_list "en" | fzf --prompt="Log > " || true )
    sel=$(_eterna_parse_fzf_choice "$raw_choice")
    if [ -z "$sel" ]; then
      return 1
    elif [ "$sel" = "__MANUAL__" ]; then
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 LOGS (LNAV SYSLOG) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Manual system log path entry:${C_RESET}"
      echo -e "  ${C_GRAY}Enter path (e.g. /var/log/messages)${C_RESET}"
      echo ""
      read -e -p "  Path: " CURRENT_SYSLOG
    else
      CURRENT_SYSLOG="$sel"
    fi
  else
    clear
    echo ""
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 LOGS (LNAV SYSLOG) ${C_RESET}"
    echo ""
    echo -e "  ${C_YELLOW}Manual system log path entry:${C_RESET}"
    echo -e "  ${C_GRAY}Enter path (e.g. /var/log/messages)${C_RESET}"
    echo ""
    read -e -p "  Path: " CURRENT_SYSLOG
  fi
  [ -z "$CURRENT_SYSLOG" ] && return 1
  CURRENT_SYSLOG="${CURRENT_SYSLOG/#\~/$HOME}"
  if [ ! -f "$CURRENT_SYSLOG" ]; then
    echo ""
    echo -e "  ${C_RED}❌ File not found: $CURRENT_SYSLOG${C_RESET}"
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
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 LOGS (LNAV SYSLOG) ${C_RESET}"
      echo ""
      echo -e "  ${C_RED}lnav utility is not installed.${C_RESET}"
      echo ""
      echo -e -n "${C_GRAY}Press Enter to retry... ${C_RESET}" && read -e -r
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
  [ "$CURRENT_SYSLOG" = "auto" ] && LABEL="lnav auto-scan (/var/log)"

  # Educational / launch screen
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 LOGS (LNAV SYSLOG) ${C_RESET}"
  echo ""
  echo -e "  ${C_GREEN}✔${C_RESET} ${C_GRAY}Log source:${C_RESET} ${C_BOLD}$LABEL${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Navigation${C_RESET}"
  echo -e "  ${C_GRAY}[g] / [G]           — Top of log (0%) / end of log (100%)${C_RESET}"
  echo -e "  ${C_GRAY}[e] / [E]           — Errors: next / prev${C_RESET}"
  echo -e "  ${C_GRAY}[w] / [W]           — Warnings: next / prev${C_RESET}"
  echo -e "  ${C_GRAY}[Space] / [b]       — Page down / up${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Search regex (n / N — next / prev)${C_RESET}"
  echo -e "  ${C_GRAY}[i]                 — Activity histogram${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Exit${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Actions:${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Open log viewer${C_RESET}"
  echo -e "  ${C_GRAY}[j]                 — Systemd journal (journalctl)${C_RESET}"
  echo -e "  ${C_GRAY}[a]                 — All logs (/var/log)${C_RESET}"
  echo -e "  ${C_GRAY}[f]                 — Select log file${C_RESET}"
  echo ""

  trap '' SIGINT
  CHOICE=""
  while true; do
    read -e -p "Your choice [Enter / j / a / f]: " -r CHOICE && break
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
