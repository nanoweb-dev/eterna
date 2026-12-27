#!/bin/bash
# i-menu: combined
# Xray secure transport gateway (TLS/Reality) — Russian locale

export PATH="$PATH:/usr/local/sbin:/usr/sbin:/sbin"

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

XRAY_DIR="$HOME/.local/xray"
CONFIG_FILE="$XRAY_DIR/config.json"
LINK_FILE="$XRAY_DIR/client_link.txt"
PID_FILE="$XRAY_DIR/xray.pid"
SERVICE_NAME="eterna-xray"
SERVICE_FILE="/etc/systemd/system/${SERVICE_NAME}.service"

_reset_tty() {
  [ -t 0 ] && stty sane iutf8 2>/dev/null || true
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

# Trim leading and trailing whitespace
_trim_ws() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

# Validate FQDN format (no scheme, path, or spaces)
_is_valid_domain() {
  [[ "$1" =~ ^([a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}$ ]]
}

# Validate IPv4 (octets 0..255), IPv6, or FQDN
_is_valid_host() {
  local h="$1"
  if [[ "$h" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
    local a b c d
    IFS=. read -r a b c d <<< "$h"
    [ "$a" -le 255 ] && [ "$b" -le 255 ] && [ "$c" -le 255 ] && [ "$d" -le 255 ]
    return $?
  fi
  [[ "$h" =~ ^[0-9a-fA-F:]+:[0-9a-fA-F:]*$ ]] || _is_valid_domain "$h"
}

_priv() {
  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    "$@"
  elif command -v sudo &>/dev/null; then
    sudo "$@"
  else
    return 1
  fi
}

_has_systemd() {
  command -v systemctl &>/dev/null && [ -d /run/systemd/system ]
}

_is_running() {
  if _has_systemd && systemctl is-active --quiet "$SERVICE_NAME" 2>/dev/null; then
    return 0
  fi
  if [ -f "$PID_FILE" ]; then
    local pid
    pid=$(cat "$PID_FILE" 2>/dev/null)
    [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && return 0
  fi
  pgrep -f "xray run -c $CONFIG_FILE" >/dev/null 2>&1
}

# Start via systemd service (persists across reboots and allows port 443) or background fallback
_start_xray() {
  local xray_bin
  xray_bin=$(command -v xray 2>/dev/null || echo "/usr/local/bin/xray")

  if ! "$xray_bin" run -test -c "$CONFIG_FILE" >/dev/null 2>&1; then
    echo -e "  ${C_RED}❌ Ошибка в конфиге $CONFIG_FILE:${C_RESET}"
    "$xray_bin" run -test -c "$CONFIG_FILE" 2>&1 | tail -n 5
    return 1
  fi

  pkill -f "xray run -c $CONFIG_FILE" 2>/dev/null || true
  if _has_systemd; then
    local svc_tmp
    svc_tmp=$(mktemp)
    cat <<EOF > "$svc_tmp"
[Unit]
Description=ETERNA Xray Gateway
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=${xray_bin} run -c ${CONFIG_FILE}
Restart=always
RestartSec=3
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
EOF
    if _priv install -m 0644 "$svc_tmp" "$SERVICE_FILE" 2>/dev/null; then
      rm -f "$svc_tmp"
      _priv systemctl daemon-reload 2>/dev/null || true
      _priv systemctl enable --now "$SERVICE_NAME" >/dev/null 2>&1 && return 0
    fi
    rm -f "$svc_tmp"
  fi

  nohup "$xray_bin" run -c "$CONFIG_FILE" >/dev/null 2>&1 &
  echo $! > "$PID_FILE"
  sleep 0.8
  _is_running
}

_stop_xray() {
  if _has_systemd && [ -f "$SERVICE_FILE" ]; then
    _priv systemctl stop "$SERVICE_NAME" >/dev/null 2>&1 || true
  fi
  if [ -f "$PID_FILE" ]; then
    kill "$(cat "$PID_FILE" 2>/dev/null)" 2>/dev/null || true
    rm -f "$PID_FILE"
  fi
  pkill -f "xray run -c $CONFIG_FILE" 2>/dev/null || true
}

# Build client JSON for v2rayN custom config / standalone xray-core
_write_client_json() {
  local out_file="$1" mode="$2" ip="$3" port="$4" uuid="$5" pbk="$6" sni="$7" sid="$8" xhttp_path="$9"
  local stream_block=""
  local outbounds_tail=""
  local sockopt_block=""

  if [ "$mode" = "xhttp" ]; then
    sockopt_block=',
        "sockopt": {
          "dialerProxy": "fragment"
        }'
    stream_block="\"network\": \"xhttp\",
        \"xhttpSettings\": {
          \"path\": \"${xhttp_path}\",
          \"mode\": \"auto\",
          \"xPaddingBytes\": \"400-2000\"
        },
        \"security\": \"reality\",
        \"realitySettings\": {
          \"fingerprint\": \"chrome\",
          \"serverName\": \"${sni}\",
          \"publicKey\": \"${pbk}\",
          \"shortId\": \"${sid}\",
          \"spiderX\": \"/\"
        }${sockopt_block}"
    outbounds_tail=',
    {
      "tag": "fragment",
      "protocol": "freedom",
      "settings": {
        "fragment": {
          "packets": "tlshello",
          "length": "100-200",
          "interval": "1-5"
        }
      }
    }'
    user_flow=""
  else
    stream_block="\"network\": \"tcp\",
        \"security\": \"reality\",
        \"realitySettings\": {
          \"fingerprint\": \"chrome\",
          \"serverName\": \"${sni}\",
          \"publicKey\": \"${pbk}\",
          \"shortId\": \"${sid}\",
          \"spiderX\": \"/\"
        }"
    user_flow=',
                "flow": "xtls-rprx-vision"'
  fi

  cat <<EOF > "$out_file"
{
  "log": {
    "loglevel": "warning"
  },
  "inbounds": [
    {
      "tag": "socks-in",
      "listen": "127.0.0.1",
      "port": 10808,
      "protocol": "socks",
      "settings": {
        "udp": true
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"]
      }
    },
    {
      "tag": "http-in",
      "listen": "127.0.0.1",
      "port": 10809,
      "protocol": "http"
    }
  ],
  "outbounds": [
    {
      "tag": "proxy",
      "protocol": "vless",
      "settings": {
        "vnext": [
          {
            "address": "${ip}",
            "port": ${port},
            "users": [
              {
                "id": "${uuid}",
                "encryption": "none"${user_flow}
              }
            ]
          }
        ]
      },
      "streamSettings": {
        ${stream_block}
      }
    },
    {
      "tag": "direct",
      "protocol": "freedom"
    },
    {
      "tag": "block",
      "protocol": "blackhole"
    }${outbounds_tail}
  ],
  "routing": {
    "domainStrategy": "IPIfNonMatch",
    "rules": [
      {
        "type": "field",
        "ip": ["127.0.0.0/8", "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"],
        "outboundTag": "direct"
      }
    ]
  }
}
EOF
}

_inbound_tcp_json() {
  local port="$1" uuid="$2" sni="$3" priv="$4" sid="$5"
  cat <<EOF
    {
      "tag": "vless-tcp",
      "port": ${port},
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${uuid}",
            "flow": "xtls-rprx-vision"
          }
        ],
        "decryption": "none"
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"]
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "${sni}:443",
          "xver": 0,
          "serverNames": ["${sni}"],
          "privateKey": "${priv}",
          "shortIds": ["${sid}"]
        }
      }
    }
