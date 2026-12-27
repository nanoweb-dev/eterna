<!--
Purpose: Overview of Tab 04 (Network) and its 4 frames.
Usage: Read before interacting with `network` (@3) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 04: `network`

> **Focus:** Real-time latency, bandwidth, traceroute, and per-process traffic.

## Frames
1. **`01-gping` (Visual Ping):**
   - Real-time latency graph (`gping`) for single or multiple hosts (`q` or `Ctrl-C` to exit cleanly).
2. **`02-speedtest` (`speedtest-go`):**
   - On-demand download/upload bandwidth test. Run only when requested (consumes bandwidth).
3. **`03-trippy` (Traceroute / MTR):**
   - Interactive TUI traceroute (`trippy`) showing hop latency and packet loss (`q` to exit).
4. **`04-bandwhich` (Traffic Monitor):**
   - Passive live socket/process bandwidth monitor (`sudo bandwhich`; `q` or `Ctrl-C` to exit).

## References
- Local: `gping --help`, `trip --help`, `bandwhich --help`
