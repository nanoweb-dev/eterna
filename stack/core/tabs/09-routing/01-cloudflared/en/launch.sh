#!/bin/bash
# i-menu: combined
# CLOUDFLARED Interactive UI (English)
# Fast HTTPS tunneling via Cloudflare Quick Tunnels

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Reset terminal state helper
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

CF_PID=""
_cleanup() {
  [ -n "$CF_PID" ] && kill "$CF_PID" 2>/dev/null
  _reset_tty
}

trap '_cleanup; exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ☁️ HTTP TUNNEL (CLOUDFLARE) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} cloudflared ${C_RESET} ${C_GRAY}— fast HTTPS tunnel for local web services.${C_RESET}"
  echo ""

  # Status toggle
  _CF_ACTIVE=$(pgrep -x cloudflared | head -n1)
  if [ -n "$_CF_ACTIVE" ]; then
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_GREEN}Active (Running)${C_RESET} ${C_GRAY}(PID: $_CF_ACTIVE)${C_RESET}"
  else
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_YELLOW}Inactive (Stopped)${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Forward port ${C_GRAY}(Enter manually)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Quick launch for Web ${C_GRAY}(Port 80)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Quick launch for Dev ${C_GRAY}(Port 8080)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Edit config"
  if [ -n "$_CF_ACTIVE" ]; then
    echo -e "  ${C_GREEN}5)${C_RESET} Stop active cloudflared tunnels"
  else
    echo -e "  ${C_GRAY}5) Stop tunnels (none active)${C_RESET}"
  fi
  echo -e "  ${C_GRAY}6) Logs${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6) ;;
    *) continue ;;
  esac

  # Lazy installer check
  if ! command -v cloudflared &>/dev/null; then
    _ARCH=$(uname -m)
    [ "$_ARCH" = "aarch64" ] && _ARCH_NAME="arm64" || _ARCH_NAME="amd64"
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "cloudflared" "bin" "cloudflared" \
        "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${_ARCH_NAME}" \
        "-" || { sleep 2; continue; }
    else
      echo -e "  ${C_YELLOW}Installing cloudflared...${C_RESET}"
      mkdir -p "$HOME/.local/bin"
      export PATH="$HOME/.local/bin:$PATH"
      curl -fsSL -o "$HOME/.local/bin/cloudflared" \
        "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${_ARCH_NAME}" || { sleep 2; continue; }
      chmod +x "$HOME/.local/bin/cloudflared"
    fi
  fi

  if [ "$CHOICE" = "4" ]; then
    CF_CONF_DIR="$HOME/.cloudflared"
    mkdir -p "$CF_CONF_DIR"
    if [ ! -f "$CF_CONF_DIR/config.yml" ]; then
      TEMPLATE="$HOME/.config/eterna/config/cloudflared/config.yml"
      [ -f "$TEMPLATE" ] && cp "$TEMPLATE" "$CF_CONF_DIR/config.yml" || touch "$CF_CONF_DIR/config.yml"
    fi
    micro "$CF_CONF_DIR/config.yml"
    continue
  fi

  if [ "$CHOICE" = "5" ]; then
    if [ -n "$_CF_ACTIVE" ]; then
      pkill -x cloudflared 2>/dev/null
      echo ""
      echo -e "  ${C_GREEN}✔ All cloudflared processes stopped.${C_RESET}"
    else
      echo ""
      echo -e "  ${C_YELLOW}No active cloudflared processes.${C_RESET}"
    fi
    sleep 1.5
    continue
  fi

  if [ "$CHOICE" = "6" ]; then
    clear
    mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
    touch "$HOME/.cache/eterna/logs/cloudflared.log" && chmod 600 "$HOME/.cache/eterna/logs/cloudflared.log"
    if command -v lnav &>/dev/null; then
      lnav "$HOME/.cache/eterna/logs"/cloudflared*.log
    else
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} CLOUDFLARED TUNNEL LOGS ${C_RESET}"
      echo ""
      if [ -s "$HOME/.cache/eterna/logs/cloudflared.log" ] || ls "$HOME/.cache/eterna/logs"/cloudflared_*.log &>/dev/null; then
        tail -n 25 "$HOME/.cache/eterna/logs"/cloudflared*.log 2>/dev/null
      else
        echo -e "  ${C_GRAY}Logs are currently empty (tunnels not started yet).${C_RESET}"
      fi
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
    fi
    continue
  fi

  LOCAL_PORT=""
  case "$CHOICE" in
    1)
      echo ""
      echo -e "${C_YELLOW}Enter local port ${C_GRAY}[default: 8080]:${C_RESET}"
      read -e -p "> " LOCAL_PORT
      [ -z "$LOCAL_PORT" ] && LOCAL_PORT="8080"
      [[ "$LOCAL_PORT" == "clear" ]] && continue
      ;;
    2) LOCAL_PORT="80" ;;
    3) LOCAL_PORT="8080" ;;
  esac

  if [[ ! "$LOCAL_PORT" =~ ^[0-9]+$ ]]; then
    echo -e "  ${C_RED}Error: port must be a number.${C_RESET}"
    sleep 2
    continue
  fi

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} CLOUDFLARE TUNNEL (PORT $LOCAL_PORT) ${C_RESET}"
  echo ""
  echo -e "  ${C_CYAN}Starting tunnel and acquiring public URL...${C_RESET}"
  echo ""

  mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
  LOG_FILE="$HOME/.cache/eterna/logs/cloudflared_${LOCAL_PORT}.log"
  : > "$LOG_FILE" && chmod 600 "$LOG_FILE"
  touch "$HOME/.cache/eterna/logs/cloudflared.log" && chmod 600 "$HOME/.cache/eterna/logs/cloudflared.log"
  echo "=== Tunnel port $LOCAL_PORT [$(date '+%Y-%m-%d %H:%M:%S')] ===" >> "$HOME/.cache/eterna/logs/cloudflared.log"
  cloudflared tunnel --url "http://localhost:${LOCAL_PORT}" > "$LOG_FILE" 2>&1 &
  CF_PID=$!

  CF_URL=""
  for _ in {1..25}; do
    kill -0 "$CF_PID" 2>/dev/null || break
    CF_URL=$(grep -o 'https://[-a-zA-Z0-9.]*\.trycloudflare\.com' "$LOG_FILE" 2>/dev/null | head -n1)
    [ -n "$CF_URL" ] && break
    sleep 0.4
  done

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} CLOUDFLARE TUNNEL (PORT $LOCAL_PORT) ${C_RESET}"
  echo ""
  if ! kill -0 "$CF_PID" 2>/dev/null; then
    cat "$LOG_FILE" >> "$HOME/.cache/eterna/logs/cloudflared.log" 2>/dev/null
    CF_PID=""
    echo -e "  ${C_RED}❌ Tunnel exited with an error. Check logs (option 6).${C_RESET}"
    echo ""
    echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
    continue
  fi

  if [ -n "$CF_URL" ]; then
    echo -e "  ${C_GREEN}========================================================${C_RESET}"
    echo -e "  ${C_BOLD}YOUR PUBLIC TUNNEL LINK (HTTPS):${C_RESET}"
    echo -e "  ${C_CYAN_BOLD}$CF_URL${C_RESET}"
    echo -e "  ${C_GREEN}========================================================${C_RESET}"
  else
    echo -e "  ${C_YELLOW}Tunnel started (PID: $CF_PID). Generating link...${C_RESET}"
  fi
  echo ""
  echo -e "  ${C_GRAY}Local port:${C_RESET} localhost:$LOCAL_PORT"
  echo -e "  ${C_GRAY}Status:    ${C_GREEN}Active${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}ℹ Press [Enter] to stop tunnel, or [b] to run in background:${C_RESET}"
  _POST_ACT=""
  read -e -p "> " _POST_ACT
  if [[ "$_POST_ACT" =~ ^[bB]$ ]]; then
    echo ""
    echo -e "  ${C_GREEN}✔ Tunnel kept running in background (PID: $CF_PID).${C_RESET}"
    CF_PID=""
    sleep 1.5
    continue
  fi
  kill "$CF_PID" 2>/dev/null
  cat "$LOG_FILE" >> "$HOME/.cache/eterna/logs/cloudflared.log" 2>/dev/null
  CF_PID=""
  echo ""
  echo -e "  ${C_YELLOW}Tunnel stopped.${C_RESET}"
  sleep 1
done
