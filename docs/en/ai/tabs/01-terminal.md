<!--
Purpose: Overview of Tab 01 (Terminal) and its frames.
Usage: Read before interacting with `terminal` (@0) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 01: `terminal`

> **Focus:** SSH/system hardening wizard, AI agent access setup, and raw Bash shells.

## Frames
1. **`01-bash` (Start / Hardening Wizard):**
   - Interactive TUI menu (`1–12`) for base security setup: `sudo`/`curl` check (`1`), sudo user (`2`), SSH keys (`3–4`), root/password/port SSH hardening (`5–8`), unattended-upgrades (`9`), SSH keygen (`10`), `sshmon` login log (`11`), and `eterna-ai` user/tier/key setup (`12`).
   - **Rule:** Never alter SSH ports, `sshd_config`, or keys without explicit `Admin` confirmation.
2. **`02-bash` (Raw Shell):**
   - Plain interactive `bash` shell with ETERNA aliases (`zoxide`, `fzf`, `bat`, `eza`/core tools).
   - **Rule:** Check `#{pane_current_command}` before `send-keys` so active commands are not interrupted.

## References
- Local: `bash --help`, `man sshd_config`
