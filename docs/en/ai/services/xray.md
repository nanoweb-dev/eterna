<!--
Purpose: Standard operating reference for ETERNA Xray gateway (VLESS Reality/XHTTP/TCP).
Usage: Read before inspecting, testing, or modifying Xray configs or ports.
Editable: Read-Only (Reference).
-->
# Service: `xray`

- **Paths:** `~/.config/eterna/user/xray/config.json`, `links.txt`, `client*.json`, `access.log`, `error.log`.
- **Read-Only / Guided:**
  - `systemctl status xray --no-pager` (or check via Tab 09 `02-xray`)
  - Validate config: `xray run -test -c <config.json>`
- **Secret Hygiene:** **Never** read aloud, print, or transmit `privateKey`, UUIDs, `shortId`, `vless://` URLs, or `client*.json`.
- **Admin (confirm per action):** Editing `config.json`, restarting `xray`, or opening `443`/`8443` in UFW.
- **Ref:** `xray help` | [XTLS/Xray-core](https://github.com/XTLS/Xray-core)
