#!/bin/bash
# i-menu: combined
# LAZYSQL Interactive UI (English)
# Terminal database manager for PostgreSQL, MySQL, SQLite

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

_open_db_logs() {
  if ! command -v lnav &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lnav" "bin" "lnav" || { sleep 2; return; }
    fi
  fi
  clear
  echo -e "  ${C_GRAY}Collecting database logs for lnav...${C_RESET}"
  local db_logs=()
  for _d in /var/log/postgresql /var/log/mysql /var/log/mariadb /var/log/redis /var/log/mongodb; do
    if [ -d "$_d" ] && [ "$(ls -A "$_d" 2>/dev/null)" ]; then
      db_logs+=("$_d")
    fi
  done
  for _f in /var/log/mysqld.log /var/log/redis.log /var/log/redis/redis-server.log; do
    [ -f "$_f" ] && [ -s "$_f" ] && db_logs+=("$_f")
  done

  for _svc in postgresql mysql mariadb redis redis-server mongod; do
    if systemctl is-active --quiet "$_svc" 2>/dev/null; then
      journalctl -u "$_svc" -n 500 --no-pager > "/tmp/${_svc}.log" 2>/dev/null || sudo journalctl -u "$_svc" -n 500 --no-pager > "/tmp/${_svc}.log" 2>/dev/null
      [ -s "/tmp/${_svc}.log" ] && db_logs+=("/tmp/${_svc}.log")
    fi
  done

  if [ ${#db_logs[@]} -gt 0 ]; then
    lnav -q -I "$HOME/.config/eterna/config/lnav" "${db_logs[@]}" 2>/dev/null || lnav "${db_logs[@]}"
    _reset_tty
  else
    echo ""
    echo -e "  ${C_YELLOW}Database logs are currently empty (services not running).${C_RESET}"
    echo ""
    echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
  fi
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗄️ DATABASES (LAZYSQL) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} lazysql ${C_RESET} ${C_GRAY}— database TUI client (PostgreSQL, MySQL, SQLite).${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Connection string templates:${C_RESET}"
  echo -e "  ${C_CYAN}PostgreSQL:${C_RESET} ${C_CODE_BG}${C_CODE_FG} postgres://user:pass@localhost:5432/db ${C_RESET}"
  echo -e "  ${C_CYAN}MySQL:${C_RESET}      ${C_CODE_BG}${C_CODE_FG} mysql://user:pass@tcp(localhost:3306)/db ${C_RESET}"
  echo -e "  ${C_CYAN}SQLite:${C_RESET}     ${C_CODE_BG}${C_CODE_FG} sqlite://./database.db ${C_RESET} ${C_GRAY}(or file path)${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Launch"
  echo -e "  ${C_GREEN}2)${C_RESET} Open SQLite database           ${C_GRAY}(select .db file)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Check DBMS ports & services    ${C_GRAY}(5432, 3306, 6379)${C_RESET}"
  # NOTE: Keep "Database logs" verbatim for clarity.
  echo -e "  ${C_GRAY}4) Database logs                  (lnav: pg, mysql, redis)${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Mouse: click tables, cells, menu, scroll${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Navigation${C_RESET}"
  echo -e "  ${C_GRAY}[H] / [L]           — Focus: tree / table${C_RESET}"
  echo -e "  ${C_GRAY}[1-5]               — Tabs: records, cols, keys${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Open / jump to foreign key${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Search in table${C_RESET}"
  echo -e "  ${C_GRAY}[J] / [K]           — Sort: desc / asc${C_RESET}"
  echo -e "  ${C_GRAY}[<] / [>]           — Pages: prev / next${C_RESET}"
  echo -e "  ${C_GRAY}[z] / [Z]           — JSON viewer: cell / row${C_RESET}"
  echo -e "  ${C_GRAY}[c] / [o] / [d]     — Edit / Append / Delete${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+E] / [Ctrl+R] — SQL editor / Execute query${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+S]            — Execute pending changes${C_RESET}"
  echo -e "  ${C_GRAY}[R] / [E]           — Refresh / Export CSV${C_RESET}"
  echo -e "  ${C_GRAY}[?]                 — Help (all commands)${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Quit${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v lazysql &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lazysql" "bin" "lazysql" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      TERM=xterm-256color lazysql
      _reset_tty
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_CYAN}Searching for SQLite files...${C_RESET}"
      
      RAW_CHOICE=$( _eterna_build_sqlite_list "en" | fzf --prompt="SQLite Database > " || true )
      SQLITE_FILE=$(_eterna_parse_fzf_choice "$RAW_CHOICE")

      if [ -z "$SQLITE_FILE" ]; then
        continue
      fi

      if [ "$SQLITE_FILE" = "__MANUAL__" ]; then
        echo ""
        read -e -p "  Enter database file path: " MANUAL_FILE
        MANUAL_FILE="${MANUAL_FILE/#\~/$HOME}"
        TARGET_FILE="$MANUAL_FILE"
      else
        TARGET_FILE="$SQLITE_FILE"
      fi

      TARGET_FILE="${TARGET_FILE#sqlite://}"
      TARGET_FILE="${TARGET_FILE#sqlite3://}"
      TARGET_FILE="${TARGET_FILE#sqlite:}"
      TARGET_FILE="${TARGET_FILE#sqlite3:}"

      if [ -f "$TARGET_FILE" ]; then
        TERM=xterm-256color lazysql "$TARGET_FILE"
        _reset_tty
      else
        echo -e "  ${C_RED}File not found: $TARGET_FILE${C_RESET}"
        sleep 2
      fi
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} CHECK LOCAL DATABASE PORTS ${C_RESET}"
      echo ""
      for _p in "5432:PostgreSQL" "3306:MySQL/MariaDB" "6379:Redis" "27017:MongoDB"; do
        _PORT="${_p%%:*}"
        _NAME="${_p##*:}"
        if timeout 0.2 bash -c "true >/dev/tcp/127.0.0.1/$_PORT" 2>/dev/null; then
          echo -e "  ${C_GREEN}✔ Port $_PORT ($_NAME):${C_RESET} ${C_GREEN_BOLD}Open (Service active)${C_RESET}"
        else
          echo -e "  ${C_GRAY}○ Port $_PORT ($_NAME):${C_RESET} ${C_GRAY}Closed (Service inactive)${C_RESET}"
        fi
      done
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    4)
      _open_db_logs
      ;;
  esac
done
