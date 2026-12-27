<!--
Purpose: Rapid triage checklist for service outages or degraded nodes.
Usage: Follow sequentially during incident investigation (Read-Only / Guided first).
Editable: Read-Only (Reference).
-->
# Checklist: Incident Triage

1. **Resource Pressure:** Check `df -h`, `free -h`, and `uptime` (OOM / disk-full check).
2. **Service State:** Check `systemctl --failed` and `journalctl --no-pager -n 50 -u <service>`.
3. **Sockets & Ports:** Check `ss -tulpn` to confirm expected listeners and detect port conflicts.
4. **Firewall / Bans:** Check `ufw status` and `cscli decisions list` (if CrowdSec active).
5. **Propose Fix:** Report root cause + minimal rollback-safe fix; apply only after `Admin` confirmation.
