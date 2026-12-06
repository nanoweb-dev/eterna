#!/bin/bash
# i-menu: combined
# Procs process monitor — English locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Block exit on Ctrl+C and pause on Ctrl+Z
_reset_tty() {
  stty sane echo iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h\033[?7h' 2>/dev/null
}

trap '_reset_tty; exec bash "$0" "$@"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📊 PROCESSES (PROCS) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} procs ${C_RESET} ${C_GRAY}— process tree and resource monitoring.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select operating mode:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Full process list ${C_GRAY}(less pager)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Process tree ${C_GRAY}(less pager)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Real-time monitoring ${C_GRAY}(5 sec)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Search process ${C_GRAY}(by name or PID)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Resource summary ${C_GRAY}(group RAM/CPU)${C_RESET}"
  echo -e "  ${C_GRAY}6) Node specs${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Hotkeys:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Navigation${C_RESET}"
  echo -e "  ${C_GRAY}[PgUp] / [PgDn]     — Scroll pages (in pager)${C_RESET}"
  echo -e "  ${C_GRAY}[/] + [n/N]         — Search and matches (in pager)${C_RESET}"
  echo -e "  ${C_GRAY}[n] / [p]           — Next / prev sort column (in watch)${C_RESET}"
  echo -e "  ${C_GRAY}[a] / [d]           — Sort ascending / descending (in watch)${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Quit${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " -r CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3|4|5|6) ;;
    *) continue ;;
  esac

  # Lazy install: fires only when user triggers launch
  # procs — static binary (MIT) from vendor bundle or GitHub release.
  eterna_install_tool "procs" "bin" "procs" \
    "https://github.com/dalance/procs/releases/download/v0.14.12/procs-v0.14.12-${A_X86}-linux.zip" "procs" || continue

  case "$CHOICE" in
    1)
      clear
      procs --color always --pager disable | LESS="-SRK" less -SRK
      ;;
    2)
      clear
      procs --tree --color always --pager disable | LESS="-SRK" less -SRK
      ;;
    3)
      clear
      procs --watch --watch-interval 5 --sortd cpu
      ;;
    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ⚙ PROCESSES (PROCS) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Enter process name or PID ${C_GRAY}(e.g. nginx, sshd, 1234):${C_RESET}"
      echo -e "  ${C_GRAY}(Leave empty and press Enter to return to menu)${C_RESET}"
      echo ""
      SEARCH_QUERY=""
      read -e -p "> " -r SEARCH_QUERY
      [ -z "$SEARCH_QUERY" ] && continue
      clear
      procs --tree "$SEARCH_QUERY" --color always --pager disable | LESS="-SRK" less -SRK
      ;;
    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📊 RESOURCE SUMMARY ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Enter process or group name ${C_GRAY}(e.g. eterna, docker, nginx):${C_RESET}"
      echo -e "  ${C_GRAY}(Leave empty and press Enter to return to menu)${C_RESET}"
      echo ""
      SEARCH_QUERY=""
      read -e -p "> " -r SEARCH_QUERY
      [ -z "$SEARCH_QUERY" ] && continue

      _stop_loop=0
      trap '_stop_loop=1' SIGINT
      printf '\033[?7l' 2>/dev/null

      while [ "$_stop_loop" -eq 0 ]; do
        clear
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📊 SUMMARY: $SEARCH_QUERY ${C_RESET} ${C_GRAY}(interval: 5 sec)${C_RESET}"
        echo ""
        COLS=$(tput cols 2>/dev/null || echo 90)
        NPROC=$(nproc 2>/dev/null || echo 1)
        TOTAL_MEM_KB=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 1)
        RAW_STATS=$(ps -eo pid,rss,%cpu,comm,args 2>/dev/null | awk -v q="$SEARCH_QUERY" -v cols="$COLS" -v nproc="$NPROC" -v tot_mem="$TOTAL_MEM_KB" '
        BEGIN { count=0; total_rss=0; total_cpu=0; top_idx=0 }
        NR > 1 {
          line = tolower($0)
          q_low = tolower(q)
          if (index(line, q_low) > 0 && index(line, "awk -v q=") == 0) {
            count++
            total_rss += $2
            total_cpu += $3
            cmd=""
            for(i=5; i<=NF; i++) cmd = cmd $i " "
            if ($2 >= 1048576) {
              r_str = sprintf("%6.2f GB", $2 / 1048576)
            } else {
              r_str = sprintf("%6.1f MB", $2 / 1024)
            }
            max_cmd_len = cols - 35
            if (max_cmd_len > 10 && length(cmd) > max_cmd_len) {
              cmd = substr(cmd, 1, max_cmd_len)
            }
            row = sprintf("  \033[33m%7d\033[0m   \033[38;5;75m%5.1f%%\033[0m   \033[38;5;75m%9s\033[0m   %s", $1, $3, r_str, cmd)
            top_rows[top_idx++] = sprintf("%012d|%s", $2, row)
          }
        }
        END {
          if (count == 0) {
            print "EMPTY"
            exit
          }
          if (total_rss >= 1048576) {
            total_ram_str = sprintf("%.2f GB", total_rss / 1048576)
          } else {
            total_ram_str = sprintf("%.1f MB", total_rss / 1024)
          }
          node_cpu = (nproc > 0) ? (total_cpu / nproc) : total_cpu
          node_ram = (tot_mem > 0) ? (total_rss / tot_mem * 100) : 0
          printf "STATS|%d|%s|%.1f|%.1f|%.1f\n", count, total_ram_str, total_cpu, node_cpu, node_ram
          for (i=0; i<top_idx; i++) {
            for (j=i+1; j<top_idx; j++) {
              if (top_rows[i] < top_rows[j]) {
                tmp = top_rows[i]; top_rows[i] = top_rows[j]; top_rows[j] = tmp
              }
            }
          }
          for (i=0; i<top_idx; i++) {
            split(top_rows[i], p, "|")
            print p[2]
          }
        }
        ')

        if [ "$RAW_STATS" = "EMPTY" ] || [ -z "$RAW_STATS" ]; then
          echo -e "  ${C_GRAY}No processes found for query «${SEARCH_QUERY}».${C_RESET}"
        else
          STATS_LINE=$(echo "$RAW_STATS" | head -n 1)
          P_COUNT=$(echo "$STATS_LINE" | cut -d'|' -f2)
          P_RAM=$(echo "$STATS_LINE" | cut -d'|' -f3)
          P_CPU=$(echo "$STATS_LINE" | cut -d'|' -f4)
          NODE_CPU=$(echo "$STATS_LINE" | cut -d'|' -f5)
          NODE_RAM=$(echo "$STATS_LINE" | cut -d'|' -f6)

          echo -e "  ${C_YELLOW}Processes:${C_RESET} ${C_BOLD}${P_COUNT}${C_RESET}  ·  ${C_YELLOW}Total RAM:${C_RESET} ${C_BOLD}${P_RAM}${C_RESET} ${C_GRAY}(${NODE_RAM}% node)${C_RESET}  ·  ${C_YELLOW}Total CPU:${C_RESET} ${C_BOLD}${P_CPU}%${C_RESET} ${C_GRAY}(${NODE_CPU}% node / ${NPROC} CPU)${C_RESET}"
          echo ""
          echo -e "  ${C_YELLOW}Process list by RAM:${C_RESET}"
          echo -e "  ${C_GRAY}    PID       CPU         RAM   Command${C_RESET}"
          echo "$RAW_STATS" | sed 1d
        fi

        echo ""
        echo -e "  ${C_GRAY}[q] — Return to menu${C_RESET}"
        KEY=""
        read -s -n 1 -t 5 KEY 2>/dev/null
        case "$KEY" in
          q|Q|$'\e') break ;;
        esac
      done

      trap '_reset_tty; exec bash "$0" "$@"' SIGINT
      _reset_tty
      ;;
    6)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🖥️ NODE SPECIFICATIONS ${C_RESET}"
      echo ""
      _fmt_kb() {
        awk -v k="$1" 'BEGIN {
          if (k >= 1000000000) printf "%.1f TB", k / 1048576000;
          else if (k >= 1000000) printf "%.1f GB", k / 1048576;
          else if (k >= 1000) printf "%.1f MB", k / 1024;
          else printf "%d KB", k;
        }'
      }
      _fmt_val() {
        awk -v k="$1" 'BEGIN {
          if (k >= 1000000000) printf "%.1f", k / 1048576000;
          else if (k >= 1000000) printf "%.1f", k / 1048576;
          else if (k >= 1000) printf "%.1f", k / 1024;
          else printf "%d", k;
        }'
      }
      _fmt_unit() {
        awk -v k="$1" 'BEGIN {
          if (k >= 1000000000) printf "TB";
          else if (k >= 1000000) printf "GB";
          else if (k >= 1000) printf "MB";
          else printf "KB";
        }'
      }
      NPROC=$(nproc 2>/dev/null || echo 1)
      CPU_MODEL=$(grep -m1 "model name" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | sed 's/^[ \t]*//' || echo "CPU")
      CPU_GHZ_VAL=$(grep -m1 "cpu MHz" /proc/cpuinfo 2>/dev/null | awk '{printf "%.2f", $4 / 1000}')
      [ -z "$CPU_GHZ_VAL" ] && CPU_GHZ_VAL=$(awk '{printf "%.2f", $1 / 1000000}' /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq 2>/dev/null)
      [ -z "$CPU_GHZ_VAL" ] && CPU_GHZ_VAL=$(lscpu 2>/dev/null | awk -F: '/CPU max MHz|CPU MHz/ {gsub(/ /, "", $2); if ($2 > 0) {printf "%.2f", $2 / 1000; exit}}')
      if [ -n "$CPU_GHZ_VAL" ]; then
        CPU_FREQ_STR=" ${C_GRAY}@${C_RESET} ${C_BOLD}${CPU_GHZ_VAL}${C_RESET} ${C_GRAY}GHz${C_RESET}"
      else
        CPU_FREQ_STR=""
      fi
      MEM_TOTAL_KB=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
      MEM_AVAIL_KB=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
      MEM_USED_KB=$((MEM_TOTAL_KB - MEM_AVAIL_KB))
      RAM_VAL=$(_fmt_val "$MEM_TOTAL_KB")
      RAM_UNIT=$(_fmt_unit "$MEM_TOTAL_KB")
      RAM_AVAIL=$(_fmt_kb "$MEM_AVAIL_KB")
      RAM_USED=$(_fmt_kb "$MEM_USED_KB")
      DISK_TOTAL_KB=$(df -k / 2>/dev/null | awk 'NR==2 {print $2}')
      DISK_AVAIL_KB=$(df -k / 2>/dev/null | awk 'NR==2 {print $4}')
      DISK_VAL=$(_fmt_val "$DISK_TOTAL_KB")
      DISK_UNIT=$(_fmt_unit "$DISK_TOTAL_KB")
      DISK_AVAIL=$(_fmt_kb "$DISK_AVAIL_KB")
      OS_NAME=$(grep -m1 "^PRETTY_NAME=" /etc/os-release 2>/dev/null | cut -d= -f2 | tr -d '"' || uname -s)
      KERNEL=$(uname -r 2>/dev/null | cut -d- -f1)
      ARCH=$(uname -m 2>/dev/null)
      UPTIME_STR=$(uptime -p 2>/dev/null | sed 's/^up //' || uptime)

      SWAP_TOTAL_KB=$(awk '/^SwapTotal:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
      SWAP_FREE_KB=$(awk '/^SwapFree:/ {print $2}' /proc/meminfo 2>/dev/null || echo 0)
      if [ "$SWAP_TOTAL_KB" -gt 0 ]; then
        SWAP_VAL=$(_fmt_val "$SWAP_TOTAL_KB")
        SWAP_UNIT=$(_fmt_unit "$SWAP_TOTAL_KB")
        SWAP_USED_KB=$((SWAP_TOTAL_KB - SWAP_FREE_KB))
        SWAP_STR="${C_BOLD}${SWAP_VAL}${C_RESET} ${C_GRAY}${SWAP_UNIT} (used: $(_fmt_kb "$SWAP_USED_KB"), free: $(_fmt_kb "$SWAP_FREE_KB"))${C_RESET}"
      else
        SWAP_STR="${C_GRAY}disabled (0 B)${C_RESET}"
      fi

      # Telemetry: Virtualization environment
      VIRT=$(systemd-detect-virt 2>/dev/null || echo "none")
      case "$VIRT" in
        wsl)             VIRT_STR="${C_BOLD}WSL2${C_RESET} ${C_GRAY}(Windows Subsystem for Linux)${C_RESET}" ;;
        kvm)             VIRT_STR="${C_BOLD}KVM${C_RESET} ${C_GRAY}(cloud virtual server / VDS)${C_RESET}" ;;
        qemu)            VIRT_STR="${C_BOLD}QEMU${C_RESET} ${C_GRAY}(virtual machine)${C_RESET}" ;;
        vmware)          VIRT_STR="${C_BOLD}VMware${C_RESET}" ;;
        oracle)          VIRT_STR="${C_BOLD}VirtualBox${C_RESET}" ;;
        xen)             VIRT_STR="${C_BOLD}Xen${C_RESET} ${C_GRAY}(Hypervisor)${C_RESET}" ;;
        lxc|lxc-libvirt) VIRT_STR="${C_BOLD}LXC${C_RESET} ${C_GRAY}(container / Proxmox)${C_RESET}" ;;
        docker)          VIRT_STR="${C_BOLD}Docker${C_RESET} ${C_GRAY}(container)${C_RESET}" ;;
        none)            VIRT_STR="${C_BOLD}Physical server${C_RESET} ${C_GRAY}(Bare-metal)${C_RESET}" ;;
        *)               VIRT_STR="${C_BOLD}${VIRT}${C_RESET}" ;;
      esac

      # Telemetry: Battery (smart detection)
      BAT_STR=""
      for _b in /sys/class/power_supply/BAT* /sys/class/power_supply/battery; do
        if [ -d "$_b" ]; then
          _cap=$(cat "$_b/capacity" 2>/dev/null)
          _stat=$(cat "$_b/status" 2>/dev/null)
          if [ -n "$_cap" ]; then
            case "$_stat" in
              Charging)       _stat_en="charging" ;;
              Discharging)    _stat_en="discharging" ;;
              "Not charging") _stat_en="on AC" ;;
              Full)           _stat_en="full" ;;
              *)              _stat_en="$_stat" ;;
            esac
            BAT_STR="${C_BOLD}${_cap}%${C_RESET} ${C_GRAY}(${_stat_en})${C_RESET}"
            break
          fi
        fi
      done

      # Telemetry: Load Average
      LOAD_1=$(awk '{print $1}' /proc/loadavg 2>/dev/null || echo 0)
      LOAD_5=$(awk '{print $2}' /proc/loadavg 2>/dev/null || echo 0)
      LOAD_15=$(awk '{print $3}' /proc/loadavg 2>/dev/null || echo 0)
      LOAD_PCT=$(awk -v l="$LOAD_1" -v n="$NPROC" 'BEGIN { printf "%d", (l / (n > 0 ? n : 1)) * 100 }')
      if [ "$LOAD_PCT" -ge 100 ]; then
        LOAD_COLOR="${C_RED}"
        LOAD_STATUS="overload"
      elif [ "$LOAD_PCT" -ge 70 ]; then
        LOAD_COLOR="${C_YELLOW}"
        LOAD_STATUS="elevated"
      else
        LOAD_COLOR="${C_GREEN}"
        LOAD_STATUS="normal"
      fi

      # Telemetry: CPU Temp (if sensor available)
      CPU_TEMP=""
      for _t in /sys/class/thermal/thermal_zone*/temp /sys/class/hwmon/hwmon*/temp1_input; do
        if [ -f "$_t" ]; then
          _raw=$(cat "$_t" 2>/dev/null)
          if [ -n "$_raw" ] && [ "$_raw" -gt 0 ] 2>/dev/null; then
            _c=$((_raw / 1000))
            if [ "$_c" -gt 15 ] && [ "$_c" -lt 120 ]; then
              CPU_TEMP="${_c}°C"
              break
            fi
          fi
        fi
      done

      echo -e "  ${C_YELLOW}Processor:${C_RESET}   ${C_BOLD}${NPROC}${C_RESET} ${C_GRAY}vCPU${C_RESET}${CPU_FREQ_STR} ${C_GRAY}(${CPU_MODEL})${C_RESET}"
      echo -e "  ${C_YELLOW}Memory RAM:${C_RESET}  ${C_BOLD}${RAM_VAL}${C_RESET} ${C_GRAY}${RAM_UNIT} (used: ${RAM_USED}, available: ${RAM_AVAIL})${C_RESET}"
      echo -e "  ${C_YELLOW}Swap memory:${C_RESET} ${SWAP_STR}"
      echo -e "  ${C_YELLOW}Disk (/):${C_RESET}    ${C_BOLD}${DISK_VAL}${C_RESET} ${C_GRAY}${DISK_UNIT} (free: ${DISK_AVAIL})${C_RESET}"
      echo -e "  ${C_YELLOW}OS / Kernel:${C_RESET} ${C_BOLD}${OS_NAME}${C_RESET} ${C_GRAY}(${ARCH}) · Kernel: ${KERNEL}${C_RESET}"
      echo -e "  ${C_YELLOW}Uptime:${C_RESET}      ${C_GRAY}${UPTIME_STR}${C_RESET}"
      echo -e "  ${C_GRAY}──────────────────────────────────────────────────${C_RESET}"
      echo -e "  ${C_YELLOW}Environment:${C_RESET} ${VIRT_STR}"
      [ -n "$BAT_STR" ] && echo -e "  ${C_YELLOW}Battery:${C_RESET}     ${BAT_STR}"
      [ -n "$CPU_TEMP" ] && echo -e "  ${C_YELLOW}CPU Temp:${C_RESET}    ${C_BOLD}${CPU_TEMP}${C_RESET}"
      echo -e "  ${C_YELLOW}Load avg (LA):${C_RESET} ${C_GREEN}${LOAD_1} · ${LOAD_5} · ${LOAD_15}${C_RESET} ${C_GRAY}(1/5/15 min)${C_RESET} · ${LOAD_COLOR}${LOAD_PCT}% node (${LOAD_STATUS})${C_RESET}"
      echo ""
      read -e -p "Press Enter to return to menu..." -r
      ;;
  esac
  _reset_tty
done