EOF
}

_inbound_xhttp_json() {
  local port="$1" uuid="$2" sni="$3" priv="$4" sid="$5" xhttp_path="$6"
  cat <<EOF
    {
      "tag": "vless-xhttp",
      "port": ${port},
      "protocol": "vless",
      "settings": {
        "clients": [
          {
            "id": "${uuid}"
          }
        ],
        "decryption": "none"
      },
      "sniffing": {
        "enabled": true,
        "destOverride": ["http", "tls", "quic"]
      },
      "streamSettings": {
        "network": "xhttp",
        "xhttpSettings": {
          "path": "${xhttp_path}",
          "mode": "auto",
          "xPaddingBytes": "400-2000"
        },
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "${sni}:443",
          "xver": 0,
          "serverNames": ["${sni}"],
          "privateKey": "${priv}",
          "shortIds": ["${sid}"]
        }
      }
    }
EOF
}

_open_ufw_port() {
  local p="$1"
  if command -v ufw &>/dev/null && _priv ufw status 2>/dev/null | grep -q "Status: active"; then
    if ! _priv ufw status 2>/dev/null | grep -qE "(^|[[:space:]])${p}/tcp"; then
      echo -e -n "  Открыть порт ${p}/tcp в UFW? ${C_GRAY}[Y/n]:${C_RESET} " && read -e -r _ufw_ans
      if [[ ! "$_ufw_ans" =~ ^[NnНн]$ ]]; then
        _priv ufw allow "${p}/tcp" >/dev/null 2>&1
        echo -e "  ${C_GREEN}✔ Порт ${p}/tcp открыт в UFW.${C_RESET}"
      fi
    fi
  fi
}

