#!/bin/bash
# i-menu: combined
# BORE Interactive UI (English)
# Fast TCP tunneling via bore.pub for SSH, DBs, and raw sockets

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

BORE_CONF_DIR="$HOME/.config/bore"
BORE_CONF="$BORE_CONF_DIR/bore.conf"

_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

BORE_PID=""
_cleanup() {
  [ -n "$BORE_PID" ] && kill "$BORE_PID" 2>/dev/null
  _reset_tty
}

trap '_cleanup; exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔌 TCP TUNNEL (BORE) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} bore ${C_RESET} ${C_GRAY}— expose TCP ports (SSH, DB) via bore.pub gateway.${C_RESET}"
  echo ""

  # Status toggle
  _BORE_ACTIVE=$(pgrep -x bore | head -n1)
  _BORE_SRV=$(pgrep -f "bore server" | head -n1)
  if [ -n "$_BORE_SRV" ]; then
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_GREEN}Active (Relay Server)${C_RESET} ${C_GRAY}(PID: $_BORE_SRV)${C_RESET}"
  elif [ -n "$_BORE_ACTIVE" ]; then
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_GREEN}Active (Running)${C_RESET} ${C_GRAY}(PID: $_BORE_ACTIVE)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_YELLOW}Inactive (Stopped)${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Select an action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Forward SSH ${C_GRAY}(port 22)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Forward PostgreSQL ${C_GRAY}(port 5432)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Forward MySQL / MariaDB ${C_GRAY}(port 3306)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Forward custom port ${C_GRAY}(enter manually)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Start own bore server ${C_GRAY}(port 7835, requires public IP)${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Edit config"
  if [ -n "$_BORE_ACTIVE" ]; then
    echo -e "  ${C_GREEN}7)${C_RESET} Stop active bore processes"
  else
    echo -e "  ${C_GRAY}7) Stop bore processes (none active)${C_RESET}"
  fi
  echo -e "  ${C_GRAY}8) Logs${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6|7|8) ;;
    *) continue ;;
  esac

  # Lazy installer check
  if ! command -v bore &>/dev/null; then
    _ARCH=$(uname -m)
    [ "$_ARCH" = "aarch64" ] && _ARCH_NAME="aarch64" || _ARCH_NAME="x86_64"
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "bore" "bin" "bore" \
        "https://github.com/ekzhang/bore/releases/download/v0.6.0/bore-v0.6.0-${_ARCH_NAME}-unknown-linux-musl.tar.gz" \
        "bore" || { sleep 2; continue; }
    else
      echo -e "  ${C_YELLOW}Installing bore...${C_RESET}"
      mkdir -p "$HOME/.local/bin" /tmp/bore_dl && cd /tmp/bore_dl || { sleep 2; continue; }
      export PATH="$HOME/.local/bin:$PATH"
      curl -fsSL -o bore.tar.gz "https://github.com/ekzhang/bore/releases/download/v0.6.0/bore-v0.6.0-${_ARCH_NAME}-unknown-linux-musl.tar.gz" \
        && tar -xzf bore.tar.gz && mv bore "$HOME/.local/bin/bore" \
        && chmod +x "$HOME/.local/bin/bore" || { cd - >/dev/null 2>&1; sleep 2; continue; }
      cd - >/dev/null
    fi
  fi

  if [ "$CHOICE" = "5" ]; then
    clear
    echo ""
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🛰️ OWN BORE SERVER (PORT 7835) ${C_RESET}"
    echo ""
    _NODE_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") print $(i+1)}' | head -n1)
    if [ -z "$_NODE_IP" ] || [[ "$_NODE_IP" =~ ^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.) ]]; then
      echo -e "  ${C_YELLOW}⚠ Local IP (${_NODE_IP:-unknown}) looks private / behind NAT.${C_RESET}"
      echo -e "  ${C_GRAY}  Hosting a bore server only works on a VDS/node with a public IP.${C_RESET}"
      echo ""
      _CONT_SRV=""
      read -e -p "Start anyway? [y/N]: " _CONT_SRV
      [[ ! "$_CONT_SRV" =~ ^[Yy]$ ]] && continue
    else
      echo -e "  ${C_GRAY}Node public IP:${C_RESET} ${C_CYAN}${_NODE_IP}${C_RESET}"
    fi
    _DEF_SEC=$(openssl rand -hex 12 2>/dev/null || tr -dc 'a-zA-Z0-9' </dev/urandom | head -c 20)
    echo ""
    _SRV_SEC=""
    read -e -p "Connection secret [auto: ${_DEF_SEC}]: " _SRV_SEC
    _SRV_SEC="${_SRV_SEC:-$_DEF_SEC}"

    if command -v ufw &>/dev/null && sudo -n ufw status 2>/dev/null | grep -q "Status: active"; then
      sudo -n ufw allow 7835/tcp >/dev/null 2>&1 || true
    fi
    mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
    _SRV_LOG="$HOME/.cache/eterna/logs/bore_server.log"
    pkill -f "bore server" 2>/dev/null || true
    sleep 0.2
    nohup bore server --secret "$_SRV_SEC" > "$_SRV_LOG" 2>&1 &
    sleep 0.6
    _NEW_SRV=$(pgrep -f "bore server" | head -n1)
    echo ""
    if [ -n "$_NEW_SRV" ]; then
      echo -e "  ${C_GREEN}✔ Own bore server running in background (PID: $_NEW_SRV, port 7835/tcp).${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}On your homelab/client, set in config (option 6):${C_RESET}"
      echo -e "  ${C_CYAN}BORE_SERVER=\"${_NODE_IP:-<THIS_SERVER_IP>}\"${C_RESET}"
      echo -e "  ${C_CYAN}BORE_SECRET=\"${_SRV_SEC}\"${C_RESET}"
    else
      echo -e "  ${C_RED}❌ Failed to start bore server.${C_RESET}"
      tail -n 5 "$_SRV_LOG" 2>/dev/null
    fi
    echo ""
    echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
    continue
  fi

  if [ "$CHOICE" = "6" ]; then
    mkdir -p "$BORE_CONF_DIR"
    if [ ! -f "$BORE_CONF" ]; then
      TEMPLATE="$HOME/.config/eterna/config/bore/bore.conf"
      if [ -f "$TEMPLATE" ]; then
        cp "$TEMPLATE" "$BORE_CONF"
      else
        cat << 'EOF' > "$BORE_CONF"
