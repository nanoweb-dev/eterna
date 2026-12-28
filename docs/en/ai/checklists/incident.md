<!--
Purpose: Rapid triage checklist for service outages or degraded nodes.
Usage: Follow sequentially during incident investigation (Read-Only / Guided first).
Editable: Read-Only (Reference).
-->
# Checklist: Incident Triage

1. **Timeline & Alerts (`moon`):** Check `~/.local/share/eterna-moon/alerts.log` and recent rows of `metrics.csv` (14-day history) to pinpoint when the outage began.
2. **Resource Pressure:** Check `df -h`, `free -h`, and `uptime` (OOM / disk-full check).
3. **Service State:** Check `systemctl --failed` and `journalctl --no-pager -n 50 -u <service>`.
4. **Sockets & Ports:** Check `ss -tulpn` to confirm expected listeners and detect port conflicts.
5. **Firewall / Bans:** Check `ufw status` and `cscli decisions list` (if CrowdSec active).
6. **Propose Fix:** Report root cause + minimal rollback-safe fix; apply only after `Admin` confirmation.
