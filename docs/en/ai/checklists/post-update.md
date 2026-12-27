<!--
Purpose: Verification checklist after running `eterna update` or package upgrades.
Usage: Run after node updates to confirm services and workspace health.
Editable: Read-Only (Reference).
-->
# Checklist: Post-Update

1. **Workspace Status:** Run `eterna status` and verify `user_env` / binaries respond cleanly.
2. **Core Services:** Check `systemctl is-active ssh` (and `xray`, `docker`, `k3s`, `crowdsec` if installed).
3. **Web Panel (if used):** Verify `eterna-web` binding (`127.0.0.1:9009` local or TLS on `:9009` public).
4. **Firewall:** Confirm `ufw status` still allows the active SSH port.
5. **Log:** Append 1 line to `~/.config/eterna/user/ai-context.md`.
