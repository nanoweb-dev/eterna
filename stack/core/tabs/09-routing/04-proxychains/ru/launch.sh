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
    echo -e "  ${C_GRAY}Прокси-шлюз:${C_RESET} ${C_YELLOW}Не настроен${C_RESET}"
  elif [ "$_P_ALIVE" = "1" ]; then
    echo -e "  ${C_GRAY}Прокси-шлюз:${C_RESET} ${C_GREEN}${_P_HOST}:${_P_PORT}${C_RESET} ${C_GRAY}(${C_GREEN}Доступен${C_RESET})${C_RESET}"
  else
    echo -e "  ${C_GRAY}Прокси-шлюз:${C_RESET} ${C_RED}${_P_HOST}:${_P_PORT}${C_RESET} ${C_GRAY}(${C_RED}Недоступен${C_RESET})${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  if [ "$_P_ALIVE" != "1" ]; then
    echo -e "  ${C_GRAY}1) Выполнить команду через прокси (curl, apt, git...)${C_RESET}"
    echo -e "  ${C_GRAY}2) Запустить оболочку (Bash) через прокси${C_RESET}"
    echo -e "  ${C_GRAY}3) Быстрый тест внешнего IP через прокси (curl ifconfig.me)${C_RESET}"
  else
    echo -e "  ${C_GREEN}1)${C_RESET} Выполнить команду через прокси ${C_GRAY}(curl, apt, git...)${C_RESET}"
    echo -e "  ${C_GREEN}2)${C_RESET} Запустить оболочку (Bash) через прокси"
    echo -e "  ${C_GREEN}3)${C_RESET} Быстрый тест внешнего IP через прокси ${C_GRAY}(curl ifconfig.me)${C_RESET}"
  fi
  echo -e "  ${C_GREEN}4)${C_RESET} Проверить прямой IP сервера ${C_GRAY}(без прокси)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Настроить прокси-шлюз ${C_GRAY}(WARP / Xray / Свой)${C_RESET}"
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
      echo -e "  ${C_GREEN}1)${C_RESET} Включить Cloudflare WARP ${C_GRAY}(127.0.0.1:40000, без Xray)${C_RESET}"
      echo -e "  ${C_GREEN}2)${C_RESET} Подключить Xray-клиент по vless:// ${C_GRAY}(127.0.0.1:10808)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} Пошаговый мастер настройки вручную ${C_GRAY}(SOCKS5 / HTTP / Tor)${C_RESET}"
      echo -e "  ${C_GREEN}4)${C_RESET} Открыть файл конфигурации в micro"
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
        3)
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
        1)
          clear
          echo ""
          echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ☁️ CLOUDFLARE WARP (WGCF + WIREPROXY) ${C_RESET}"
          echo ""
          _ARCH=$(uname -m)
          [ "$_ARCH" = "aarch64" ] && _A_WARP="arm64" || _A_WARP="amd64"
          if ! command -v wgcf &>/dev/null; then
            if [ -f "$INSTALLER_FILE" ]; then
              eterna_install_tool "wgcf" "bin" "wgcf" \
                "https://github.com/ViRb3/wgcf/releases/download/v2.3.1/wgcf_2.3.1_linux_${_A_WARP}" \
                "wgcf" || { sleep 2; continue; }
            else
              echo -e "  ${C_YELLOW}Установка wgcf...${C_RESET}"
              mkdir -p "$HOME/.local/bin" && export PATH="$HOME/.local/bin:$PATH"
              curl -fsSL "https://github.com/ViRb3/wgcf/releases/download/v2.3.1/wgcf_2.3.1_linux_${_A_WARP}" -o "$HOME/.local/bin/wgcf" && chmod +x "$HOME/.local/bin/wgcf" || { sleep 2; continue; }
            fi
          fi
          if ! command -v wireproxy &>/dev/null; then
            if [ -f "$INSTALLER_FILE" ]; then
              eterna_install_tool "wireproxy" "bin" "wireproxy" \
                "https://github.com/whyvl/wireproxy/releases/download/v1.1.3/wireproxy_linux_${_A_WARP}.tar.gz" \
                "wireproxy" || { sleep 2; continue; }
            else
              echo -e "  ${C_YELLOW}Установка wireproxy...${C_RESET}"
              mkdir -p "$HOME/.local/bin" /tmp/wp_dl && export PATH="$HOME/.local/bin:$PATH"
              curl -fsSL "https://github.com/whyvl/wireproxy/releases/download/v1.1.3/wireproxy_linux_${_A_WARP}.tar.gz" -o /tmp/wp_dl/wp.tar.gz \
                && tar -xzf /tmp/wp_dl/wp.tar.gz -C /tmp/wp_dl && mv /tmp/wp_dl/wireproxy "$HOME/.local/bin/wireproxy" && chmod +x "$HOME/.local/bin/wireproxy" \
                || { rm -rf /tmp/wp_dl; sleep 2; continue; }
              rm -rf /tmp/wp_dl
            fi
          fi

          _WARP_DIR="$HOME/.config/eterna/user/warp"
          mkdir -p "$_WARP_DIR" "$HOME/.cache/eterna/logs" && chmod 700 "$_WARP_DIR" "$HOME/.cache/eterna/logs"
          if [ ! -f "$_WARP_DIR/wgcf-account.toml" ]; then
            echo -e "  ${C_CYAN}Регистрация бесплатного профиля WARP...${C_RESET}"
            (cd "$_WARP_DIR" && wgcf register --accept-tos >/dev/null 2>&1) || { echo -e "  ${C_RED}❌ Не удалось зарегистрировать WARP.${C_RESET}"; sleep 2; continue; }
          fi
          if [ ! -f "$_WARP_DIR/wgcf-profile.conf" ]; then
            (cd "$_WARP_DIR" && wgcf generate >/dev/null 2>&1) || { echo -e "  ${C_RED}❌ Не удалось сгенерировать профиль WARP.${C_RESET}"; sleep 2; continue; }
          fi
          chmod 600 "$_WARP_DIR/wgcf-account.toml" "$_WARP_DIR/wgcf-profile.conf" 2>/dev/null || true

          cat << EOF > "$_WARP_DIR/wireproxy.conf"
