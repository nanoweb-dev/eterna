#!/usr/bin/env bash
# Minimal node timeline collector for eterna-moon.
# Reads /proc and /sys, runs optional systemd/docker checks under timeout,
# and appends a single CSV row per invocation with flock serialization.

set -euo pipefail

CSV_PATH="${1:-${ETERNA_MOON_CSV:-$HOME/.local/share/eterna-moon/metrics.csv}}"
MAX_ROWS="${ETERNA_MOON_MAX_ROWS:-20160}"
HEADER="ts,cpu_user,cpu_iowait,cpu_steal,mem_used_pct,mem_avail_mb,swap_pct,oom_count,load1,load5,temp_c,disk_read_kbs,disk_write_kbs,disk_used_pct,inode_used_pct,net_rx_kbs,net_tx_kbs,net_err,net_tcp_est,svc_failed,docker_restarting,reboot"

CSV_DIR="$(dirname "$CSV_PATH")"
STATE_FILE="${CSV_DIR}/.collector.state"
LOCK_FILE="${CSV_DIR}/.collector.lock"

mkdir -p "$CSV_DIR"

exec 9>"$LOCK_FILE"
if command -v flock >/dev/null 2>&1; then
  flock -w 5 9 || exit 0
fi

NOW="$(date +%s)"

# CPU totals from /proc/stat
read -r _ c_user c_nice c_sys c_idle c_iowait c_irq c_softirq c_steal _ < /proc/stat
c_total=$((c_user + c_nice + c_sys + c_idle + c_iowait + c_irq + c_softirq + c_steal))
c_user_all=$((c_user + c_nice))

