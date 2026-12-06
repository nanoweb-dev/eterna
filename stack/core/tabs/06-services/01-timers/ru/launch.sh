#!/bin/bash
# i-menu: command
# System timers and scheduler — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

# Helper to restore terminal state and echo
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

# Block exit on Ctrl+C and pause on Ctrl+Z
trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

# Check availability of systemd and cron
HAS_SYSTEMD=0
(command -v systemctl &>/dev/null && command -v systemd-run &>/dev/null) && HAS_SYSTEMD=1
HAS_CRON=0
command -v crontab &>/dev/null && HAS_CRON=1

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ⏱️ ПЛАНИРОВЩИК ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} systemd / cron ${C_RESET} ${C_GRAY}— планирование разовых и периодических задач.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Одноразовые задачи (systemd-run):${C_RESET}"
  if [ "$HAS_SYSTEMD" -eq 1 ]; then
    echo -e "  ${C_GREEN}1)${C_RESET} Создать разовую задачу"
    echo -e "  ${C_GREEN}2)${C_RESET} Отменить / остановить таймер ${C_GRAY}(systemctl stop)${C_RESET}"
  else
    echo -e "  ${C_GRAY}1) Создать разовую задачу [недоступно: нет systemd]${C_RESET}"
    echo -e "  ${C_GRAY}2) Отменить / остановить таймер [недоступно: нет systemd]${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Регулярные задачи (Cron):${C_RESET}"
  if [ "$HAS_CRON" -eq 1 ]; then
    echo -e "  ${C_GREEN}3)${C_RESET} Задачи текущего пользователя ${C_GRAY}(crontab -l / -e)${C_RESET}"
    echo -e "  ${C_GREEN}4)${C_RESET} Системные задачи root ${C_GRAY}(sudo crontab -e)${C_RESET}"
  else
    echo -e "  ${C_GRAY}3) Задачи текущего пользователя [недоступно: нет cron]${C_RESET}"
    echo -e "  ${C_GRAY}4) Системные задачи root [недоступно: нет cron]${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Мониторинг и журнал:${C_RESET}"
  if [ "$HAS_SYSTEMD" -eq 1 ]; then
    echo -e "  ${C_GREEN}5)${C_RESET} Таблица активных таймеров ${C_GRAY}(systemctl list-timers)${C_RESET}"
    echo -e "  ${C_GREEN}6)${C_RESET} Журнал выполнения таймеров"
  else
    echo -e "  ${C_GRAY}5) Таблица активных таймеров [недоступно: нет systemd]${C_RESET}"
    echo -e "  ${C_GRAY}6) Журнал выполнения таймеров [недоступно: нет systemd]${C_RESET}"
  fi
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " -r CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|5|6)
      if [ "$HAS_SYSTEMD" -eq 0 ]; then
        echo ""
        echo -e "  ${C_RED}❌ systemd / systemd-run недоступен в данной системе.${C_RESET}"
        echo ""
        echo -e -n "  ${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
        continue
      fi
      ;;
    3|4)
      if [ "$HAS_CRON" -eq 0 ]; then
        echo ""
        echo -e "  ${C_RED}❌ crontab недоступен в данной системе.${C_RESET}"
        echo ""
        echo -e -n "  ${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
        continue
      fi
      ;;
    *) continue ;;
  esac

  case "$CHOICE" in
    1)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ СОЗДАНИЕ РАЗОВОЙ ЗАДАЧИ ${C_RESET}"
      echo ""
      echo -e "  ${C_CODE_BG}${C_CODE_FG} systemd-run ${C_RESET} ${C_GRAY}— пошаговый мастер настройки времени и команды.${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Шаг 1 из 3: Когда выполнить задачу?${C_RESET}"
      echo -e "    ${C_GREEN}1)${C_RESET} Через 15 минут ${C_GRAY}(15m)${C_RESET}"
      echo -e "    ${C_GREEN}2)${C_RESET} Через 30 минут ${C_GRAY}(30m)${C_RESET}"
      echo -e "    ${C_GREEN}3)${C_RESET} Через 1 час ${C_GRAY}(1h)${C_RESET}"
      echo -e "    ${C_GREEN}4)${C_RESET} Через 2 часа ${C_GRAY}(2h)${C_RESET}"
      echo -e "    ${C_GREEN}5)${C_RESET} Завтра в 04:00 утра ${C_GRAY}(*-*-* 04:00:00)${C_RESET}"
      echo -e "    ${C_GREEN}6)${C_RESET} Завтра в 09:00 утра ${C_GRAY}(*-*-* 09:00:00)${C_RESET}"
      echo -e "    ${C_GREEN}7)${C_RESET} Ввести свой интервал или время вручную"
      echo ""
      TIME_CHOICE=""
      read -e -p "  Выберите вариант (1-7, Enter для отмены): " -r TIME_CHOICE
      [ -z "$TIME_CHOICE" ] && continue

      RUN_TIME=""
      FLAG="--on-active"
      case "$TIME_CHOICE" in
        1) RUN_TIME="15m" ;;
        2) RUN_TIME="30m" ;;
        3) RUN_TIME="1h" ;;
        4) RUN_TIME="2h" ;;
        5) RUN_TIME="*-*-* 04:00:00"; FLAG="--on-calendar" ;;
        6) RUN_TIME="*-*-* 09:00:00"; FLAG="--on-calendar" ;;
        7)
          echo ""
          echo -e "  ${C_GRAY}Примеры: 45m, 3h, 1d или точное время *-*-* 18:30:00${C_RESET}"
          read -e -p "  Интервал / время: " -r RUN_TIME
          [ -z "$RUN_TIME" ] && continue
          if systemd-analyze calendar "$RUN_TIME" &>/dev/null; then
            FLAG="--on-calendar"
          else
            FLAG="--on-active"
          fi
          ;;
        *) continue ;;
      esac

      echo ""
      echo -e "  ${C_YELLOW}Шаг 2 из 3: Команда для выполнения:${C_RESET}"
      echo -e "  ${C_GRAY}Примеры: /home/user/backup.sh, touch /tmp/done.txt, systemctl restart nginx${C_RESET}"
      RUN_CMD=""
      read -e -p "  Команда: " -r RUN_CMD
      [ -z "$RUN_CMD" ] && continue

      echo ""
      echo -e "  ${C_YELLOW}Шаг 3 из 3: Права выполнения:${C_RESET}"
      IS_ROOT=""
      read -e -p "  Запустить с правами root (sudo)? [y/N]: " -r IS_ROOT

      JOB_UNIT="eterna-job-$(date +%s)"
      echo ""
      echo -e "  ${C_GRAY}Регистрация таймера: unit=${JOB_UNIT}, ${FLAG}=${RUN_TIME}...${C_RESET}"
      if [[ "$IS_ROOT" =~ ^[YyДд]$ ]]; then
        sudo systemd-run "$FLAG=$RUN_TIME" --unit="$JOB_UNIT" bash -c "$RUN_CMD"
      else
        systemd-run --user "$FLAG=$RUN_TIME" --unit="$JOB_UNIT" bash -c "$RUN_CMD"
      fi

      if [ $? -eq 0 ]; then
        echo ""
        echo -e "  ${C_GREEN}✔ Задача успешно запланирована!${C_RESET}"
        echo -e "  ${C_GRAY}Время запуска: ${RUN_TIME} | Юнит: ${JOB_UNIT}.timer${C_RESET}"
      else
        echo ""
        echo -e "  ${C_RED}❌ Ошибка при создании таймера systemd-run.${C_RESET}"
      fi
      echo ""
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo -e -n "  ${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;
    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ ОТМЕНА ТАЙМЕРА (SYSTEMCTL STOP) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Активные таймеры пользователя (${USER}):${C_RESET}"
      systemctl --user list-timers --no-pager 2>/dev/null || echo -e "  ${C_GRAY}Нет пользовательских таймеров.${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Активные системные таймеры:${C_RESET}"
      systemctl list-timers --no-pager | head -n 10
      echo ""
      echo -e "  ${C_GRAY}Введите имя таймера для остановки (например: eterna-job-12345.timer):${C_RESET}"
      echo -e "  ${C_GRAY}(Оставьте пустым и нажмите Enter для отмены)${C_RESET}"
      echo ""
      STOP_UNIT=""
      read -e -p "  Имя юнита: " -r STOP_UNIT
      [ -z "$STOP_UNIT" ] && continue

      [[ "$STOP_UNIT" != *.* ]] && STOP_UNIT="${STOP_UNIT}.timer"

      echo ""
      if systemctl --user is-active "$STOP_UNIT" &>/dev/null; then
        systemctl --user stop "$STOP_UNIT" && echo -e "  ${C_GREEN}✔ Пользовательский таймер $STOP_UNIT остановлен.${C_RESET}"
      elif sudo systemctl is-active "$STOP_UNIT" &>/dev/null; then
        sudo systemctl stop "$STOP_UNIT" && echo -e "  ${C_GREEN}✔ Системный таймер $STOP_UNIT остановлен.${C_RESET}"
      else
        echo -e "  ${C_RED}❌ Таймер $STOP_UNIT не найден или уже неактивен.${C_RESET}"
      fi
      echo ""
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo -e -n "  ${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;
    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ ЗАДАЧИ CRON (${USER}) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Текущие регулярные задачи crontab пользователя (${USER}):${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      crontab -l 2>/dev/null || echo -e "  ${C_GRAY}(Задачи crontab отсутствуют)${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo ""
      EDIT_CRON=""
      read -e -p "  Открыть редактор задач crontab -e? [Y/n]: " -r EDIT_CRON
      if [[ -z "$EDIT_CRON" || "$EDIT_CRON" =~ ^[YyДд]$ ]]; then
        clear
        crontab -e
      fi
      ;;
    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ СИСТЕМНЫЕ ЗАДАЧИ CRON (ROOT) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Текущие системные задачи crontab (root):${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      sudo crontab -l 2>/dev/null || echo -e "  ${C_GRAY}(Системные задачи crontab отсутствуют)${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo ""
      EDIT_CRON=""
      read -e -p "  Открыть системный редактор sudo crontab -e? [Y/n]: " -r EDIT_CRON
      if [[ -z "$EDIT_CRON" || "$EDIT_CRON" =~ ^[YyДд]$ ]]; then
        clear
        sudo crontab -e
      fi
      ;;
    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ ТАБЛИЦА АКТИВНЫХ ТАЙМЕРОВ ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Системные таймеры (systemctl list-timers):${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      systemctl list-timers --no-pager
      echo ""
      echo -e "  ${C_YELLOW}Пользовательские таймеры (${USER}):${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      systemctl --user list-timers --no-pager 2>/dev/null || echo -e "  ${C_GRAY}Пользовательские таймеры отсутствуют.${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo -e -n "  ${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;
    6)
      clear
      if command -v lnav &>/dev/null; then
        journalctl -u "*.timer" -u "*.service" -n 500 --no-pager 2>/dev/null | lnav -t
      else
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ ЖУРНАЛ ТАЙМЕРОВ (LOGS) ${C_RESET}"
        echo ""
        echo -e "  ${C_YELLOW}Последние записи журнала выполнения таймеров (journalctl):${C_RESET}"
        echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
        journalctl -u "*.timer" -n 25 --no-pager 2>/dev/null || journalctl --user -u "*.timer" -n 25 --no-pager
        echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
        echo ""
        echo -e -n "  ${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;
  esac
  _reset_tty
done
