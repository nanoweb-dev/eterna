#!/bin/bash
# i-menu: combined
# Termshark packet analyzer — Russian locale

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

_get_default_iface() {
  local iface
  iface=$(ip route show default 2>/dev/null | awk '/default/ {print $5}' | head -n1)
  if [ -z "$iface" ]; then
    iface=$(ls /sys/class/net 2>/dev/null | grep -v '^lo$' | head -n1)
  fi
  echo "${iface:-eth0}"
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🦈 АНАЛИЗАТОР ТРАФИКА (TERMSHARK) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} termshark ${C_RESET} ${C_GRAY}— интерактивный перехват и анализ сетевых пакетов.${C_RESET}"
  echo ""

  DEF_IFACE=$(_get_default_iface)

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Основной интерфейс ${C_GRAY}($DEF_IFACE)${C_RESET}        ${C_GRAY}(общий захват)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Безопасный режим без SSH         ${C_GRAY}(фильтр: not port 22)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Готовые сетевые фильтры          ${C_GRAY}(Web 80/443, DNS 53)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Локальный трафик                 ${C_GRAY}(интерфейс lo / 127.0.0.1)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Анализ файла дампа               ${C_GRAY}(загрузка .pcap / .pcapng)${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Выбрать интерфейс из списка      ${C_GRAY}(Docker, VPN, veth)${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Мышь: клик по панелям, выбор пакетов, меню${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[Tab]               — Смена панели (список/дерево/hex)${C_RESET}"
  # echo -e "  ${C_GRAY}[Enter]             — Раскрыть структуру пакета${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Фильтр отображения (Wireshark)${C_RESET}"
  # echo -e "  ${C_GRAY}[\\]                 — Развернуть панель (Zoom)${C_RESET}"
  echo -e "  ${C_GRAY}[Esc]               — Меню (потоки, сессии, опции)${C_RESET}"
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
  if ! command -v termshark &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "termshark" "pkg" "termshark" "termshark" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      clear
      echo -e "  ${C_GRAY}Запуск Termshark на $DEF_IFACE... [q] для выхода${C_RESET}"
      sleep 0.5
      sudo termshark -i "$DEF_IFACE"
      _reset_tty
      ;;

    2)
      clear
      echo -e "  ${C_GRAY}Запуск Termshark без трафика SSH... [q] для выхода${C_RESET}"
      sleep 0.5
      sudo termshark -i "$DEF_IFACE" -f "not port 22"
      _reset_tty
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ГОТОВЫЕ СЕТЕВЫЕ ФИЛЬТРЫ ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Интерфейс [$DEF_IFACE]:${C_RESET}"
      read -e -p "> " USER_IFACE
      USER_IFACE="${USER_IFACE:-$DEF_IFACE}"
      echo ""
      echo -e "${C_YELLOW}Выберите профиль фильтрации:${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} Весь Web-трафик            ${C_GRAY}(порт 80 и 443: HTTP/HTTPS)${C_RESET}"
      echo -e "  ${C_GREEN}2)${C_RESET} Запросы и ответы DNS       ${C_GRAY}(порт 53: UDP/TCP)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} Ошибки и сбросы TCP        ${C_GRAY}(флаги: RST / FIN)${C_RESET}"
      echo -e "  ${C_GREEN}4)${C_RESET} Свой BPF-фильтр захвата    ${C_GRAY}(ввести вручную)${C_RESET}"
      echo ""
      read -e -p "Ваш выбор [1-4]: " F_CHOICE
      case "$F_CHOICE" in
        1) BPF_FILTER="tcp port 80 or tcp port 443" ;;
        2) BPF_FILTER="port 53" ;;
        3) BPF_FILTER="tcp[tcpflags] & (tcp-rst|tcp-fin) != 0" ;;
        4)
          echo ""
          echo -e "  ${C_YELLOW}Введите BPF-фильтр (например: not port 22 and host 1.1.1.1):${C_RESET}"
          read -e -p "> " BPF_FILTER
          ;;
        *) continue ;;
      esac
      if [ -n "$BPF_FILTER" ]; then
        clear
        echo -e "  ${C_GRAY}Запуск Termshark с фильтром: $BPF_FILTER...${C_RESET}"
        sleep 0.5
        sudo termshark -i "$USER_IFACE" -f "$BPF_FILTER"
        _reset_tty
      fi
      ;;

    4)
      clear
      echo -e "  ${C_GRAY}Запуск Termshark на lo (localhost)... [q] для выхода${C_RESET}"
      sleep 0.5
      sudo termshark -i "lo"
      _reset_tty
      ;;

    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} АНАЛИЗ ФАЙЛА ДАМПА (PCAP) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Введите путь к файлу дампа (.pcap / .pcapng):${C_RESET}"
      read -e -p "> " PCAP_FILE
      if [ -n "$PCAP_FILE" ]; then
        if [ -f "$PCAP_FILE" ]; then
          clear
          echo -e "  ${C_GRAY}Загрузка $PCAP_FILE в Termshark... [q] для выхода${C_RESET}"
          sleep 0.5
          termshark -r "$PCAP_FILE"
          _reset_tty
        else
          echo ""
          echo -e "  ${C_RED}Файл не найден: $PCAP_FILE${C_RESET}"
          read -p "Нажмите Enter для возврата..." dummy
        fi
      fi
      ;;

    6)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ДОСТУПНЫЕ ИНТЕРФЕЙСЫ ${C_RESET}"
      echo ""
      ip -o link show 2>/dev/null | awk -F': ' '{print "  " $1 ") " $2}'
      echo ""
      echo -e "  ${C_YELLOW}Введите имя интерфейса:${C_RESET}"
      read -e -p "> " SEL_IFACE
      if [ -n "$SEL_IFACE" ]; then
        clear
        echo -e "  ${C_GRAY}Запуск Termshark на $SEL_IFACE... [q] для выхода${C_RESET}"
        sleep 0.5
        sudo termshark -i "$SEL_IFACE"
        _reset_tty
      fi
      ;;
  esac
done
