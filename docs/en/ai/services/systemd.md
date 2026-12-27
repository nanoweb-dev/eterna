<!--
Purpose: Standard operating reference for systemd services and journalctl logs.
Usage: Read before inspecting or restarting any systemd unit.
Editable: Read-Only (Reference).
-->
# Service: `systemd`

- **Read-Only / Guided:**
  - `systemctl status <unit> --no-pager`
  - `systemctl list-units --failed --no-pager`
  - `journalctl -u <unit> --no-pager -n 50`
- **Admin (confirm per action):**
  - `sudo systemctl reload <unit>` (prefer `reload` over `restart` for `ssh`/web services)
  - `sudo systemctl restart <unit>`
- **Safety:** Always validate service config (`sshd -t`, `xray run -test`, `nginx -t`) before restarting.
- **Ref:** `systemctl --help`, `journalctl --help` | [systemd.io](https://systemd.io/)
