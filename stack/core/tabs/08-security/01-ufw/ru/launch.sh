#!/bin/bash
# i-menu: combined
# UFW firewall manager — Russian locale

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

_is_ufw_active() {
  if grep -qs "^ENABLED=yes" /etc/ufw/ufw.conf; then
    return 0
  fi
  sudo ufw status 2>/dev/null | grep -qw "active"
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🧱 ФАЙРВОЛ (UFW) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} ufw ${C_RESET} ${C_GRAY}— защита сервера и управление открытыми сетевыми портами.${C_RESET}"
  echo ""

  # Status toggle
  if _is_ufw_active; then
    echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_GREEN}Активен (Включен)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_RED}Неактивен (Выключен)${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Список правил и портов        ${C_GRAY}(ufw status verbose)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Разрешить порт или сервис     ${C_GRAY}(например: 80, 443, 22/tcp)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Заблокировать IP или подсеть  ${C_GRAY}(ufw deny from IP)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Удалить правило по номеру     ${C_GRAY}(из ufw status numbered)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Базовая защита (Hardening)    ${C_GRAY}(deny all, разрешить SSH)${C_RESET}"
  if _is_ufw_active; then
    echo -e "  ${C_GREEN}6)${C_RESET} Выключить фаервол             ${C_GRAY}(отключить службу UFW)${C_RESET}"
  else
    echo -e "  ${C_GREEN}6)${C_RESET} Включить фаервол              ${C_GRAY}(с автопроверкой SSH)${C_RESET}"
  fi
  echo -e "  ${C_GRAY}7) Логи${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6|7) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v ufw &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "ufw" "pkg" "ufw" "ufw" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ПРАВИЛА ФАЙРВОЛА UFW ${C_RESET}"
      echo ""
      sudo ufw status verbose
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} РАЗРЕШЕНИЕ ПОРТА ИЛИ СЕРВИСА ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Введите порт или протокол:${C_RESET}"
      echo -e "  ${C_GRAY}Примеры: 80, 443, 8080/tcp, 53/udp, ssh, wireguard${C_RESET}"
      PORT_TO_OPEN=""
      read -e -p "> " PORT_TO_OPEN
      if [ -n "$PORT_TO_OPEN" ]; then
        echo ""
        sudo ufw allow "$PORT_TO_OPEN"
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} БЛОКИРОВКА IP ИЛИ ПОДСЕТИ ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Введите IP-адрес или подсеть для блокировки:${C_RESET}"
      echo -e "  ${C_GRAY}Примеры: 203.0.113.5, 192.168.1.100, 10.0.0.0/24${C_RESET}"
      IP_TO_BLOCK=""
      read -e -p "> " IP_TO_BLOCK
      if [ -n "$IP_TO_BLOCK" ]; then
        echo ""
        sudo ufw deny from "$IP_TO_BLOCK"
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;

    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} УДАЛЕНИЕ ПРАВИЛА ПО НОМЕРУ ${C_RESET}"
      echo ""
      sudo ufw status numbered
      echo ""
      echo -e "  ${C_YELLOW}Введите номер правила для удаления:${C_RESET}"
      RULE_NUM=""
      read -e -p "> " RULE_NUM
      if [ -n "$RULE_NUM" ]; then
        if [[ "$RULE_NUM" =~ ^[0-9]+$ ]]; then
          echo ""
          sudo ufw --force delete "$RULE_NUM"
        else
          echo -e "  ${C_RED}Ошибка: введите числовой номер правила.${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;

    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} БАЗОВЫЙ ПРОФИЛЬ БЕЗОПАСНОСТИ ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Будут применены рекомендуемые настройки безопасности:${C_RESET}"
      echo -e "    1. Запретить весь входящий трафик ${C_GRAY}(default deny incoming)${C_RESET}"
      echo -e "    2. Разрешить весь исходящий трафик ${C_GRAY}(default allow outgoing)${C_RESET}"
      echo -e "    3. Открыть порт SSH ${C_GRAY}(22/tcp)${C_RESET}"
      echo -e "    4. Активировать фаервол UFW"
      echo ""
      CONFIRM=""
      read -e -p "Применить безопасный профиль? [Y/n]: " CONFIRM
      CONFIRM="${CONFIRM:-y}"
      if [[ "$CONFIRM" =~ ^[yYдД] ]]; then
        echo ""
        sudo ufw default deny incoming
        sudo ufw default allow outgoing
        sudo ufw allow 22/tcp
        sudo ufw --force enable
        echo ""
        echo -e "  ${C_GREEN_BOLD}✔ Базовый профиль успешно активирован!${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    6)
      echo ""
      if _is_ufw_active; then
        echo -e "  ${C_YELLOW}Выключение фаервола UFW...${C_RESET}"
        sudo ufw disable
        echo -e "  ${C_GREEN}Фаервол успешно отключен.${C_RESET}"
      else
        echo -e "  ${C_YELLOW}Проверка доступности SSH перед включением...${C_RESET}"
        sudo ufw allow 22/tcp >/dev/null 2>&1
        echo -e "  ${C_GREEN}✔ Порт SSH (22/tcp) разрешён во избежание блокировки.${C_RESET}"
        echo -e "  ${C_CYAN}Включение фаервола...${C_RESET}"
        sudo ufw --force enable
        echo -e "  ${C_GREEN}✔ Фаервол успешно включен!${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    7)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ЖУРНАЛ ФАЙРВОЛА UFW ${C_RESET}"
      echo ""
      if [ -f "/var/log/ufw.log" ] && [ -r "/var/log/ufw.log" ]; then
        if command -v lnav &>/dev/null; then
          lnav /var/log/ufw.log
        else
          tail -n 25 /var/log/ufw.log
        fi
      elif sudo dmesg 2>/dev/null | grep -q '\[UFW'; then
        echo -e "  ${C_YELLOW}События UFW из системного журнала (dmesg):${C_RESET}"
        sudo dmesg | grep '\[UFW' | tail -n 25
      else
        echo -e "  ${C_GRAY}Логи пока пусты (нет событий блокировки UFW).${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;
  esac
done