WGConfig = $_WARP_DIR/wgcf-profile.conf

[Socks5]
BindAddress = 127.0.0.1:40000
EOF
          chmod 600 "$_WARP_DIR/wireproxy.conf"
          pkill -x wireproxy 2>/dev/null || true
          sleep 0.2
          _WP_OK=0
          for _ep in "162.159.192.1:500" "162.159.192.1:4500" "engage.cloudflareclient.com:2408" "162.159.193.1:2408" "162.159.195.1:2408"; do
            sed -i "s|^Endpoint = .*|Endpoint = ${_ep}|" "$_WARP_DIR/wgcf-profile.conf"
            nohup wireproxy -c "$_WARP_DIR/wireproxy.conf" > "$HOME/.cache/eterna/logs/wireproxy.log" 2>&1 &
            sleep 1.8
            if curl -4 -fsS --max-time 4 --socks5-hostname 127.0.0.1:40000 https://cloudflare.com/cdn-cgi/trace 2>/dev/null | grep -q "warp=on"; then
              _WP_OK=1
              break
            fi
            pkill -x wireproxy 2>/dev/null || true
            sleep 0.2
          done

          cat << 'EOF' > "$USER_CONF"
# Proxychains-NG Configuration (Cloudflare WARP)
strict_chain
proxy_dns
remote_dns_subnet 224
tcp_read_time_out 15000
tcp_connect_time_out 8000

[ProxyList]
socks5 127.0.0.1 40000
EOF
          echo ""
          if [ "$_WP_OK" -eq 1 ]; then
            echo -e "  ${C_GREEN}✔ Cloudflare WARP активен на 127.0.0.1:40000 и подключён к proxychains.${C_RESET}"
          else
            echo -e "  ${C_YELLOW}⚠️ WARP не прошёл рукопожатие (хостер режет UDP WireGuard) — используйте Xray (п. 2) или свой прокси (п. 3).${C_RESET}"
          fi
          sleep 1.8
          ;;
        2)
          clear
          echo ""
          echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 XRAY-КЛИЕНТ ДЛЯ PROXYCHAINS (127.0.0.1:10808) ${C_RESET}"
          echo ""
          if ! command -v xray &>/dev/null; then
            _AX=$(uname -m)
            [ "$_AX" = "aarch64" ] && _A_XR="arm64-v8a" || _A_XR="64"
            if [ -f "$INSTALLER_FILE" ]; then
              eterna_install_tool "xray" "bin" "xray" \
                "https://github.com/XTLS/Xray-core/releases/download/v26.12.22/Xray-linux-${_A_XR}.zip" \
                "xray" || { sleep 2; continue; }
            else
              echo -e "  ${C_RED}❌ Бинарник xray не найден.${C_RESET}"; sleep 2; continue
            fi
          fi
          echo -e "  ${C_GRAY}Вставьте ссылку vless:// от вашего Xray-сервера:${C_RESET}"
          echo ""
          _VLESS_URL=""
          read -e -p "> " _VLESS_URL
          [[ -z "$_VLESS_URL" || "$_VLESS_URL" == "clear" ]] && continue
          _XC_DIR="$HOME/.config/eterna/user/xray-client"
          mkdir -p "$_XC_DIR" "$HOME/.cache/eterna/logs" && chmod 700 "$_XC_DIR" "$HOME/.cache/eterna/logs"
          if ! python3 - "$_VLESS_URL" "$_XC_DIR/config.json" << 'PYEOF'
