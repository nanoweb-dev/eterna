#!/bin/bash
# i-menu: combined
# KUBERNETES / K3S / K9S Interactive UI (English)
# Lightweight Kubernetes cluster management and K9s terminal interface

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

_is_k3s_installed() {
  command -v k3s &>/dev/null || command -v kubectl &>/dev/null
}

_is_k3s_running() {
  systemctl is-active --quiet k3s 2>/dev/null || pgrep -x k3s >/dev/null 2>&1
}

_ensure_k9s() {
  if ! command -v k9s &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "k9s" "bin" "k9s"
    fi
    if ! command -v k9s &>/dev/null; then
      echo -e "  ${C_CYAN}Downloading k9s to ~/.local/bin...${C_RESET}"
      mkdir -p "$HOME/.local/bin"
      local _k9s_arch="amd64"
      case "$(uname -m)" in aarch64|arm64) _k9s_arch="arm64" ;; esac
      curl -fsSL "https://github.com/derailed/k9s/releases/download/v0.51.0/k9s_Linux_${_k9s_arch}.tar.gz" | tar -xz -C "$HOME/.local/bin" k9s 2>/dev/null
      chmod +x "$HOME/.local/bin/k9s" 2>/dev/null
    fi
  fi
}

_setup_kubeconfig() {
  local k3s_conf="/etc/rancher/k3s/k3s.yaml"
  local user_conf="$HOME/.kube/config"

  if [ -f "$k3s_conf" ]; then
    [ ! -d "$HOME/.kube" ] && mkdir -p "$HOME/.kube" && chmod 700 "$HOME/.kube"
    if [ ! -f "$user_conf" ] || sudo test "$k3s_conf" -nt "$user_conf" 2>/dev/null; then
      if [ -r "$k3s_conf" ]; then
        install -m 600 "$k3s_conf" "$user_conf" 2>/dev/null
      else
        echo -e "  ${C_GRAY}Copying kubeconfig to ~/.kube/config...${C_RESET}"
        sudo install -m 600 -o "$(id -u)" -g "$(id -g)" "$k3s_conf" "$user_conf" 2>/dev/null
      fi
    fi
    [ -f "$user_conf" ] && export KUBECONFIG="$user_conf"
  elif [ -f "$user_conf" ]; then
    export KUBECONFIG="$user_conf"
  fi
}

_setup_k9s_config() {
  local k9s_dir="$HOME/.config/k9s"
  local k9s_conf="$k9s_dir/config.yaml"
  mkdir -p "$k9s_dir"
  if [ -f "$k9s_conf" ]; then
    sed -i -E '/thresholds:/,/memory:/ s/(warn|critical): [0-9]+/\1: 100/g' "$k9s_conf" 2>/dev/null
  fi
}

