#!/bin/bash
# i-menu: command
# System timers and scheduler — English locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

# Helper to restore terminal state and echo
_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

# Block exit on Ctrl+C and pause on Ctrl+Z
trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

# Check availability of systemd and cron
HAS_SYSTEMD=0
(command -v systemctl &>/dev/null && command -v systemd-run &>/dev/null) && HAS_SYSTEMD=1
HAS_CRON=0
command -v crontab &>/dev/null && HAS_CRON=1

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} ⏱️ SCHEDULER ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} systemd / cron ${C_RESET} ${C_GRAY}— schedule one-shot/recurring tasks.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}One-shot tasks (systemd-run):${C_RESET}"
  if [ "$HAS_SYSTEMD" -eq 1 ]; then
    echo -e "  ${C_GREEN}1)${C_RESET} Schedule a one-shot job"
    echo -e "  ${C_GREEN}2)${C_RESET} Cancel / stop a timer ${C_GRAY}(systemctl stop)${C_RESET}"
  else
    echo -e "  ${C_GRAY}1) Schedule a one-shot job [unavailable: no systemd]${C_RESET}"
    echo -e "  ${C_GRAY}2) Cancel / stop a timer [unavailable: no systemd]${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Recurring tasks (Cron):${C_RESET}"
  if [ "$HAS_CRON" -eq 1 ]; then
    echo -e "  ${C_GREEN}3)${C_RESET} User recurring tasks ${C_GRAY}(crontab -l / -e)${C_RESET}"
    echo -e "  ${C_GREEN}4)${C_RESET} Root system tasks ${C_GRAY}(sudo crontab -e)${C_RESET}"
  else
    echo -e "  ${C_GRAY}3) User recurring tasks [unavailable: no cron]${C_RESET}"
    echo -e "  ${C_GRAY}4) Root system tasks [unavailable: no cron]${C_RESET}"
  fi
  echo ""

  echo -e "${C_YELLOW}Monitoring & Logs:${C_RESET}"
  if [ "$HAS_SYSTEMD" -eq 1 ]; then
    echo -e "  ${C_GREEN}5)${C_RESET} Active timers table ${C_GRAY}(systemctl list-timers)${C_RESET}"
    echo -e "  ${C_GREEN}6)${C_RESET} Timer execution logs"
  else
    echo -e "  ${C_GRAY}5) Active timers table [unavailable: no systemd]${C_RESET}"
    echo -e "  ${C_GRAY}6) Timer execution logs [unavailable: no systemd]${C_RESET}"
  fi
  echo ""

  CHOICE=""
  read -e -p "Your choice: " -r CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|5|6)
      if [ "$HAS_SYSTEMD" -eq 0 ]; then
        echo ""
        echo -e "  ${C_RED}❌ systemd / systemd-run is unavailable on this system.${C_RESET}"
        echo ""
        echo -e -n "  ${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
        continue
      fi
      ;;
    3|4)
      if [ "$HAS_CRON" -eq 0 ]; then
        echo ""
        echo -e "  ${C_RED}❌ crontab is unavailable on this system.${C_RESET}"
        echo ""
        echo -e -n "  ${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
        continue
      fi
      ;;
    *) continue ;;
  esac

  case "$CHOICE" in
    1)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ SCHEDULE ONE-SHOT JOB ${C_RESET}"
      echo ""
      echo -e "  ${C_CODE_BG}${C_CODE_FG} systemd-run ${C_RESET} ${C_GRAY}— step-by-step setup wizard.${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Step 1 of 3: When should the job run?${C_RESET}"
      echo -e "    ${C_GREEN}1)${C_RESET} In 15 minutes ${C_GRAY}(15m)${C_RESET}"
      echo -e "    ${C_GREEN}2)${C_RESET} In 30 minutes ${C_GRAY}(30m)${C_RESET}"
      echo -e "    ${C_GREEN}3)${C_RESET} In 1 hour ${C_GRAY}(1h)${C_RESET}"
      echo -e "    ${C_GREEN}4)${C_RESET} In 2 hours ${C_GRAY}(2h)${C_RESET}"
      echo -e "    ${C_GREEN}5)${C_RESET} Tomorrow at 04:00 AM ${C_GRAY}(*-*-* 04:00:00)${C_RESET}"
      echo -e "    ${C_GREEN}6)${C_RESET} Tomorrow at 09:00 AM ${C_GRAY}(*-*-* 09:00:00)${C_RESET}"
      echo -e "    ${C_GREEN}7)${C_RESET} Custom time or interval manually"
      echo ""
      TIME_CHOICE=""
      read -e -p "  Select option (1-7, Enter to cancel): " -r TIME_CHOICE
      [ -z "$TIME_CHOICE" ] && continue

      RUN_TIME=""
      FLAG="--on-active"
      case "$TIME_CHOICE" in
        1) RUN_TIME="15m" ;;
        2) RUN_TIME="30m" ;;
        3) RUN_TIME="1h" ;;
        4) RUN_TIME="2h" ;;
        5) RUN_TIME="*-*-* 04:00:00"; FLAG="--on-calendar" ;;
        6) RUN_TIME="*-*-* 09:00:00"; FLAG="--on-calendar" ;;
        7)
          echo ""
          echo -e "  ${C_GRAY}Examples: 45m, 3h, 1d or exact time *-*-* 18:30:00${C_RESET}"
          read -e -p "  Interval / time: " -r RUN_TIME
          [ -z "$RUN_TIME" ] && continue
          if systemd-analyze calendar "$RUN_TIME" &>/dev/null; then
            FLAG="--on-calendar"
          else
            FLAG="--on-active"
          fi
          ;;
        *) continue ;;
      esac

      echo ""
      echo -e "  ${C_YELLOW}Step 2 of 3: Command to execute:${C_RESET}"
      echo -e "  ${C_GRAY}Examples: backup.sh, touch /tmp/done, systemctl restart nginx${C_RESET}"
      RUN_CMD=""
      read -e -p "  Command: " -r RUN_CMD
      [ -z "$RUN_CMD" ] && continue

      echo ""
      echo -e "  ${C_YELLOW}Step 3 of 3: Execution privileges:${C_RESET}"
      IS_ROOT=""
      read -e -p "  Run as root (sudo)? [y/N]: " -r IS_ROOT

      JOB_UNIT="eterna-job-$(date +%s)"
      echo ""
      echo -e "  ${C_GRAY}Registering timer: unit=${JOB_UNIT}, ${FLAG}=${RUN_TIME}...${C_RESET}"
      if [[ "$IS_ROOT" =~ ^[Yy]$ ]]; then
        sudo systemd-run "$FLAG=$RUN_TIME" --unit="$JOB_UNIT" bash -c "$RUN_CMD"
      else
        systemd-run --user "$FLAG=$RUN_TIME" --unit="$JOB_UNIT" bash -c "$RUN_CMD"
      fi

      if [ $? -eq 0 ]; then
        echo ""
        echo -e "  ${C_GREEN}✔ Job successfully scheduled!${C_RESET}"
        echo -e "  ${C_GRAY}Run time: ${RUN_TIME} | Unit: ${JOB_UNIT}.timer${C_RESET}"
      else
        echo ""
        echo -e "  ${C_RED}❌ Failed to create systemd-run timer.${C_RESET}"
      fi
      echo ""
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo -e -n "  ${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;
    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ CANCEL TIMER (SYSTEMCTL STOP) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Active user timers (${USER}):${C_RESET}"
      systemctl --user list-timers --no-pager 2>/dev/null || echo -e "  ${C_GRAY}No user timers found.${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Active system timers:${C_RESET}"
      systemctl list-timers --no-pager | head -n 10
      echo ""
      echo -e "  ${C_GRAY}Enter unit name to stop (e.g. eterna-job-12345.timer):${C_RESET}"
      echo -e "  ${C_GRAY}(Leave empty and press Enter to cancel)${C_RESET}"
      echo ""
      STOP_UNIT=""
      read -e -p "  Unit name: " -r STOP_UNIT
      [ -z "$STOP_UNIT" ] && continue

      [[ "$STOP_UNIT" != *.* ]] && STOP_UNIT="${STOP_UNIT}.timer"

      echo ""
      if systemctl --user is-active "$STOP_UNIT" &>/dev/null; then
        systemctl --user stop "$STOP_UNIT" && echo -e "  ${C_GREEN}✔ User timer $STOP_UNIT stopped.${C_RESET}"
      elif sudo systemctl is-active "$STOP_UNIT" &>/dev/null; then
        sudo systemctl stop "$STOP_UNIT" && echo -e "  ${C_GREEN}✔ System timer $STOP_UNIT stopped.${C_RESET}"
      else
        echo -e "  ${C_RED}❌ Timer $STOP_UNIT not found or already inactive.${C_RESET}"
      fi
      echo ""
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo -e -n "  ${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;
    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ CRON TASKS (${USER}) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Current crontab tasks for user (${USER}):${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      crontab -l 2>/dev/null || echo -e "  ${C_GRAY}(No crontab entries)${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo ""
      EDIT_CRON=""
      read -e -p "  Open crontab editor (crontab -e)? [Y/n]: " -r EDIT_CRON
      if [[ -z "$EDIT_CRON" || "$EDIT_CRON" =~ ^[Yy]$ ]]; then
        clear
        crontab -e
      fi
      ;;
    4)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ SYSTEM CRON TASKS (ROOT) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Current system crontab tasks (root):${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      sudo crontab -l 2>/dev/null || echo -e "  ${C_GRAY}(No system crontab entries)${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo ""
      EDIT_CRON=""
      read -e -p "  Open root crontab editor (sudo crontab -e)? [Y/n]: " -r EDIT_CRON
      if [[ -z "$EDIT_CRON" || "$EDIT_CRON" =~ ^[Yy]$ ]]; then
        clear
        sudo crontab -e
      fi
      ;;
    5)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ ACTIVE TIMERS TABLE ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}System timers (systemctl list-timers):${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      systemctl list-timers --no-pager
      echo ""
      echo -e "  ${C_YELLOW}User timers (${USER}):${C_RESET}"
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      systemctl --user list-timers --no-pager 2>/dev/null || echo -e "  ${C_GRAY}No user timers found.${C_RESET}"
      echo ""
      echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
      echo -e -n "  ${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      ;;
    6)
      clear
      if command -v lnav &>/dev/null; then
        journalctl -u "*.timer" -u "*.service" -n 500 --no-pager 2>/dev/null | lnav -t
      else
        echo ""
        echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🗓️ TIMER LOGS (JOURNALCTL) ${C_RESET}"
        echo ""
        echo -e "  ${C_YELLOW}Recent timer execution logs (journalctl):${C_RESET}"
        echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
        journalctl -u "*.timer" -n 25 --no-pager 2>/dev/null || journalctl --user -u "*.timer" -n 25 --no-pager
        echo -e "  ${C_GRAY}-----------------------------------------${C_RESET}"
        echo ""
        echo -e -n "  ${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
      fi
      ;;
  esac
  _reset_tty
done