# Disk sectors (512B) from /proc/diskstats, skipping partitions/loop/ram
read -r d_read_sec d_write_sec < <(awk '
  $3 !~ /^(loop|ram|dm-)/ && $3 ~ /^(sd[a-z]+|vd[a-z]+|xvd[a-z]+|nvme[0-9]+n[0-9]+)$/ {
    r += $6; w += $10
  }
  END { printf "%.0f %.0f\n", r+0, w+0 }
' /proc/diskstats 2>/dev/null || echo "0 0")

# Network bytes and errors/drops from /proc/net/dev (exclude lo)
read -r n_rx n_tx n_err < <(awk -F'[: ]+' '
  NR > 2 && $2 != "lo" && $2 != "" {
    rx += $3; tx += $11; err += $5 + $6 + $13 + $14
  }
  END { printf "%.0f %.0f %.0f\n", rx+0, tx+0, err+0 }
' /proc/net/dev 2>/dev/null || echo "0 0 0")

# OOM counter from /proc/vmstat
oom_total="$(awk '/^oom_kill / { print $2 }' /proc/vmstat 2>/dev/null || echo 0)"
oom_total="${oom_total:-0}"

# Boot ID for reboot marker
boot_id="$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo "")"

# Load previous snapshot to compute rates
prev_ts=0 prev_total=0 prev_user=0 prev_iowait=0 prev_steal=0
prev_dr=0 prev_dw=0 prev_rx=0 prev_tx=0 prev_nerr=0 prev_oom=0 prev_boot=""
if [ -f "$STATE_FILE" ]; then
  # shellcheck disable=SC1090
  source "$STATE_FILE" 2>/dev/null || true
fi

cat > "${STATE_FILE}.tmp" <<EOF
prev_ts=$NOW
prev_total=$c_total
prev_user=$c_user_all
prev_iowait=$c_iowait
prev_steal=$c_steal
prev_dr=$d_read_sec
prev_dw=$d_write_sec
prev_rx=$n_rx
prev_tx=$n_tx
prev_nerr=$n_err
prev_oom=$oom_total
prev_boot="$boot_id"
EOF
mv -f "${STATE_FILE}.tmp" "$STATE_FILE"

dt=$((NOW - prev_ts))
reboot_flag=0
if [ -n "$prev_boot" ] && [ "$boot_id" != "$prev_boot" ]; then
  reboot_flag=1
fi

cpu_user="0.0" cpu_iowait="0.0" cpu_steal="0.0"
disk_read_kbs="0.0" disk_write_kbs="0.0"
net_rx_kbs="0.0" net_tx_kbs="0.0"
net_err_d=0 oom_d=0

if [ "$prev_ts" -gt 0 ] && [ "$dt" -gt 0 ] && [ "$reboot_flag" -eq 0 ]; then
  d_tot=$((c_total - prev_total))
  if [ "$d_tot" -gt 0 ]; then
    cpu_user="$(awk -v a="$((c_user_all - prev_user))" -v b="$d_tot" 'BEGIN { printf "%.1f", (a>0?a:0)*100/b }')"
    cpu_iowait="$(awk -v a="$((c_iowait - prev_iowait))" -v b="$d_tot" 'BEGIN { printf "%.1f", (a>0?a:0)*100/b }')"
    cpu_steal="$(awk -v a="$((c_steal - prev_steal))" -v b="$d_tot" 'BEGIN { printf "%.1f", (a>0?a:0)*100/b }')"
  fi
  disk_read_kbs="$(awk -v d="$((d_read_sec - prev_dr))" -v t="$dt" 'BEGIN { printf "%.1f", (d>0?d:0)*512/1024/t }')"
  disk_write_kbs="$(awk -v d="$((d_write_sec - prev_dw))" -v t="$dt" 'BEGIN { printf "%.1f", (d>0?d:0)*512/1024/t }')"
  net_rx_kbs="$(awk -v d="$((n_rx - prev_rx))" -v t="$dt" 'BEGIN { printf "%.1f", (d>0?d:0)/1024/t }')"
  net_tx_kbs="$(awk -v d="$((n_tx - prev_tx))" -v t="$dt" 'BEGIN { printf "%.1f", (d>0?d:0)/1024/t }')"
  net_err_d=$((n_err - prev_nerr)); [ "$net_err_d" -lt 0 ] && net_err_d=0
  oom_d=$((oom_total - prev_oom)); [ "$oom_d" -lt 0 ] && oom_d=0
fi

# Memory and swap from /proc/meminfo
read -r mem_used_pct mem_avail_mb swap_pct < <(awk '
  /^MemTotal:/     { mt=$2 }
  /^MemAvailable:/ { ma=$2 }
  /^SwapTotal:/    { st=$2 }
  /^SwapFree:/     { sf=$2 }
  END {
    mp = (mt > 0) ? (mt - ma) * 100 / mt : 0
    am = ma / 1024
    sp = (st > 0) ? (st - sf) * 100 / st : 0
    printf "%.1f %.0f %.1f\n", mp, am, sp
  }
' /proc/meminfo)

# Load averages
read -r load1 load5 _ < /proc/loadavg

# Optional thermal zone temperature (millidegrees Celsius)
temp_c="-1"
for tz in /sys/class/thermal/thermal_zone*/temp; do
  if [ -r "$tz" ]; then
    raw="$(cat "$tz" 2>/dev/null || echo "")"
    if [[ "$raw" =~ ^[0-9]+$ ]] && [ "$raw" -gt 0 ]; then
      temp_c="$(awk -v r="$raw" 'BEGIN { printf "%.1f", r/1000 }')"
      break
    fi
  fi
done

# Root filesystem usage and inodes
disk_used_pct="$(df -P / 2>/dev/null | awk 'NR==2 { gsub("%","",$5); print $5+0 }' || echo 0)"
inode_used_pct="$(df -Pi / 2>/dev/null | awk 'NR==2 { gsub("%","",$5); print $5+0 }' || echo 0)"

# TCP ESTABLISHED count (state 01 in /proc/net/tcp*)
net_tcp_est="$(awk '$4 == "01" { c++ } END { print c+0 }' /proc/net/tcp /proc/net/tcp6 2>/dev/null || echo 0)"

# Optional systemd failed units (short timeout, -1 when absent)
svc_failed="-1"
if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
  svc_failed="$(timeout 2 systemctl list-units --state=failed --no-legend --plain 2>/dev/null | awk 'NF { c++ } END { print c+0 }' || echo -1)"
fi

# Optional Docker restarting containers (short timeout, -1 when absent)
docker_restarting="-1"
if command -v docker >/dev/null 2>&1; then
  if out="$(timeout 2 docker ps -q --filter status=restarting 2>/dev/null)"; then
    docker_restarting="$(printf '%s\n' "$out" | awk 'NF { c++ } END { print c+0 }')"
  fi
fi

# Initialize header if file is missing or empty
if [ ! -s "$CSV_PATH" ]; then
  printf '%s\n' "$HEADER" > "$CSV_PATH"
fi

printf '%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n' \
  "$NOW" "$cpu_user" "$cpu_iowait" "$cpu_steal" \
  "$mem_used_pct" "$mem_avail_mb" "$swap_pct" "$oom_d" \
  "$load1" "$load5" "$temp_c" \
  "$disk_read_kbs" "$disk_write_kbs" "$disk_used_pct" "$inode_used_pct" \
  "$net_rx_kbs" "$net_tx_kbs" "$net_err_d" "$net_tcp_est" \
  "$svc_failed" "$docker_restarting" "$reboot_flag" \
  >> "$CSV_PATH"

# Rotate atomically when file exceeds MAX_ROWS + header
line_count="$(wc -l < "$CSV_PATH")"
if [ "$line_count" -gt $((MAX_ROWS + 100)) ]; then
  {
    printf '%s\n' "$HEADER"
    tail -n "$MAX_ROWS" "$CSV_PATH"
  } > "${CSV_PATH}.tmp"
  mv -f "${CSV_PATH}.tmp" "$CSV_PATH"
fi

# Evaluate alert transitions according to alerts.conf (stateful deduplication).
ALERTS_CONF="${CSV_DIR}/alerts.conf"
ALERTS_LOG="${ETERNA_MOON_ALERTS:-${CSV_DIR}/alerts.log}"
ALERTS_STATE="${CSV_DIR}/.alerts.state"
ALERT_LEVEL="critical"
WEBHOOK_URL=""
if [ -f "$ALERTS_CONF" ]; then
  # shellcheck disable=SC1090
  source "$ALERTS_CONF" 2>/dev/null || true
fi
ALERT_LEVEL="$(printf '%s' "${ALERT_LEVEL:-critical}" | tr '[:upper:]' '[:lower:]')"

if [ "$ALERT_LEVEL" != "off" ]; then
  # Build current active keys as "KEY|SEV|MSG"
  cur_alerts=""
  _add_alert() {
    local key="$1" sev="$2" msg="$3"
    case "$ALERT_LEVEL" in
      critical|crit) [ "$sev" = "CRIT" ] || return 0 ;;
      warning|warn)  [ "$sev" = "CRIT" ] || [ "$sev" = "WARN" ] || return 0 ;;
      all)           ;;
      *)             [ "$sev" = "CRIT" ] || return 0 ;;
    esac
    cur_alerts+="${key}|${sev}|${msg}"$'\n'
  }

  awk -v v="$cpu_iowait" 'BEGIN{exit !(v>=25)}' && _add_alert "cpu_iowait" "CRIT" "CPU iowait ${cpu_iowait}%"
  awk -v v="$cpu_user" 'BEGIN{exit !(v>=95)}'   && _add_alert "cpu_user"   "CRIT" "CPU usage ${cpu_user}%"
  awk -v v="$cpu_user" 'BEGIN{exit !(v>=80 && v<95)}' && _add_alert "cpu_user_w" "WARN" "CPU usage ${cpu_user}%"
  [ "$oom_d" -gt 0 ] && _add_alert "oom" "CRIT" "OOM killer events: ${oom_d}"
  awk -v v="$mem_used_pct" 'BEGIN{exit !(v>=92)}' && _add_alert "mem" "CRIT" "RAM usage ${mem_used_pct}%"
  awk -v v="$mem_used_pct" 'BEGIN{exit !(v>=82 && v<92)}' && _add_alert "mem_w" "WARN" "RAM usage ${mem_used_pct}%"
  awk -v v="$disk_used_pct" 'BEGIN{exit !(v>=92)}' && _add_alert "disk" "CRIT" "Root disk ${disk_used_pct}%"
  awk -v v="$disk_used_pct" 'BEGIN{exit !(v>=85 && v<92)}' && _add_alert "disk_w" "WARN" "Root disk ${disk_used_pct}%"
  awk -v v="$inode_used_pct" 'BEGIN{exit !(v>=92)}' && _add_alert "inodes" "CRIT" "Inodes ${inode_used_pct}%"
  [ "$net_err_d" -ge 10 ] && _add_alert "net_err" "CRIT" "Network errors/drops: ${net_err_d}"
  [ "$net_err_d" -gt 0 ] && [ "$net_err_d" -lt 10 ] && _add_alert "net_err_w" "WARN" "Network errors/drops: ${net_err_d}"
  [ "$svc_failed" -gt 0 ] && _add_alert "svc_failed" "CRIT" "systemd failed units: ${svc_failed}"
  [ "$docker_restarting" -gt 0 ] && _add_alert "docker_restarting" "CRIT" "Docker restarting containers: ${docker_restarting}"
  [ "$reboot_flag" -eq 1 ] && _add_alert "reboot" "INFO" "Node reboot detected"

  prev_keys=""
  [ -f "$ALERTS_STATE" ] && prev_keys="$(cat "$ALERTS_STATE")"
  new_keys=""
  iso_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  while IFS='|' read -r key sev msg; do
    [ -z "$key" ] && continue
    new_keys+="${key}"$'\n'
    if ! printf '%s\n' "$prev_keys" | grep -qxF "$key"; then
      line="${iso_ts} [${sev}] ${msg}"
      printf '%s\n' "$line" >> "$ALERTS_LOG"
      if command -v eterna-moon >/dev/null 2>&1; then
        case "$sev" in
          CRIT) p_title="🔴 ETERNA · Critical" ;;
          WARN) p_title="🟡 ETERNA · Warning" ;;
          INFO) p_title="🟢 ETERNA · Info" ;;
          *)    p_title="ETERNA · ${sev}" ;;
        esac
        timeout 8 eterna-moon push-send --title "$p_title" "$msg" >/dev/null 2>&1 || true
      fi
      if [ -n "${WEBHOOK_URL:-}" ] && command -v curl >/dev/null 2>&1; then
        timeout 3 curl -fsS -m 3 -X POST -d "$line" "$WEBHOOK_URL" >/dev/null 2>&1 || true
      fi
    fi
  done <<< "$cur_alerts"

  if [ "$ALERT_LEVEL" = "all" ] && [ -n "$prev_keys" ]; then
    while IFS= read -r pkey; do
      [ -z "$pkey" ] && continue
      if ! printf '%s\n' "$new_keys" | grep -qxF "$pkey"; then
        line="${iso_ts} [OK] Recovered: ${pkey}"
        printf '%s\n' "$line" >> "$ALERTS_LOG"
        if command -v eterna-moon >/dev/null 2>&1; then
          timeout 8 eterna-moon push-send --title "🟢 ETERNA · Recovered" "Resolved: ${pkey}" >/dev/null 2>&1 || true
        fi
        if [ -n "${WEBHOOK_URL:-}" ] && command -v curl >/dev/null 2>&1; then
          timeout 3 curl -fsS -m 3 -X POST -d "$line" "$WEBHOOK_URL" >/dev/null 2>&1 || true
        fi
      fi
    done <<< "$prev_keys"
  fi

  printf '%s' "$new_keys" > "${ALERTS_STATE}.tmp"
  mv -f "${ALERTS_STATE}.tmp" "$ALERTS_STATE"

  if [ -f "$ALERTS_LOG" ] && [ "$(wc -l < "$ALERTS_LOG")" -gt 1200 ]; then
    tail -n 1000 "$ALERTS_LOG" > "${ALERTS_LOG}.tmp"
    mv -f "${ALERTS_LOG}.tmp" "$ALERTS_LOG"
  fi
fi
