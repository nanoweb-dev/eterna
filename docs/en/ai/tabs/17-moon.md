<!--
Purpose: Overview of Tab 17 (Timeline / eterna-moon).
Usage: Read before triaging incidents or inspecting node history and alerts.
Editable: Read-Only (Reference) — update only when tab behavior changes.
-->
# Tab 17: `moon`

> **Focus:** 14-day local timeline radar and operator alert hub (`eterna-moon`), pinned as a status dot (`●`) before the clock in `status-right`.

## Core Role in ETERNA
- **14-day local history:** `collect.sh` (1-min `cron`) appends flat metrics to `~/.local/share/eterna-moon/metrics.csv` (~2 MB, zero network, zero daemon).
- **Operator alerting:** Deduplicated threshold events are written to `~/.local/share/eterna-moon/alerts.log` (default level: `Critical`; options: `Off` / `Critical` / `Warning` / `All` in `alerts.conf`). Push titles use colored circles: `🔴 ETERNA · Critical`, `🟡 ETERNA · Warning`, `ℹ️ ETERNA · Info`, `🟢 ETERNA · Recovered` / `Ready`.
- **Native PWA Web Push:** `eterna-moon push-proxy` fronts `ttyd` (`127.0.0.1:9010` → `:9009`) to serve `/sw.js` and `/api/push/*` (VAPID RFC 8292 + encrypted RFC 8291 payloads); `push-send` delivers alerts even when the PWA tab is closed.

## Frames
1. **`01-moon` (`eterna-moon`):**
   - 3×3 HD grid (`CPU`, `RAM & Swap`, `Load & Temp`, `Disk I/O`, `Network I/O`, `Net Health`, `Disk Space`, `Services`, `Docker`), click-to-jump links, time cursor scrub (`1h / 24h / 7d / 2w`).
   - **Rule:** Read `~/.local/share/eterna-moon/metrics.csv` and `alerts.log` during incident triage; never modify or delete `vapid.json` / `subscriptions.json`.

## References
- Binary: `~/.local/bin/eterna-moon`
- Data: `~/.local/share/eterna-moon/` (`metrics.csv`, `alerts.log`, `alerts.conf`, `ack.list`, `vapid.json`, `subscriptions.json`)
- Security: [SECURITY.md](../../../../SECURITY.md#web-push--alerts-vapid)