# Bore tunnel configuration
BORE_SERVER="bore.pub"
BORE_SECRET=""
EOF
      fi
    fi
    chmod 600 "$BORE_CONF" 2>/dev/null || true
    micro "$BORE_CONF"
    continue
  fi

  if [ "$CHOICE" = "7" ]; then
    if [ -n "$_BORE_ACTIVE" ]; then
      pkill -x bore 2>/dev/null
      echo ""
      echo -e "  ${C_GREEN}✔ All bore processes stopped.${C_RESET}"
    else
      echo ""
      echo -e "  ${C_YELLOW}No active bore processes.${C_RESET}"
    fi
    sleep 1.5
    continue
  fi

  if [ "$CHOICE" = "8" ]; then
    clear
    mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
    touch "$HOME/.cache/eterna/logs/bore.log" && chmod 600 "$HOME/.cache/eterna/logs/bore.log"
    if command -v lnav &>/dev/null; then
      lnav "$HOME/.cache/eterna/logs"/bore*.log
    else
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} BORE TUNNEL LOGS ${C_RESET}"
      echo ""
      if [ -s "$HOME/.cache/eterna/logs/bore.log" ] || ls "$HOME/.cache/eterna/logs"/bore_*.log &>/dev/null; then
        tail -n 25 "$HOME/.cache/eterna/logs"/bore*.log 2>/dev/null
      else
        echo -e "  ${C_GRAY}Logs are currently empty (tunnels not started yet).${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
    fi
    continue
  fi

  LOCAL_PORT=""
  SERVICE_NAME="Custom Port"
  case "$CHOICE" in
    1) LOCAL_PORT="22"; SERVICE_NAME="SSH" ;;
    2) LOCAL_PORT="5432"; SERVICE_NAME="PostgreSQL" ;;
    3) LOCAL_PORT="3306"; SERVICE_NAME="MySQL" ;;
    4)
      echo ""
      echo -e "${C_YELLOW}Enter local TCP port to forward:${C_RESET}"
      read -e -p "> " LOCAL_PORT
      [[ -z "$LOCAL_PORT" || "$LOCAL_PORT" == "clear" ]] && continue
      ;;
  esac

  if [[ ! "$LOCAL_PORT" =~ ^[0-9]+$ ]]; then
    echo -e "  ${C_RED}Error: port must be a number.${C_RESET}"
    sleep 2
    continue
  fi

  BORE_SERVER="bore.pub"
  BORE_SECRET=""
  [ -f "$BORE_CONF" ] && source "$BORE_CONF"
  BORE_SERVER="${BORE_SERVER:-bore.pub}"

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} BORE TCP TUNNEL ($SERVICE_NAME: $LOCAL_PORT) ${C_RESET}"
  echo ""
  echo -e "  ${C_CYAN}Connecting to $BORE_SERVER and acquiring remote port...${C_RESET}"
  echo ""

  mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
  LOG_FILE="$HOME/.cache/eterna/logs/bore_${LOCAL_PORT}.log"
  : > "$LOG_FILE" && chmod 600 "$LOG_FILE"
  touch "$HOME/.cache/eterna/logs/bore.log" && chmod 600 "$HOME/.cache/eterna/logs/bore.log"
  echo "=== Bore $SERVICE_NAME ($LOCAL_PORT) [$(date '+%Y-%m-%d %H:%M:%S')] ===" >> "$HOME/.cache/eterna/logs/bore.log"
  if [ -n "$BORE_SECRET" ]; then
    bore local "$LOCAL_PORT" --to "$BORE_SERVER" --secret "$BORE_SECRET" > "$LOG_FILE" 2>&1 &
  else
    bore local "$LOCAL_PORT" --to "$BORE_SERVER" > "$LOG_FILE" 2>&1 &
  fi
  BORE_PID=$!

  REMOTE_PORT=""
  for _ in {1..25}; do
    kill -0 "$BORE_PID" 2>/dev/null || break
    REMOTE_PORT=$(grep -oE "$BORE_SERVER:[0-9]+" "$LOG_FILE" 2>/dev/null | cut -d: -f2 | head -n1)
    [ -z "$REMOTE_PORT" ] && REMOTE_PORT=$(grep -oE 'bore.pub:[0-9]+' "$LOG_FILE" 2>/dev/null | cut -d: -f2 | head -n1)
    [ -n "$REMOTE_PORT" ] && break
    sleep 0.4
  done

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} BORE TCP TUNNEL ($SERVICE_NAME: $LOCAL_PORT) ${C_RESET}"
  echo ""
  if ! kill -0 "$BORE_PID" 2>/dev/null; then
    cat "$LOG_FILE" >> "$HOME/.cache/eterna/logs/bore.log" 2>/dev/null
    BORE_PID=""
    echo -e "  ${C_RED}❌ Tunnel exited with an error:${C_RESET}"
    echo ""
    tail -n 5 "$LOG_FILE" 2>/dev/null | sed 's/^/    /'
    if grep -qiE 'timed out|could not connect|Connection refused' "$LOG_FILE" 2>/dev/null; then
      echo ""
      echo -e "  ${C_YELLOW}ℹ Gateway ${BORE_SERVER}:7835 is not responding (overloaded or port closed).${C_RESET}"
      echo -e "  ${C_GRAY}  Set your own bore server in option 6 (or host one on a VDS via option 5).${C_RESET}"
    fi
    echo ""
    echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
    continue
  fi

  if [ -n "$REMOTE_PORT" ]; then
    echo -e "  ${C_GREEN}========================================================${C_RESET}"
    echo -e "  ${C_BOLD}YOUR TUNNEL IS ACTIVE:${C_RESET}"
    echo -e "  ${C_CYAN_BOLD}Host:${C_RESET} $BORE_SERVER  |  ${C_CYAN_BOLD}Remote port:${C_RESET} ${C_GREEN_BOLD}$REMOTE_PORT${C_RESET}"
    if [ "$LOCAL_PORT" = "22" ]; then
      echo -e "  ${C_BOLD}SSH command:${C_RESET} ssh -p $REMOTE_PORT $(whoami)@$BORE_SERVER"
    fi
    echo -e "  ${C_GREEN}========================================================${C_RESET}"
  else
    echo -e "  ${C_YELLOW}Tunnel started (PID: $BORE_PID). Waiting for $BORE_SERVER...${C_RESET}"
  fi
  echo ""
  echo -e "  ${C_GRAY}Local service:${C_RESET} localhost:$LOCAL_PORT ($SERVICE_NAME)"
  echo -e "  ${C_GRAY}Status:       ${C_GREEN}Connected${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}ℹ Press [Enter] to stop tunnel, or [b] to run in background:${C_RESET}"
  _POST_ACT=""
  read -e -p "> " _POST_ACT
  if [[ "$_POST_ACT" =~ ^[bB]$ ]]; then
    echo ""
    echo -e "  ${C_GREEN}✔ Tunnel kept running in background (PID: $BORE_PID).${C_RESET}"
    BORE_PID=""
    sleep 1.5
    continue
  fi
  kill "$BORE_PID" 2>/dev/null
  cat "$LOG_FILE" >> "$HOME/.cache/eterna/logs/bore.log" 2>/dev/null
  BORE_PID=""
  echo ""
  echo -e "  ${C_YELLOW}Tunnel stopped.${C_RESET}"
  sleep 1
done