_print_client_guide() {
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📱 НАСТРОЙКА КЛИЕНТА (V2RAYN / ДР.) ${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}v2rayN  (Desktop): https://github.com/2dust/v2rayN/releases${C_RESET}"
  echo -e "  ${C_GRAY}v2rayNG (Android): https://github.com/2dust/v2rayNG/releases${C_RESET}"
  echo ""
  echo -e "${C_YELLOW}1. Профили (основные настройки уже вшиты в ссылку):${C_RESET}"
  echo -e "  • ${C_BOLD}Базовый (TCP + Vision)${C_RESET} ${C_GRAY}— скорость, низкий пинг.${C_RESET}"
  echo -e "  • ${C_BOLD}Защищённый (XHTTP)${C_RESET}     ${C_GRAY}— SplitHTTP уже в ссылке.${C_RESET}"
  echo ""
  echo -e "${C_YELLOW}2. Быстрый импорт (ссылка vless://):${C_RESET}"
  echo -e "  1. Пункт ${C_CYAN}[3]${C_RESET} → скопируйте нужную ссылку."
  echo -e "  2. ${C_BOLD}v2rayN (Desktop):${C_RESET} окно → ${C_GREEN}Ctrl+V${C_RESET}."
  echo -e "  3. ${C_BOLD}v2rayNG (Android):${C_RESET} ${C_GREEN}+${C_RESET} → ${C_GRAY}Импорт из буфера${C_RESET}."
  echo -e "  4. ${C_BOLD}iOS / macOS:${C_RESET} ${C_GRAY}Happ / FoXray / Shadowrocket → Вставить.${C_RESET}"
  echo ""
  echo -e "${C_YELLOW}3. Что обязательно выставить в клиенте:${C_RESET}"
  echo -e "  • ${C_BOLD}Core Type:${C_RESET} ${C_GRAY}2x клик по профилю → ${C_CYAN}Xray${C_RESET}"
  echo -e "  • ${C_BOLD}Мультиплексирование:${C_RESET} ${C_RED}ВЫКЛ${C_RESET} ${C_GRAY}(в v2rayNG: Настройки ядра → Мультиплексирование)${C_RESET}"
  echo -e "  • ${C_BOLD}Весь трафик:${C_RESET} ${C_GREEN}Enable TUN${C_GRAY} внизу (v2rayN от админа) / ${C_GREEN}Режим: VPN${C_GRAY} (v2rayNG).${C_RESET}"
  echo -e "  • ${C_BOLD}Фрагментирование (против DPI / для XHTTP):${C_RESET} ${C_GREEN}ВКЛ${C_RESET} ${C_GRAY}(tlshello)${C_RESET}"
  echo -e "    ${C_GRAY}v2rayN:  Настройки → Core: Basic → Fragment → ВКЛ${C_RESET}"
  echo -e "    ${C_GRAY}v2rayNG: Настройки → Настройки ядра → Настройки фрагментирования → ВКЛ${C_RESET}"
  echo -e "  • ${C_BOLD}Время:${C_RESET} ${C_GRAY}часы ноды и устройства совпадают (±90 сек).${C_RESET}"
  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
}

