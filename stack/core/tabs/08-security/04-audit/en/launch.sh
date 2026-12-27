#!/bin/bash
# i-menu: combined
# SYSTEM AUDIT Interactive UI (English)
# Security auditing via Lynis, vulnerability scanning via Nmap, and SSL/TLS analysis via testssl.sh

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
  echo -e "  ${C_GRAY}📦 Downloading testssl.sh...${C_RESET}"
  mkdir -p "$HOME/.config/eterna/vendor" "$HOME/.local/bin"
  if command -v git &>/dev/null; then
    git clone --depth 1 https://github.com/drwetter/testssl.sh.git "$vendor_dir" 2>/dev/null || true
    chmod +x "$vendor_dir/testssl.sh" 2>/dev/null || true
    ln -sf "$vendor_dir/testssl.sh" "$HOME/.local/bin/testssl.sh" 2>/dev/null || true
    export PATH="$vendor_dir:$HOME/.local/bin:$PATH"
  fi

  if [ -x "$vendor_dir/testssl.sh" ] || command -v testssl.sh &>/dev/null; then
    echo -e "  ${C_GREEN}✔ testssl.sh is ready.${C_RESET}"
    sleep 1
    return 0
  fi

  echo -e "  ${C_RED}❌ Failed to automatically install testssl.sh.${C_RESET}"
  echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
  return 1
}

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔬 SYSTEM AUDIT ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} lynis / nmap / testssl ${C_RESET} ${C_GRAY}— security audit, open ports, SSL/TLS.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Linux OS security audit       ${C_GRAY}(Lynis --quick, no pauses)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} View Lynis audit report       ${C_GRAY}(hardening index & logs)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Scan local open ports         ${C_GRAY}(Nmap localhost)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Vulnerability scan (CVE)      ${C_GRAY}(Nmap --script vuln)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Service authentication check  ${C_GRAY}(Nmap --script auth)${C_RESET}"
  echo -e "  ${C_GREEN}6)${C_RESET} Quick SSL / TLS check         ${C_GRAY}(testssl.sh: fast scan)${C_RESET}"
  echo -e "  ${C_GREEN}7)${C_RESET} Deep SSL / TLS audit          ${C_GRAY}(custom port, HTML report)${C_RESET}"
  echo -e "  ${C_GRAY}────────────────────────────────────────────────────────────${C_RESET}"
  echo -e "  ${C_RED}8)${C_RESET} DevSecOps & CVE Defense       ${C_GRAY}(Trivy, Nuclei, Ffuf, Patches)${C_RESET}"
  echo -e "  ${C_RED}9)${C_RESET} Server Exposure & Perimeter   ${C_GRAY}(Shodan, DNSBL, Nmap)${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3|4|5|6|7|8|9) ;;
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
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} LYNIS SYSTEM AUDIT ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Running express configuration and permission audit...${C_RESET}"
      echo ""
      sudo lynis audit system --quick
      mkdir -p "$HOME/.cache/eterna/logs" && chmod 700 "$HOME/.cache/eterna/logs"
      [ -f /var/log/lynis.log ] && sudo install -m 600 -o "$(id -u)" -g "$(id -g)" /var/log/lynis.log "$HOME/.cache/eterna/logs/lynis.log" 2>/dev/null || true
      [ -f /var/log/lynis-report.dat ] && sudo install -m 600 -o "$(id -u)" -g "$(id -g)" /var/log/lynis-report.dat "$HOME/.cache/eterna/logs/lynis-report.dat" 2>/dev/null || true
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} LATEST LYNIS AUDIT REPORT ${C_RESET}"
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
            echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
          fi
        else
          sudo lnav "$LOG_PATH" 2>/dev/null || sudo less "$LOG_PATH"
          _reset_tty
        fi
      else
        echo -e "  ${C_YELLOW}Report not found. Run option 1 (Audit) first.${C_RESET}"
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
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
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} LOCAL PORT SCAN (NMAP) ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Checking open ports on localhost...${C_RESET}"
      echo ""
      nmap -T4 -sT localhost
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    4)
      if ! command -v nmap &>/dev/null; then
        if [ -f "$INSTALLER_FILE" ]; then
          eterna_install_tool "nmap" "pkg" "nmap" "nmap" || { sleep 2; continue; }
        fi
      fi
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} KNOWN VULNERABILITY SCAN (CVE) ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Scanning service versions for known vulnerabilities...${C_RESET}"
      echo -e "  ${C_GRAY}This may take 1-2 minutes.${C_RESET}"
      echo ""
      sudo nmap -sV --script vuln localhost
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    5)
      if ! command -v nmap &>/dev/null; then
        if [ -f "$INSTALLER_FILE" ]; then
          eterna_install_tool "nmap" "pkg" "nmap" "nmap" || { sleep 2; continue; }
        fi
      fi
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} SERVICE AUTHENTICATION AUDIT ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Checking services for blank passwords and anonymous access...${C_RESET}"
      echo ""
      sudo nmap -sV --script auth localhost
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    6)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} QUICK SSL / TLS TEST (TESTSSL.SH) ${C_RESET}"
      echo ""
      install_testssl || continue

      echo -e "${C_YELLOW}Enter domain to test (e.g. example.com):${C_RESET}"
      read -e -p "> " -r TARGET_DOMAIN
      [[ -z "$TARGET_DOMAIN" || "$TARGET_DOMAIN" == "clear" ]] && continue
      TARGET_DOMAIN="${TARGET_DOMAIN#http://}"
      TARGET_DOMAIN="${TARGET_DOMAIN#https://}"
      TARGET_DOMAIN="${TARGET_DOMAIN%%/*}"

      clear
      echo -e "  ${C_CYAN}Executing: testssl.sh -U $TARGET_DOMAIN${C_RESET}"
      echo -e "  ${C_GRAY}ℹ Press Ctrl+C to abort test${C_RESET}"
      echo ""
      testssl.sh -U "$TARGET_DOMAIN"
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    7)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ADVANCED SSL / TLS AUDIT (TESTSSL.SH) ${C_RESET}"
      echo ""
      install_testssl || continue

      echo -e "${C_YELLOW}Select audit mode:${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} Basic audit of any domain     ${C_GRAY}(testssl.sh example.com)${C_RESET}"
      echo -e "  ${C_GREEN}2)${C_RESET} Check local service           ${C_GRAY}(127.0.0.1:8443)${C_RESET}"
      echo -e "  ${C_GREEN}3)${C_RESET} Export report to HTML & JSON  ${C_GRAY}(testssl.sh --html)${C_RESET}"
      echo ""
      read -e -p "Your choice: " -r SSL_CHOICE

      case "$SSL_CHOICE" in
        1)
          echo ""
          echo -e "  ${C_YELLOW}Enter domain (e.g. example.com):${C_RESET}"
          read -e -p "> " -r T_DOM
          [ -z "$T_DOM" ] && continue
          T_DOM="${T_DOM#http://}"
          T_DOM="${T_DOM#https://}"
          T_DOM="${T_DOM%%/*}"
          clear
          echo -e "  ${C_CYAN}Executing: testssl.sh $T_DOM${C_RESET}"
          echo -e "  ${C_GRAY}ℹ Press Ctrl+C to abort test${C_RESET}"
          echo ""
          testssl.sh "$T_DOM"
          ;;
        2)
          echo ""
          echo -e "  ${C_YELLOW}Host and port [127.0.0.1:8443]:${C_RESET}"
          read -e -p "> " -r T_HOST
          T_HOST="${T_HOST:-127.0.0.1:8443}"
          T_HOST="${T_HOST#http://}"
          T_HOST="${T_HOST#https://}"
          clear
          echo -e "  ${C_CYAN}Executing: testssl.sh $T_HOST${C_RESET}"
          echo -e "  ${C_GRAY}ℹ Press Ctrl+C to abort test${C_RESET}"
          echo ""
          testssl.sh "$T_HOST"
          ;;
        3)
          echo ""
          echo -e "  ${C_YELLOW}Enter domain to generate reports:${C_RESET}"
          read -e -p "> " -r T_DOM
          [ -z "$T_DOM" ] && continue
          T_DOM="${T_DOM#http://}"
          T_DOM="${T_DOM#https://}"
          T_DOM="${T_DOM%%/*}"
          clear
          echo -e "  ${C_CYAN}Executing: testssl.sh --html --json $T_DOM${C_RESET}"
          echo -e "  ${C_GRAY}ℹ Press Ctrl+C to abort test${C_RESET}"
          echo ""
          testssl.sh --html --json "$T_DOM"
          echo ""
          echo -e "  ${C_GREEN}✔ Reports saved to current working directory.$(pwd).${C_RESET}"
          ;;
        *) continue ;;
      esac
      echo ""
      echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;

    8)
      while true; do
        _reset_tty
        clear
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 DEVSECOPS & CVE DEFENSE ${C_RESET}"
        echo ""
        echo -e "  ${C_GRAY}ℹ Warning: scan only your own domains (abuse ban risk).${C_RESET}"
        echo ""
        echo -e "${C_YELLOW}Select tool:${C_RESET}"
        echo -e "  ${C_GREEN}1)${C_RESET} Security Patches (CVE)      ${C_GRAY}(OS updates)${C_RESET}"
        echo -e "  ${C_GREEN}2)${C_RESET} Trivy: CVE & secrets        ${C_GRAY}(Docker / project / FS)${C_RESET}"
        echo -e "  ${C_GREEN}3)${C_RESET} Nuclei: external scan       ${C_GRAY}(CVE / RCE templates)${C_RESET}"
        echo -e "  ${C_GREEN}4)${C_RESET} Ffuf: leak fuzzer (Web)     ${C_GRAY}(.env, .git, backups)${C_RESET}"
        echo -e "  ${C_GREEN}5)${C_RESET} Rkhunter: rootkit check     ${C_GRAY}(backdoors & binaries)${C_RESET}"
        echo ""
        WH_CH=""
        read -e -p "Your choice [1-5 / Enter — back]: " WH_CH
        case "$WH_CH" in
          ""|q|Q|clear|c) break ;;
          1)
            clear
            echo ""
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔒 SECURITY PATCHES (CVE) ${C_RESET}"
            echo ""
            if command -v apt-get &>/dev/null; then
              echo -e "  ${C_CYAN}Updating package index...${C_RESET}"
              sudo apt-get update -qq 2>/dev/null || true
              SEC_PKGS=$(apt-get -s upgrade 2>/dev/null | grep '^Inst ' | grep -i security | awk '{print $2}')
              ALL_PKGS=$(apt-get -s upgrade 2>/dev/null | grep '^Inst ' | awk '{print $2}')
              if [ -n "$SEC_PKGS" ]; then
                echo -e "  ${C_RED}Pending security updates (CVE):${C_RESET}"
                printf '    %s\n' $SEC_PKGS
              elif [ -n "$ALL_PKGS" ]; then
                echo -e "  ${C_YELLOW}Security repo clean; pending regular updates:${C_RESET}"
                printf '    %s\n' $ALL_PKGS | head -n 20
              else
                echo -e "  ${C_GREEN}✔ All packages up to date, no pending updates.${C_RESET}"
              fi
              if [ -n "$SEC_PKGS" ] || [ -n "$ALL_PKGS" ]; then
                echo ""
                read -e -p "Install updates now? [y/N]: " _upd_ans
                if [[ "$_upd_ans" =~ ^[Yy]$ ]]; then
                  sudo DEBIAN_FRONTEND=noninteractive apt-get upgrade -yq
                  [ -f /var/run/reboot-required ] && echo -e "\n  ${C_YELLOW}⚠️ Node reboot required to activate kernel patch.${C_RESET}"
                fi
              fi
            elif command -v dnf &>/dev/null; then
              sudo dnf check-update --security || true
              echo ""
              read -e -p "Apply security updates (dnf)? [y/N]: " _upd_ans
              [[ "$_upd_ans" =~ ^[Yy]$ ]] && sudo dnf upgrade -y --security
            elif command -v pacman &>/dev/null; then
              pacman -Qu || echo -e "  ${C_GREEN}✔ No pending updates.${C_RESET}"
              echo ""
              read -e -p "Update system (pacman -Syu)? [y/N]: " _upd_ans
              [[ "$_upd_ans" =~ ^[Yy]$ ]] && sudo pacman -Syu --noconfirm
            else
              echo -e "  ${C_YELLOW}Package manager not supported.${C_RESET}"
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
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔎 TRIVY (CVE & SECRETS) ${C_RESET}"
            echo ""
            echo -e "  ${C_GREEN}1)${C_RESET} Scan Docker image       ${C_GRAY}(e.g. nginx:latest)${C_RESET}"
            echo -e "  ${C_GREEN}2)${C_RESET} Scan directory/project  ${C_GRAY}(CVE + .env/key leaks)${C_RESET}"
            echo ""
            TR_CH=""
            read -e -p "Your choice: " TR_CH
            case "$TR_CH" in
              1)
                echo ""
                echo -e "${C_YELLOW}Image name ${C_GRAY}(e.g. nginx:latest):${C_RESET}"
                read -e -p "> " TR_IMG
                [ -z "$TR_IMG" ] && continue
                clear
                trivy image --scanners vuln,secret "$TR_IMG"
                ;;
              2)
                echo ""
                echo -e "${C_YELLOW}Directory path ${C_GRAY}[default: .]:${C_RESET}"
                read -e -p "> " TR_DIR
                TR_DIR="${TR_DIR:-.}"
                TR_DIR="${TR_DIR/#\~/$HOME}"
                [ ! -d "$TR_DIR" ] && { echo -e "  ${C_RED}❌ Directory not found.${C_RESET}"; sleep 2; continue; }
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
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🎯 NUCLEI (EXTERNAL SCAN) ${C_RESET}"
            echo ""
            echo -e "  ${C_GRAY}ℹ Scan only your own domains and nodes.${C_RESET}"
            echo ""
            echo -e "${C_YELLOW}Target URL or domain ${C_GRAY}(e.g. https://example.com):${C_RESET}"
            read -e -p "> " NUC_URL
            [[ -z "$NUC_URL" || "$NUC_URL" == "clear" ]] && continue
            [[ "$NUC_URL" != http*://* ]] && NUC_URL="https://${NUC_URL}"
            clear
            echo -e "  ${C_CYAN}Running: nuclei -u $NUC_URL -s medium,high,critical${C_RESET}"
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
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌐 FFUF (WEB LEAK FUZZER) ${C_RESET}"
            echo ""
            echo -e "  ${C_GRAY}ℹ Own domains only (abuse ban risk).${C_RESET}"
            echo ""
            echo -e "${C_YELLOW}Base URL ${C_GRAY}(e.g. https://example.com):${C_RESET}"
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
            echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔎 RKHUNTER (ROOTKIT CHECK) ${C_RESET}"
            echo ""
            echo -e "  ${C_CYAN}Checking system binaries and backdoors...${C_RESET}"
            echo ""
            sudo rkhunter --check --sk --rwo || true
            ;;
          *) continue ;;
        esac
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return...${C_RESET}" && read -e -r
      done
      ;;
    9)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌐 SERVER EXPOSURE & PERIMETER ${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}ℹ Manual run: sends target IP to external APIs (Shodan InternetDB, ipinfo.io).${C_RESET}"
      echo -e "  ${C_GRAY}ℹ Scan only your own servers and remote nodes.${C_RESET}"
      echo ""
      echo -e "${C_YELLOW}Node IP or domain ${C_GRAY}(Enter = current server):${C_RESET}"
      read -e -p "> " TARGET_INPUT
      [[ "$TARGET_INPUT" == "clear" || "$TARGET_INPUT" == "q" ]] && continue

      TARGET_HOST="$TARGET_INPUT"
      IS_SELF=false
      if [ -z "$TARGET_INPUT" ]; then
        IS_SELF=true
        TARGET_IP="$(curl -4fsS --max-time 6 https://ipinfo.io/ip 2>/dev/null | tr -d '[:space:]')"
      elif [[ "$TARGET_INPUT" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        TARGET_IP="$TARGET_INPUT"
      else
        TARGET_IP="$(getent ahostsv4 "$TARGET_INPUT" 2>/dev/null | awk 'NR==1{print $1}')"
        [ -z "$TARGET_IP" ] && command -v dig &>/dev/null && TARGET_IP="$(dig +short A "$TARGET_INPUT" 2>/dev/null | grep -E '^[0-9]+\.' | head -n1)"
      fi

      if [ -z "$TARGET_IP" ] || ! [[ "$TARGET_IP" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo ""
        echo -e "  ${C_RED}✖ Failed to resolve target IPv4 address.${C_RESET}"
        echo ""
        echo -e -n "${C_GRAY}Press Enter to return...${C_RESET}" && read -e -r
        continue
      fi

      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌐 EXTERNAL EXPOSURE: ${TARGET_IP} ${C_RESET}"
      echo ""
      [ -n "$TARGET_HOST" ] && [ "$TARGET_HOST" != "$TARGET_IP" ] && echo -e "  ${C_GRAY}Domain:    ${C_RESET}${C_CYAN}${TARGET_HOST}${C_RESET}"

      if [ "$IS_SELF" = true ]; then
        SELF_V6="$(curl -6fsS --max-time 3 https://ipinfo.io/ip 2>/dev/null | tr -d '[:space:]')"
        if [ -n "$SELF_V6" ]; then
          echo -e "  ${C_GRAY}IPv6:      ${C_RESET}${C_YELLOW}${SELF_V6}${C_RESET} ${C_GRAY}(verify IPv6 firewall!)${C_RESET}"
        else
          echo -e "  ${C_GRAY}IPv6:      ${C_RESET}${C_GREEN}none / disabled${C_RESET}"
        fi
      fi

      IPINFO_JSON="$(curl -fsS --max-time 6 "https://ipinfo.io/${TARGET_IP}/json" 2>/dev/null || true)"
      SHODAN_JSON="$(curl -fsS --max-time 6 "https://internetdb.shodan.io/${TARGET_IP}" 2>/dev/null || true)"

      _json_field() {
        local json="$1" key="$2"
        if command -v jq &>/dev/null; then
          printf '%s' "$json" | jq -r "if .${key} == null then \"\" elif (.${key} | type) == \"array\" then (.${key} | join(\", \")) else .${key} end" 2>/dev/null
        elif command -v python3 &>/dev/null; then
          printf '%s' "$json" | python3 -c "import sys,json; d=json.load(sys.stdin); v=d.get('$key'); print(', '.join(map(str,v)) if isinstance(v,list) else ('' if v is None else v))" 2>/dev/null
        fi
      }

      if [ -n "$IPINFO_JSON" ]; then
        _org="$(_json_field "$IPINFO_JSON" "org")"
        _loc="$(_json_field "$IPINFO_JSON" "country") $(_json_field "$IPINFO_JSON" "city")"
        _ptr="$(_json_field "$IPINFO_JSON" "hostname")"
        [ -n "$_org" ] && echo -e "  ${C_GRAY}ASN / ISP: ${C_RESET}$_org"
        [ -n "${_loc// /}" ] && echo -e "  ${C_GRAY}Location:  ${C_RESET}$_loc"
        [ -n "$_ptr" ] && echo -e "  ${C_GRAY}PTR / rDNS:${C_RESET} $_ptr"
      fi

      IFS=. read -r _a _b _c _d <<< "$TARGET_IP"
      _dnsbl_host="${_d}.${_c}.${_b}.${_a}.zen.spamhaus.org"
      _dnsbl=""
      if command -v dig &>/dev/null; then
        _dnsbl="$(dig +short +time=3 +tries=1 "$_dnsbl_host" 2>/dev/null | tr '\n' ' ' | sed 's/ *$//')"
      elif command -v python3 &>/dev/null; then
        _dnsbl="$(python3 -c "import socket; print(socket.gethostbyname('$_dnsbl_host'))" 2>/dev/null || true)"
      fi
      if [[ "$_dnsbl" == 127.255.255.* ]]; then
        echo -e "  ${C_GRAY}DNSBL:     ${C_RESET}${C_GRAY}Skipped (public DNS rejected by Spamhaus)${C_RESET}"
      elif [ -n "$_dnsbl" ]; then
        echo -e "  ${C_GRAY}DNSBL:     ${C_RESET}${C_RED}Listed in Spamhaus (${_dnsbl})${C_RESET}"
      else
        echo -e "  ${C_GRAY}DNSBL:     ${C_RESET}${C_GREEN}Clean (Spamhaus ZEN)${C_RESET}"
      fi

      echo ""
      echo -e "  ${C_YELLOW}Shodan InternetDB (public visibility):${C_RESET}"
      if [ -z "$SHODAN_JSON" ] || [[ "$SHODAN_JSON" == *"No information available"* ]]; then
        echo -e "  ${C_GREEN}✔ No open ports or CVEs indexed by Shodan.${C_RESET}"
      else
        _ports="$(_json_field "$SHODAN_JSON" "ports")"
        _hosts="$(_json_field "$SHODAN_JSON" "hostnames")"
        _tags="$(_json_field "$SHODAN_JSON" "tags")"
        _vulns="$(_json_field "$SHODAN_JSON" "vulns")"
        _cpes="$(_json_field "$SHODAN_JSON" "cpes")"
        echo -e "  ${C_GRAY}Ports:     ${C_RESET}${C_CYAN}${_ports:-none}${C_RESET}"
        [ -n "$_hosts" ] && echo -e "  ${C_GRAY}Hostnames: ${C_RESET}$_hosts"
        [ -n "$_tags" ]  && echo -e "  ${C_GRAY}Tags:      ${C_RESET}${C_YELLOW}$_tags${C_RESET}"
        [ -n "$_cpes" ]  && echo -e "  ${C_GRAY}Services:  ${C_RESET}$_cpes"
        if [ -n "$_vulns" ]; then
          echo -e "  ${C_GRAY}CVEs:      ${C_RESET}${C_RED}$_vulns${C_RESET}"
        else
          echo -e "  ${C_GRAY}CVEs:      ${C_RESET}${C_GREEN}None detected${C_RESET}"
        fi
      fi

      echo ""
      echo -e "${C_YELLOW}Active Perimeter Scan (Nmap):${C_RESET}"
      echo -e "  ${C_GREEN}1)${C_RESET} Top-100 open ports & services ${C_GRAY}(nmap -Pn --top-ports 100 ${TARGET_IP})${C_RESET}"
      echo -e "  ${C_RED}2)${C_RESET} Vulnerability & auth probe    ${C_GRAY}(nmap -Pn -sV --script vuln,auth)${C_RESET}"
      echo -e "  ${C_GRAY}0)${C_RESET} Back"
      echo ""
      read -e -p "Your choice: " EXP_ACT
      case "$EXP_ACT" in
        1|2)
          if ! command -v nmap &>/dev/null && [ -f "$INSTALLER_FILE" ]; then
            eterna_install_tool "nmap" "pkg" "nmap" "nmap" || { sleep 2; continue; }
          fi
          echo ""
          if [ "$EXP_ACT" = "1" ]; then
            nmap -Pn -sV -T4 --top-ports 100 "$TARGET_IP"
          else
            nmap -Pn -sV -T4 --script vuln,auth "$TARGET_IP"
          fi
          echo ""
          echo -e -n "${C_GRAY}Press Enter to return...${C_RESET}" && read -e -r
          ;;
      esac
      ;;
  esac
done
