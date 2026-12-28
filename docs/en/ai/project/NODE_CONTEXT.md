<!--
Purpose: Global ETERNA project overview and template for per-node local AI context & changelog.
Usage: Read at session start; copy/maintain the local node file at `~/.config/eterna/user/ai-context.md`.
Editable: Read-Only (Reference) — never store live node secrets or IPs in this repo template.
-->
# Project Context & Local Node Log

> **Core Architecture:** Pure Bash workspace orchestrating TUI tools inside `tmux` (`user_env` base + `user_env_<PID>` satellites) with optional `ttyd` web panel (`eterna-web`) and isolated `eterna-ai` SSH user.

## Key Paths (On Managed Node)
- **Install root:** `~/.config/eterna/` (or `/root/.config/eterna/`)
- **CLI entrypoints:** `~/.local/bin/eterna`, `~/.local/bin/eterna-web`, `~/.local/bin/eterna-moon`
- **Timeline & alerts (`moon`):** `~/.local/share/eterna-moon/` (14-day `metrics.csv`, `alerts.log`, PWA Web Push keys/subscriptions)
- **Local AI docs (version-pinned):** `~/.config/eterna/docs/en/ai/`
- **Per-node AI context & log:** `~/.config/eterna/user/ai-context.md` (`chmod 600`)

---

## Local Node File Template (`~/.config/eterna/user/ai-context.md`)

Keep **one** ultra-compact file per node to minimize token usage. Never record passwords, private keys, tokens, or `vless://` secrets.

```markdown
<!--
Purpose: Live node summary and compact change log for AI agents.
Usage: Read at session start; append 1 line per significant change.
Editable: Agent-Writable (Append-Only for Change Log; keep Node Profile current).
-->
# Node Context

- **Host:** <hostname> | **OS:** <distro> | **Arch:** <arch>
- **Role:** <VDS / Homelab / DB / Routing>
- **Install Mode:** <minimal / full> | **Stacks:** <docker, k3s, xray, crowdsec>
- **SSH Port:** <port> | **UFW:** <active/inactive>

## Change Log
- YYYY-MM-DD | <tier> | <action> | <result> | <rollback>
```