_show_keys_screen() {
  local mode="${1:-menu}" started="${2:-0}"
  clear
  echo ""
  if [ "$mode" = "wizard" ]; then
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ✔ ПРОФИЛЬ XRAY СОЗДАН ${C_RESET}"
    echo ""
    if [ "$started" -eq 1 ]; then
      echo -e "  ${C_GREEN}✔ Шлюз Xray запущен (автозапуск настроен).${C_RESET}"
    else
      echo -e "  ${C_RED}❌ Ошибка запуска. Проверьте логи (пункт 6).${C_RESET}"
    fi
    echo -e "  ${C_GRAY}ℹ Ключи всегда доступны в пункте [3].${C_RESET}"
  else
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔗 КЛЮЧИ И ФАЙЛЫ ПОДКЛЮЧЕНИЯ ${C_RESET}"
  fi
  echo ""
  local JSON_FILES=()
  if [ -f "$LINK_FILE" ] && [ -s "$LINK_FILE" ]; then
    if [ "$mode" != "wizard" ]; then
      echo -e "  ${C_GREEN}✔ Конфигурация успешно настроена.${C_RESET}"
      echo -e "  ${C_GRAY}ℹ В это меню всегда можно вернуться для копирования.${C_RESET}"
      echo ""
    fi
    echo -e "${C_YELLOW}Ссылки для импорта (Ctrl+V в v2rayN / v2rayNG):${C_RESET}"
    while IFS= read -r lk; do
      [ -n "$lk" ] && echo -e "${C_CYAN_BOLD}${lk}${C_RESET}" && echo ""
    done < "$LINK_FILE"
    echo -e "${C_YELLOW}Готовые клиентские JSON (Custom Config):${C_RESET}"
    local _ji=1
    for jf in "$XRAY_DIR"/client*.json; do
      if [ -f "$jf" ]; then
        JSON_FILES+=("$jf")
        echo -e "  ${C_GREEN}${_ji})${C_RESET} $(basename "$jf") ${C_GRAY}(${jf})${C_RESET}"
        ((_ji++))
      fi
    done
  else
    echo -e "  ${C_YELLOW}Профиль не создан. Запустите мастер (пункт 2).${C_RESET}"
  fi
  echo ""
  echo -e "  ${C_GRAY}ℹ Программы и настройка клиентов: пункт [4].${C_RESET}"
  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  if [ "${#JSON_FILES[@]}" -gt 0 ]; then
    local _jch=""
    echo -e -n "Показать JSON ${C_GRAY}[1-${#JSON_FILES[@]}]${C_RESET} или ${C_GRAY}Enter${C_RESET} — в меню: " && read -e -r _jch
    if [[ "$_jch" =~ ^[0-9]+$ ]] && [ "$_jch" -ge 1 ] && [ "$_jch" -le "${#JSON_FILES[@]}" ]; then
      local _sel_json="${JSON_FILES[$((_jch - 1))]}"
      clear
      echo ""
      echo -e "  ${C_CYAN}$(basename "$_sel_json"):${C_RESET}"
      echo ""
      cat "$_sel_json"
      echo ""
      echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
    fi
  else
    echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
  fi
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🥷 ШИФРОВАННЫЙ ШЛЮЗ (XRAY) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} xray-core ${C_RESET} ${C_GRAY}— сетевой шлюз (VLESS, TLS/Reality, XHTTP).${C_RESET}"
  echo ""

  if _is_running; then
    echo -e "  ${C_GRAY}Статус: ${C_RESET} ${C_GREEN}Активен (Включен)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Статус: ${C_RESET} ${C_YELLOW}Неактивен (Выключен)${C_RESET}"
  fi
  if [ -f "$LINK_FILE" ] && [ -s "$LINK_FILE" ]; then
    _cnt=$(grep -c '^vless://' "$LINK_FILE" 2>/dev/null || echo 0)
    echo -e "  ${C_GRAY}Профиль: Готов (ссылок: ${_cnt}, см. пункт 3)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Профиль:${C_RESET} ${C_GRAY}Не настроен${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  if _is_running; then
    echo -e "  ${C_GREEN}1)${C_RESET} Остановить"
  elif [ -f "$CONFIG_FILE" ]; then
    echo -e "  ${C_GREEN}1)${C_RESET} Запустить"
  else
    echo -e "  ${C_GRAY}1) Запустить${C_RESET}"
  fi
  echo -e "  ${C_GREEN}2)${C_RESET} Настроить шлюз ${C_GRAY}(мастер TLS/Reality)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Ключи и файлы подключения ${C_GRAY}(vless:// и JSON)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Программы для Xray/VLESS ${C_GRAY}(клиенты Desktop/Mobile)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Редактировать конфиг"
  echo -e "  ${C_GRAY}6) Логи${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6) ;;
    *) continue ;;
  esac

  if [ "$CHOICE" != "4" ] && ! command -v xray &>/dev/null; then
    _ARCH=$(uname -m)
    [ "$_ARCH" = "aarch64" ] && _ARCH_XRAY="arm64-v8a" || _ARCH_XRAY="64"
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "xray" "bin" "xray" \
        "https://github.com/XTLS/Xray-core/releases/download/v26.12.22/Xray-linux-${_ARCH_XRAY}.zip" \
        "xray" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🥷 МАСТЕР НАСТРОЙКИ XRAY ${C_RESET}"
      echo ""

