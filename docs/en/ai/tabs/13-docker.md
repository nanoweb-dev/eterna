<!--
Purpose: Overview of Tab 13 (Docker).
Usage: Read before interacting with `docker` (@13) pane.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 13: `docker`

> **Focus:** Interactive container and compose manager (`lazydocker`).

## Frames
1. **`01-lazydocker` (`lazydocker`):**
   - View containers, images, volumes, stats, and logs in real time.
   - **Guardrail:** Inspecting `docker ps` / logs is safe; restarting, stopping, or pruning containers/volumes requires `Admin` confirmation.

## References
- Service guide: `docs/en/ai/services/docker.md`
- Upstream: [jesseduffield/lazydocker](https://github.com/jesseduffield/lazydocker)
- Local: `lazydocker --help`, `docker --help`
