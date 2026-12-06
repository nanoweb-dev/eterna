#!/bin/bash
# i-menu: command
# Proxychains wrapper — Russian locale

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

_get_active_proxy() {
  local _line
  for _cfg in "$HOME/.proxychains/proxychains.conf" /etc/proxychains4.conf /etc/proxychains.conf; do
    if [ -f "$_cfg" ]; then
      _line=$(awk '/^\s*\[ProxyList\]/{in_list=1; next} in_list && /^\s*(socks4|socks5|http|raw)[[:space:]]+/{last=$0} END{print last}' "$_cfg" 2>/dev/null)
      if [ -n "$_line" ]; then
        echo "$_line"
        return
      fi
    fi
  done
  echo "не настроен"
}

_fetch_external_ip() {
  local _use_proxy="$1" _ip="" _url
  for _url in "https://ifconfig.me" "https://api.ipify.org" "https://icanhazip.com"; do
    if [ "$_use_proxy" = "1" ]; then
      _ip=$("$P_CMD" "${P_CONF_FLAG[@]}" -q curl -s4 --connect-timeout 4 --max-time 6 "$_url" 2>/dev/null | tr -d '[:space:]')
    else
      _ip=$(curl -s4 --connect-timeout 4 --max-time 6 "$_url" 2>/dev/null | tr -d '[:space:]')
    fi
    if [[ "$_ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      echo "$_ip"
      return 0
    fi
  done
  return 1
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔗 МАРШРУТИЗАЦИЯ (PROXYCHAINS) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} proxychains ${C_RESET} ${C_GRAY}— запуск утилит через прокси (curl, git, apt).${C_RESET}"
  echo ""

  # Gateway connection check (Proxychains is a CLI wrapper, not a daemon)
  ACTIVE_PROXY=$(_get_active_proxy)
  _P_TYPE=$(echo "$ACTIVE_PROXY" | awk '{print $1}')
  _P_HOST=$(echo "$ACTIVE_PROXY" | awk '{print $2}')
  _P_PORT=$(echo "$ACTIVE_PROXY" | awk '{print $3}')
  _P_ALIVE=0
  if [ -n "$_P_HOST" ] && [ -n "$_P_PORT" ] && [[ "$_P_PORT" =~ ^[0-9]+$ ]]; then
    if timeout 0.3 bash -c "true >/dev/tcp/$_P_HOST/$_P_PORT" 2>/dev/null; then
      _P_ALIVE=1
    fi
  fi

  _CONF_PATH="$HOME/.proxychains/proxychains.conf"
  [ ! -f "$_CONF_PATH" ] && [ -f "/etc/proxychains4.conf" ] && _CONF_PATH="/etc/proxychains4.conf"
  if [ "$ACTIVE_PROXY" = "не настроен" ]; then
    echo -e "  ${C_GRAY}Прокси-шлюз:${C_RESET} ${C_YELLOW}Не настроен${C_RESET} ${C_GRAY}($_CONF_PATH)${C_RESET}"
  elif [ "$_P_ALIVE" = "1" ]; then
    echo -e "  ${C_GRAY}Прокси-шлюз:${C_RESET} ${C_GREEN}${_P_HOST}:${_P_PORT}${C_RESET} ${C_GRAY}(${C_GREEN}Доступен${C_RESET})${C_RESET}"
  else
    echo -e "  ${C_GRAY}Прокси-шлюз:${C_RESET} ${C_RED}${_P_HOST}:${_P_PORT}${C_RESET} ${C_GRAY}(${C_RED}Недоступен${C_RESET})${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Выполнить команду через прокси ${C_GRAY}(curl, apt, git...)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Запустить оболочку (Bash) через прокси"
  echo -e "  ${C_GREEN}3)${C_RESET} Быстрый тест внешнего IP через прокси ${C_GRAY}(curl ifconfig.me)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Проверить прямой IP сервера ${C_GRAY}(без прокси)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Настроить прокси-шлюз / Конфиг"
  echo -e "  ${C_GRAY}6) Логи${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v proxychains4 &>/dev/null && ! command -v proxychains &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "proxychains4" "pkg" "proxychains4" "proxychains4" || { sleep 2; continue; }
    fi
  fi

  P_CMD="proxychains4"
  command -v proxychains4 &>/dev/null || P_CMD="proxychains"
  P_CONF_FLAG=()
  [ -f "$HOME/.proxychains/proxychains.conf" ] && P_CONF_FLAG=(-f "$HOME/.proxychains/proxychains.conf")

  case "$CHOICE" in
    1)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ЗАПУСК КОМАНДЫ ЧЕРЕЗ ПРОКСИ ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Введите команду для выполнения:${C_RESET}"
      echo -e "  ${C_GRAY}Примеры: curl -s ifconfig.me | git clone <url>${C_RESET}"
      USER_CMD=""
      read -e -p "> " USER_CMD
      if [ -n "$USER_CMD" ]; then
        echo ""
        echo -e "  ${C_CYAN}Выполнение: $P_CMD $USER_CMD${C_RESET}"
        echo ""
        mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
        _PC_LOG="$HOME/.cache/eterna/logs/proxychains.log"
        touch "$_PC_LOG" && chmod 600 "$_PC_LOG"
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] $P_CMD $USER_CMD" >> "$_PC_LOG"
        if [[ "$USER_CMD" == sudo\ * ]]; then
          sudo "$P_CMD" "${P_CONF_FLAG[@]}" bash -c "${USER_CMD#sudo }" 2>&1 | tee -a "$_PC_LOG"
        else
          "$P_CMD" "${P_CONF_FLAG[@]}" bash -c "$USER_CMD" 2>&1 | tee -a "$_PC_LOG"
        fi
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} BASH С ПРОКСИРОВАНИЕМ (PROXYCHAINS) ${C_RESET}"
      echo ""
      echo -e "  ${C_GREEN}Запущена отдельная оболочка Bash через прокси.${C_RESET}"
      echo -e "  ${C_CYAN}Весь сетевой трафик в этой сессии идёт через прокси.${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW_BOLD}Для возврата в TUI меню введите: exit (или Ctrl+D)${C_RESET}"
      echo ""
      _RC=$(mktemp)
      [ -f "$HOME/.bashrc" ] && cat "$HOME/.bashrc" > "$_RC"
      echo "PS1='\[\033[1;33m\][proxychains]\[\033[0m\] \[\033[1;32m\]\u@\h\[\033[0m\]:\[\033[1;34m\]\w\[\033[0m\]\$ '" >> "$_RC"
      mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
      echo "[$(date '+%Y-%m-%d %H:%M:%S')] Spawned proxied bash shell" >> "$HOME/.cache/eterna/logs/proxychains.log"
      "$P_CMD" "${P_CONF_FLAG[@]}" -q bash --rcfile "$_RC" -i
      rm -f "$_RC"
      _reset_tty
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ТЕСТ ВНЕШНЕГО IP ЧЕРЕЗ ПРОКСИ ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Запрос внешнего IPv4 через $P_CMD...${C_RESET}"
      echo ""
      PROXY_IP=$(_fetch_external_ip 1)
      mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
      _PC_LOG="$HOME/.cache/eterna/logs/proxychains.log"
      touch "$_PC_LOG" && chmod 600 "$_PC_LOG"
      if [ -n "$PROXY_IP" ]; then
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] External IP via proxy: $PROXY_IP" >> "$_PC_LOG"
        echo -e "  ${C_GREEN_BOLD}✔ IP через прокси:${C_RESET} ${C_CYAN_BOLD}$PROXY_IP${C_RESET}"
      else
        echo "[$(date '+%Y-%m-%d %H:%M:%S')] External IP test failed" >> "$_PC_LOG"
        echo -e "  ${C_RED}❌ Не удалось подключиться через прокси.${C_RESET}"
        echo -e "  ${C_GRAY}Проверьте, запущен ли ваш SOCKS5/HTTP прокси-сервер.${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ПРЯМОЙ IP СЕРВЕРА (БЕЗ ПРОКСИ) ${C_RESET}"
      echo ""
      DIRECT_IP=$(_fetch_external_ip 0)
      mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
      echo "[$(date '+%Y-%m-%d %H:%M:%S')] Direct host IP: $DIRECT_IP" >> "$HOME/.cache/eterna/logs/proxychains.log"
      if [ -n "$DIRECT_IP" ]; then
        echo -e "  ${C_GREEN_BOLD}Прямой внешний IP хоста:${C_RESET} ${C_CYAN_BOLD}$DIRECT_IP${C_RESET}"
      else
        echo -e "  ${C_YELLOW}Не удалось определить прямой IPv4.${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} НАСТРОЙКА PROXYCHAINS ${C_RESET}"
      echo ""
      echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} Пошаговый мастер настройки шлюза"
      echo -e "  ${C_GREEN}2)${C_RESET} Открыть файл конфигурации в micro"
      echo ""
      SETUP_CHOICE=""
      read -e -p "Ваш выбор [по умолчанию: 1]: " SETUP_CHOICE
      SETUP_CHOICE=${SETUP_CHOICE:-1}

      mkdir -p "$HOME/.proxychains"
      USER_CONF="$HOME/.proxychains/proxychains.conf"
      if [ ! -f "$USER_CONF" ]; then
        TEMPLATE="$HOME/.config/eterna/config/proxychains/proxychains.conf"
        [ -f "$TEMPLATE" ] && cp "$TEMPLATE" "$USER_CONF"
      fi

      case "$SETUP_CHOICE" in
        1)
          clear
          echo ""
          echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} МАСТЕР НАСТРОЙКИ ПРОКСИ-ШЛЮЗА ${C_RESET}"
          echo ""
          echo -e "  ${C_GRAY}Укажите прокси, через который пойдут команды.${C_RESET}"
          echo ""

          echo -e "${C_YELLOW}1. Тип прокси (socks5/socks4/http/raw) ${C_GRAY}[по умолч.: socks5]:${C_RESET}"
          read -e -p "> " P_TYPE
          [ -z "$P_TYPE" ] && P_TYPE="socks5"
          [[ "$P_TYPE" == "clear" ]] && continue
          case "$P_TYPE" in
            socks5|socks4|http|raw) ;;
            *) echo -e "  ${C_RED}Ошибка: допустимо socks5, socks4, http или raw.${C_RESET}"; sleep 2; continue ;;
          esac

          echo ""
          echo -e "${C_YELLOW}2. Хост / IP прокси ${C_GRAY}[по умолчанию: 127.0.0.1]:${C_RESET}"
          read -e -p "> " P_HOST
          [ -z "$P_HOST" ] && P_HOST="127.0.0.1"
          [[ "$P_HOST" == "clear" ]] && continue

          echo ""
          echo -e "${C_YELLOW}3. Порт прокси ${C_GRAY}[по умолчанию: 10808]:${C_RESET}"
          read -e -p "> " P_PORT
          [ -z "$P_PORT" ] && P_PORT="10808"
          [[ "$P_PORT" == "clear" ]] && continue
          if [[ ! "$P_PORT" =~ ^[0-9]+$ ]]; then
            echo -e "  ${C_RED}Ошибка: порт должен быть числом.${C_RESET}"; sleep 2; continue
          fi

          echo ""
          echo -e "${C_YELLOW}4. Логин ${C_GRAY}[Enter если без авторизации]:${C_RESET}"
          read -e -p "> " P_USER
          P_PASS=""
          if [ -n "$P_USER" ]; then
            echo ""
            echo -e "${C_YELLOW}5. Пароль:${C_RESET}"
            read -s -p "> " P_PASS
            echo ""
          fi

          echo ""
          echo -e "  ${C_GRAY}Проверка доступности ${P_HOST}:${P_PORT}...${C_RESET}"
          if timeout 1 bash -c "true >/dev/tcp/$P_HOST/$P_PORT" 2>/dev/null; then
            echo -e "  ${C_GREEN}✔ Порт доступен!${C_RESET}"
          else
            echo -e "  ${C_YELLOW}⚠️ Порт пока недоступен (проверьте запуск прокси).${C_RESET}"
          fi

          PROXY_LINE="$P_TYPE $P_HOST $P_PORT"
          [ -n "$P_USER" ] && PROXY_LINE="$PROXY_LINE $P_USER $P_PASS"

          cat << EOF > "$USER_CONF"
# Proxychains-NG Configuration
strict_chain
proxy_dns
remote_dns_subnet 224
tcp_read_time_out 15000
tcp_connect_time_out 8000

[ProxyList]
$PROXY_LINE
EOF
          echo ""
          echo -e "  ${C_GREEN}✔ Конфигурация сохранена в $USER_CONF${C_RESET}"
          sleep 1.5
          ;;
        2)
          micro "$USER_CONF"
          ;;
        *)
          continue
          ;;
      esac
      ;;

    6)
      clear
      mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
      _PC_LOG="$HOME/.cache/eterna/logs/proxychains.log"
      touch "$_PC_LOG" && chmod 600 "$_PC_LOG"
      if command -v lnav &>/dev/null; then
        lnav "$_PC_LOG"
      else
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ЖУРНАЛ PROXYCHAINS ${C_RESET}"
        echo ""
        if [ -s "$_PC_LOG" ]; then
          tail -n 25 "$_PC_LOG"
        else
          echo -e "  ${C_GRAY}Логи пока пусты (команды через прокси ещё не выполнялись).${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;
  esac
done
