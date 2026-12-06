#!/bin/bash
# i-menu: combined
# Database Logs Viewer (lnav)
# TUI menu for PostgreSQL, MySQL, Redis, All databases, and log file selection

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

# Check if path exists and has log files
_find_pg_log() {
  if [ -d "/var/log/postgresql" ] && [ "$(ls -A /var/log/postgresql 2>/dev/null)" ]; then
    echo "/var/log/postgresql"
  fi
}

_find_mysql_log() {
  if [ -d "/var/log/mysql" ] && [ "$(ls -A /var/log/mysql 2>/dev/null)" ]; then
    echo "/var/log/mysql"
  elif [ -d "/var/log/mariadb" ] && [ "$(ls -A /var/log/mariadb 2>/dev/null)" ]; then
    echo "/var/log/mariadb"
  elif [ -f "/var/log/mysqld.log" ] && [ -s "/var/log/mysqld.log" ]; then
    echo "/var/log/mysqld.log"
  fi
}

_find_redis_log() {
  if [ -d "/var/log/redis" ] && [ "$(ls -A /var/log/redis 2>/dev/null)" ]; then
    echo "/var/log/redis"
  elif [ -f "/var/log/redis/redis-server.log" ]; then
    echo "/var/log/redis/redis-server.log"
  elif [ -f "/var/log/redis.log" ]; then
    echo "/var/log/redis.log"
  fi
}


while true; do
  _reset_tty
  clear

  # Ensure lnav is installed
  if ! command -v lnav &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lnav" "bin" "lnav" || { sleep 2; continue; }
    else
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗄️ LOGS (LNAV DATABASES) ${C_RESET}"
      echo ""
      echo -e "  ${C_RED}lnav utility is not installed.${C_RESET}"
      echo ""
      echo -e -n "${C_GRAY}Press Enter to retry... ${C_RESET}" && read -e -r
      continue
    fi
  fi

  PG_PATH="$(_find_pg_log)"
  MY_PATH="$(_find_mysql_log)"
  RD_PATH="$(_find_redis_log)"

  ALL_DB_PATHS=()
  [ -n "$PG_PATH" ] && ALL_DB_PATHS+=("$PG_PATH")
  [ -n "$MY_PATH" ] && ALL_DB_PATHS+=("$MY_PATH")
  [ -n "$RD_PATH" ] && ALL_DB_PATHS+=("$RD_PATH")

  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗄️ LOGS (LNAV DATABASES) ${C_RESET}"
  echo ""
  echo -e "${C_YELLOW}Select database:${C_RESET}"

  if [ -n "$PG_PATH" ]; then
    echo -e "  ${C_GREEN}1)${C_RESET} PostgreSQL"
    echo -e "     ${C_GRAY}Transaction logs, errors, and client connections.${C_RESET}"
  else
    echo -e "  ${C_GRAY}1) PostgreSQL [not found]${C_RESET}"
    echo ""
  fi

  if [ -n "$MY_PATH" ]; then
    echo -e "  ${C_GREEN}2)${C_RESET} MySQL / MariaDB"
    echo -e "     ${C_GRAY}Server errors and slow-query logs.${C_RESET}"
  else
    echo -e "  ${C_GRAY}2) MySQL / MariaDB [not found]${C_RESET}"
    echo ""
  fi

  if [ -n "$RD_PATH" ]; then
    echo -e "  ${C_GREEN}3)${C_RESET} Redis"
    echo -e "     ${C_GRAY}Replication events and RDB/AOF memory snapshots.${C_RESET}"
  else
    echo -e "  ${C_GRAY}3) Redis [not found]${C_RESET}"
    echo ""
  fi

  if [ ${#ALL_DB_PATHS[@]} -gt 0 ]; then
    echo -e "  ${C_GREEN}4)${C_RESET} All databases"
    echo -e "     ${C_GRAY}Unified timeline of all database logs merged in lnav.${C_RESET}"
  else
    echo -e "  ${C_GRAY}4) All databases [not found]${C_RESET}"
    echo ""
  fi

  echo -e "  ${C_GREEN}5)${C_RESET} Pick log from list or enter manually"
  echo -e "     ${C_GRAY}Interactive choice of database logs or custom path.${C_RESET}"
  echo ""

  CHOICE=""
  trap '_reset_tty; continue' SIGINT
  read -e -p "Your choice: " CHOICE

  TARGET_LOGS=()

  case "$CHOICE" in
    clear|c)
      continue
      ;;
    1)
      if [ -n "$PG_PATH" ]; then
        TARGET_LOGS=("$PG_PATH")
      else
        echo ""
        echo -e "  ${C_RED}❌ PostgreSQL logs not found${C_RESET}"
        sleep 2
        continue
      fi
      ;;
    2)
      if [ -n "$MY_PATH" ]; then
        TARGET_LOGS=("$MY_PATH")
      else
        echo ""
        echo -e "  ${C_RED}❌ MySQL/MariaDB logs not found${C_RESET}"
        sleep 2
        continue
      fi
      ;;
    3)
      if [ -n "$RD_PATH" ]; then
        TARGET_LOGS=("$RD_PATH")
      else
        echo ""
        echo -e "  ${C_RED}❌ Redis logs not found${C_RESET}"
        sleep 2
        continue
      fi
      ;;
    4)
      if [ ${#ALL_DB_PATHS[@]} -eq 0 ]; then
        echo ""
        echo -e "  ${C_RED}❌ Database logs not found (PostgreSQL, MySQL, Redis)${C_RESET}"
        sleep 2
        continue
      fi
      TARGET_LOGS=("${ALL_DB_PATHS[@]}")
      ;;
    5)
      SELECTED=""
      if command -v fzf &>/dev/null; then
        RAW_CHOICE=$( _eterna_build_db_log_list "en" | fzf --prompt="DB Log > " || true )
        SELECTED=$(_eterna_parse_fzf_choice "$RAW_CHOICE")
        if [ -z "$SELECTED" ]; then
          continue
        elif [ "$SELECTED" = "__MANUAL__" ]; then
          clear
          echo ""
          echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗄️ LOGS (LNAV DATABASES) ${C_RESET}"
          echo ""
          echo -e "  ${C_YELLOW}Manual log path entry:${C_RESET}"
          echo -e "  ${C_GRAY}Enter path (e.g. /var/log/postgresql, ~ or .)${C_RESET}"
          echo ""
          read -e -p "  Path: " SELECTED
        fi
      else
        clear
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗄️ LOGS (LNAV DATABASES) ${C_RESET}"
        echo ""
        echo -e "  ${C_YELLOW}Manual database log path entry:${C_RESET}"
        echo -e "  ${C_GRAY}Enter path (e.g. /var/log/postgresql/main.log)${C_RESET}"
        echo ""
        read -e -p "  Path: " SELECTED
      fi
      [ -z "$SELECTED" ] && continue
      SELECTED="${SELECTED/#\~/$HOME}"
      if [ ! -e "$SELECTED" ]; then
        echo ""
        echo -e "  ${C_RED}❌ Path not found: $SELECTED${C_RESET}"
        sleep 2
        continue
      fi
      TARGET_LOGS=("$SELECTED")
      ;;
    *)
      continue
      ;;
  esac

  [ ${#TARGET_LOGS[@]} -eq 0 ] && continue

  # While lnav is running:
  trap '_reset_tty' SIGINT

  clear
  lnav -q -I "$LNAV_CONFIG_DIR" "${TARGET_LOGS[@]}"
  _reset_tty
done
