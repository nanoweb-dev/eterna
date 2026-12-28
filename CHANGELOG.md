# Changelog

All notable changes to the ETERNA project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Calendar Versioning (CalVer)](https://calver.org/) (`vYY.MM.PATCH`).

<!--
STRICT CHANGELOG POLICY:
- Log ONLY major user-facing features, security updates (### Security), and critical architectural fixes.
- STRICTLY FORBIDDEN: UI/visual tweaks, fonts, spacing, alignment, badge colors, prompt wording, cosmetic edits, minor internal scripts, ports, file/folder paths, CLI flags, or lists of internal sub-files.
- Format: strictly 1 short user-level sentence per entry, ZERO implementation details or file paths.
- Keep ## [Unreleased] lean (group related changes into 1 bullet instead of listing every commit).
-->

## [Unreleased]

## [v26.12.5] - 2026-12-29

### Added
- Built-in `eterna-moon` 9-pane timeline monitor with 14-day local metrics history and `lnav` alert log view, bundled in `vendor-core`.
- Native PWA Web Push notifications (VAPID) with per-host naming, alert severity levels, and optional webhook delivery.

### Fixed
- Web terminal rendering stability and Unicode emoji width alignment across panes.
- Clean `eterna -r` restart preserving the last active mode (web or CLI) without nested session loops.

## [v26.12.4] - 2026-12-28

### Added
- Isolated `eterna-ai` user manager with three privilege tiers and ephemeral SSH key generation.
- Local-first AI agent documentation with gated reading workflow in `AI_PROTOCOL.md`.
- Self-hosted `bore server` relay mode and connection diagnostics.
- External exposure and perimeter audit (Shodan InternetDB, DNSBL, and Nmap) in the Security tab.

## [v26.12.3] - 2026-12-23

### Added
- `AI_PROTOCOL.md` Zero-Trust single-tab `tmux` operational protocol for AI agents on live nodes.
- Dedicated `16-ide` tab (`ttt` terminal IDE with `vscode-dark-plus` default theme) and `jq`, `yq`, `delta` CLI utilities.

### Fixed
- `.zip` archive extraction in lazy frame installer (`config/installer.sh`) and `xray x25519` public key parsing (`02-xray`).
- Automatic UFW `9009/tcp` rule handling under WSL2 local web mode (`bin/eterna-web`).

## [v26.12.2] - 2026-12-11

### Added
- Unattended `--silent` installer flag for zero-prompt core/minimal deployments.
- DiceWare passphrase generation option and automatic SSH key migration for new sudo users in the node setup wizard.
- Standalone `sshmon` CLI monitor for live SSH sessions and failed authentication tracking.

### Security
- Loopback-only web panel mode (`eterna web --local`) binding `127.0.0.1:9009` for SSH tunnel/VPN access with persistent `WEB_MODE` setting.
- Explicit `[y/N]` confirmation guards before disabling root login or password authentication.

### Fixed
- Prepend `~/.local/bin` to `PATH` across installer and pane scripts so bundled `tmux` overrides older host versions.
- Yazi v26.9.1 image preview and mouse navigation compatibility.

## [v26.12.1] - 2026-12-06

### Changed
- Static `ttyd` build without HTTP/2 (`-DLWS_WITH_HTTP2=OFF`) eliminating TLS `401` stalls.

### Fixed
- System-wide `/usr/local/bin/eterna` symlink for immediate CLI availability after installation.
- Always link bundled static `tmux` runtime and fix multi-pane splits across `tmux 3.4+`.
- Reordered `eterna-web` SSL/passphrase flow.

## [v26.12.0] - 2026-12-02

### Added
- Multi-client concurrent sessions allowing simultaneous Web and CLI usage without detachment.
- Automated Let's Encrypt SSL certificate issuance via sslip.io (`eterna cert`).
- Offline DiceWare authentication generator for Web Panel access (`eterna pw`).
- Per-group RAM/CPU resource summary and hardware specs view in procs.
- Release-pinned installer and early experimental update channel (`eterna update --dev`).
- Interactive Debian/Ubuntu node setup and hardening wizard.
- CVE and vulnerability scanning suite (`trivy`, `nuclei`, `ffuf`, `rkhunter`) with OS patch checks.

### Security
- Public IP guard blocking unencrypted HTTP traffic on external interfaces.
- Hardened tmux boundaries against terminal escape-sequence injection.
- Sandboxed image previewing via chafa mitigating parser DoS risks.
- Strict per-archive SHA-256 entry matching in installer rejecting incomplete checksum manifests.
- `install.sh.sha256` verification during `eterna update` and restricted permissions for kubeconfig, Xray configs, and runtime logs.
- Port 80 occupancy check and explicit `[y/N]` consent to temporarily open/auto-close UFW `80/tcp` during Let's Encrypt validation.
- Automatic UFW `9009/tcp` port open on `eterna -w` and cleanup on `eterna web stop` (preserving pre-existing user rules).

### Changed
- Synchronous process termination and cleanup for `stop` and `kill` commands.
- Uninstaller protection against execution inside active console sessions.
- Updated core vendor runtime and bundled frame tools to latest upstream releases (`v26.12.0`).

### Fixed
- Installer pre-flight safeguard preventing accidental overwrites of existing installations.
- Installer download retry and `dpkg` lock wait safeguards preventing transient setup failures.
- Frame supervisor guard preventing Ctrl+D and accidental pane exits.
- Root execution without `sudo` across installer, uninstaller, lazy loader, and SSL helper on minimal Debian.
- Clean directory replacement, rate-limit-free release lookup, and active-session guard during `eterna update`.

## [v26.10.1] - 2026-10-01

### Added
- Tmux-based TUI console launcher (`eterna`) and web panel interface (`eterna -w`).
- Precompiled vendor binary runtime with SHA256 checksum verification.
- On-demand lazy tool installer (`eterna_install_tool`) with offline bundle extraction.
- System diagnostics, service management, and automated log analysis frames.
- Automated installer with trap-based temporary cleanup (`TMP_DIR`) leaving zero residual files.
- Two-tier uninstaller (`--soft` / `--hard`) with Safety Blacklist protection.
- CLI subcommands: `eterna update`, `eterna reset`, `eterna kill`, and `eterna locale`.
