#!/bin/bash
# i-menu: command
# Nmap port scanner — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Block exit on Ctrl+C and pause on Ctrl+Z
trap 'exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📡 СКАНЕР ПОРТОВ (NMAP) ${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите режим сканирования:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Быстрое сканирование"
  echo -e "     ${C_GRAY}Топ-1000 распространённых портов.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Полное сканирование"
  echo -e "     ${C_GRAY}Полный диапазон 1–65535.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Выбор портов"
  echo -e "     ${C_GRAY}Свой список портов.${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Сервисы и версии ${C_GRAY}(-sV)${C_RESET}"
  echo -e "     ${C_GRAY}Версии ПО на открытых портах.${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Обнаружение хостов ${C_GRAY}(-sn)${C_RESET}"
  echo -e "     ${C_GRAY}Поиск устройств в локальной сети.${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} SYN-скан ${C_GRAY}(-sS)${C_RESET}"
  echo -e "     ${C_GRAY}Скрытное сканирование.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3|4|5|6) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # nmap — System Package (NPSL/GPL) → *System Package* in THIRD_PARTY_LICENSES.md
  eterna_install_tool "nmap" "pkg" "nmap" "nmap" || continue

  # Build command based on choice
  CMD=""
  CMD_ARGS=()
  USE_SUDO=0
  case "$CHOICE" in
    1)
      echo ""
      echo -e "${C_YELLOW}Введите IP-адрес или домен ${C_GRAY}(например, scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="nmap -T4 $TARGET"
      CMD_ARGS=(-T4 "$TARGET")
      ;;
    2)
      echo ""
      echo -e "${C_YELLOW}Введите IP-адрес или домен ${C_GRAY}(например, scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="nmap -T4 -p- --stats-every 3s $TARGET"
      CMD_ARGS=(-T4 -p- --stats-every 3s "$TARGET")
      ;;
    3)
      echo ""
      echo -e "${C_YELLOW}Введите IP-адрес или домен ${C_GRAY}(например, scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      echo ""
      echo -e "${C_YELLOW}Введите порты через запятую ${C_GRAY}(например: 80,443,22):${C_RESET}"
      PORTS=""; read -e -p "> " PORTS
      [[ -z "$PORTS" || "$PORTS" == "clear" ]] && continue
      CMD="nmap -T4 -p $PORTS $TARGET"
      CMD_ARGS=(-T4 -p "$PORTS" "$TARGET")
      ;;
    4)
      echo ""
      echo -e "${C_YELLOW}Введите IP-адрес или домен ${C_GRAY}(например, scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="nmap -T4 -sV --stats-every 3s $TARGET"
      CMD_ARGS=(-T4 -sV --stats-every 3s "$TARGET")
      ;;
    5)
      echo ""
      echo -e "${C_YELLOW}Введите подсеть ${C_GRAY}(например, 192.168.1.0/24):${C_RESET}"
      SUBNET=""; read -e -p "> " SUBNET
      [[ -z "$SUBNET" || "$SUBNET" == "clear" ]] && continue
      CMD="nmap -sn $SUBNET"
      CMD_ARGS=(-sn "$SUBNET")
      ;;
    6)
      echo ""
      echo -e "${C_YELLOW}Введите IP-адрес или домен ${C_GRAY}(например, scanme.nmap.org):${C_RESET}"
      TARGET=""; read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="sudo nmap -sS -T4 $TARGET"
      USE_SUDO=1
      CMD_ARGS=(-sS -T4 "$TARGET")
      ;;
  esac

  clear
  echo -e "${C_CYAN}Выполнение: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ Чтобы остановить, нажмите Ctrl+C${C_RESET}"
  echo ""

  {
    if [ "$USE_SUDO" -eq 1 ]; then
      sudo nmap "${CMD_ARGS[@]}"
    else
      nmap "${CMD_ARGS[@]}"
    fi
  } | awk '{
    if ($0 ~ /^Stats:/) {
      next
    } else if ($0 ~ /Timing: About/) {
      sub(/.*Timing: /, "")
      printf "\r\033[2K  \033[36mℹ Прогресс: %s\033[0m", $0
      fflush()
      progress = 1
    } else {
      if (progress) {
        printf "\r\033[2K"
        progress = 0
      }
      if ($1 == "PORT" && $2 == "STATE") {
        printf "\033[1;37m%s\033[0m\n", $0
      } else if ($1 ~ /^[0-9]+\/(tcp|udp)/) {
        line = $0
        sub(/^[0-9]+\/(tcp|udp)/, "\033[38;5;75m&\033[0m", line)
        if ($2 == "open") {
          sub(/[ \t]open[ \t]/, " \033[32mopen\033[0m ", line)
        } else if ($2 == "filtered") {
          sub(/[ \t]filtered[ \t]/, " \033[33mfiltered\033[0m ", line)
        } else if ($2 == "closed") {
          sub(/[ \t]closed[ \t]/, " \033[31mclosed\033[0m ", line)
        }
        print line
      } else {
        print $0
      }
      fflush()
    }
  } END { if (progress) printf "\r\033[2K" }'

  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