_open_k3s_logs() {
  if ! command -v lnav &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lnav" "bin" "lnav" || { sleep 2; return; }
    fi
  fi
  clear
  echo -e "  ${C_GRAY}Collecting K3s logs for lnav...${C_RESET}"
  journalctl -u k3s -n 1000 --no-pager > /tmp/k3s.log 2>/dev/null || sudo journalctl -u k3s -n 1000 --no-pager > /tmp/k3s.log 2>/dev/null
  if [ -s "/tmp/k3s.log" ]; then
    lnav -q -I "$HOME/.config/eterna/config/lnav" /tmp/k3s.log 2>/dev/null || lnav /tmp/k3s.log
    _reset_tty
  else
    echo ""
    echo -e "  ${C_YELLOW}K3s service logs are currently empty.${C_RESET}"
    echo ""
    echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
  fi
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ☸️ KUBERNETES (K3S / K9S) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} k3s / k9s ${C_RESET} ${C_GRAY}— K3s cluster / K9s — pod TUI monitor.${C_RESET}"
  echo ""

  # Status toggle
  if _is_k3s_installed; then
    if _is_k3s_running; then
      echo -e "  ${C_GRAY}Status:${C_RESET} ${C_GREEN}Active (Running)${C_RESET}"
    else
      echo -e "  ${C_GRAY}Status:${C_RESET} ${C_YELLOW}Inactive (Stopped)${C_RESET}"
    fi
  else
    echo -e "  ${C_GRAY}Status:${C_RESET} ${C_YELLOW}Not installed on system${C_RESET}"
  fi
  echo ""

  if _is_k3s_installed; then
    echo -e "${C_YELLOW}Select action:${C_RESET}"
    echo -e "  ${C_GREEN}1)${C_RESET} Launch K9s"
    # NOTE: Keep "Cluster logs" verbatim for clarity.
    if _is_k3s_running; then
      echo -e "  ${C_GREEN}2)${C_RESET} Restart K3s service          ${C_GRAY}(systemctl restart k3s)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} Stop K3s service             ${C_GRAY}(disable daemon)${C_RESET}"
      echo -e "  ${C_GRAY}4) Cluster logs                 (journalctl -u k3s)${C_RESET}"
    else
      echo -e "  ${C_GREEN}2)${C_RESET} Start K3s service            ${C_GRAY}(enable daemon)${C_RESET}"
      echo -e "  ${C_GRAY}3) Cluster logs                 (journalctl -u k3s)${C_RESET}"
    fi
  else
    echo -e "${C_YELLOW}Select action:${C_RESET}"
    echo -e "  ${C_GREEN}1)${C_RESET} Install K3s & K9s            ${C_GRAY}(script get.k3s.io)${C_RESET}"
    echo -e "  ${C_GREEN}2)${C_RESET} Check system resources       ${C_GRAY}(RAM, CPU, systemd)${C_RESET}"
  fi
  echo ""

  echo -e "  ${C_GRAY}Mouse: click pods, tabs, menus, scroll${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Navigation${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Enter resource / containers${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Filter / search${C_RESET}"
  echo -e "  ${C_GRAY}[:]                 — Command line (:pods, :nodes, :svc)${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+A]            — Resource aliases${C_RESET}"
  echo -e "  ${C_GRAY}[l]                 — Logs of selected pod${C_RESET}"
  echo -e "  ${C_GRAY}[s]                 — Shell inside container${C_RESET}"
  echo -e "  ${C_GRAY}[d]                 — Delete selected pod${C_RESET}"
  echo -e "  ${C_GRAY}[0]                 — All namespaces${C_RESET}"
  echo -e "  ${C_GRAY}[?]                 — Help (all commands)${C_RESET}"
  echo -e "  ${C_GRAY}[Esc]               — Back / clear filter${C_RESET}"
  echo -e "  ${C_GRAY}[:q]                — Quit${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4) ;;
    *) continue ;;
  esac

  if _is_k3s_installed; then
    case "$CHOICE" in
      1)
        _ensure_k9s
        _setup_kubeconfig
        _setup_k9s_config
        TERM=xterm-256color k9s
        _reset_tty
        ;;

      2)
        echo ""
        if _is_k3s_running; then
          echo -e "  ${C_YELLOW}Restarting K3s service...${C_RESET}"
          sudo systemctl restart k3s
          echo -e "  ${C_GREEN}Command completed.${C_RESET}"
        else
          echo -e "  ${C_CYAN}Starting K3s service...${C_RESET}"
          sudo systemctl start k3s
          echo -e "  ${C_GREEN}✔ K3s service started.${C_RESET}"
        fi
        sleep 1.5
        ;;

      3)
        if _is_k3s_running; then
          echo ""
          echo -e "  ${C_YELLOW}Stopping K3s service...${C_RESET}"
          sudo systemctl stop k3s
          echo -e "  ${C_GREEN}K3s service stopped.${C_RESET}"
          sleep 1.5
        else
          _open_k3s_logs
        fi
        ;;

      4)
        if _is_k3s_running; then
          _open_k3s_logs
        fi
        ;;
    esac
  else
    case "$CHOICE" in
      1)
        clear
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} INSTALL K3S AND K9S ${C_RESET}"
        echo ""
        echo -e "  ${C_YELLOW}Official K3s installation script will be executed (get.k3s.io)${C_RESET}"
        echo -e "  ${C_GRAY}Requires systemd and root access.${C_RESET}"
        echo ""
        CONFIRM=""
        read -e -p "Start installation? [Y/n]: " CONFIRM
        CONFIRM="${CONFIRM:-y}"
        if [[ "$CONFIRM" =~ ^[yY] ]]; then
          echo ""
          curl -sfL https://get.k3s.io | sudo sh -
          echo ""
          _ensure_k9s
          _setup_kubeconfig
          echo -e "  ${C_GREEN_BOLD}✔ Installation of K3s and K9s completed!${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
        ;;

      2)
        echo ""
        if command -v k3s &>/dev/null; then
          echo -e "  ${C_GREEN}✔ k3s found:${C_RESET} $(k3s --version | head -n1)"
        else
          echo -e "  ${C_YELLOW}k3s not found.${C_RESET}"
        fi
        if command -v k9s &>/dev/null; then
          echo -e "  ${C_GREEN}✔ k9s found:${C_RESET} $(k9s version -s 2>/dev/null | head -n1)"
        else
          echo -e "  ${C_YELLOW}k9s not found.${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
        ;;
    esac
  fi
done