import json, sys, urllib.parse
u = urllib.parse.urlparse(sys.argv[1].strip())
if u.scheme != "vless" or not u.username or not u.hostname or not u.port:
    sys.exit(1)
q = dict(urllib.parse.parse_qsl(u.query))
net = q.get("type", "tcp")
stream = {
    "network": net,
    "security": q.get("security", "reality"),
    "realitySettings": {
        "fingerprint": q.get("fp", "chrome"),
        "serverName": q.get("sni", ""),
        "publicKey": q.get("pbk", ""),
        "shortId": q.get("sid", ""),
        "spiderX": "/"
    }
}
user = {"id": u.username, "encryption": q.get("encryption", "none")}
if net == "xhttp":
    stream["xhttpSettings"] = {"path": q.get("path", "/"), "mode": q.get("mode", "auto")}
elif q.get("flow"):
    user["flow"] = q["flow"]
cfg = {
    "log": {"loglevel": "warning"},
    "inbounds": [{"tag": "socks-in", "listen": "127.0.0.1", "port": 10808, "protocol": "socks", "settings": {"udp": True}}],
    "outbounds": [{"tag": "proxy", "protocol": "vless", "settings": {"vnext": [{"address": u.hostname, "port": u.port, "users": [user]}]}, "streamSettings": stream}]
}
with open(sys.argv[2], "w", encoding="utf-8") as f:
    json.dump(cfg, f, indent=2)
PYEOF
          then
            echo -e "\n  ${C_RED}❌ Неверный формат ссылки vless://.${C_RESET}"; sleep 2; continue
          fi
          chmod 600 "$_XC_DIR/config.json"
          if ! xray run -test -c "$_XC_DIR/config.json" >/dev/null 2>&1; then
            echo -e "\n  ${C_RED}❌ Ошибка проверки конфига Xray.${C_RESET}"; sleep 2; continue
          fi
          pkill -f "xray run -c $_XC_DIR/config.json" 2>/dev/null || true
          sleep 0.2
          nohup xray run -c "$_XC_DIR/config.json" > "$HOME/.cache/eterna/logs/xray-client.log" 2>&1 &
          _XR_OK=0
          for _ in {1..10}; do
            if timeout 1 bash -c "true >/dev/tcp/127.0.0.1/10808" 2>/dev/null; then _XR_OK=1; break; fi
            sleep 0.3
          done
          cat << 'EOF' > "$USER_CONF"
# Proxychains-NG Configuration (Xray Client)
strict_chain
proxy_dns
remote_dns_subnet 224
tcp_read_time_out 15000
tcp_connect_time_out 8000

[ProxyList]
socks5 127.0.0.1 10808
EOF
          echo ""
          if [ "$_XR_OK" -eq 1 ]; then
            echo -e "  ${C_GREEN}✔ Xray-клиент запущен на 127.0.0.1:10808 и подключён к proxychains.${C_RESET}"
          else
            echo -e "  ${C_YELLOW}⚠️ Xray-клиент запущен, но порт 10808 пока не отвечает.${C_RESET}"
          fi
          sleep 1.8
          ;;
        4)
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
      _WP_LOG="$HOME/.cache/eterna/logs/wireproxy.log"
      _XR_LOG="$HOME/.cache/eterna/logs/xray-client.log"
      touch "$_PC_LOG" && chmod 600 "$_PC_LOG"
      _LOG_FILES=("$_PC_LOG")
      [ -s "$_WP_LOG" ] && _LOG_FILES+=("$_WP_LOG")
      [ -s "$_XR_LOG" ] && _LOG_FILES+=("$_XR_LOG")
      if command -v lnav &>/dev/null; then
        lnav "${_LOG_FILES[@]}"
      else
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ЖУРНАЛ PROXYCHAINS / WARP / XRAY ${C_RESET}"
        echo ""
        if [ -s "$_PC_LOG" ] || [ -s "$_WP_LOG" ] || [ -s "$_XR_LOG" ]; then
          for _lf in "${_LOG_FILES[@]}"; do
            [ -s "$_lf" ] || continue
            echo -e "  ${C_CYAN}==> $(basename "$_lf")${C_RESET}"
            tail -n 15 "$_lf"
          done
        else
          echo -e "  ${C_GRAY}Логи пока пусты (команды через прокси ещё не выполнялись).${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;
  esac
done
