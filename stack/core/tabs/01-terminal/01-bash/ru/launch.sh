#!/bin/bash
# i-menu: combined
# Node access profile and SSH baseline hardening — Russian locale

export PATH="$PATH:/usr/local/sbin:/usr/sbin:/sbin"

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

_reset_tty() {
  [ -t 0 ] && stty sane iutf8 2>/dev/null || true
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

# Read password from terminal displaying '*' for each character
_read_password_stars() {
  local prompt="$1" out_var="$2"
  local pass="" ch=""
  printf '%s' "$prompt"
  while IFS= read -r -s -n1 ch; do
    if [ -z "$ch" ]; then
      break
    elif [[ "$ch" == $'\x7f' || "$ch" == $'\x08' ]]; then
      if [ -n "$pass" ]; then
        pass="${pass%?}"
        printf '\b \b'
      fi
    else
      pass+="$ch"
      printf '*'
    fi
  done
  printf '\n'
  printf -v "$out_var" '%s' "$pass"
}

trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

# Execute privileged commands cleanly on Debian/Ubuntu with or without sudo
_priv() {
  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    "$@"
  elif command -v sudo &>/dev/null; then
    sudo "$@"
  else
    echo -e "  ${C_RED}❌ Пакет sudo не установлен. Выполните пункт 1.${C_RESET}"
    return 1
  fi
}

# Non-interactive privileged read check for status/audit tables
_priv_ro() {
  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    "$@"
  elif command -v sudo &>/dev/null; then
    sudo -n "$@"
  else
    return 1
  fi
}

# Helper: retrieve active SSH parameter from sshd_config.d or main sshd_config
get_ssh_param() {
  local param="$1"
  local val=""
  if [ -d "/etc/ssh/sshd_config.d" ]; then
    for cfg in /etc/ssh/sshd_config.d/*.conf; do
      [ -f "$cfg" ] || continue
      val=$(grep -i -E "^[[:space:]]*${param}[[:space:]]+" "$cfg" 2>/dev/null | awk '{print $2}' | head -n1)
      [ -n "$val" ] && { echo "$val"; return 0; }
    done
  fi
  val=$(grep -i -E "^[[:space:]]*${param}[[:space:]]+" /etc/ssh/sshd_config 2>/dev/null | awk '{print $2}' | head -n1)
  echo "$val"
}

# Helper: reliably set or update SSH parameter in sshd_config and drop-ins
set_ssh_param() {
  local param="$1"
  local val="$2"
  local main_cfg="/etc/ssh/sshd_config"

  if [ -f "$main_cfg" ]; then
    if grep -q -i -E "^[#[:space:]]*${param}[[:space:]]+" "$main_cfg" 2>/dev/null; then
      _priv sed -i -E "s/^[#[:space:]]*${param}[[:space:]]+.*/${param} ${val}/I" "$main_cfg" 2>/dev/null || true
    else
      echo "${param} ${val}" | _priv tee -a "$main_cfg" >/dev/null 2>&1 || true
    fi
  fi

  if [ -d "/etc/ssh/sshd_config.d" ]; then
    for cfg in /etc/ssh/sshd_config.d/*.conf; do
      [ -f "$cfg" ] || continue
      if grep -q -i -E "^[#[:space:]]*${param}[[:space:]]+" "$cfg" 2>/dev/null; then
        _priv sed -i -E "s/^[#[:space:]]*${param}[[:space:]]+.*/${param} ${val}/I" "$cfg" 2>/dev/null || true
      fi
    done
  fi
}

# Helper: check active SSH port accounting for systemd socket activation
get_active_ssh_port() {
  local port=""
  if [ -d "/etc/systemd/system/ssh.socket.d" ]; then
    for scfg in /etc/systemd/system/ssh.socket.d/*.conf; do
      [ -f "$scfg" ] || continue
      port=$(grep -i -E "^[[:space:]]*ListenStream=[0-9]+" "$scfg" 2>/dev/null | sed -E 's/.*=([0-9]+)/\1/' | tail -n1)
      [ -n "$port" ] && break
    done
  fi
  if [ -z "$port" ]; then
    port=$(get_ssh_param "Port")
  fi
  [ -z "$port" ] && port="22"
  echo "$port"
}

# Helper: retrieve node primary IP address
get_node_ip() {
  local ip=""
  ip=$(ip -4 addr show scope global 2>/dev/null | awk '/inet /{print $2}' | cut -d/ -f1 | head -n1)
  if [ -z "$ip" ]; then
    ip=$(hostname -I 2>/dev/null | awk '{print $1}')
  fi
  if [ -z "$ip" ]; then
    ip="<IP-ноды>"
  fi
  echo "$ip"
}

# Helper: pick first non-root sudo/wheel user for test-login hints
_get_sudo_user() {
  local fallback="${1:-<user>}"
  for _su in $(awk -F: '$3 >= 1000 && $3 < 60000 && $1 != "nobody" {print $1}' /etc/passwd 2>/dev/null); do
    if groups "$_su" 2>/dev/null | grep -qE "(sudo|wheel)"; then
      echo "$_su"
      return 0
    fi
  done
  echo "$fallback"
}

# Helper: determine unattended-upgrades mode (disabled | safe | full | unsupported)
get_unattended_mode() {
  command -v apt-get &>/dev/null || { echo "unsupported"; return; }

  local is_on=0
  if [ -f "/etc/apt/apt.conf.d/20auto-upgrades" ]; then
    grep -q -E '^[[:space:]]*APT::Periodic::Unattended-Upgrade[[:space:]]+"1"' /etc/apt/apt.conf.d/20auto-upgrades 2>/dev/null && is_on=1
  fi
  if [ "$is_on" -eq 0 ]; then
    for f in /etc/apt/apt.conf.d/*; do
      [ -f "$f" ] || continue
      if grep -q -E '^[[:space:]]*APT::Periodic::Unattended-Upgrade[[:space:]]+"1"' "$f" 2>/dev/null; then
        is_on=1
        break
      fi
    done
  fi

  if [ "$is_on" -eq 0 ]; then
    echo "disabled"
    return
  fi

  if [ -f "/etc/apt/apt.conf.d/50unattended-upgrades-eterna" ]; then
    echo "safe"
    return
  fi

  if grep -q -E 'Unattended-Upgrade::Automatic-Reboot[[:space:]]+"false"' /etc/apt/apt.conf.d/* 2>/dev/null; then
    echo "safe"
    return
  fi

  echo "full"
}

# CRITICAL: Keep exact "(Опасно)" / "(Danger)" status labels verbatim; never replace with "Риск" / "Risk".
# Collect live status values and signature to skip redundant redraws when idle
_collect_status() {
  HAS_SUDO_BIN=0
  HAS_CURL_BIN=0
  command -v sudo &>/dev/null && HAS_SUDO_BIN=1
  command -v curl &>/dev/null && HAS_CURL_BIN=1

  CUR_PASS=$(get_ssh_param "PasswordAuthentication")
  if [ "$CUR_PASS" = "no" ]; then
    ST_PASS="${C_GREEN}[ Запрещен ]${C_RESET}"
  else
    ST_PASS="${C_RED}[ Разрешен (Опасно) ]${C_RESET}"
  fi

  CUR_ROOT=$(get_ssh_param "PermitRootLogin")
  if [ "$CUR_ROOT" = "no" ] || [ "$CUR_ROOT" = "prohibit-password" ]; then
    ST_ROOT="${C_GREEN}[ Запрещен/По ключу ]${C_RESET}"
  else
    ST_ROOT="${C_RED}[ Разрешен (Опасно) ]${C_RESET}"
  fi

  CUR_PORT=$(get_active_ssh_port)
  if [ "$CUR_PORT" = "22" ]; then
    ST_PORT="${C_YELLOW}[ 22 (Стандартный) ]${C_RESET}"
  else
    ST_PORT="${C_GREEN}[ $CUR_PORT (Кастомный) ]${C_RESET}"
  fi

  AUTH_KEYS="$HOME/.ssh/authorized_keys"
  KEY_COUNT=0
  if [ -f "$AUTH_KEYS" ]; then
    KEY_COUNT=$(grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$AUTH_KEYS" 2>/dev/null || true)
    [[ "$KEY_COUNT" =~ ^[0-9]+$ ]] || KEY_COUNT=0
  fi
  if [ "$KEY_COUNT" -eq 0 ]; then
    for u_home in /home/*; do
      [ "$u_home" = "/home/eterna-ai" ] && continue
      [ -d "$u_home/.ssh" ] || continue
      if [ -f "$u_home/.ssh/authorized_keys" ]; then
        k_c=$(grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$u_home/.ssh/authorized_keys" 2>/dev/null || true)
        [[ "$k_c" =~ ^[0-9]+$ ]] && KEY_COUNT=$((KEY_COUNT + k_c))
      fi
    done
  fi

  HAS_SUDO_USER=0
  HAS_SUDO_KEY=0
  while IFS=: read -r _u _ _uid _ _ _uhome _; do
    [[ "$_uid" =~ ^[0-9]+$ ]] && [ "$_uid" -ge 1000 ] && [ "$_uid" -lt 60000 ] && [ "$_u" != "nobody" ] || continue
    if groups "$_u" 2>/dev/null | grep -qE "(sudo|wheel)"; then
      HAS_SUDO_USER=1
      if [ -s "$_uhome/.ssh/authorized_keys" ]; then
        _ukc=$(grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$_uhome/.ssh/authorized_keys" 2>/dev/null || true)
        [[ "$_ukc" =~ ^[0-9]+$ ]] && [ "$_ukc" -gt 0 ] && HAS_SUDO_KEY=1
      fi
    fi
  done < /etc/passwd

  if [ "$KEY_COUNT" -eq 1 ]; then
    ST_KEYS="${C_GREEN}[ Активен (1 шт.) ]${C_RESET}"
  elif [ "$KEY_COUNT" -gt 1 ]; then
    ST_KEYS="${C_GREEN}[ Активны ($KEY_COUNT шт.) ]${C_RESET}"
  else
    ST_KEYS="${C_RED}[ Не найдены (Опасно) ]${C_RESET}"
  fi

  UPD_MODE=$(get_unattended_mode)
  case "$UPD_MODE" in
    safe)
      ST_UPD="${C_GREEN}[ Только важные (Без перезагрузки) ]${C_RESET}"
      ;;
    full)
      ST_UPD="${C_RED}[ Автоматические (Риск перезагрузки) ]${C_RESET}"
      ;;
    disabled)
      ST_UPD="${C_RED}[ Отключены (Ручные) ]${C_RESET}"
      ;;
    *)
      ST_UPD="${C_GRAY}[ Не поддерживается ]${C_RESET}"
      ;;
  esac

  AI_EXISTS=0
  AI_TIER="none"
  AI_KEYS=0
  if id eterna-ai &>/dev/null; then
    AI_EXISTS=1
    if [ -f /etc/sudoers.d/eterna-ai-admin ] || id -Gn eterna-ai 2>/dev/null | grep -qE '(^|[[:space:]])(sudo|wheel)([[:space:]]|$)'; then
      AI_TIER="Admin"
    elif [ -f /etc/sudoers.d/eterna-ai-guided ] || [ -f /etc/sudoers.d/eterna-ai ]; then
      AI_TIER="Guided"
    else
      AI_TIER="Read-Only"
    fi
    if [ -f /home/eterna-ai/.ssh/authorized_keys ]; then
      AI_KEYS=$(grep -cE '^(ssh-|ecdsa-|sk-ssh-)' /home/eterna-ai/.ssh/authorized_keys 2>/dev/null || true)
      [[ "$AI_KEYS" =~ ^[0-9]+$ ]] || AI_KEYS=0
    fi
  fi

  STATUS_SIG="${HAS_SUDO_BIN}:${HAS_CURL_BIN}:${HAS_SUDO_USER}:${HAS_SUDO_KEY}:${KEY_COUNT}:${CUR_ROOT}:${CUR_PASS}:${CUR_PORT}:${UPD_MODE}:${AI_EXISTS}:${AI_TIER}:${AI_KEYS}"
}

[ -n "$TMUX_PANE" ] && tmux set-option -p -t "$TMUX_PANE" @custom_pane_title " ТЕРМИНАЛ (BASH) " 2>/dev/null || true

while true; do
  _reset_tty
  _collect_status
  LAST_SIG="$STATUS_SIG"

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 СТАРТОВАЯ НАСТРОЙКА ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} sudo / openssh ${C_RESET} ${C_GRAY}— пошаговый мастер базовой защиты ноды (CIS/Debian baseline).${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Текущий статус:${C_RESET}"
  echo -e "    ${C_GRAY}• Ключи:      ${C_RESET}$ST_KEYS"
  echo -e "    ${C_GRAY}• Root:       ${C_RESET}$ST_ROOT"
  echo -e "    ${C_GRAY}• Пароли:     ${C_RESET}$ST_PASS"
  echo -e "    ${C_GRAY}• Порт SSH:   ${C_RESET}$ST_PORT"
  echo -e "    ${C_GRAY}• Обновления: ${C_RESET}$ST_UPD"
  echo ""
  echo -e "  ${C_GRAY}ℹ Статус обновляется каждые 10 сек.${C_RESET}"
  echo ""
  
  echo -e "${C_YELLOW}1. ПОДГОТОВКА ДОСТУПА:${C_RESET}"
  if [ "$HAS_SUDO_BIN" -eq 1 ] && [ "$HAS_CURL_BIN" -eq 1 ]; then
    echo -e "  ${C_GRAY}1) Базовые пакеты (sudo, curl)    [установлено]${C_RESET}"
  else
    echo -e "  ${C_GREEN}1)${C_RESET} Установить sudo и curl"
  fi
  if [ "$HAS_SUDO_USER" -eq 1 ]; then
    echo -e "  ${C_GRAY}2) Создать sudo-пользователя      [настроен]${C_RESET}"
  else
    echo -e "  ${C_GREEN}2)${C_RESET} Создать sudo-пользователя"
  fi
  if { [ "$HAS_SUDO_USER" -eq 1 ] && [ "$HAS_SUDO_KEY" -eq 1 ]; } || { [ "$HAS_SUDO_USER" -eq 0 ] && [ "$KEY_COUNT" -gt 0 ]; }; then
    echo -e "  ${C_GRAY}3) Добавить SSH-ключ              [добавлен]${C_RESET}"
  else
    echo -e "  ${C_GREEN}3)${C_RESET} Добавить SSH-ключ"
  fi
  echo -e "  ${C_GREEN}4)${C_RESET} Проверить доступ и ключи"
  echo ""
  echo -e "${C_YELLOW}2. БАЗОВАЯ ЗАЩИТА SSH:${C_RESET}"
  if [ "$CUR_ROOT" = "no" ]; then
    echo -e "  ${C_GRAY}5) Запретить вход root            [отключён]${C_RESET}"
  elif [ "$CUR_ROOT" = "prohibit-password" ]; then
    echo -e "  ${C_GRAY}5) Запретить вход root            [по ключу]${C_RESET}"
  else
    echo -e "  ${C_GREEN}5)${C_RESET} Запретить вход root"
  fi
  if [ "$CUR_PASS" = "no" ]; then
    echo -e "  ${C_GRAY}6) Отключить вход по паролю       [отключён]${C_RESET}"
  else
    echo -e "  ${C_GREEN}6)${C_RESET} Отключить вход по паролю"
  fi
  if [ "$CUR_PORT" != "22" ]; then
    echo -e "  ${C_GRAY}7) Сменить порт SSH               [порт $CUR_PORT]${C_RESET}"
  else
    echo -e "  ${C_GREEN}7)${C_RESET} Сменить порт SSH"
  fi
  echo -e "  ${C_GREEN}8)${C_RESET} Проверить и перезапустить SSH"
  echo ""
  echo -e "${C_YELLOW}3. СИСТЕМНАЯ БЕЗОПАСНОСТЬ (APT):${C_RESET}"
  if [ "$UPD_MODE" = "safe" ]; then
    echo -e "  ${C_GRAY}9) Автообновления безопасности    [включены]${C_RESET}"
  else
    echo -e "  ${C_GREEN}9)${C_RESET} Автообновления безопасности"
  fi
  echo ""
  echo -e "${C_YELLOW}4. ИНСТРУМЕНТЫ:${C_RESET}"
  echo -e "  ${C_GREEN}10)${C_RESET} Создать SSH-ключ ${C_GRAY}(для GitHub и бэкапов)${C_RESET}"
  echo -e "  ${C_GREEN}11)${C_RESET} Журнал входов SSH"
  if [ "$AI_EXISTS" -eq 1 ]; then
    _ai_c="${C_GRAY}"
    [ "$AI_TIER" = "Admin" ] && _ai_c="${C_RED}"
    echo -e "  ${C_GREEN}12)${C_RESET} Доступ для AI-агента          ${_ai_c}[${AI_TIER}]${C_RESET}"
  else
    echo -e "  ${C_GREEN}12)${C_RESET} Доступ для AI-агента          ${C_GRAY}[выключен]${C_RESET}"
  fi
  echo ""
  echo -e "  ${C_GRAY}0) Терминал (Bash) (для возврата: 'menu')${C_RESET}"
  echo ""

  # Idle status poll every 10s; switches to full readline input on first keypress
  CHOICE=""
  _first_ch=""
  printf "Ваш выбор: "
  while true; do
    if IFS= read -rsn1 -t 10 _first_ch; then
      if [ -z "$_first_ch" ]; then
        echo ""
        CHOICE=""
        break
      elif [ "$_first_ch" = $'\x7f' ] || [ "$_first_ch" = $'\b' ]; then
        continue
      elif [ "$_first_ch" = $'\e' ]; then
        read -rsn4 -t 0.05 _ || true
        continue
      else
        printf "\r\033[K"
        read -e -p "Ваш выбор: " -i "$_first_ch" -r CHOICE
        break
      fi
    else
      _collect_status
      if [ "$STATUS_SIG" != "$LAST_SIG" ]; then
        CHOICE="__REFRESH__"
        break
      fi
    fi
  done

  [ "$CHOICE" = "__REFRESH__" ] && continue

  case "$CHOICE" in
    clear|c) continue ;;
    0|q|Q)
      clear
      echo -e "${C_GREEN}Удачной работы!${C_RESET}"
      echo -e "${C_GRAY}Для возврата в меню введите: 'menu'${C_RESET}"
      echo ""
      break
      ;;
    1)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📦 БАЗОВЫЕ ПАКЕТЫ (SUDO / CURL) ${C_RESET}"
      echo ""
      if [ "$HAS_SUDO_BIN" -eq 1 ] && [ "$HAS_CURL_BIN" -eq 1 ]; then
        echo -e "  ${C_GREEN}✔ Пакеты sudo и curl уже установлены.${C_RESET}"
        echo ""
        read -e -p "  Обновить и переустановить (apt install)? [y/N]: " -r REINSTALL_BASE
        [[ "$REINSTALL_BASE" != "y" && "$REINSTALL_BASE" != "Y" ]] && continue
        echo ""
      fi

      if command -v apt-get &>/dev/null; then
        _apt_cmd="apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y sudo curl"
        echo -e "  ${C_CYAN}Выполнение: apt update && apt install -y sudo curl${C_RESET}"
        echo ""
        if [ "${EUID:-$(id -u)}" -eq 0 ]; then
          bash -c "$_apt_cmd"
        elif command -v sudo &>/dev/null; then
          sudo bash -c "$_apt_cmd"
        else
          echo -e "  ${C_GRAY}ℹ sudo отсутствует — потребуется пароль root для su.${C_RESET}"
          su -c "$_apt_cmd"
        fi
      elif command -v pacman &>/dev/null; then
        _priv pacman -Sy --noconfirm --needed sudo curl
      elif command -v dnf &>/dev/null; then
        _priv dnf install -y sudo curl
      elif command -v zypper &>/dev/null; then
        _priv zypper install -y sudo curl
      else
        echo -e "  ${C_RED}❌ Поддерживаемый пакетный менеджер не найден.${C_RESET}"
      fi

      echo ""
      if command -v sudo &>/dev/null && command -v curl &>/dev/null; then
        echo -e "  ${C_GREEN}✔ Базовые пакеты готовы: sudo, curl.${C_RESET}"
      else
        echo -e "  ${C_RED}❌ Не удалось установить sudo и/или curl.${C_RESET}"
      fi
      ;;
    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ➕ СОЗДАНИЕ ПОЛЬЗОВАТЕЛЯ С SUDO ${C_RESET}"
      echo ""
      if [ "$USER" != "root" ] && id -Gn "$USER" 2>/dev/null | grep -qE "(sudo|wheel)"; then
        echo -e "  ${C_GREEN}✔ Вы уже авторизованы как sudo-пользователь (${C_BOLD}$USER${C_RESET}${C_GREEN}).${C_RESET}"
        echo -e "  ${C_GRAY}Создание дополнительного пользователя опционально (например, 'admin' или 'deployer').${C_RESET}"
        echo ""
        read -e -p "  Создать еще одного пользователя? [y/N]: " -r CREATE_EXTRA
        [[ "$CREATE_EXTRA" != "y" && "$CREATE_EXTRA" != "Y" ]] && continue
        echo ""
      fi
      echo -e "  ${C_GRAY}ℹ Любое имя (admin, ops, atlas, своё — уникальное безопаснее).${C_RESET}"
      echo ""
      read -e -p "  Имя нового пользователя [по умолчанию: admin]: " -r NEW_USER
      NEW_USER="${NEW_USER:-admin}"
      if [[ ! "$NEW_USER" =~ ^[a-z_][a-z0-9_-]{0,31}$ ]]; then
        echo ""
        echo -e "  ${C_RED}❌ Ошибка: Некорректное имя пользователя (допустимы a-z, 0-9, _, -).${C_RESET}"
      elif id "$NEW_USER" &>/dev/null; then
        echo ""
        echo -e "  ${C_YELLOW}⚠️ Пользователь '$NEW_USER' уже существует в системе.${C_RESET}"
        if groups "$NEW_USER" 2>/dev/null | grep -qE "(sudo|wheel)"; then
          echo -e "  ${C_GREEN}✔ Пользователь уже состоит в группе администраторов (sudo/wheel).${C_RESET}"
        else
          read -e -p "  Добавить '$NEW_USER' в группу sudo? [Y/n]: " -r ADD_SUDO
          if [[ "$ADD_SUDO" != "n" && "$ADD_SUDO" != "N" ]]; then
            SUDO_GRP="sudo"
            if ! grep -q "^sudo:" /etc/group 2>/dev/null && grep -q "^wheel:" /etc/group 2>/dev/null; then
              SUDO_GRP="wheel"
            fi
            _priv usermod -aG "$SUDO_GRP" "$NEW_USER" 2>/dev/null
            echo -e "  ${C_GREEN}✔ Пользователь '$NEW_USER' добавлен в группу $SUDO_GRP.${C_RESET}"
          fi
        fi
      else
        SUDO_GRP="sudo"
        if ! grep -q "^sudo:" /etc/group 2>/dev/null && grep -q "^wheel:" /etc/group 2>/dev/null; then
          SUDO_GRP="wheel"
        fi
        USER_CREATED=0
        _GRP_ARGS=()
        if getent group "$NEW_USER" >/dev/null 2>&1; then
          _GRP_ARGS=(-g "$NEW_USER")
        fi
        if _priv useradd -m -s /bin/bash "${_GRP_ARGS[@]}" "$NEW_USER" && _priv usermod -aG "$SUDO_GRP" "$NEW_USER"; then
          USER_CREATED=1
        fi

        if [ "$USER_CREATED" -eq 1 ]; then
          echo ""
          echo -e "  ${C_GREEN}✔ Пользователь '$NEW_USER' создан и добавлен в группу $SUDO_GRP.${C_RESET}"
          echo ""
          echo -e "  ${C_GRAY}Пароль для '$NEW_USER' (нужен для sudo):${C_RESET}"
          echo -e "  ${C_GREEN}1)${C_RESET} Сгенерировать DiceWare ${C_GRAY}(по умолчанию)${C_RESET}"
          echo -e "  ${C_GREEN}2)${C_RESET} Ввести вручную"
          echo -e "  ${C_GRAY}3) Пропустить (без пароля, sudo не работает — только для NOPASSWD)${C_RESET}"
          echo ""
          while true; do
            read -e -p "  Ваш выбор [1-3]: " -r PASS_MODE
            PASS_MODE="${PASS_MODE:-1}"
            case "$PASS_MODE" in
              1|2|3) break ;;
              *) echo -e "  ${C_GRAY}Введите 1, 2 или 3.${C_RESET}" ;;
            esac
          done
          if [ "$PASS_MODE" = "3" ]; then
            echo -e "  ${C_YELLOW}⚠️ Без пароля команды sudo не сработают (если не настроен NOPASSWD).${C_RESET}"
          else
            if [ "$PASS_MODE" = "1" ] && [ -f "$HOME/.config/eterna/config/auth/auth.sh" ]; then
              DICE_PASS=$(bash -c 'source "$HOME/.config/eterna/config/auth/auth.sh" >/dev/null 2>&1 && auth_generate')
              if [ -n "$DICE_PASS" ] && printf '%s:%s\n' "$NEW_USER" "$DICE_PASS" | _priv chpasswd 2>/dev/null; then
                echo ""
                echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
                echo ""
                echo -e "  ${C_VIOLET}🔑${C_RESET} Пароль для ${C_BOLD}${NEW_USER}${C_RESET}"
                echo ""
                echo -e "    ${C_GRAY}Username:${C_RESET}    ${C_BOLD}${NEW_USER}${C_RESET}"
                echo -e "    ${C_GRAY}Passphrase:${C_RESET}  ${C_CYAN}${C_BOLD}${DICE_PASS}${C_RESET}"
                echo ""
                echo -e "  ${C_GRAY}🛡️ DiceWare: 4 слова (~52 бит энтропии). Надёжно и стойко.${C_RESET}"
                echo -e "  ${C_YELLOW}⚠️ Запишите пароль (повторно не показывается).${C_RESET} ${C_GRAY}Смена: ${C_CYAN}passwd ${NEW_USER}${C_RESET}"
              else
                echo -e "  ${C_YELLOW}⚠️ Не удалось применить DiceWare, введите вручную:${C_RESET}"
                PASS_MODE="2"
              fi
            fi
            if [ "$PASS_MODE" != "1" ] || [ ! -f "$HOME/.config/eterna/config/auth/auth.sh" ]; then
              echo ""
              echo -e "  ${C_GRAY}ℹ Пароль скрыт звёздочками (*).${C_RESET}"
              echo ""
              _read_password_stars "  Введите пароль: " P1
              _read_password_stars "  Повторите пароль: " P2
              if [ -z "$P1" ]; then
                echo -e "  ${C_RED}❌ Пароль не может быть пустым.${C_RESET}"
              elif [ "$P1" != "$P2" ]; then
                echo -e "  ${C_RED}❌ Пароли не совпадают.${C_RESET}"
              elif printf '%s:%s\n' "$NEW_USER" "$P1" | _priv chpasswd 2>/dev/null; then
                echo -e "  ${C_GREEN}✔ Пароль для '$NEW_USER' установлен.${C_RESET}"
              else
                echo -e "  ${C_RED}❌ Не удалось установить пароль.${C_RESET}"
              fi
              unset P1 P2
            fi
          fi

          # Smart Key Migration: copy provider/root keys to the new sudo user
          CURRENT_AUTH="$HOME/.ssh/authorized_keys"
          KEYS_COPIED=0
          if [ -s "$CURRENT_AUTH" ]; then
            echo ""
            read -e -p "  Скопировать активные SSH-ключи в профиль '$NEW_USER'? [Y/n]: " -r COPY_KEYS
            if [[ "$COPY_KEYS" != "n" && "$COPY_KEYS" != "N" ]]; then
              # GUARD: Resolve home directory via NSS instead of eval to prevent shell expansion
              NEW_HOME=$(getent passwd "$NEW_USER" 2>/dev/null | cut -d: -f6)
              if [ -n "$NEW_HOME" ]; then
                _priv mkdir -p "$NEW_HOME/.ssh"
                _priv cp "$CURRENT_AUTH" "$NEW_HOME/.ssh/authorized_keys"
                _priv chown -R "$NEW_USER:$NEW_USER" "$NEW_HOME/.ssh"
                _priv chmod 700 "$NEW_HOME/.ssh"
                _priv chmod 600 "$NEW_HOME/.ssh/authorized_keys"
                KEYS_COPIED=1
                echo -e "  ${C_GREEN}✔ SSH-ключи скопированы в $NEW_HOME/.ssh/authorized_keys${C_RESET}"
              fi
            fi
          fi
          echo ""
          echo -e "  ${C_GREEN}✔ Пользователь '$NEW_USER' готов к работе.${C_RESET}"
          echo ""
          if [ "$KEYS_COPIED" -eq 1 ]; then
            echo -e "  ${C_YELLOW}ℹ Ключи провайдера перенесены — сразу проверьте вход (пункт 4).${C_RESET}"
          else
            echo -e "  ${C_YELLOW}ℹ Следующий шаг: добавьте SSH-ключ (пункт 3).${C_RESET}"
          fi
        else
          echo ""
          echo -e "  ${C_RED}❌ Ошибка при создании пользователя '$NEW_USER'.${C_RESET}"
        fi
      fi
      ;;
    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📥 ДОБАВЛЕНИЕ ПУБЛИЧНОГО КЛЮЧА ДЛЯ ВХОДА ${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}ℹ На локальной машине (один ключ подходит для всех нод):${C_RESET}"
      echo -e "    ${C_GRAY}Прочитать (если уже есть):${C_RESET} ${C_CYAN}cat ~/.ssh/id_ed25519.pub${C_RESET}"
      echo -e "    ${C_GRAY}Создать:${C_RESET}                   ${C_CYAN}ssh-keygen -t ed25519${C_RESET}"
      echo ""
      TARGET_USER="$USER"
      if [ "$USER" = "root" ]; then
        REAL_USERS=$(awk -F: '$3 >= 1000 && $3 < 60000 && $1 != "nobody" {print $1}' /etc/passwd | tr '\n' ' ' | sed 's/ $//')
        DEFAULT_USER="${REAL_USERS%% *}"
        DEFAULT_USER="${DEFAULT_USER:-root}"
        TARGET_USER="$DEFAULT_USER"
        PROFILES_CSV="root${REAL_USERS:+, ${REAL_USERS// /, }}"
        echo -e "  ${C_GRAY}Доступные профили: ${C_BOLD}${PROFILES_CSV}${C_RESET}"
        read -e -p "  Для какого пользователя добавить ключ? [по умолчанию: $DEFAULT_USER]: " -r INPUT_USER
        if [ -n "$INPUT_USER" ]; then
          if id "$INPUT_USER" &>/dev/null; then
            TARGET_USER="$INPUT_USER"
          else
            echo ""
            echo -e "  ${C_RED}❌ Пользователь '$INPUT_USER' не найден.${C_RESET}"
            echo -e "  ${C_GRAY}ℹ Сначала создайте его в пункте [2] (Создать sudo-пользователя).${C_RESET}"
            TARGET_USER=""
          fi
        fi
      fi
      if [ -n "$TARGET_USER" ]; then
      # GUARD: Resolve home directory via NSS instead of eval to prevent shell expansion
      TARGET_HOME=$(getent passwd "$TARGET_USER" 2>/dev/null | cut -d: -f6)
      TARGET_HOME="${TARGET_HOME:-$HOME}"
      TARGET_AUTH="$TARGET_HOME/.ssh/authorized_keys"
      _priv mkdir -p "$TARGET_HOME/.ssh" && _priv chmod 700 "$TARGET_HOME/.ssh"
      _priv touch "$TARGET_AUTH" && _priv chmod 600 "$TARGET_AUTH"
      _priv chown -R "$TARGET_USER:$TARGET_USER" "$TARGET_HOME/.ssh" 2>/dev/null || true

      echo ""
      echo -e "  ${C_GRAY}Целевой профиль:${C_RESET} ${C_BOLD}$TARGET_USER ($TARGET_AUTH)${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}Выберите способ добавления:${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} Вставить ключ с локальной машины"
      echo -e "  ${C_GREEN}2)${C_RESET} Импорт из файла .pub на ноде ${C_GRAY}(~/.ssh/id_ed25519.pub)${C_RESET}"
      echo ""
      read -e -p "  Ваш выбор [1/2]: " -r KEY_ADD_CHOICE

      case "$KEY_ADD_CHOICE" in
        1)
          echo ""
          echo -e "  ${C_YELLOW}Вставьте строку публичного ключа ${C_GRAY}(ssh-ed25519 AAAA...)${C_YELLOW} и нажмите Enter:${C_RESET}"
          echo -e "  ${C_GRAY}ℹ Вставка из буфера ПК: ${C_GREEN}Ctrl + Shift + V${C_GRAY} (или ${C_GREEN}Shift + ПКМ${C_GRAY}).${C_RESET}"
          read -e -p "> " -r PUBKEY_STR
          PUBKEY_STR=$(echo "$PUBKEY_STR" | xargs)
          if [[ "$PUBKEY_STR" =~ ^(ssh-|ecdsa-|sk-) ]]; then
            if _priv grep -qF "$PUBKEY_STR" "$TARGET_AUTH" 2>/dev/null; then
              echo ""
              echo -e "  ${C_YELLOW}ℹ Этот ключ уже присутствует в $TARGET_AUTH.${C_RESET}"
            else
              [ -s "$TARGET_AUTH" ] && [ -n "$(_priv tail -c1 "$TARGET_AUTH" 2>/dev/null)" ] && echo "" | _priv tee -a "$TARGET_AUTH" >/dev/null
              echo "$PUBKEY_STR" | _priv tee -a "$TARGET_AUTH" >/dev/null
              _priv chown "$TARGET_USER:$TARGET_USER" "$TARGET_AUTH" 2>/dev/null || true
              echo ""
              echo -e "  ${C_GREEN}✔ Публичный ключ добавлен.${C_RESET}"
              echo ""
              echo -e "  ${C_YELLOW}ℹ Следующий шаг: проверьте доступ (пункт 4) до блокировки паролей.${C_RESET}"
            fi
          else
            echo ""
            echo -e "  ${C_RED}❌ Ошибка: Введенная строка не похожа на валидный SSH-ключ.${C_RESET}"
          fi
          ;;
        2)
          echo ""
          read -e -p "  Путь к файлу .pub [по умолчанию: ~/.ssh/id_ed25519.pub]: " -r PUB_FILE
          PUB_FILE="${PUB_FILE:-~/.ssh/id_ed25519.pub}"
          PUB_FILE="${PUB_FILE/#\~/$HOME}"
          if [ -f "$PUB_FILE" ]; then
            FILE_KEY=$(cat "$PUB_FILE" | xargs)
            if [[ "$FILE_KEY" =~ ^(ssh-|ecdsa-|sk-) ]]; then
              if _priv grep -qF "$FILE_KEY" "$TARGET_AUTH" 2>/dev/null; then
                echo ""
                echo -e "  ${C_YELLOW}ℹ Ключ из '$PUB_FILE' уже присутствует в $TARGET_AUTH.${C_RESET}"
              else
                [ -s "$TARGET_AUTH" ] && [ -n "$(_priv tail -c1 "$TARGET_AUTH" 2>/dev/null)" ] && echo "" | _priv tee -a "$TARGET_AUTH" >/dev/null
                echo "$FILE_KEY" | _priv tee -a "$TARGET_AUTH" >/dev/null
                _priv chown "$TARGET_USER:$TARGET_USER" "$TARGET_AUTH" 2>/dev/null || true
                echo ""
                echo -e "  ${C_GREEN}✔ Публичный ключ из '$PUB_FILE' добавлен.${C_RESET}"
                echo ""
                echo -e "  ${C_YELLOW}ℹ Следующий шаг: проверьте доступ (пункт 4) до блокировки паролей.${C_RESET}"
              fi
            else
              echo ""
              echo -e "  ${C_RED}❌ Ошибка: Файл '$PUB_FILE' не содержит валидного SSH-ключа.${C_RESET}"
            fi
          else
            echo ""
            echo -e "  ${C_RED}❌ Ошибка: Файл '$PUB_FILE' не найден.${C_RESET}"
          fi
          ;;
        *) continue ;;
      esac
      fi
      ;;
    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 👥 ПРОВЕРКА ДОСТУПА И ПОЛЬЗОВАТЕЛИ СИСТЕМЫ ${C_RESET}"
      echo ""
      NODE_IP=$(get_node_ip)
      ACTIVE_PORT=$(get_active_ssh_port)

      echo -e "  ${C_GRAY}Параметры ноды:${C_RESET} IP: ${C_BOLD}$NODE_IP${C_RESET} | Порт SSH: ${C_BOLD}$ACTIVE_PORT${C_RESET}"
      echo ""

      {
        printf "  ${C_BOLD}%s\t%s\t%s\t%s\t%s${C_RESET}\n" "ПОЛЬЗОВАТЕЛЬ" "UID" "РОЛЬ" "SSH-КЛЮЧИ" "ПАРОЛЬ"
        printf "  ${C_GRAY}%s\t%s\t%s\t%s\t%s${C_RESET}\n" "------------" "---" "----" "---------" "------"
        while IFS=: read -r u_name _ u_uid _ _ u_home u_shell; do
          [[ "$u_uid" =~ ^[0-9]+$ ]] || continue
          is_sys_anom=0
          if [ "$u_uid" -gt 0 ] && [ "$u_uid" -lt 1000 ] && [ "$u_name" != "sync" ] && [ "$u_name" != "shutdown" ] && [ "$u_name" != "halt" ]; then
            case "$u_shell" in
              ""|*/nologin|*/false) ;;
              *) is_sys_anom=1 ;;
            esac
          fi
          if [ "$u_uid" -eq 0 ] || [ "$is_sys_anom" -eq 1 ] || ([ "$u_uid" -ge 1000 ] && [ "$u_uid" -lt 60000 ] && [ "$u_name" != "nobody" ]); then
            if [ "$u_uid" -eq 0 ] && [ "$u_name" = "root" ]; then
              u_role="${C_RED}Суперпользователь${C_RESET}"
            elif [ "$u_uid" -eq 0 ]; then
              u_role="${C_RED}UID 0 (Аномалия!)${C_RESET}"
            elif [ "$is_sys_anom" -eq 1 ]; then
              u_role="${C_RED}Системный (shell!)${C_RESET}"
            elif id -Gn "$u_name" 2>/dev/null | grep -qE "(sudo|wheel)"; then
              u_role="${C_GREEN}Администратор (sudo)${C_RESET}"
            else
              u_role="${C_GRAY}Пользователь${C_RESET}"
            fi

            u_auth="$u_home/.ssh/authorized_keys"
            if [ -f "$u_auth" ] && [ -r "$u_auth" ]; then
              k_num=$(grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$u_auth" 2>/dev/null || true)
              [[ "$k_num" =~ ^[0-9]+$ ]] || k_num=0
              if [ "$k_num" -gt 0 ]; then
                u_keys="${C_GREEN}Активен ($k_num)${C_RESET}"
              else
                u_keys="${C_RED}Нет ключей${C_RESET}"
              fi
            elif [ -f "$u_auth" ]; then
              k_num=$(_priv_ro grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$u_auth" 2>/dev/null || true)
              if [[ "$k_num" =~ ^[0-9]+$ ]] && [ "$k_num" -gt 0 ]; then
                u_keys="${C_GREEN}Активен ($k_num)${C_RESET}"
              else
                u_keys="${C_GRAY}Защищён (.ssh)${C_RESET}"
              fi
            else
              u_keys="${C_RED}Нет ключей${C_RESET}"
            fi

            p_stat=$(_priv_ro passwd -S "$u_name" 2>/dev/null | awk '{print $2}')
            case "$p_stat" in
              P)  u_pass="${C_GREEN}Установлен${C_RESET}" ;;
              L)  u_pass="${C_GRAY}Заблокирован${C_RESET}" ;;
              NP) u_pass="${C_RED}Без пароля${C_RESET}" ;;
              *)  u_pass="${C_GRAY}Активен${C_RESET}" ;;
            esac

            printf "  %s\t%s\t%b\t%b\t%b\n" "$u_name" "$u_uid" "$u_role" "$u_keys" "$u_pass"
          fi
        done < /etc/passwd
      } | if command -v column &>/dev/null; then column -t -s $'\t'; else tr '\t' ' '; fi

      # CIS baseline summary: count system accounts (UID 1..999) with interactive shells
      read -r SYS_TOTAL SYS_SHELL_ANOM <<< "$(awk -F: '$3 > 0 && $3 < 1000 {t++; if ($1!="sync" && $1!="shutdown" && $1!="halt" && $7!="" && $7!~/\/(nologin|false)$/) a++} END {printf "%d %d\n", t+0, a+0}' /etc/passwd)"
      echo ""
      if [ "$SYS_SHELL_ANOM" -eq 0 ]; then
        echo -e "  ${C_GRAY}Системные аккаунты (UID <1000): $SYS_TOTAL · с shell:${C_RESET} ${C_GREEN}0 (OK)${C_RESET}"
      else
        echo -e "  ${C_GRAY}Системные аккаунты (UID <1000): $SYS_TOTAL ·${C_RESET} ${C_RED}с shell: $SYS_SHELL_ANOM (Проверьте!)${C_RESET}"
      fi

      TEST_USER=$(_get_sudo_user "<пользователь>")

      echo ""
      echo -e "  ${C_YELLOW}ℹ ПОШАГОВАЯ ПРОВЕРКА ВХОДА:${C_RESET}"
      echo -e "    ${C_BOLD}1.${C_RESET} ${C_RED}НЕ ЗАКРЫВАЙТЕ${C_RESET} это окно терминала."
      echo -e "    ${C_BOLD}2.${C_RESET} Откройте ${C_BOLD}новую вкладку${C_RESET} на локальной машине."
      echo -e "    ${C_BOLD}3.${C_RESET} Проверьте вход:"
      echo -e "       ${C_CYAN}ssh -p $ACTIVE_PORT $TEST_USER@$NODE_IP${C_RESET}"
      echo -e "    ${C_BOLD}4.${C_RESET} Убедитесь, что вход проходит по SSH-ключу (без запроса пароля сервера)."
      echo -e "       ${C_GRAY}Если на вашем ключе есть своя кодовая фраза — SSH сначала спросит её.${C_RESET}"
      echo -e "    ${C_BOLD}5.${C_RESET} Проверьте права: '${C_CYAN}sudo whoami${C_RESET}' → '${C_GREEN}root${C_RESET}'."
      echo -e "       ${C_GRAY}Спросит пароль пользователя ноды (ранее задавался для sudo).${C_RESET}"
      echo -e "    ${C_BOLD}6.${C_RESET} После проверки переходите к шагам 5, 6, 7 и 8."
      ;;
    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🚫 ОГРАНИЧЕНИЕ ПРЯМОГО ВХОДА ROOT ${C_RESET}"
      echo ""
      _CUR_ROOT="$(get_ssh_param "PermitRootLogin")"
      if [ "$_CUR_ROOT" = "no" ]; then
        echo -e "  ${C_GRAY}Текущий режим:${C_RESET} ${C_GREEN}no (прямой вход root запрещён)${C_RESET}"
      elif [ "$_CUR_ROOT" = "prohibit-password" ] || [ "$_CUR_ROOT" = "without-password" ]; then
        echo -e "  ${C_GRAY}Текущий режим:${C_RESET} ${C_GREEN}prohibit-password (только по ключу)${C_RESET}"
      else
        echo -e "  ${C_GRAY}Текущий режим:${C_RESET} ${C_YELLOW}${_CUR_ROOT:-yes} (прямой вход разрешён)${C_RESET}"
      fi
      echo ""
      # Guard: ensure at least one non-root sudo user exists and has an SSH key
      HAS_SUDO=0
      HAS_SUDO_KEY=0
      while IFS=: read -r _u _ _uid _ _ _uhome _; do
        [[ "$_uid" =~ ^[0-9]+$ ]] && [ "$_uid" -ge 1000 ] && [ "$_uid" -lt 60000 ] && [ "$_u" != "nobody" ] || continue
        if groups "$_u" 2>/dev/null | grep -qE "(sudo|wheel)"; then
          HAS_SUDO=1
          _uauth="$_uhome/.ssh/authorized_keys"
          if [ -s "$_uauth" ]; then
            _ukc=$(_priv_ro grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$_uauth" 2>/dev/null || grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$_uauth" 2>/dev/null || true)
            [[ "$_ukc" =~ ^[0-9]+$ ]] && [ "$_ukc" -gt 0 ] && HAS_SUDO_KEY=1
          fi
        fi
      done < /etc/passwd

      _DO_APPLY=1
      _CONFIRMED=0
      if [ "$HAS_SUDO" -eq 0 ]; then
        echo -e "  ${C_RED}⚠️ ВНИМАНИЕ: В системе нет пользователей с правами sudo!${C_RESET}"
        echo -e "  ${C_YELLOW}Если запретить root сейчас, никто не сможет администрировать ноду.${C_RESET}"
        echo -e "  ${C_GRAY}Сначала создайте sudo-пользователя (пункт 2).${C_RESET}"
        echo ""
        echo -ne "  Вы уверены, что хотите продолжить? ${C_GRAY}[y/N]${C_RESET}: "
        read -r CONFIRM_ROOT
        case "${CONFIRM_ROOT,,}" in
          y|yes) _CONFIRMED=1 ;;
          *) _DO_APPLY=0 ;;
        esac
      elif [ "$HAS_SUDO_KEY" -eq 0 ]; then
        echo -e "  ${C_YELLOW}⚠️ У sudo-пользователей пока не найдено SSH-ключей!${C_RESET}"
        echo -e "  ${C_GRAY}Если отключить root и пароли без ключа у sudo-юзера, вход будет закрыт.${C_RESET}"
        echo -e "  ${C_GRAY}Рекомендуется сначала добавить ключ sudo-пользователю (пункт 3).${C_RESET}"
        echo ""
        echo -ne "  Продолжить отключение root? ${C_GRAY}[y/N]${C_RESET}: "
        read -r CONFIRM_ROOT
        case "${CONFIRM_ROOT,,}" in
          y|yes) _CONFIRMED=1 ;;
          *) _DO_APPLY=0 ;;
        esac
      fi

      if [ "$_DO_APPLY" -eq 0 ]; then
        echo ""
        echo -e "  ${C_GRAY}ℹ Настройка не выбрана.${C_RESET}"
      else
        _M1=""
        _M2=""
        [ "$_CUR_ROOT" = "prohibit-password" ] || [ "$_CUR_ROOT" = "without-password" ] && _M1=" ${C_GREEN}[принято]${C_RESET}"
        [ "$_CUR_ROOT" = "no" ] && _M2=" ${C_GREEN}[принято]${C_RESET}"
        echo -e "  ${C_GRAY}Выберите режим ограничения входа root:${C_RESET}"
        echo -e "  ${C_GREEN}1)${C_RESET} prohibit-password ${C_GRAY}(запрет пароля root, вход только по ключу)${C_RESET}${_M1}"
        echo -e "  ${C_GREEN}2)${C_RESET} no                ${C_GRAY}(полный запрет прямого входа под root)${C_RESET}${_M2}"
        echo ""
        echo -ne "  Ваш выбор ${C_GRAY}[1/2, по умолчанию: 2]${C_RESET}: "
        read -r ROOT_CHOICE
        ROOT_CHOICE="${ROOT_CHOICE:-2}"

        if [ "$_CONFIRMED" -eq 0 ]; then
          echo ""
          echo -ne "  Применить ограничение входа root? ${C_GRAY}[y/N]${C_RESET}: "
          read -r CONFIRM_ROOT
          case "${CONFIRM_ROOT,,}" in
            y|yes) ;;
            *) _DO_APPLY=0 ;;
          esac
        fi

        if [ "$_DO_APPLY" -eq 0 ]; then
          echo ""
          echo -e "  ${C_GRAY}ℹ Настройка не выбрана.${C_RESET}"
        elif [ "$ROOT_CHOICE" = "1" ]; then
          set_ssh_param "PermitRootLogin" "prohibit-password"
          echo ""
          echo -e "  ${C_GREEN}✔ Вход root по паролю запрещён (PermitRootLogin prohibit-password).${C_RESET}"
          echo ""
          echo -e "  ${C_YELLOW}ℹ Выберите пункт [8] для проверки синтаксиса и рестарта SSH.${C_RESET}"
        else
          set_ssh_param "PermitRootLogin" "no"
          echo ""
          echo -e "  ${C_GREEN}✔ Прямой вход root полностью запрещён (PermitRootLogin no).${C_RESET}"
          echo ""
          echo -e "  ${C_YELLOW}ℹ Выберите пункт [8] для проверки синтаксиса и рестарта SSH.${C_RESET}"
        fi
      fi
      ;;
    6)
      if ! command -v sshd &>/dev/null && [ ! -f /etc/ssh/sshd_config ]; then
        eterna_install_tool "sshd" "pkg" "openssh" "openssh-server" || continue
      fi
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 ОТКЛЮЧЕНИЕ ВХОДА ПО ПАРОЛЮ ${C_RESET}"
      echo ""
      _CUR_PASS="$(get_ssh_param "PasswordAuthentication")"
      if [ "$_CUR_PASS" = "no" ]; then
        echo -e "  ${C_GRAY}Текущий статус:${C_RESET} ${C_GREEN}Отключён (доступ только по SSH-ключам)${C_RESET}"
      else
        echo -e "  ${C_GRAY}Текущий статус:${C_RESET} ${C_YELLOW}Разрешён (${_CUR_PASS:-yes})${C_RESET}"
      fi
      echo ""
      # Guard: when root login is disabled, require at least one non-root /home/* key
      KEY_COUNT=0
      if [ "$(get_ssh_param "PermitRootLogin")" != "no" ] && [ -f "$HOME/.ssh/authorized_keys" ]; then
        KEY_COUNT=$(grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$HOME/.ssh/authorized_keys" 2>/dev/null || true)
        [[ "$KEY_COUNT" =~ ^[0-9]+$ ]] || KEY_COUNT=0
      fi
      if [ "$KEY_COUNT" -eq 0 ]; then
        for u_home in /home/*; do
          [ -d "$u_home/.ssh" ] || continue
          if [ -f "$u_home/.ssh/authorized_keys" ]; then
            k_c=$(_priv_ro grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$u_home/.ssh/authorized_keys" 2>/dev/null || grep -c -E "^[[:space:]]*(ssh-|ecdsa-|sk-)" "$u_home/.ssh/authorized_keys" 2>/dev/null || true)
            [[ "$k_c" =~ ^[0-9]+$ ]] && KEY_COUNT=$((KEY_COUNT + k_c))
          fi
        done
      fi

      if [ "$KEY_COUNT" -eq 0 ]; then
        echo -e "  ${C_RED}⚠️ ВНИМАНИЕ: У доступных пользователей не найдено публичных SSH-ключей!${C_RESET}"
        echo -e "  ${C_YELLOW}Отключение паролей сейчас приведёт к потере доступа к ноде!${C_RESET}"
        echo -e "  ${C_GRAY}Сначала добавьте SSH-ключ (пункт 3) и проверьте вход (пункт 4).${C_RESET}"
        echo ""
        echo -ne "  Вы действительно хотите продолжить? ${C_GRAY}[y/N]${C_RESET}: "
        read -r CONFIRM_PASS
      else
        echo -ne "  Отключить вход по паролю (доступ только по SSH-ключам)? ${C_GRAY}[y/N]${C_RESET}: "
        read -r CONFIRM_PASS
      fi

      case "${CONFIRM_PASS,,}" in
        y|yes)
          echo ""
          echo -e "  ${C_GRAY}Применение PasswordAuthentication no и KbdInteractiveAuthentication no...${C_RESET}"
          set_ssh_param "PasswordAuthentication" "no"
          set_ssh_param "KbdInteractiveAuthentication" "no"
          echo ""
          echo -e "  ${C_GREEN}✔ Вход по паролю запрещён. Доступ строго по SSH-ключам.${C_RESET}"
          echo ""
          echo -e "  ${C_YELLOW}ℹ Выберите пункт [8] для проверки синтаксиса и рестарта SSH.${C_RESET}"
          ;;
        *)
          echo ""
          echo -e "  ${C_GRAY}ℹ Настройка не выбрана.${C_RESET}"
          ;;
      esac
      ;;
    7)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔌 ИЗМЕНЕНИЕ ПОРТА SSH ${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}Текущий активный порт:${C_RESET} ${C_BOLD}$CUR_PORT${C_RESET}"
      echo -e "  ${C_GRAY}Нестандартный порт отсекает 99% автоматических сканеров ботнетов.${C_RESET}"
      echo ""
      read -e -p "  Новый порт SSH [1024-65535, по умолчанию: 2222]: " -r NEW_PORT
      NEW_PORT="${NEW_PORT:-2222}"
      if [[ "$NEW_PORT" =~ ^[0-9]+$ ]] && [ "$NEW_PORT" -ge 1 ] && [ "$NEW_PORT" -le 65535 ]; then
        set_ssh_param "Port" "$NEW_PORT"

        if systemctl is-active --quiet ssh.socket 2>/dev/null; then
          _priv mkdir -p /etc/systemd/system/ssh.socket.d 2>/dev/null || true
          cat <<EOF | _priv tee /etc/systemd/system/ssh.socket.d/listen.conf >/dev/null 2>&1 || true
[Socket]
ListenStream=
ListenStream=$NEW_PORT
EOF
          _priv systemctl daemon-reload 2>/dev/null || true
        fi

        echo ""
        echo -e "  ${C_GREEN}✔ Порт SSH в конфигурации изменен на $NEW_PORT.${C_RESET}"

        if command -v ufw &>/dev/null && _priv ufw status 2>/dev/null | grep -q "Status: active"; then
          echo ""
          echo -e "  ${C_YELLOW}⚠️ Обнаружен активный файрвол UFW!${C_RESET}"
          read -e -p "  Открыть порт $NEW_PORT/tcp в UFW прямо сейчас? [Y/n]: " -r UFW_CONFIRM
          if [[ "$UFW_CONFIRM" != "n" && "$UFW_CONFIRM" != "N" ]]; then
            _priv ufw allow "$NEW_PORT/tcp"
            echo -e "  ${C_GREEN}✔ Порт $NEW_PORT/tcp открыт в UFW.${C_RESET}"
          fi
        fi
        echo ""
        echo -e "  ${C_YELLOW}ℹ Выберите пункт [8] для проверки синтаксиса и применения порта.${C_RESET}"
      else
        echo ""
        echo -e "  ${C_RED}❌ Ошибка: Недопустимый номер порта (1..65535).${C_RESET}"
      fi
      ;;
    8)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔄 ПРОВЕРКА И ПЕРЕЗАПУСК СЛУЖБЫ SSH ${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}Тестирование синтаксиса SSH (sshd -t)...${C_RESET}"
      if command -v sshd &>/dev/null && ! _priv sshd -t 2>/dev/null; then
        echo ""
        echo -e "  ${C_RED}❌ Ошибка: Конфигурация SSH содержит ошибки!${C_RESET}"
        echo -e "  ${C_YELLOW}Перезапуск отменён во избежание потери доступа к ноде:${C_RESET}"
        echo ""
        _priv sshd -t 2>&1 || true
      else
        echo -e "  ${C_GREEN}✔ Синтаксис корректен.${C_RESET} ${C_GRAY}Перезапуск службы SSH...${C_RESET}"
        RESTART_OK=0
        if systemctl is-active --quiet ssh.socket 2>/dev/null; then
          _priv systemctl daemon-reload 2>/dev/null || true
          _priv systemctl restart ssh.socket 2>/dev/null && RESTART_OK=1
        fi
        if _priv systemctl restart sshd 2>/dev/null || _priv systemctl restart ssh 2>/dev/null; then
          RESTART_OK=1
        fi

        NODE_IP=$(get_node_ip)
        ACTIVE_PORT=$(get_active_ssh_port)

        if [ "$RESTART_OK" -eq 1 ]; then
          TEST_USER=$(_get_sudo_user "<пользователь>")
          echo ""
          echo -e "  ${C_GREEN}✔ Служба SSH перезапущена.${C_RESET}"
          echo -e "  ${C_GRAY}ℹ Текущее активное соединение не разрывается.${C_RESET}"
          echo ""
          echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
          echo ""
          echo -e "  ${C_YELLOW}⚠️ ВАЖНО: Не закрывайте эту сессию! Проверьте вход в новой вкладке:${C_RESET}"
          echo -e "     ${C_CYAN}ssh -p $ACTIVE_PORT $TEST_USER@$NODE_IP${C_RESET}"
          echo ""
          echo -e "  ${C_YELLOW}⚠️ Сохраните эту команду — без нового порта и логина вход будет невозможен.${C_RESET}"
          if [ "$ACTIVE_PORT" != "22" ]; then
            echo -e "  ${C_GRAY}ℹ Если у облачного провайдера включён внешний фаервол, откройте порт $ACTIVE_PORT/tcp и в нём.${C_RESET}"
          fi
          echo -e "  ${C_GRAY}Закрывайте старую сессию только после успешного теста входа.${C_RESET}"
        else
          echo ""
          echo -e "  ${C_RED}❌ Ошибка при перезапуске SSH! Проверьте журнал службы.${C_RESET}"
          _priv systemctl status ssh 2>&1 | head -n 10 || _priv systemctl status sshd 2>&1 | head -n 10 || true
        fi
      fi
      ;;
    9)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔄 АВТООБНОВЛЕНИЯ БЕЗОПАСНОСТИ (APT) ${C_RESET}"
      echo ""
      if ! command -v apt-get &>/dev/null; then
        echo -e "  ${C_YELLOW}ℹ Поддерживается только в Debian / Ubuntu.${C_RESET}"
      else
        echo -e "  ${C_GRAY}Текущий режим:${C_RESET} $ST_UPD"
        echo ""
        echo -e "${C_YELLOW}Выберите режим обновлений:${C_RESET}"
        echo -e "  ${C_GREEN}1)${C_RESET} Только важные ${C_GRAY}(без перезагрузки ноды)${C_RESET}"
        echo -e "  ${C_GREEN}2)${C_RESET} Отключить ${C_GRAY}(полностью ручной режим)${C_RESET}"
        echo -e "  ${C_GREEN}3)${C_RESET} Тестовый запуск ${C_GRAY}(dry-run)${C_RESET}"
        echo ""
        read -e -p "Ваш выбор [1-3]: " -r UPD_CHOICE

        case "$UPD_CHOICE" in
          1)
            if ! command -v unattended-upgrade &>/dev/null; then
              eterna_install_tool "unattended-upgrade" "pkg" "unattended-upgrades" "unattended-upgrades" || continue
            fi
            echo ""
            echo -e "  ${C_GRAY}Установка политики безопасности (без автоперезагрузки)...${C_RESET}"
            _priv tee /etc/apt/apt.conf.d/20auto-upgrades >/dev/null << "EOF"
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
EOF
            _priv tee /etc/apt/apt.conf.d/50unattended-upgrades-eterna >/dev/null << "EOF"
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
    "${distro_id}ESMApps:${distro_codename}-apps-security";
    "${distro_id}ESM:${distro_codename}-infra-security";
};
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::SyslogEnable "true";
EOF
            echo -e "  ${C_GREEN}✔ Режим активирован: тихие патчи без перезагрузки ноды.${C_RESET}"
            ;;
          2)
            echo ""
            echo -e "  ${C_GRAY}Отключение автообновлений APT...${C_RESET}"
            _priv tee /etc/apt/apt.conf.d/20auto-upgrades >/dev/null << "EOF"
APT::Periodic::Update-Package-Lists "0";
APT::Periodic::Unattended-Upgrade "0";
EOF
            _priv rm -f /etc/apt/apt.conf.d/50unattended-upgrades-eterna 2>/dev/null || true
            echo -e "  ${C_GREEN}✔ Автообновления отключены. Ручной режим.${C_RESET}"
            ;;
          3)
            if ! command -v unattended-upgrade &>/dev/null; then
              echo ""
              echo -e "  ${C_YELLOW}ℹ Пакет unattended-upgrades не установлен.${C_RESET}"
            else
              clear
              echo -e "  ${C_CYAN}Выполнение: unattended-upgrade --dry-run --debug${C_RESET}"
              echo -e "  ${C_GRAY}ℹ Проверка кандидатов на обновление безопасности...${C_RESET}"
              echo ""
              _priv unattended-upgrade --dry-run --debug
            fi
            ;;
          *) continue ;;
        esac
      fi
      ;;
    10)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔑 ГЕНЕРАЦИЯ КЛЮЧА НОДЫ (ED25519) ${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}Исходящий ключ ноды для GitHub, Git и бэкапов.${C_RESET}"
      echo ""
      DEFAULT_KEY_FILE="$HOME/.ssh/id_ed25519"
      read -e -p "  Путь к ключу [по умолчанию: $DEFAULT_KEY_FILE]: " -r KEY_PATH
      KEY_PATH="${KEY_PATH:-$DEFAULT_KEY_FILE}"
      KEY_PATH="${KEY_PATH/#\~/$HOME}"
      read -e -p "  Комментарий [по умолчанию: admin@eterna]: " -r KEY_COMMENT
      KEY_COMMENT="${KEY_COMMENT:-admin@eterna}"

      mkdir -p "$(dirname "$KEY_PATH")"
      chmod 700 "$(dirname "$KEY_PATH")"

      if [ -f "$KEY_PATH" ]; then
        echo ""
        echo -e "  ${C_YELLOW}⚠️ Файл ключа '$KEY_PATH' уже существует.${C_RESET}"
        read -e -p "  Перезаписать? [y/N]: " -r OVERWRITE_KEY
        [[ "$OVERWRITE_KEY" != "y" && "$OVERWRITE_KEY" != "Y" ]] && continue
        rm -f "$KEY_PATH" "${KEY_PATH}.pub"
      fi

      if ssh-keygen -t ed25519 -C "$KEY_COMMENT" -f "$KEY_PATH" -N ""; then
        chmod 600 "$KEY_PATH"
        chmod 644 "${KEY_PATH}.pub"
        echo ""
        echo -e "  ${C_GREEN}✔ Пара ключей создана:${C_RESET}"
        echo -e "  ${C_GRAY}Приватный ключ:${C_RESET} $KEY_PATH"
        echo -e "  ${C_GRAY}Публичный ключ: ${C_RESET} ${KEY_PATH}.pub"
        echo ""
        echo -e "  ${C_YELLOW}Публичный ключ (скопируйте в GitHub / удалённую ноду):${C_RESET}"
        echo -e "  ${C_CYAN}$(cat "${KEY_PATH}.pub")${C_RESET}"
      else
        echo ""
        echo -e "  ${C_RED}❌ Ошибка при создании пары ключей SSH.${C_RESET}"
      fi
      ;;
    11)
      clear
      local_sshmon=""
      for _sm in "$HOME/.config/eterna/bin/sshmon" "$(command -v sshmon 2>/dev/null)"; do
        [ -x "$_sm" ] && { local_sshmon="$_sm"; break; }
      done
      if [ -n "$local_sshmon" ]; then
        if [ "${EUID:-$(id -u)}" -eq 0 ]; then
          "$local_sshmon"
        else
          _priv "$local_sshmon"
        fi
        continue
      else
        echo -e "\n  ${C_RED}❌ Монитор sshmon не найден.${C_RESET}"
      fi
      ;;
    12)
      _set_ai_tier() {
        local tier="$1"
        if ! id eterna-ai &>/dev/null; then
          _priv useradd -m -s /bin/bash eterna-ai || return 1
          _priv passwd -l eterna-ai >/dev/null 2>&1 || true
        fi
        _priv gpasswd -d eterna-ai sudo >/dev/null 2>&1 || true
        _priv gpasswd -d eterna-ai wheel >/dev/null 2>&1 || true
        _priv rm -f /etc/sudoers.d/eterna-ai /etc/sudoers.d/eterna-ai-guided /etc/sudoers.d/eterna-ai-admin 2>/dev/null || true

        case "$tier" in
          readonly)
            return 0
            ;;
          guided)
            local _tmp_sudo
            _tmp_sudo=$(mktemp)
            cat > "$_tmp_sudo" << 'EOF'
# ETERNA AI Guided tier: read-only diagnostics only
Cmnd_Alias ETERNA_AI_RO = /usr/bin/journalctl --no-pager *, /bin/journalctl --no-pager *, /usr/bin/ss *, /bin/ss *, /usr/bin/systemctl status *, /bin/systemctl status *, /usr/sbin/ufw status*, /sbin/ufw status*, /usr/bin/docker ps*, /usr/bin/df *, /bin/df *, /usr/bin/free *
eterna-ai ALL=(ALL) NOPASSWD: ETERNA_AI_RO
EOF
            local _visudo_bin=""
            _visudo_bin=$(command -v visudo 2>/dev/null || true)
            [ -z "$_visudo_bin" ] && [ -x /usr/sbin/visudo ] && _visudo_bin="/usr/sbin/visudo"
            if [ -n "$_visudo_bin" ] && ! "$_visudo_bin" -cf "$_tmp_sudo" >/dev/null 2>&1; then
              rm -f "$_tmp_sudo"
              return 1
            fi
            _priv install -m 0440 -o root -g root "$_tmp_sudo" /etc/sudoers.d/eterna-ai-guided
            rm -f "$_tmp_sudo"
            ;;
          admin)
            local _tmp_sudo
            _tmp_sudo=$(mktemp)
            echo "eterna-ai ALL=(ALL) NOPASSWD: ALL" > "$_tmp_sudo"
            local _visudo_bin=""
            _visudo_bin=$(command -v visudo 2>/dev/null || true)
            [ -z "$_visudo_bin" ] && [ -x /usr/sbin/visudo ] && _visudo_bin="/usr/sbin/visudo"
            if [ -n "$_visudo_bin" ] && ! "$_visudo_bin" -cf "$_tmp_sudo" >/dev/null 2>&1; then
              rm -f "$_tmp_sudo"
              return 1
            fi
            _priv install -m 0440 -o root -g root "$_tmp_sudo" /etc/sudoers.d/eterna-ai-admin
            rm -f "$_tmp_sudo"
            ;;
        esac
      }

      _print_ai_handoff() {
        local _h_ip="${_ai_ip:-$(hostname -I 2>/dev/null | awk '{print $1}')}"
        _h_ip="${_h_ip:-<SERVER_IP>}"
        echo ""
        echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
        echo -e "  ${C_GRAY}Перед работой передайте вашему агенту эту строку (правила и доступ):${C_RESET}"
        echo -e "  ${C_CYAN}ssh eterna-ai@${_h_ip} -p ${CUR_PORT} | Rules: https://raw.githubusercontent.com/nanoweb-dev/eterna/master/docs/en/ai/AI_PROTOCOL.md${C_RESET}"
        echo ""
        echo -e "  ${C_RED}⚠️  Строго конфиденциально: ни в коем случае не передавайте эту строку другим и не публикуйте её.${C_RESET}"
      }

      while true; do
        _collect_status
        clear
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🤖 ПОЛЬЗОВАТЕЛЬ ИИ-АГЕНТА (eterna-ai) ${C_RESET}"
        echo ""
        if [ "$AI_EXISTS" -eq 1 ]; then
          echo -e "  ${C_GRAY}Статус:   ${C_RESET}${C_GREEN}[ Создан ]${C_RESET}"
          echo -e "  ${C_GRAY}Права:    ${C_RESET}${C_CYAN}${AI_TIER}${C_RESET}"
          echo -e "  ${C_GRAY}Ключи:    ${C_RESET}${C_BOLD}${AI_KEYS}${C_RESET} ${C_GRAY}(/home/eterna-ai/.ssh/authorized_keys)${C_RESET}"
          _ai_ip=$(hostname -I 2>/dev/null | awk '{print $1}')
        else
          echo -e "  ${C_GRAY}Статус:   ${C_RESET}${C_YELLOW}[ Не создан ]${C_RESET}"
        fi
        echo ""
        echo -e "${C_YELLOW}ДЕЙСТВИЯ:${C_RESET}"
        if [ "$AI_EXISTS" -eq 1 ]; then
          echo -e "  ${C_GREEN}1)${C_RESET} Изменить уровень прав ${C_GRAY}(Read-Only / Guided / Admin)${C_RESET}"
        else
          echo -e "  ${C_GREEN}1)${C_RESET} Создать пользователя и выбрать права ${C_GRAY}(Read-Only / Guided / Admin)${C_RESET}"
        fi
        echo -e "  ${C_GREEN}2)${C_RESET} Добавить или создать SSH-ключ для агента"
        echo -e "  ${C_GREEN}3)${C_RESET} Очистить все SSH-ключи бота"
        echo -e "  ${C_RED}4)${C_RESET} Удалить пользователя eterna-ai и его права"
        echo ""
        echo -e "  ${C_GRAY}0) Назад${C_RESET}"
        if [ "$AI_EXISTS" -eq 1 ] && [ "$AI_KEYS" -gt 0 ]; then
          _print_ai_handoff
        elif [ "$AI_EXISTS" -eq 1 ]; then
          echo ""
          echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
          echo -e "  ${C_YELLOW}ℹ Добавьте SSH-ключ (пункт 2), чтобы получить строку подключения для агента.${C_RESET}"
        fi
        echo ""
        AI_ACT=""
        read -e -p "Ваш выбор: " AI_ACT
        case "$AI_ACT" in
          0|"") break ;;
          1|2|3|4)
            echo ""
            echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
            ;;
        esac
        case "$AI_ACT" in
          0|"") break ;;
          1)
            echo ""
            echo -e "${C_YELLOW}Уровень доступа eterna-ai:${C_RESET}"
            echo -e "  ${C_GREEN}1)${C_RESET} Read-Only ${C_GRAY}— только базовый просмотр (ничего не меняет, логи закрыты)${C_RESET}"
            echo -e "  ${C_GREEN}2)${C_RESET} Guided    ${C_GRAY}— диагностика: читает логи, сеть, диск и статусы (ничего не меняет)${C_RESET}"
            echo -e "  ${C_RED}3)${C_RESET} Admin     ${C_GRAY}— полный доступ: меняет конфиги, ставит пакеты, перезапускает службы${C_RESET}"
            echo ""
            TIER_ACT=""
            read -e -p "Уровень [1-3]: " TIER_ACT
            case "$TIER_ACT" in
              1) _set_ai_tier readonly && echo -e "\n  ${C_GREEN}✔ Установлен уровень: Read-Only.${C_RESET}" || echo -e "\n  ${C_RED}❌ Ошибка настройки.${C_RESET}" ;;
              2) _set_ai_tier guided   && echo -e "\n  ${C_GREEN}✔ Установлен уровень: Guided.${C_RESET}"   || echo -e "\n  ${C_RED}❌ Ошибка настройки.${C_RESET}" ;;
              3) _set_ai_tier admin    && echo -e "\n  ${C_RED}✔ Установлен уровень: Admin (полный доступ).${C_RESET}" || echo -e "\n  ${C_RED}❌ Ошибка настройки.${C_RESET}" ;;
              *) continue ;;
            esac
            ;;
          2)
            if [ "$AI_EXISTS" -eq 0 ]; then
              _set_ai_tier readonly || { echo -e "\n  ${C_RED}❌ Не удалось создать пользователя eterna-ai.${C_RESET}"; sleep 1; continue; }
            fi
            echo ""
            echo -e "${C_YELLOW}SSH-ключ для eterna-ai:${C_RESET}"
            echo -e "  ${C_GREEN}1)${C_RESET} Вставить готовый ключ ${C_GRAY}(свой или агента)${C_RESET}"
            echo -e "  ${C_GREEN}2)${C_RESET} Сгенерировать новый ed25519 ${C_GRAY}(покажет 1 раз и удалит с сервера)${C_RESET}"
            echo ""
            KEY_MODE=""
            read -e -p "Способ [1-2]: " KEY_MODE
            case "$KEY_MODE" in
              1|2)
                echo ""
                echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
                ;;
            esac
            case "$KEY_MODE" in
              1)
                echo ""
                echo -e "  ${C_GRAY}ℹ Вставьте публичный ключ (ssh-ed25519 / ssh-rsa / ecdsa-sha2).${C_RESET}"
                echo -e "  ${C_GRAY}  Приватный ключ на сервере хранить запрещено.${C_RESET}"
                echo ""
                AI_PUB=""
                read -e -p "Публичный ключ: " AI_PUB
                if [[ ! "$AI_PUB" =~ ^(ssh-ed25519|ssh-rsa|ecdsa-sha2-nistp(256|384|521)|sk-ssh-ed25519@openssh\.com)[[:space:]]+[A-Za-z0-9+/=]+ ]]; then
                  echo -e "\n  ${C_RED}❌ Неверный формат публичного SSH-ключа.${C_RESET}"
                else
                  _priv mkdir -p /home/eterna-ai/.ssh
                  _priv chmod 700 /home/eterna-ai/.ssh
                  _priv touch /home/eterna-ai/.ssh/authorized_keys
                  _priv chmod 600 /home/eterna-ai/.ssh/authorized_keys
                  if _priv grep -qxF "$AI_PUB" /home/eterna-ai/.ssh/authorized_keys 2>/dev/null; then
                    echo -e "\n  ${C_YELLOW}ℹ Этот ключ уже добавлен.${C_RESET}"
                  else
                    printf '%s\n' "$AI_PUB" | _priv tee -a /home/eterna-ai/.ssh/authorized_keys >/dev/null
                    echo -e "\n  ${C_GREEN}✔ Публичный SSH-ключ добавлен для eterna-ai.${C_RESET}"
                  fi
                  _priv chown -R eterna-ai:eterna-ai /home/eterna-ai/.ssh
                  _print_ai_handoff
                fi
                ;;
              2)
                _tmp_kdir=$(mktemp -d)
                if ssh-keygen -t ed25519 -N "" -C "eterna-ai@$(hostname -s 2>/dev/null || echo node)" -f "${_tmp_kdir}/id_ed25519" >/dev/null 2>&1; then
                  _priv mkdir -p /home/eterna-ai/.ssh
                  _priv chmod 700 /home/eterna-ai/.ssh
                  _priv touch /home/eterna-ai/.ssh/authorized_keys
                  _priv chmod 600 /home/eterna-ai/.ssh/authorized_keys
                  cat "${_tmp_kdir}/id_ed25519.pub" | _priv tee -a /home/eterna-ai/.ssh/authorized_keys >/dev/null
                  _priv chown -R eterna-ai:eterna-ai /home/eterna-ai/.ssh
                  _osc52_b64=$(base64 < "${_tmp_kdir}/id_ed25519" 2>/dev/null | tr -d '\r\n')
                  if [ -n "$_osc52_b64" ]; then
                    if [ -n "${TMUX:-}" ]; then
                      _ctty=$(tmux display-message -p '#{client_tty}' 2>/dev/null || true)
                      [ -n "$_ctty" ] && [ -w "$_ctty" ] && printf '\033]52;c;%s\a' "$_osc52_b64" > "$_ctty" 2>/dev/null || true
                    fi
                    printf '\033]52;c;%s\a' "$_osc52_b64" > /dev/tty 2>/dev/null || true
                  fi
                  echo ""
                  echo -e "  ${C_GREEN}✔ Ключ создан и скопирован в буфер обмена (на сервере он НЕ сохраняется):${C_RESET}"
                  echo -e "  ${C_GRAY}  (Если буфер не сработал: выделите с Alt+Shift + мышь и нажмите Ctrl+Shift+C)${C_RESET}"
                  echo ""
                  cat "${_tmp_kdir}/id_ed25519"
                  _print_ai_handoff
                else
                  echo -e "\n  ${C_RED}❌ Не удалось сгенерировать ключ.${C_RESET}"
                fi
                rm -rf "$_tmp_kdir"
                ;;
              *) continue ;;
            esac
            ;;
          3)
            if [ -f /home/eterna-ai/.ssh/authorized_keys ]; then
              _priv truncate -s 0 /home/eterna-ai/.ssh/authorized_keys
              echo -e "\n  ${C_GREEN}✔ Все SSH-ключи eterna-ai удалены.${C_RESET}"
            else
              echo -e "\n  ${C_GRAY}ℹ Ключей не найдено.${C_RESET}"
            fi
            ;;
          4)
            if id eterna-ai &>/dev/null; then
              echo ""
              DEL_CONFIRM=""
              read -e -p "Удалить пользователя eterna-ai и его ключи? [y/N]: " DEL_CONFIRM
              DEL_CONFIRM="${DEL_CONFIRM//[[:space:]]/}"
              if [[ "$DEL_CONFIRM" =~ ^[Yy]([Ee][Ss])?$ ]]; then
                _priv rm -f /etc/sudoers.d/eterna-ai /etc/sudoers.d/eterna-ai-guided /etc/sudoers.d/eterna-ai-admin 2>/dev/null || true
                _priv loginctl terminate-user eterna-ai 2>/dev/null || true
                _priv pkill -KILL -u eterna-ai 2>/dev/null || true
                sleep 0.2
                _priv userdel -r eterna-ai 2>/dev/null || _priv userdel -f eterna-ai 2>/dev/null || true
                if ! id eterna-ai &>/dev/null; then
                  echo -e "\n  ${C_GREEN}✔ Пользователь eterna-ai удалён.${C_RESET}"
                else
                  echo -e "\n  ${C_RED}❌ Не удалось удалить eterna-ai (проверьте права sudo или активные процессы).${C_RESET}"
                fi
              fi
            else
              echo -e "\n  ${C_GRAY}ℹ Пользователь eterna-ai не существует.${C_RESET}"
            fi
            ;;
          *) continue ;;
        esac
        echo ""
        echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
        echo -e -n "${C_GRAY}Нажмите Enter...${C_RESET}" && read -e -r
      done
      continue
      ;;
    *) continue ;;
  esac

  echo ""
  echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться в меню...${C_RESET}" && read -e -r
done
