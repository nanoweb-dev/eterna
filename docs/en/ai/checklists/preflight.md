<!--
Purpose: Pre-flight checklist before making any system or config change.
Usage: Run mentally or via read-only commands before Guided/Admin mutations.
Editable: Read-Only (Reference).
-->
# Checklist: Pre-Flight

1. **Context Loaded:** Read `NODE_CONTEXT.md`, local `ai-context.md`, and the target `tabs/<tab>.md`.
2. **Role Confirmed:** Session role explicitly confirmed by operator (`Read-Only` / `Guided` / `Admin`).
3. **Screen Safe:** `tmux capture-pane` and `#{pane_current_command}` checked (no active editor/prompt).
4. **Backup / Rollback Ready:** Config backup path or `systemctl` rollback command identified before editing.
5. **Zero-Lockout Verified:** SSH port and UFW rules verified before touching `sshd_config` or firewall.
