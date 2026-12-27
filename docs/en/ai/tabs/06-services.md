<!--
Purpose: Overview of Tab 06 (Services & Notes) and its 4 frames.
Usage: Read before interacting with `services` (@5) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 06: `services`

> **Focus:** Systemd units, timers, process inspection, and local operator notes.

## Frames
1. **`01-timers` (Systemd Timers):**
   - Lists and inspects scheduled `systemd` timers (`systemctl list-timers`).
2. **`02-systemctl-tui` (Systemd TUI):**
   - Interactive service manager (`systemctl-tui`).
   - **Guardrail:** Viewing status/logs is `Read-Only`/`Guided`; starting, stopping, or restarting services requires `Admin` confirmation.
3. **`03-notes` (Operator Notes):**
   - Opens `~/.config/eterna/user/notes.md` in `micro`. Never overwrite operator notes without permission.
4. **`04-procs` (Process Viewer):**
   - Modern `ps` replacement (`procs`) for inspecting running processes.

## References
- Service guide: `docs/en/ai/services/systemd.md`
- Local: `systemctl --help`, `procs --help`