while true; do
        echo -e "${C_YELLOW}1. Порт шлюза ${C_GRAY}[по умолчанию: 443]:${C_RESET}"
        read -e -p "> " PORT
        PORT=$(_trim_ws "$PORT")
        [[ "$PORT" =~ ^(clear|c|q|Q)$ ]] && continue 2
        if [ -z "$PORT" ]; then
          PORT="443"
          echo -e "  ${C_GRAY}→ Выбран порт: $PORT${C_RESET}"
          break
        fi
        if [[ "$PORT" =~ ^[0-9]+$ ]] && [ "$PORT" -ge 1 ] && [ "$PORT" -le 65535 ]; then
          break
        fi
        echo -e "  ${C_RED}❌ Введите число от 1 до 65535.${C_RESET}"
        echo ""
      done
      if ss -tln 2>/dev/null | grep -qE ":${PORT}\b"; then
        echo -e "  ${C_YELLOW}⚠️ Порт $PORT уже занят другим процессом.${C_RESET}"
      fi

      echo ""
      AUTO_IP=$(curl -s4 --connect-timeout 3 https://ifconfig.me 2>/dev/null || curl -s4 --connect-timeout 3 https://api.ipify.org 2>/dev/null || hostname -I 2>/dev/null | awk '{print $1}')
      AUTO_IP=$(_trim_ws "$AUTO_IP")

while true; do
        if [ -n "$AUTO_IP" ]; then
          echo -e "${C_YELLOW}2. Внешний IP этой ноды ${C_GRAY}[по умолчанию: $AUTO_IP]:${C_RESET}"
        else
          echo -e "${C_YELLOW}2. Внешний IP или домен этой ноды:${C_RESET}"
        fi
        read -e -p "> " SERVER_IP
        SERVER_IP=$(_trim_ws "$SERVER_IP")
        [[ "$SERVER_IP" =~ ^(clear|c|q|Q)$ ]] && continue 2
        if [ -z "$SERVER_IP" ] && [ -n "$AUTO_IP" ]; then
          SERVER_IP="$AUTO_IP"
          echo -e "  ${C_GRAY}→ Выбран хост: $SERVER_IP${C_RESET}"
        fi
        if [ -n "$SERVER_IP" ] && _is_valid_host "$SERVER_IP"; then
          break
        fi
        echo -e "  ${C_RED}❌ Введите корректный IPv4 или домен.${C_RESET}"
        echo ""
      done

      echo ""
      echo -e "${C_YELLOW}3. Домен маскировки TLS (SNI):${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} swdist.apple.com     ${C_GRAY}(универсальный, EU/US/Asia)${C_RESET}"
      echo -e "  ${C_GREEN}2)${C_RESET} dl.google.com        ${C_GRAY}(Европа / Google CDN)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} www.microsoft.com    ${C_GRAY}(Азия, HK / Microsoft)${C_RESET}"
      echo -e "  ${C_GREEN}4)${C_RESET} apps.apple.com       ${C_GRAY}(Азия, HK / Apple Store)${C_RESET}"
      echo -e "  ${C_GRAY}5) Ввести свой домен${C_RESET}"
      echo ""
      SNI=""
while true; do
        SNI_CHOICE=""
        echo -e -n "Ваш выбор ${C_GRAY}[по умолчанию: 1]:${C_RESET} " && read -e -r SNI_CHOICE
        SNI_CHOICE=$(_trim_ws "$SNI_CHOICE")
        [[ "$SNI_CHOICE" =~ ^(clear|c|q|Q)$ ]] && continue 2
        [ -z "$SNI_CHOICE" ] && SNI_CHOICE="1"
        case "$SNI_CHOICE" in
          1) SNI="swdist.apple.com"; break ;;
          2) SNI="dl.google.com"; break ;;
          3) SNI="www.microsoft.com"; break ;;
          4) SNI="apps.apple.com"; break ;;
          5)
