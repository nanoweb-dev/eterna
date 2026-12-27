<!--
Purpose: Overview of Tab 07 (Logs) and its 4 frames.
Usage: Read before interacting with `logs` (@6) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 07: `logs`

> **Focus:** Structured log inspection (`lnav` / `journalctl`) across system, DB, access, and error streams.

## Frames
1. **`01-syslog`:** System journal / `/var/log/syslog` viewer.
2. **`02-database`:** Database service logs (PostgreSQL/MySQL/Redis when present).
3. **`03-access`:** Web/proxy access logs (Nginx/Caddy/Xray).
4. **`04-error`:** Web/proxy/application error logs.

## Rules
- Prefer bounded reads (`journalctl --no-pager -n 50`, `tail -n 50`).
- **Secret Hygiene:** Redact any tokens, passwords, or session cookies before quoting log lines in chat.

## References
- Local: `lnav -h`, `journalctl --help`
