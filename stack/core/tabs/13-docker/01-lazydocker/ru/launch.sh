#!/bin/bash
# i-menu: combined
# LazyDocker container manager — Russian locale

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

_is_docker_running() {
  docker info >/dev/null 2>&1
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🐳 DOCKER (LAZYDOCKER) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} lazydocker ${C_RESET} ${C_GRAY}— TUI-монитор контейнеров Docker.${C_RESET}"
  echo ""

  # Status toggle
  if _is_docker_running; then
    _RUNNING_COUNT=$(docker ps -q 2>/dev/null | wc -l)
    echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_GREEN}Активен (Включен)${C_RESET} ${C_GRAY}(контейнеров: $_RUNNING_COUNT)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_YELLOW}Неактивен (Служба остановлена)${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Запуск"
  echo -e "  ${C_GREEN}2)${C_RESET} Список всех контейнеров      ${C_GRAY}(docker ps -a: статус и порты)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Мониторинг ресурсов (RAM/CPU)${C_GRAY}(docker stats: снимок нагрузки)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Очистка мусора и кэша        ${C_GRAY}(docker system prune -f)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Перезапустить службу Docker  ${C_GRAY}(systemctl restart docker)${C_RESET}"
  echo -e "  ${C_GRAY}6) Логи${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Мышь: клик по меню, вкладкам, панелям, скролл${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[Tab]               — Сменить панель${C_RESET}"
  echo -e "  ${C_GRAY}[1-6]               — Фокус на панель (проекты..сети)${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Развернуть${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Фильтр списка${C_RESET}"
  echo -e "  ${C_GRAY}[+] / [_]           — Режим экрана${C_RESET}"
  echo -e "  ${C_GRAY}[d] / [s] / [r]     — Удалить / Стоп / Рестарт${C_RESET}"
  echo -e "  ${C_GRAY}[m]                 — Логи контейнера${C_RESET}"
  echo -e "  ${C_GRAY}[E]                 — Shell в контейнере${C_RESET}"
  echo -e "  ${C_GRAY}[x]                 — Меню действий${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Выход${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v lazydocker &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lazydocker" "bin" "lazydocker" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      TERM=xterm-256color lazydocker
      _reset_tty
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ВСЕ КОНТЕЙНЕРЫ (DOCKER PS -A) ${C_RESET}"
      echo ""
      docker ps -a --format "table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}"
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} НАГРУЗКА РЕСУРСОВ КОНТЕЙНЕРОВ ${C_RESET}"
      echo ""
      docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}"
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ОЧИСТКА НЕИСПОЛЬЗУЕМЫХ РЕСУРСОВ ${C_RESET}"
      echo ""
      docker system prune -f
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    5)
      echo ""
      echo -e "  ${C_YELLOW}Перезапуск службы Docker...${C_RESET}"
      sudo systemctl restart docker
      echo -e "  ${C_GREEN}Команда выполнена.${C_RESET}"
      sleep 1.5
      ;;

    6)
      if ! command -v lnav &>/dev/null; then
        if [ -f "$INSTALLER_FILE" ]; then
          eterna_install_tool "lnav" "bin" "lnav" || { sleep 2; continue; }
        fi
      fi
      clear
      echo -e "  ${C_GRAY}Сбор логов службы Docker для lnav...${C_RESET}"
      journalctl -u docker -n 1000 --no-pager > /tmp/docker.log 2>/dev/null || sudo journalctl -u docker -n 1000 --no-pager > /tmp/docker.log 2>/dev/null
      if [ -s "/tmp/docker.log" ]; then
        lnav -q -I "$HOME/.config/eterna/config/lnav" /tmp/docker.log 2>/dev/null || lnav /tmp/docker.log
        _reset_tty
      else
        echo ""
        echo -e "  ${C_YELLOW}Логи службы Docker пока пусты.${C_RESET}"
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;
  esac
done