while true; do
              echo ""
              echo -e "${C_YELLOW}Введите домен для SNI ${C_GRAY}(например: swdist.apple.com):${C_RESET}"
              read -e -p "> " CUSTOM_SNI
              CUSTOM_SNI=$(_trim_ws "$CUSTOM_SNI")
              [[ "$CUSTOM_SNI" =~ ^(clear|c|q|Q)$ ]] && continue 3
              if [ -n "$CUSTOM_SNI" ] && _is_valid_domain "$CUSTOM_SNI"; then
                SNI="$CUSTOM_SNI"
                break
              fi
              echo -e "  ${C_RED}❌ Введите корректный домен (без https:// и пробелов).${C_RESET}"
            done
            break
            ;;
          *)
            echo -e "  ${C_RED}❌ Выберите вариант от 1 до 5.${C_RESET}"
            ;;
        esac
      done
      echo -e "  ${C_GRAY}→ SNI: $SNI${C_RESET}"

      echo ""
      echo -e "${C_YELLOW}4. Режим транспорта:${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} Обычный — для обычных сетей      ${C_GRAY}(TCP + Vision)${C_RESET}"
      echo -e "  ${C_GREEN}2)${C_RESET} Защищённый — при жёстких фильтрах ${C_GRAY}(XHTTP / SplitHTTP)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} Оба сразу — основа + резерв      ${C_GRAY}(TCP $PORT + XHTTP 8443)${C_RESET}"
      echo ""
      TRANSPORT=""
