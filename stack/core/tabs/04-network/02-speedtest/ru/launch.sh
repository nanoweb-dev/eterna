#!/bin/bash
# i-menu: command
# Speedtest network benchmark — Russian locale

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

_render_speedtest_card() {
  local raw_file="$1"
  awk -v c_gray="$C_GRAY" -v c_bold="$C_BOLD" -v c_green="$C_GREEN" \
      -v c_cyan="$C_CYAN" -v c_yellow="$C_YELLOW" -v c_red="$C_RED" -v c_rst="$C_RESET" '
  function extract(str, re,   s) {
    if (match(str, re)) {
      s = substr(str, RSTART, RLENGTH)
      return s
    }
    return ""
  }
  function bar(val, mx,   n, i, s) {
    if (mx <= 0) mx = 10
    n = int((val / mx) * 10 + 0.5)
    if (n > 10) n = 10
    if (n < 0) n = 0
    s = ""
    for (i = 1; i <= n; i++) s = s "█"
    s = c_green s c_gray
    for (i = n + 1; i <= 10; i++) s = s "░"
    return s c_rst
  }
  /Test Server:/ {
    id = extract($0, "\\[[0-9]+\\]")
    gsub(/[\[\]]/, "", id)
    line = $0
    sub(/.*Test Server: \[[0-9]+\] [0-9.]+km /, "", line)
    if (index(line, " by ") > 0) {
      srv = line; sub(/ by .*/, "", srv)
      isp = line; sub(/.* by /, "", isp)
    } else {
      srv = line; isp = ""
    }
  }
  /Latency:/ && !/Download:/ && !/Upload:/ {
    t = extract($0, "Latency: [0-9.]+ms"); sub(/Latency: /, "", t); sub(/ms/, "", t); if (t != "") lat = sprintf("%.1f", t + 0)
    t = extract($0, "Jitter: [0-9.]+ms");  sub(/Jitter: /, "", t);  sub(/ms/, "", t); if (t != "") jit = sprintf("%.1f", t + 0)
    t = extract($0, "Min: [0-9.]+ms");     sub(/Min: /, "", t);     sub(/ms/, "", t); if (t != "") lmin = sprintf("%.1f", t + 0)
    t = extract($0, "Max: [0-9.]+ms");     sub(/Max: /, "", t);     sub(/ms/, "", t); if (t != "") lmax = sprintf("%.1f", t + 0)
  }
  /Download:/ {
    t = extract($0, "Download: [0-9.]+ [A-Za-z/]+"); sub(/Download: /, "", t); dl = t
    t = extract($0, "Download: [0-9.]+"); sub(/Download: /, "", t); dl_num = t + 0
    t = extract($0, "Used: [0-9.]+MB"); sub(/Used: /, "", t); sub(/MB/, "", t); if (t != "") dl_used = sprintf("%.1f", t + 0)
    t = extract($0, "Latency: [0-9.]+ms"); sub(/Latency: /, "", t); sub(/ms/, "", t); dl_lat = t
  }
  /Upload:/ {
    t = extract($0, "Upload: [0-9.]+ [A-Za-z/]+"); sub(/Upload: /, "", t); ul = t
    t = extract($0, "Upload: [0-9.]+"); sub(/Upload: /, "", t); ul_num = t + 0
    t = extract($0, "Used: [0-9.]+MB"); sub(/Used: /, "", t); sub(/MB/, "", t); if (t != "") ul_used = sprintf("%.1f", t + 0)
    t = extract($0, "Confirmed: [0-9.]+%"); sub(/Confirmed: /, "", t); ul_conf = t
    t = extract($0, "Latency: [0-9.]+ms"); sub(/Latency: /, "", t); sub(/ms/, "", t); ul_lat = t
  }
  /Packet Loss:/ {
    t = extract($0, "Packet Loss: [0-9.]+%"); sub(/Packet Loss: /, "", t); loss = t
    t = extract($0, "Sent: [0-9]+"); sub(/Sent: /, "", t); sent = t
    t = extract($0, "Dup: [0-9]+"); sub(/Dup: /, "", t); dup = t
  }
  END {
    if (dl == "" && ul == "") exit 1
    mx = (dl_num > ul_num ? dl_num : ul_num)
    if (mx < 10) mx = 10
    srv_str = srv
    if (isp != "") srv_str = srv_str " (" isp ")"
    if (length(srv_str) > 42) srv_str = substr(srv_str, 1, 39) "..."
    loss_col = (loss == "0.00%" ? c_green : c_yellow)
    printf "  %sСервер:%s   %s%s%s %s#%s%s\n", c_gray, c_rst, c_bold, srv_str, c_rst, c_gray, id, c_rst
    if (lat != "")
      printf "  %sПинг:%s     %s ms   %s(Jitter %s ms, %s-%s)%s\n", c_gray, c_rst, lat, c_gray, jit, lmin, lmax, c_rst
    if (loss != "")
      printf "  %sПотери:%s   %s%s%s    %s(%s sent, %s dup)%s\n", c_gray, c_rst, loss_col, loss, c_rst, c_gray, sent, dup, c_rst
    printf "\n"
    if (dl != "")
      printf "  %sDownload%s  %s%-11s%s [%s]  %sping %s ms%s\n", c_bold, c_rst, c_cyan, dl, c_rst, bar(dl_num, mx), c_gray, dl_lat, c_rst
    if (ul != "")
      printf "  %sUpload%s    %s%-11s%s [%s]  %sping %s ms%s\n", c_bold, c_rst, c_green, ul, c_rst, bar(ul_num, mx), c_gray, ul_lat, c_rst
    if (dl_used != "" || ul_used != "") {
      conf_str = (ul_conf != "" ? " (" ul_conf ")" : "")
      printf "  %sТрафик:%s   ↓ %s MB   ↑ %s MB%s%s%s\n", c_gray, c_rst, dl_used, ul_used, c_gray, conf_str, c_rst
    }
  }' "$raw_file"
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📶 ТЕСТ СКОРОСТИ (SPEEDTEST) ${C_RESET}"
  echo ""
  # KEEP-LENGTH: LOCAL
  echo -e "  ${C_CODE_BG}${C_CODE_FG} speedtest-go ${C_RESET} ${C_GRAY}— тест скорости канала (Download, Upload, Ping).${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Быстрый тест${C_RESET}"
  echo -e "     ${C_GRAY}Автоматический выбор наилучшего сервера по задержке.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Найти сервер${C_RESET}"
  echo -e "     ${C_GRAY}Отображение списка доступных серверов с их ID.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Ручной тест ${C_GRAY}(По ID сервера)${C_RESET}"
  echo -e "     ${C_GRAY}Тестирование соединения с конкретным выбранным узлом.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c)
      continue
      ;;
    1|2|3)
      ;;
    *)
      continue
      ;;
  esac

  # Lazy install check
  if ! command -v speedtest-go &>/dev/null; then
    _ARCH=$(uname -m)
    [ "$_ARCH" = "aarch64" ] && _ARCH_LABEL="Linux_arm64" || _ARCH_LABEL="Linux_x86_64"
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "speedtest-go" "bin" "speedtest-go" \
        "https://github.com/showwin/speedtest-go/releases/download/v1.8.3/speedtest-go_1.8.3_${_ARCH_LABEL}.tar.gz" \
        "speedtest-go" || { sleep 2; continue; }
    fi
  fi

  CMD=""
  CMD_ARGS=()
  case "$CHOICE" in
    1)
      CMD="speedtest-go"
      ;;
    2)
      CMD="speedtest-go --list"
      CMD_ARGS=("--list")
      ;;
    3)
      echo ""
      echo -e "${C_YELLOW}Введите ID сервера ${C_GRAY}(например: 1234):${C_RESET}"
      SERVER_ID=""
      read -e -p "> " SERVER_ID
      [[ -z "$SERVER_ID" || "$SERVER_ID" == "clear" ]] && continue
      CMD="speedtest-go --server $SERVER_ID"
      CMD_ARGS=("--server" "$SERVER_ID")
      ;;
  esac

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📶 ТЕСТ СКОРОСТИ (SPEEDTEST) ${C_RESET}"
  echo ""
  echo -e "  ${C_CYAN}Запуск: $CMD${C_RESET}"
  echo -e "  ${C_GRAY}ℹ Чтобы остановить, нажмите [Ctrl+C]${C_RESET}"
  echo ""

  if [ "$CHOICE" = "2" ]; then
    speedtest-go "${CMD_ARGS[@]}"
  else
    _st_out=$(mktemp)
    if declare -F run_with_spinner >/dev/null 2>&1; then
      run_with_spinner "Тестирование скорости: пинг, загрузка, отдача (~30-60 сек)..." bash -c '_out="$1"; shift; speedtest-go "$@" > "$_out" 2>&1' _ "$_st_out" "${CMD_ARGS[@]}"
      _st_rc=$?
    else
      speedtest-go "${CMD_ARGS[@]}" > "$_st_out" 2>&1
      _st_rc=$?
    fi
    if [ "$_st_rc" -ne 0 ] || ! _render_speedtest_card "$_st_out"; then
      echo -e "  ${C_RED}❌ Не удалось выполнить тест скорости.${C_RESET}"
      [ -s "$_st_out" ] && tail -n 5 "$_st_out" | sed 's/^/  /'
    fi
    rm -f "$_st_out"
  fi
  _reset_tty

  echo ""
  echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
