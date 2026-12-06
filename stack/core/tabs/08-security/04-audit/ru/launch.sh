#!/bin/bash
# i-menu: combined
# System security audit — Russian locale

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

# Helper: install/load testssl.sh
install_testssl() {
  local vendor_dir="$HOME/.config/eterna/vendor/testssl.sh"
  if [ -x "$vendor_dir/testssl.sh" ]; then
    export PATH="$vendor_dir:$PATH"
    return 0
  fi

  echo ""
  echo -e "  ${C_GRAY}📦 Загрузка testssl.sh...${C_RESET}"
  mkdir -p "$HOME/.config/eterna/vendor" "$HOME/.local/bin"
  if command -v git &>/dev/null; then
    git clone --depth 1 https://github.com/drwetter/testssl.sh.git "$vendor_dir" 2>/dev/null || true
    chmod +x "$vendor_dir/testssl.sh" 2>/dev/null || true
    ln -sf "$vendor_dir/testssl.sh" "$HOME/.local/bin/testssl.sh" 2>/dev/null || true
    export PATH="$vendor_dir:$HOME/.local/bin:$PATH"
  fi

  if [ -x "$vendor_dir/testssl.sh" ] || command -v testssl.sh &>/dev/null; then
    echo -e "  ${C_GREEN}✔ testssl.sh готов к работе.${C_RESET}"
    sleep 1
    return 0
  fi

  echo -e "  ${C_RED}❌ Не удалось автоматически загрузить testssl.sh.${C_RESET}"
  echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
  return 1
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔍 АУДИТ СИСТЕМЫ ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} lynis / nmap / testssl ${C_RESET} ${C_GRAY}— аудит безопасности ОС, портов и SSL.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Экспресс-аудит ОС Linux       ${C_GRAY}(Lynis --quick, без пауз)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Рекомендации и отчёт Lynis    ${C_GRAY}(индекс безопасности и логи)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Поиск открытых портов хоста   ${C_GRAY}(Nmap localhost)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Проверка уязвимостей (CVE)    ${C_GRAY}(Nmap --script vuln)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Проверка аутентификации       ${C_GRAY}(Nmap --script auth)${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Экспресс-аудит SSL / TLS      ${C_GRAY}(testssl.sh: быстрый скан)${C_RESET}"
  echo -e "  ${C_GREEN}7)${C_RESET} Глубокий аудит SSL / TLS      ${C_GRAY}(кастомный порт, отчёты HTML)${C_RESET}"
  echo -e "  ${C_GRAY}────────────────────────────────────────────────────────────${C_RESET}"
  echo -e "  ${C_RED}8)${C_RESET} DevSecOps и защита (CVE)     ${C_GRAY}(Trivy, Nuclei, Ffuf, Патч)${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6|7|8) ;;
    *) continue ;;
  esac

  case "$CHOICE" in
    1)
      if ! command -v lynis &>/dev/null; then
        if [ -f "$INSTALLER_FILE" ]; then
          eterna_install_tool "lynis" "pkg" "lynis" "lynis" || { sleep 2; continue; }
        fi
      fi
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} АУДИТ СИСТЕМЫ LYNIS ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Запуск экспресс-проверки конфигурации и прав...${C_RESET}"
      echo ""
      sudo lynis audit system --quick
      mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
      [ -f /var/log/lynis.log ] && sudo install -m 600 -o "$(id -u)" -g "$(id -g)" /var/log/lynis.log "$HOME/.cache/eterna/logs/lynis.log" 2>/dev/null || true
      [ -f /var/log/lynis-report.dat ] && sudo install -m 600 -o "$(id -u)" -g "$(id -g)" /var/log/lynis-report.dat "$HOME/.cache/eterna/logs/lynis-report.dat" 2>/dev/null || true
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ПОСЛЕДНИЙ ОТЧЁТ LYNIS ${C_RESET}"
      echo ""
      LOG_PATH="$HOME/.cache/eterna/logs/lynis.log"
      [ ! -f "$LOG_PATH" ] && [ -f "/var/log/lynis.log" ] && LOG_PATH="/var/log/lynis.log"
      [ ! -f "$LOG_PATH" ] && [ -f "/var/log/lynis-report.dat" ] && LOG_PATH="/var/log/lynis-report.dat"
      if [ -f "$LOG_PATH" ] || sudo test -f /var/log/lynis.log 2>/dev/null; then
        if [ ! -r "$LOG_PATH" ] && sudo test -f /var/log/lynis.log 2>/dev/null; then
          mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
          sudo install -m 600 -o "$(id -u)" -g "$(id -g)" /var/log/lynis.log "$HOME/.cache/eterna/logs/lynis.log" 2>/dev/null || true
          LOG_PATH="$HOME/.cache/eterna/logs/lynis.log"
        fi
        if [ -r "$LOG_PATH" ]; then
          if command -v lnav &>/dev/null; then
            lnav "$LOG_PATH"
            _reset_tty
          else
            tail -n 50 "$LOG_PATH"
            echo ""
            echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
          fi
        else
          sudo lnav "$LOG_PATH" 2>/dev/null || sudo less "$LOG_PATH"
          _reset_tty
        fi
      else
        echo -e "  ${C_YELLOW}Отчёт пока не создан. Сначала запустите пункт 1 (Аудит).${C_RESET}"
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      fi
      ;;

    3)
      if ! command -v nmap &>/dev/null; then
        if [ -f "$INSTALLER_FILE" ]; then
          eterna_install_tool "nmap" "pkg" "nmap" "nmap" || { sleep 2; continue; }
        fi
      fi
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} СКАНИРОВАНИЕ ЛОКАЛЬНЫХ ПОРТОВ (NMAP) ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Проверка открытых портов на localhost...${C_RESET}"
      echo ""
      nmap -T4 -sT localhost
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    4)
      if ! command -v nmap &>/dev/null; then
        if [ -f "$INSTALLER_FILE" ]; then
          eterna_install_tool "nmap" "pkg" "nmap" "nmap" || { sleep 2; continue; }
        fi
      fi
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ПОИСК ИЗВЕСТНЫХ УЯЗВИМОСТЕЙ (CVE) ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Сканирование версий сервисов на известные уязвимости...${C_RESET}"
      echo -e "  ${C_GRAY}Это может занять 1-2 минуты.${C_RESET}"
      echo ""
      sudo nmap -sV --script vuln localhost
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    5)
      if ! command -v nmap &>/dev/null; then
        if [ -f "$INSTALLER_FILE" ]; then
          eterna_install_tool "nmap" "pkg" "nmap" "nmap" || { sleep 2; continue; }
        fi
      fi
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ПРОВЕРКА АУТЕНТИФИКАЦИИ СЕРВИСОВ ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Проверка сервисов на отсутствие пароля или анонимный вход...${C_RESET}"
      echo ""
      sudo nmap -sV --script auth localhost
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    6)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ЭКСПРЕСС-ТЕСТ SSL/TLS (TESTSSL.SH) ${C_RESET}"
      echo ""
      install_testssl || continue

      echo -e "${C_YELLOW}Введите домен для проверки (например: example.com):${C_RESET}"
      read -e -p "> " -r TARGET_DOMAIN
      [[ -z "$TARGET_DOMAIN" || "$TARGET_DOMAIN" == "clear" ]] && continue
      TARGET_DOMAIN="${TARGET_DOMAIN#http://}"
      TARGET_DOMAIN="${TARGET_DOMAIN#https://}"
      TARGET_DOMAIN="${TARGET_DOMAIN%%/*}"

      clear
      echo -e "  ${C_CYAN}Выполнение: testssl.sh -U $TARGET_DOMAIN${C_RESET}"
      echo -e "  ${C_GRAY}ℹ Для остановки теста нажмите Ctrl+C${C_RESET}"
      echo ""
      testssl.sh -U "$TARGET_DOMAIN"
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    7)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} РАСШИРЕННЫЙ АУДИТ SSL / TLS (TESTSSL.SH) ${C_RESET}"
      echo ""
      install_testssl || continue

      echo -e "${C_YELLOW}Выберите режим аудита:${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} Базовый аудит любого домена   ${C_GRAY}(testssl.sh example.com)${C_RESET}"
      echo -e "  ${C_GREEN}2)${C_RESET} Проверка локального сервиса   ${C_GRAY}(127.0.0.1:8443)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} Экспорт отчёта в HTML и JSON  ${C_GRAY}(testssl.sh --html)${C_RESET}"
      echo ""
      read -e -p "Ваш выбор: " -r SSL_CHOICE

      case "$SSL_CHOICE" in
        1)
          echo ""
          echo -e "  ${C_YELLOW}Введите домен (например: example.com):${C_RESET}"
          read -e -p "> " -r T_DOM
          [ -z "$T_DOM" ] && continue
          T_DOM="${T_DOM#http://}"
          T_DOM="${T_DOM#https://}"
          T_DOM="${T_DOM%%/*}"
          clear
          echo -e "  ${C_CYAN}Выполнение: testssl.sh $T_DOM${C_RESET}"
          echo -e "  ${C_GRAY}ℹ Для остановки теста нажмите Ctrl+C${C_RESET}"
          echo ""
          testssl.sh "$T_DOM"
          ;;
        2)
          echo ""
          echo -e "  ${C_YELLOW}Хост и порт [127.0.0.1:8443]:${C_RESET}"
          read -e -p "> " -r T_HOST
          T_HOST="${T_HOST:-127.0.0.1:8443}"
          T_HOST="${T_HOST#http://}"
          T_HOST="${T_HOST#https://}"
          clear
          echo -e "  ${C_CYAN}Выполнение: testssl.sh $T_HOST${C_RESET}"
          echo -e "  ${C_GRAY}ℹ Для остановки теста нажмите Ctrl+C${C_RESET}"
          echo ""
          testssl.sh "$T_HOST"
          ;;
        3)
          echo ""
          echo -e "  ${C_YELLOW}Введите домен для генерации отчёта:${C_RESET}"
          read -e -p "> " -r T_DOM
          [ -z "$T_DOM" ] && continue
          T_DOM="${T_DOM#http://}"
          T_DOM="${T_DOM#https://}"
          T_DOM="${T_DOM%%/*}"
          clear
          echo -e "  ${C_CYAN}Выполнение: testssl.sh --html --json $T_DOM${C_RESET}"
          echo -e "  ${C_GRAY}ℹ Для остановки теста нажмите Ctrl+C${C_RESET}"
          echo ""
          testssl.sh --html --json "$T_DOM"
          echo ""
          echo -e "  ${C_GREEN}✔ Отчёты сохранены в текущей рабочей директории.${C_RESET}"
          ;;
        *) continue ;;
      esac
      echo ""
      echo -e -n "${C_GRAY}Нажмите Enter для возврата в меню...${C_RESET}" && read -e -r
      ;;

    8)
      while true; do
        _reset_tty
        clear
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 DEVSECOPS И ЗАЩИТА (CVE) ${C_RESET}"
        echo ""
        echo -e "  ${C_GRAY}ℹ Внимание: проверяйте только свои домены (риск бана).${C_RESET}"
        echo ""
        echo -e "${C_YELLOW}Выберите инструмент:${C_RESET}"
        echo -e "  ${C_GREEN}1)${C_RESET} Патчи безопасности (CVE)    ${C_GRAY}(обновления ОС)${C_RESET}"
        echo -e "  ${C_GREEN}2)${C_RESET} Trivy: CVE и секреты        ${C_GRAY}(Docker / проект / ФС)${C_RESET}"
        echo -e "  ${C_GREEN}3)${C_RESET} Nuclei: проверка снаружи    ${C_GRAY}(шаблоны CVE / RCE)${C_RESET}"
        echo -e "  ${C_GREEN}4)${C_RESET} Ffuf: поиск утечек (Web)    ${C_GRAY}(.env, .git, бэкапы)${C_RESET}"
        echo -e "  ${C_GREEN}5)${C_RESET} Rkhunter: поиск руткитов    ${C_GRAY}(бэкдоры и бинарники)${C_RESET}"
        echo ""
        WH_CH=""
        read -e -p "Ваш выбор [1-5 / Enter — назад]: " WH_CH
        case "$WH_CH" in
          ""|q|Q|clear|c) break ;;
          1)
            clear
            echo ""
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🛡️ ПАТЧИ БЕЗОПАСНОСТИ (CVE) ${C_RESET}"
            echo ""
            if command -v apt-get &>/dev/null; then
              echo -e "  ${C_CYAN}Обновление списка пакетов...${C_RESET}"
              sudo apt-get update -qq 2>/dev/null || true
              SEC_PKGS=$(apt-get -s upgrade 2>/dev/null | grep '^Inst ' | grep -i security | awk '{print $2}')
              ALL_PKGS=$(apt-get -s upgrade 2>/dev/null | grep '^Inst ' | awk '{print $2}')
              if [ -n "$SEC_PKGS" ]; then
                echo -e "  ${C_RED}Найдены пакеты с закрытием CVE (security):${C_RESET}"
                printf '    %s\n' $SEC_PKGS
              elif [ -n "$ALL_PKGS" ]; then
                echo -e "  ${C_YELLOW}Security-репо пуст, доступны обычные обновления:${C_RESET}"
                printf '    %s\n' $ALL_PKGS | head -n 20
              else
                echo -e "  ${C_GREEN}✔ Все пакеты актуальны, открытых обновлений нет.${C_RESET}"
              fi
              if [ -n "$SEC_PKGS" ] || [ -n "$ALL_PKGS" ]; then
                echo ""
                read -e -p "Установить обновления сейчас? [y/N]: " _upd_ans
                if [[ "$_upd_ans" =~ ^[YyДд]$ ]]; then
                  sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq
                  [ -f /var/run/reboot-required ] && echo -e "\n  ${C_YELLOW}⚠️ Требуется перезагрузка ноды для активации патча ядра.${C_RESET}"
                fi
              fi
            elif command -v dnf &>/dev/null; then
              sudo dnf check-update --security || true
              echo ""
              read -e -p "Применить security-обновления (dnf)? [y/N]: " _upd_ans
              [[ "$_upd_ans" =~ ^[YyДд]$ ]] && sudo dnf upgrade -y --security
            elif command -v pacman &>/dev/null; then
              pacman -Qu || echo -e "  ${C_GREEN}✔ Обновлений нет.${C_RESET}"
              echo ""
              read -e -p "Обновить систему (pacman -Syu)? [y/N]: " _upd_ans
              [[ "$_upd_ans" =~ ^[YyДд]$ ]] && sudo pacman -Syu --noconfirm
            else
              echo -e "  ${C_YELLOW}Пакетный менеджер не распознан.${C_RESET}"
            fi
            ;;
          2)
            _ARCH=$(uname -m)
            [ "$_ARCH" = "aarch64" ] && _TRIVY_ARCH="ARM64" || _TRIVY_ARCH="64bit"
            if ! command -v trivy &>/dev/null && [ -f "$INSTALLER_FILE" ]; then
              eterna_install_tool "trivy" "bin" "trivy" \
                "https://github.com/aquasecurity/trivy/releases/download/v0.77.0/trivy_0.77.0_Linux-${_TRIVY_ARCH}.tar.gz" \
                "trivy" || { sleep 2; continue; }
            fi
            clear
            echo ""
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔎 TRIVY (CVE И СЕКРЕТЫ) ${C_RESET}"
            echo ""
            echo -e "  ${C_GREEN}1)${C_RESET} Проверить Docker-образ  ${C_GRAY}(например: nginx:latest)${C_RESET}"
            echo -e "  ${C_GREEN}2)${C_RESET} Проверить папку/проект  ${C_GRAY}(CVE + поиск .env/ключей)${C_RESET}"
            echo ""
            TR_CH=""
            read -e -p "Ваш выбор: " TR_CH
            case "$TR_CH" in
              1)
                echo ""
                echo -e "${C_YELLOW}Имя образа ${C_GRAY}(например: nginx:latest):${C_RESET}"
                read -e -p "> " TR_IMG
                [ -z "$TR_IMG" ] && continue
                clear
                trivy image --scanners vuln,secret "$TR_IMG"
                ;;
              2)
                echo ""
                echo -e "${C_YELLOW}Путь к папке ${C_GRAY}[по умолчанию: .]:${C_RESET}"
                read -e -p "> " TR_DIR
                TR_DIR="${TR_DIR:-.}"
                TR_DIR="${TR_DIR/#\~/$HOME}"
                [ ! -d "$TR_DIR" ] && { echo -e "  ${C_RED}❌ Папка не найдена.${C_RESET}"; sleep 2; continue; }
                clear
                trivy fs --scanners vuln,secret "$TR_DIR"
                ;;
              *) continue ;;
            esac
            ;;
          3)
            _ARCH=$(uname -m)
            [ "$_ARCH" = "aarch64" ] && _GO_ARCH="arm64" || _GO_ARCH="amd64"
            if ! command -v nuclei &>/dev/null && [ -f "$INSTALLER_FILE" ]; then
              eterna_install_tool "nuclei" "bin" "nuclei" \
                "https://github.com/projectdiscovery/nuclei/releases/download/v3.11.1/nuclei_3.11.1_linux_${_GO_ARCH}.zip" \
                "nuclei" || { sleep 2; continue; }
            fi
            clear
            echo ""
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🎯 NUCLEI (ПРОВЕРКА СНАРУЖИ) ${C_RESET}"
            echo ""
            echo -e "  ${C_GRAY}ℹ Сканируйте только свои домены и ноды.${C_RESET}"
            echo ""
            echo -e "${C_YELLOW}URL или домен ${C_GRAY}(например: https://example.com):${C_RESET}"
            read -e -p "> " NUC_URL
            [[ -z "$NUC_URL" || "$NUC_URL" == "clear" ]] && continue
            [[ "$NUC_URL" != http*://* ]] && NUC_URL="https://${NUC_URL}"
            clear
            echo -e "  ${C_CYAN}Запуск: nuclei -u $NUC_URL -s medium,high,critical${C_RESET}"
            echo ""
            nuclei -u "$NUC_URL" -s medium,high,critical
            ;;
          4)
            _ARCH=$(uname -m)
            [ "$_ARCH" = "aarch64" ] && _GO_ARCH="arm64" || _GO_ARCH="amd64"
            if ! command -v ffuf &>/dev/null && [ -f "$INSTALLER_FILE" ]; then
              eterna_install_tool "ffuf" "bin" "ffuf" \
                "https://github.com/ffuf/ffuf/releases/download/v2.3.0/ffuf_2.3.0_linux_${_GO_ARCH}.tar.gz" \
                "ffuf" || { sleep 2; continue; }
            fi
            clear
            echo ""
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌐 FFUF (ПОИСК УТЕЧЕК WEB) ${C_RESET}"
            echo ""
            echo -e "  ${C_GRAY}ℹ Только для своих доменов (риск бана за абуз).${C_RESET}"
            echo ""
            echo -e "${C_YELLOW}Базовый URL ${C_GRAY}(например: https://example.com):${C_RESET}"
            read -e -p "> " FF_URL
            [[ -z "$FF_URL" || "$FF_URL" == "clear" ]] && continue
            [[ "$FF_URL" != http*://* ]] && FF_URL="https://${FF_URL}"
            FF_URL="${FF_URL%/}"
            FF_WL="$HOME/.config/eterna/config/ffuf/common.txt"
            if [ ! -s "$FF_WL" ]; then
              mkdir -p "$HOME/.config/eterna/config/ffuf" 2>/dev/null
              timeout 15 curl -fsSL -o "${FF_WL}.tmp" \
                "https://raw.githubusercontent.com/danielmiessler/SecLists/master/Discovery/Web-Content/common.txt" 2>/dev/null && \
                mv -f "${FF_WL}.tmp" "$FF_WL"
              rm -f "${FF_WL}.tmp"
            fi
            WL_TMP=""
            if [ ! -s "$FF_WL" ]; then
              WL_TMP=$(mktemp)
              printf '%s\n' ".env" ".env.local" ".env.production" ".git/HEAD" ".git/config" \
                "docker-compose.yml" "backup.zip" "backup.tar.gz" "dump.sql" "db.sql" \
                "wp-config.php" "phpinfo.php" "config.json" "secrets.json" ".htpasswd" \
                "server-status" "actuator/env" "swagger-ui.html" "robots.txt" > "$WL_TMP"
              FF_WL="$WL_TMP"
            fi
            clear
            ffuf -u "${FF_URL}/FUZZ" -w "$FF_WL" -mc 200,301,302,403 -t 20
            [ -n "$WL_TMP" ] && rm -f "$WL_TMP"
            ;;
          5)
            if ! command -v rkhunter &>/dev/null && [ -f "$INSTALLER_FILE" ]; then
              eterna_install_tool "rkhunter" "pkg" "rkhunter" "rkhunter" || { sleep 2; continue; }
            fi
            clear
            echo ""
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🕵️ RKHUNTER (ПОИСК РУТКИТОВ) ${C_RESET}"
            echo ""
            echo -e "  ${C_CYAN}Проверка системных бинарников и бэкдоров...${C_RESET}"
            echo ""
            sudo rkhunter --check --sk --rwo || true
            ;;
          *) continue ;;
        esac
        echo ""
        echo -e -n "${C_GRAY}Нажмите Enter для возврата...${C_RESET}" && read -e -r
      done
      ;;
  esac
done
