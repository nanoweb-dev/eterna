#!/bin/bash
# i-menu: combined
# CrowdSec security metrics — Russian locale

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

_is_crowdsec_active() {
  systemctl is-active --quiet crowdsec 2>/dev/null || pgrep -x crowdsec >/dev/null 2>&1
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🛡️ МОНИТОР ВТОРЖЕНИЙ (CROWDSEC) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} crowdsec ${C_RESET} ${C_GRAY}— анализ системных логов и блокировка сетевых атак.${C_RESET}"
  echo ""

  # Status toggle
  if _is_crowdsec_active; then
    echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_GREEN}Активен (Включен)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_RED}Неактивен (Выключен)${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Активные блокировки           ${C_GRAY}(список забаненных IP)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Журнал инцидентов и атак      ${C_GRAY}(история угроз: alerts)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Метрики детекции угроз        ${C_GRAY}(сводка cscli metrics)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Заблокировать IP вручную      ${C_GRAY}(добавить бан в decisions)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Разблокировать IP-адрес       ${C_GRAY}(снять бан по IP)${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Сценарии защиты и парсеры     ${C_GRAY}(правила обнаружения атак)${C_RESET}"
  if _is_crowdsec_active; then
    echo -e "  ${C_GREEN}7)${C_RESET} Остановить службу CrowdSec    ${C_GRAY}(отключить демон)${C_RESET}"
  else
    echo -e "  ${C_GREEN}7)${C_RESET} Запустить службу CrowdSec     ${C_GRAY}(включить демон)${C_RESET}"
  fi
  echo -e "  ${C_GRAY}8) Логи${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6|7|8) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v cscli &>/dev/null; then
    echo ""
    echo -e "  ${C_RED}Утилита CrowdSec (cscli) не установлена в системе.${C_RESET}"
    echo -e "  ${C_GRAY}Для установки добавьте репозиторий PackageCloud:${C_RESET}"
    echo -e "  ${C_CYAN}curl -s https://packagecloud.io/install/repositories/\\${C_RESET}"
    echo -e "  ${C_CYAN}crowdsec/crowdsec/script.deb.sh | sudo bash${C_RESET}"
    echo -e "  ${C_CYAN}sudo apt install -y crowdsec crowdsec-firewall-bouncer${C_RESET}"
    echo ""
    echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
    continue
  fi

  case "$CHOICE" in
    1)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ТЕКУЩИЕ БЛОКИРОВКИ (DECISIONS) ${C_RESET}"
      echo ""
      sudo cscli decisions list
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ЖУРНАЛ ИНЦИДЕНТОВ И АТАК (ALERTS) ${C_RESET}"
      echo ""
      sudo cscli alerts list -l 25
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} МЕТРИКИ АТАК И ОБРАБОТКИ ЛОГОВ ${C_RESET}"
      echo ""
      sudo cscli metrics
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} РУЧНАЯ БЛОКИРОВКА IP ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Введите IP-адрес для блокировки:${C_RESET}"
      IP_TO_BAN=""
      read -e -p "> " IP_TO_BAN
      if [ -n "$IP_TO_BAN" ]; then
        echo ""
        sudo cscli decisions add -i "$IP_TO_BAN" -r "Manual ban via Eterna TUI"
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;

    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} РАЗБЛОКИРОВКА IP ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Введите IP-адрес для снятия бана:${C_RESET}"
      IP_TO_UNBAN=""
      read -e -p "> " IP_TO_UNBAN
      if [ -n "$IP_TO_UNBAN" ]; then
        echo ""
        sudo cscli decisions delete -i "$IP_TO_UNBAN"
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;

    6)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} УСТАНОВЛЕННЫЕ ПАРСЕРЫ И СЦЕНАРИИ ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Парсеры логов:${C_RESET}"
      sudo cscli parsers list
      echo ""
      echo -e "  ${C_CYAN}Сценарии обнаружения атак:${C_RESET}"
      sudo cscli scenarios list
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    7)
      echo ""
      if _is_crowdsec_active; then
        echo -e "  ${C_YELLOW}Остановка службы CrowdSec...${C_RESET}"
        sudo systemctl stop crowdsec 2>/dev/null || sudo pkill -x crowdsec
        echo -e "  ${C_GREEN}Служба остановлена.${C_RESET}"
      else
        echo -e "  ${C_CYAN}Запуск службы CrowdSec...${C_RESET}"
        sudo systemctl start crowdsec 2>/dev/null
        echo -e "  ${C_GREEN}✔ Служба запущена.${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    8)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ЖУРНАЛ СЛУЖБЫ CROWDSEC ${C_RESET}"
      echo ""
      if [ -f "/var/log/crowdsec.log" ]; then
        if command -v lnav &>/dev/null; then
          lnav /var/log/crowdsec*.log
        else
          tail -n 25 /var/log/crowdsec.log
        fi
      elif sudo journalctl -u crowdsec -n 1 &>/dev/null; then
        sudo journalctl -u crowdsec -n 25 --no-pager
      else
        echo -e "  ${C_GRAY}Логи пока пусты (служба CrowdSec ещё не запускалась).${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;
  esac
done
