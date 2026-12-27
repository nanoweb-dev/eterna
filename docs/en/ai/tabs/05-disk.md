<!--
Purpose: Overview of Tab 05 (Disk & Files) and its 4 frames.
Usage: Read before interacting with `disk` (@4) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 05: `disk`

> **Focus:** File browsing, disk usage analysis, filesystem overview, and P2P transfer.

## Frames
1. **`01-yazi` (Terminal File Manager):**
   - Modern TUI file manager (`yazi`) with previews (`chafa` with passthrough disabled).
2. **`02-dust` (Disk Usage Tree):**
   - Visual `du` replacement (`dust`).
   - **Guardrail:** Prefer bounded depth (`dust -d 1..2`) on live nodes; avoid full `dust /` scans unless requested (high I/O).
3. **`03-duf` (Disk Free Overview):**
   - Clean mountpoint/filesystem usage table (`duf`). Safe for `Read-Only` checks.
4. **`04-croc` (Encrypted P2P File Transfer):**
   - Send/receive files via `croc` relay. Confirm before exposing or transferring sensitive files.

## References
- Local: `yazi --help`, `dust --help`, `duf --help`, `croc --help`
