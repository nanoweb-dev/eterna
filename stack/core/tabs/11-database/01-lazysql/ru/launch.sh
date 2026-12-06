#!/bin/bash
# i-menu: combined
# LazySQL database manager — Russian locale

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
  echo -e "  ${C_GRAY}Сбор логов баз данных для lnav...${C_RESET}"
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
    echo -e "  ${C_YELLOW}Логи баз данных пока пусты (Службы не запущены).${C_RESET}"
    echo ""
    echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
  fi
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗄️ БАЗЫ ДАННЫХ (LAZYSQL) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} lazysql ${C_RESET} ${C_GRAY}— TUI-клиент баз данных (PostgreSQL, MySQL, SQLite).${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Шаблоны строк подключения:${C_RESET}"
  echo -e "  ${C_CYAN}PostgreSQL:${C_RESET} ${C_CODE_BG}${C_CODE_FG} postgres://user:pass@localhost:5432/db ${C_RESET}"
  echo -e "  ${C_CYAN}MySQL:${C_RESET}      ${C_CODE_BG}${C_CODE_FG} mysql://user:pass@tcp(localhost:3306)/db ${C_RESET}"
  echo -e "  ${C_CYAN}SQLite:${C_RESET}     ${C_CODE_BG}${C_CODE_FG} sqlite://./database.db ${C_RESET} ${C_GRAY}(или путь к файлу)${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Запуск"
  echo -e "  ${C_GREEN}2)${C_RESET} Открыть базу SQLite            ${C_GRAY}(выбрать .db файл)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Проверить порты и службы СУБД  ${C_GRAY}(5432, 3306, 6379)${C_RESET}"
  # NOTE: Keep "Логи баз данных" verbatim for clarity.
  echo -e "  ${C_GRAY}4) Логи баз данных                (lnav: pg, mysql, redis)${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Мышь: клик по таблицам, ячейкам, меню, скролл${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[H] / [L]           — Фокус: дерево / таблица${C_RESET}"
  echo -e "  ${C_GRAY}[1-5]               — Вкладки: данные, колонки, ключи${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Открыть / перейти по ключу (FK)${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Поиск в таблице${C_RESET}"
  echo -e "  ${C_GRAY}[J] / [K]           — Сортировка: убыв. / возр.${C_RESET}"
  echo -e "  ${C_GRAY}[<] / [>]           — Страницы: назад / вперёд${C_RESET}"
  echo -e "  ${C_GRAY}[z] / [Z]           — JSON-просмотр: ячейка / строка${C_RESET}"
  echo -e "  ${C_GRAY}[c] / [o] / [d]     — Изменить / Добавить / Удалить${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+E] / [Ctrl+R] — SQL-редактор / Выполнить запрос${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+S]            — Применить правки в таблице${C_RESET}"
  echo -e "  ${C_GRAY}[R] / [E]           — Обновить / Экспорт в CSV${C_RESET}"
  echo -e "  ${C_GRAY}[?]                 — Справка (все команды)${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Выход${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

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
      echo -e "  ${C_CYAN}Поиск файлов SQLite...${C_RESET}"
      
      RAW_CHOICE=$( _eterna_build_sqlite_list "ru" | fzf --prompt="База SQLite > " || true )
      SQLITE_FILE=$(_eterna_parse_fzf_choice "$RAW_CHOICE")

      if [ -z "$SQLITE_FILE" ]; then
        continue
      fi

      if [ "$SQLITE_FILE" = "__MANUAL__" ]; then
        echo ""
        read -e -p "  Введите путь к файлу базы: " MANUAL_FILE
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
        echo -e "  ${C_RED}Файл не найден: $TARGET_FILE${C_RESET}"
        sleep 2
      fi
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ПРОВЕРКА ЛОКАЛЬНЫХ ПОРТОВ СУБД ${C_RESET}"
      echo ""
      for _p in "5432:PostgreSQL" "3306:MySQL/MariaDB" "6379:Redis" "27017:MongoDB"; do
        _PORT="${_p%%:*}"
        _NAME="${_p##*:}"
        if timeout 0.2 bash -c "true >/dev/tcp/127.0.0.1/$_PORT" 2>/dev/null; then
          echo -e "  ${C_GREEN}✔ Порт $_PORT ($_NAME):${C_RESET} ${C_GREEN_BOLD}Открыт (Служба активна)${C_RESET}"
        else
          echo -e "  ${C_GRAY}○ Порт $_PORT ($_NAME):${C_RESET} ${C_GRAY}Закрыт (Служба не запущена)${C_RESET}"
        fi
      done
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    4)
      _open_db_logs
      ;;
  esac
done
