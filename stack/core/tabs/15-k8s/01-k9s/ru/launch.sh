#!/bin/bash
# i-menu: combined
# Kubernetes cluster manager — Russian locale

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
      echo -e "  ${C_CYAN}Загрузка k9s в ~/.local/bin...${C_RESET}"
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
        echo -e "  ${C_GRAY}Копирование kubeconfig в ~/.kube/config...${C_RESET}"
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
  echo -e "  ${C_GRAY}Сбор логов K3s для lnav...${C_RESET}"
  journalctl -u k3s -n 1000 --no-pager > /tmp/k3s.log 2>/dev/null || sudo journalctl -u k3s -n 1000 --no-pager > /tmp/k3s.log 2>/dev/null
  if [ -s "/tmp/k3s.log" ]; then
    lnav -q -I "$HOME/.config/eterna/config/lnav" /tmp/k3s.log 2>/dev/null || lnav /tmp/k3s.log
    _reset_tty
  else
    echo ""
    echo -e "  ${C_YELLOW}Логи службы K3s пока пусты.${C_RESET}"
    echo ""
    echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
  fi
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ☸️ KUBERNETES (K3S / K9S) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} k3s / k9s ${C_RESET} ${C_GRAY}— K3s-кластер / K9s — TUI-монитор подов.${C_RESET}"
  echo ""

  # Status toggle
  if _is_k3s_installed; then
    if _is_k3s_running; then
      echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_GREEN}Активен (Включен)${C_RESET}"
    else
      echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_YELLOW}Неактивен (Остановлен)${C_RESET}"
    fi
  else
    echo -e "  ${C_GRAY}Статус:${C_RESET} ${C_YELLOW}Не установлен в системе${C_RESET}"
  fi
  echo ""

  if _is_k3s_installed; then
    echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
    echo -e "  ${C_GREEN}1)${C_RESET} Запуск K9s"
    # NOTE: Keep "Cluster logs" verbatim for clarity.
    if _is_k3s_running; then
      echo -e "  ${C_GREEN}2)${C_RESET} Перезапустить службу K3s     ${C_GRAY}(systemctl restart k3s)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} Остановить службу K3s        ${C_GRAY}(отключить демон)${C_RESET}"
      echo -e "  ${C_GRAY}4) Логи кластера                (journalctl -u k3s)${C_RESET}"
    else
      echo -e "  ${C_GREEN}2)${C_RESET} Запустить службу K3s         ${C_GRAY}(включить демон)${C_RESET}"
      echo -e "  ${C_GRAY}3) Логи кластера                (journalctl -u k3s)${C_RESET}"
    fi
  else
    echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
    echo -e "  ${C_GREEN}1)${C_RESET} Установка K3s и K9s          ${C_GRAY}(скрипт get.k3s.io)${C_RESET}"
    echo -e "  ${C_GREEN}2)${C_RESET} Проверить системные ресурсы  ${C_GRAY}(RAM, CPU, systemd)${C_RESET}"
  fi
  echo ""

  echo -e "  ${C_GRAY}Мышь: клик по подам, вкладкам, меню, скролл${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Войти в ресурс / контейнеры${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Фильтр / поиск${C_RESET}"
  echo -e "  ${C_GRAY}[:]                 — Командная строка (:pods, :nodes, :svc)${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+A]            — Алиасы ресурсов${C_RESET}"
  echo -e "  ${C_GRAY}[l]                 — Логи выбранного пода${C_RESET}"
  echo -e "  ${C_GRAY}[s]                 — Shell в контейнере${C_RESET}"
  echo -e "  ${C_GRAY}[d]                 — Удалить выбранный под${C_RESET}"
  echo -e "  ${C_GRAY}[0]                 — Все пространства имён (namespace)${C_RESET}"
  echo -e "  ${C_GRAY}[?]                 — Справка (все команды)${C_RESET}"
  echo -e "  ${C_GRAY}[Esc]               — Назад / сбросить фильтр${C_RESET}"
  echo -e "  ${C_GRAY}[:q]                — Выход${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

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
          echo -e "  ${C_YELLOW}Перезапуск службы K3s...${C_RESET}"
          sudo systemctl restart k3s
          echo -e "  ${C_GREEN}Команда выполнена.${C_RESET}"
        else
          echo -e "  ${C_CYAN}Запуск службы K3s...${C_RESET}"
          sudo systemctl start k3s
          echo -e "  ${C_GREEN}✔ Служба K3s запущена.${C_RESET}"
        fi
        sleep 1.5
        ;;

      3)
        if _is_k3s_running; then
          echo ""
          echo -e "  ${C_YELLOW}Остановка службы K3s...${C_RESET}"
          sudo systemctl stop k3s
          echo -e "  ${C_GREEN}Служба K3s остановлена.${C_RESET}"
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
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} УСТАНОВКА K3S И K9S ${C_RESET}"
        echo ""
        echo -e "  ${C_YELLOW}Будет запущен официальный скрипт установки K3s (get.k3s.io)${C_RESET}"
        echo -e "  ${C_GRAY}Для работы требуется systemd и root-доступ.${C_RESET}"
        echo ""
        CONFIRM=""
        read -e -p "Начать установку? [Y/n]: " CONFIRM
        CONFIRM="${CONFIRM:-y}"
        if [[ "$CONFIRM" =~ ^[yYдД] ]]; then
          echo ""
          curl -sfL https://get.k3s.io | sudo sh -
          echo ""
          _ensure_k9s
          _setup_kubeconfig
          echo -e "  ${C_GREEN_BOLD}✔ Установка K3s и K9s завершена!${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
        ;;

      2)
        echo ""
        if command -v k3s &>/dev/null; then
          echo -e "  ${C_GREEN}✔ k3s найден:${C_RESET} $(k3s --version | head -n1)"
        else
          echo -e "  ${C_YELLOW}k3s не найден.${C_RESET}"
        fi
        if command -v k9s &>/dev/null; then
          echo -e "  ${C_GREEN}✔ k9s найден:${C_RESET} $(k9s version -s 2>/dev/null | head -n1)"
        else
          echo -e "  ${C_YELLOW}k9s не найден.${C_RESET}"
        fi
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
        ;;
    esac
  fi
done
