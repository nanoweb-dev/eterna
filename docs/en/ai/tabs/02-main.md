<!--
Purpose: Overview of Tab 02 (Main Workspace) and its 4 frames.
Usage: Read before interacting with `main` (@1) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 02: `main`

> **Focus:** Primary 4-pane workspace (`README`, `btop`, `nnn`, `micro`).

## Frames
1. **`01-readme` (Terminal / Welcome):**
   - Displays ETERNA quick-start banner and drops into an interactive `bash` shell (`menu` returns to wizard if applicable).
2. **`02-btop` (System Monitor):**
   - Live CPU, RAM, disk, network, and process monitor (`btop`).
   - **Keys:** `Up`/`Down` navigate processes; `q` quits (supervisor restarts). Safe for `Read-Only` observation.
3. **`03-nnn` (File Manager):**
   - Fast TUI file manager (`nnn`) synced with `01-readme` shell via `nnn-sync.sh` (`~` jumps to `$HOME`, `Enter` opens, `Backspace`/`Left` goes up).
   - **Rule:** Avoid blind deletions (`x`/`d`); inspect path first via `capture-pane`.
4. **`04-micro` (Text Editor):**
   - TUI editor (`micro`) in a supervisor loop.
   - **Rule:** Never inject keys if an unsaved user file is open (`#{pane_current_command}` or title bar check).

## References
- Upstream: [aristocratos/btop](https://github.com/aristocratos/btop), [jarun/nnn](https://github.com/jarun/nnn), [zyedidia/micro](https://github.com/zyedidia/micro)
- Local: `btop --help`, `nnn -h`, `micro --help`
