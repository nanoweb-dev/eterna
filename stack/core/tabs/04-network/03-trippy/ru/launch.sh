#!/bin/bash
# i-menu: command
# Trippy network path analyzer — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Reset terminal state helper
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗺️ ТРАССИРОВКА СЕТИ (TRIPPY) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} trippy ${C_RESET} ${C_GRAY}— трассировка сети, визуальный путь сетевых пакетов.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Трассировка хоста ${C_GRAY}(Стандартный ICMP)${C_RESET}"
  echo -e "     ${C_GRAY}Поиск узких мест и потерь пакетов до сайта или IP.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} TCP-трассировка ${C_GRAY}(Веб-порт 443)${C_RESET}"
  echo -e "     ${C_GRAY}Проверка пути через HTTPS, когда обычный ping закрыт.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Тестовый маршрут ${C_GRAY}(1.1.1.1 и 8.8.8.8)${C_RESET}"
  echo -e "     ${C_GRAY}Мгновенный запуск: сравнение двух магистралей и карта мира.${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} UDP-трассировка ${C_GRAY}(Классика Unix)${C_RESET}"
  echo -e "     ${C_GRAY}Альтернативный сетевой маршрут через UDP-датаграммы.${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[d]                 — Детали узла${C_RESET}"
  echo -e "  ${C_GRAY}[c]                 — График${C_RESET}"
  echo -e "  ${C_GRAY}[m]                 — Карта мира${C_RESET}"
  echo -e "  ${C_GRAY}[b] / [i]           — Хост + IP / Только IP${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+f]            — Пауза${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+r]            — Сброс замера${C_RESET}"
  echo -e "  ${C_GRAY}[s]                 — Настройки${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Выход${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c)
      continue
      ;;
    1|2|3|4)
      ;;
    *)
      continue
      ;;
  esac

  # Lazy install check
  if ! command -v trip &>/dev/null; then
    _ARCH=$(uname -m)
    [ "$_ARCH" = "aarch64" ] && _ARCH_LABEL="aarch64" || _ARCH_LABEL="x86_64"
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "trip" "bin" "trippy" \
        "https://github.com/fujiapple852/trippy/releases/download/0.13.0/trippy-0.13.0-${_ARCH_LABEL}-unknown-linux-musl.tar.gz" \
        "trippy-0.13.0-${_ARCH_LABEL}-unknown-linux-musl/trip" || { sleep 2; continue; }
    fi
  fi

  # GeoIP database support for interactive world map (Map view [m])
  _GEOIP_DIR="$HOME/.config/eterna/config/trippy"
  MMDB_FILE="$_GEOIP_DIR/dbip-city-lite.mmdb"
  # Auto-download official DB-IP City Lite (CC-BY-4.0) on demand if missing
  if [ ! -f "$MMDB_FILE" ]; then
    mkdir -p "$_GEOIP_DIR" 2>/dev/null
    SPINNER_FILE="$HOME/.config/eterna/config/themes/default/spinners.sh"
    [ -f "$SPINNER_FILE" ] && source "$SPINNER_FILE"
    _fetch_geoip() {
      local _ym _ym_prev _u
      _ym=$(date +%Y-%m)
      _ym_prev=$(date -d "last month" +%Y-%m 2>/dev/null || printf '%s' "$_ym")
      for _u in \
        "https://download.db-ip.com/free/dbip-city-lite-${_ym}.mmdb.gz" \
        "https://download.db-ip.com/free/dbip-city-lite-${_ym_prev}.mmdb.gz"; do
        if timeout 90 curl -fsSL "$_u" -o "${MMDB_FILE}.gz.tmp" 2>/dev/null \
           && gunzip -c "${MMDB_FILE}.gz.tmp" > "${MMDB_FILE}.tmp" 2>/dev/null \
           && [ -s "${MMDB_FILE}.tmp" ]; then
          mv -f "${MMDB_FILE}.tmp" "$MMDB_FILE"
          rm -f "${MMDB_FILE}.gz.tmp" "${MMDB_FILE}.tmp"
          return 0
        fi
      done
      rm -f "${MMDB_FILE}.gz.tmp" "${MMDB_FILE}.tmp"
      return 1
    }
    if declare -f run_with_spinner &>/dev/null; then
      run_with_spinner "Загрузка базы GeoIP (DB-IP Lite)..." _fetch_geoip
    else
      _fetch_geoip
    fi
  fi
  TRIP_BIN="$(command -v trip)"

  CMD=""
  CMD_ARGS=()
  [ -f "$MMDB_FILE" ] && CMD_ARGS+=(-G "$MMDB_FILE")
  CMD_ARGS+=(-a both)
  case "$CHOICE" in
    1)
      echo ""
      echo -e "${C_YELLOW}Введите адрес ${C_GRAY}(или несколько через пробел):${C_RESET}"
      TARGET=""
      read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="sudo trip -a both $TARGET"
      read -ra _targets <<< "$TARGET"
      CMD_ARGS+=("${_targets[@]}")
      ;;
    2)
      echo ""
      echo -e "${C_YELLOW}Введите адрес для TCP-трассировки ${C_GRAY}(например: google.com):${C_RESET}"
      TARGET=""
      read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="sudo trip -a both -p tcp -P 443 $TARGET"
      CMD_ARGS+=(-p tcp -P 443 "$TARGET")
      ;;
    3)
      CMD="sudo trip -a both 1.1.1.1 8.8.8.8"
      CMD_ARGS+=(1.1.1.1 8.8.8.8)
      ;;
    4)
      echo ""
      echo -e "${C_YELLOW}Введите адрес для UDP-трассировки ${C_GRAY}(например: google.com):${C_RESET}"
      TARGET=""
      read -e -p "> " TARGET
      [[ -z "$TARGET" || "$TARGET" == "clear" ]] && continue
      CMD="sudo trip -a both -p udp $TARGET"
      CMD_ARGS+=(-p udp "$TARGET")
      ;;
  esac

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗺️ ТРАССИРОВКА СЕТИ (TRIPPY) ${C_RESET}"
  echo ""
  echo -e "  ${C_CYAN}Запуск: $CMD${C_RESET}"
  echo -e "  ${C_GRAY}ℹ Для выхода из трассировки нажмите [q] или [Ctrl+C]${C_RESET}"
  echo ""
  sleep 1

  sudo "$TRIP_BIN" "${CMD_ARGS[@]}"
  _reset_tty
done
