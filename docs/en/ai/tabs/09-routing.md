<!--
Purpose: Overview of Tab 09 (Routing & Tunnels) and its 4 frames.
Usage: Read before interacting with `routing` (@8) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 09: `routing`

> **Focus:** HTTPS/TCP tunnels and encrypted proxy gateways.

## Frames
1. **`01-cloudflared` (HTTP/HTTPS Tunnel):**
   - Zero-auth Quick Tunnels (`*.trycloudflare.com`) for ports `80`, `8080`, or custom ports; supports background mode (`b`).
2. **`02-xray` (VLESS Gateway):**
   - Wizard for `TCP+Vision` (`443`) and `XHTTP` (`8443`) with Reality TLS, UFW port opening, and `client*.json` generation.
   - **Secret Hygiene:** Never echo `privkey`, UUIDs, or `vless://` links into logs or public chat.
3. **`03-bore` (TCP Tunnel):**
   - Forwards raw TCP ports (`22`, `5432`, `3306`, custom) via `bore.pub` or a self-hosted `bore server` (`7835/tcp`).
4. **`04-proxychains` (CLI Proxy Wrapper):**
   - Routes `curl`, `apt`, `git`, or bash shells through a configured SOCKS/HTTP proxy.

## References
- Service guide: `docs/en/ai/services/xray.md`
- Local: `cloudflared --help`, `bore --help`, `xray help`