while true; do
        TRANSPORT_CHOICE=""
        echo -e -n "Ваш выбор ${C_GRAY}[по умолчанию: 3]:${C_RESET} " && read -e -r TRANSPORT_CHOICE
        TRANSPORT_CHOICE=$(_trim_ws "$TRANSPORT_CHOICE")
        [[ "$TRANSPORT_CHOICE" =~ ^(clear|c|q|Q)$ ]] && continue 2
        [ -z "$TRANSPORT_CHOICE" ] && TRANSPORT_CHOICE="3"
        case "$TRANSPORT_CHOICE" in
          1) TRANSPORT="tcp"; break ;;
          2) TRANSPORT="xhttp"; break ;;
          3) TRANSPORT="dual"; break ;;
          *) echo -e "  ${C_RED}❌ Выберите режим от 1 до 3.${C_RESET}" ;;
        esac
      done
      echo -e "  ${C_GRAY}→ Режим: $TRANSPORT${C_RESET}"

      echo ""
      echo -e "  ${C_CYAN}Генерация ключей Reality и UUID...${C_RESET}"
      UUID=$(xray uuid)
      KEYS=$(xray x25519)
      PRIV_KEY=$(printf '%s\n' "$KEYS" | sed -n -E 's/^[Pp]rivate[[:space:]]*[Kk]ey[^:]*:[[:space:]]*([^[:space:]]+).*/\1/p' | head -n1)
      PUB_KEY=$(printf '%s\n' "$KEYS" | sed -n -E 's/^([Pp]ublic[[:space:]]*[Kk]ey|[Pp]assword)[^:]*:[[:space:]]*([^[:space:]]+).*/\2/p' | head -n1)
      if [ -z "$UUID" ] || [ -z "$PRIV_KEY" ] || [ -z "$PUB_KEY" ]; then
        echo -e "  ${C_RED}❌ Не удалось сгенерировать ключи xray x25519.${C_RESET}"
        echo ""
        echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
        continue
      fi

      if command -v openssl &>/dev/null; then
        SHORT_ID=$(openssl rand -hex 8)
        XHTTP_PATH="/$(openssl rand -hex 6)"
      else
        SHORT_ID=$(tr -dc '0-9a-f' </dev/urandom | head -c 16)
        XHTTP_PATH="/$(tr -dc '0-9a-f' </dev/urandom | head -c 12)"
      fi
      ENC_PATH="%2F${XHTTP_PATH#/}"

      mkdir -p "$XRAY_DIR"
      rm -f "$XRAY_DIR/client.json" "$XRAY_DIR/client-tcp.json" "$XRAY_DIR/client-xhttp.json"

      ROUTING_JSON='"routing": {
    "domainStrategy": "AsIs",
    "rules": [
      {
        "type": "field",
        "ip": ["127.0.0.0/8", "10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "169.254.0.0/16", "::1/128", "fc00::/7", "fe80::/10"],
        "outboundTag": "block"
      }
    ]
  },
  "outbounds": [
    { "protocol": "freedom", "tag": "direct" },
    { "protocol": "blackhole", "tag": "block" }
  ]'

      if [ "$TRANSPORT" = "dual" ]; then
        XHTTP_PORT="8443"
        [ "$PORT" = "8443" ] && XHTTP_PORT="9443"
        {
          echo "{"
          echo "  \"log\": { \"loglevel\": \"warning\", \"access\": \"$XRAY_DIR/access.log\", \"error\": \"$XRAY_DIR/error.log\" },"
          echo "  \"inbounds\": ["
          _inbound_tcp_json "$PORT" "$UUID" "$SNI" "$PRIV_KEY" "$SHORT_ID"
          echo "    ,"
          _inbound_xhttp_json "$XHTTP_PORT" "$UUID" "$SNI" "$PRIV_KEY" "$SHORT_ID" "$XHTTP_PATH"
          echo "  ],"
          echo "  $ROUTING_JSON"
          echo "}"
        } > "$CONFIG_FILE"

        CLIENT_URL_TCP="vless://${UUID}@${SERVER_IP}:${PORT}?security=reality&encryption=none&pbk=${PUB_KEY}&headerType=none&fp=chrome&type=tcp&flow=xtls-rprx-vision&sni=${SNI}&sid=${SHORT_ID}#ETERNA-TCP"
        CLIENT_URL_XHTTP="vless://${UUID}@${SERVER_IP}:${XHTTP_PORT}?security=reality&encryption=none&pbk=${PUB_KEY}&fp=chrome&type=xhttp&path=${ENC_PATH}&mode=auto&sni=${SNI}&sid=${SHORT_ID}#ETERNA-XHTTP"
        printf '%s\n%s\n' "$CLIENT_URL_TCP" "$CLIENT_URL_XHTTP" > "$LINK_FILE"
        _write_client_json "$XRAY_DIR/client-tcp.json" "tcp" "$SERVER_IP" "$PORT" "$UUID" "$PUB_KEY" "$SNI" "$SHORT_ID" "$XHTTP_PATH"
        _write_client_json "$XRAY_DIR/client-xhttp.json" "xhttp" "$SERVER_IP" "$XHTTP_PORT" "$UUID" "$PUB_KEY" "$SNI" "$SHORT_ID" "$XHTTP_PATH"
      elif [ "$TRANSPORT" = "xhttp" ]; then
        {
          echo "{"
          echo "  \"log\": { \"loglevel\": \"warning\", \"access\": \"$XRAY_DIR/access.log\", \"error\": \"$XRAY_DIR/error.log\" },"
          echo "  \"inbounds\": ["
          _inbound_xhttp_json "$PORT" "$UUID" "$SNI" "$PRIV_KEY" "$SHORT_ID" "$XHTTP_PATH"
          echo "  ],"
          echo "  $ROUTING_JSON"
          echo "}"
        } > "$CONFIG_FILE"

        CLIENT_URL="vless://${UUID}@${SERVER_IP}:${PORT}?security=reality&encryption=none&pbk=${PUB_KEY}&fp=chrome&type=xhttp&path=${ENC_PATH}&mode=auto&sni=${SNI}&sid=${SHORT_ID}#ETERNA-XHTTP"
        printf '%s\n' "$CLIENT_URL" > "$LINK_FILE"
        _write_client_json "$XRAY_DIR/client.json" "xhttp" "$SERVER_IP" "$PORT" "$UUID" "$PUB_KEY" "$SNI" "$SHORT_ID" "$XHTTP_PATH"
      else
        {
          echo "{"
          echo "  \"log\": { \"loglevel\": \"warning\", \"access\": \"$XRAY_DIR/access.log\", \"error\": \"$XRAY_DIR/error.log\" },"
          echo "  \"inbounds\": ["
          _inbound_tcp_json "$PORT" "$UUID" "$SNI" "$PRIV_KEY" "$SHORT_ID"
          echo "  ],"
          echo "  $ROUTING_JSON"
          echo "}"
        } > "$CONFIG_FILE"

        CLIENT_URL="vless://${UUID}@${SERVER_IP}:${PORT}?security=reality&encryption=none&pbk=${PUB_KEY}&headerType=none&fp=chrome&type=tcp&flow=xtls-rprx-vision&sni=${SNI}&sid=${SHORT_ID}#ETERNA-TCP"
        printf '%s\n' "$CLIENT_URL" > "$LINK_FILE"
        _write_client_json "$XRAY_DIR/client.json" "tcp" "$SERVER_IP" "$PORT" "$UUID" "$PUB_KEY" "$SNI" "$SHORT_ID" "$XHTTP_PATH"
      fi
      chmod 700 "$XRAY_DIR" 2>/dev/null || true
      chmod 600 "$CONFIG_FILE" "$LINK_FILE" "$XRAY_DIR"/client*.json 2>/dev/null || true

      _open_ufw_port "$PORT"
      [ "$TRANSPORT" = "dual" ] && _open_ufw_port "$XHTTP_PORT"

      _XRAY_STARTED=0
      _start_xray && _XRAY_STARTED=1
      _show_keys_screen "wizard" "$_XRAY_STARTED"
      ;;

    1)
      if _is_running; then
        echo ""
        echo -e "  ${C_YELLOW}Остановка шлюза Xray...${C_RESET}"
        _stop_xray
        sleep 0.5
        echo -e "  ${C_GREEN}✔ Шлюз остановлен.${C_RESET}"
        sleep 1
      else
        if [ ! -f "$CONFIG_FILE" ]; then
          echo ""
          echo -e "  ${C_RED}❌ Конфиг не найден. Запустите мастер (пункт 2).${C_RESET}"
          echo ""
          echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
          echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
          continue
        fi
        echo ""
        echo -e "  ${C_CYAN}Запуск шлюза Xray...${C_RESET}"
        if _start_xray; then
          echo -e "  ${C_GREEN}✔ Шлюз запущен!${C_RESET}"
          sleep 1.5
        else
          echo -e "  ${C_RED}❌ Ошибка при запуске. Проверьте логи (пункт 6).${C_RESET}"
          echo ""
          echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
          echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
        fi
      fi
      ;;

    3)
      _show_keys_screen "menu"
      ;;

    4)
      _print_client_guide
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    5)
      mkdir -p "$XRAY_DIR"
      if [ ! -s "$CONFIG_FILE" ] || [ "$(cat "$CONFIG_FILE" 2>/dev/null | tr -d '[:space:]')" = "{}" ]; then
        TEMPLATE="$HOME/.config/eterna/config/xray/config.json"
        [ -f "$TEMPLATE" ] && sed "s|__XRAY_DIR__|$XRAY_DIR|g" "$TEMPLATE" > "$CONFIG_FILE" && chmod 600 "$CONFIG_FILE"
      fi
      micro "$CONFIG_FILE"
      if _is_running; then
        echo ""
        echo -e -n "Перезапустить Xray для применения правок? ${C_GRAY}[Y/n]:${C_RESET} " && read -e -r _rel
        if [[ -z "$_rel" || "$_rel" =~ ^[YyДд]$ ]]; then
          if _start_xray; then
            echo -e "  ${C_GREEN}✔ Перезапущен.${C_RESET}"
            sleep 1.5
          else
            echo -e "  ${C_RED}❌ Ошибка конфига.${C_RESET}"
            echo ""
            echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
            echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
          fi
        fi
      fi
      ;;

    6)
      clear
      mkdir -p "$XRAY_DIR"
      touch "$XRAY_DIR/access.log" "$XRAY_DIR/error.log"
      if command -v lnav &>/dev/null; then
        lnav "$XRAY_DIR/error.log" "$XRAY_DIR/access.log"
      else
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🪵 ЛОГИ ШЛЮЗА XRAY ${C_RESET}"
        echo ""
        if [ -s "$XRAY_DIR/error.log" ]; then
          echo -e "  ${C_YELLOW}Журнал ошибок:${C_RESET}"
          tail -n 25 "$XRAY_DIR/error.log"
        elif [ -s "$XRAY_DIR/access.log" ]; then
          echo -e "  ${C_GREEN}Последние подключения:${C_RESET}"
          tail -n 25 "$XRAY_DIR/access.log"
        else
          echo -e "  ${C_GRAY}Логи пока пусты.${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;
  esac
done
