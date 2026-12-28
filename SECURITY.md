# Security Policy

## Supported Versions

| Version | Supported |
| :--- | :--- |
| 26.12.x | Yes |
| < 26.12 | No |

---

## Reporting a Vulnerability

Report vulnerabilities or supply-chain anomalies via **GitHub Private Vulnerability Reporting** (*Security → Advisories*) or **`nanoweb.dev@proton.me`** (PGP key below). Target acknowledgement: **72 hours**, coordinated disclosure after patch release; valid reports are eligible for CVE assignment and reporter credit.

* **In Scope:** Core scripts, interactive frames, `install.sh`, `bin/eterna`, `bin/eterna-web`, auth/cert helpers, maintainer-built static `ttyd` (`-DLWS_WITH_HTTP2=OFF`) and `nnn` (4-context build), and vendor bundle integrity.
* **Out of Scope:** Unmodified upstream third-party binaries, `--insecure` HTTP mode, or local `root` / same-UID compromise.

---

## Supply Chain & Integrity

* **Transparent Redirect:** `eterna.nanoweb.dev` issues a direct HTTPS 302 redirect to GitHub Releases (`releases/latest/download/install.sh`) with no payload rewriting.
* **Verify Before Running:**
  ```bash
  curl -sI https://eterna.nanoweb.dev | grep -i location
  curl -fsSLO https://github.com/nanoweb-dev/eterna/releases/latest/download/install.sh
  curl -fsSLO https://github.com/nanoweb-dev/eterna/releases/latest/download/install.sh.sha256
  sha256sum -c install.sh.sha256
  ```
* **Release Signing (PGP):** Commits and release tags are signed (`Verified` on GitHub).
  * **Fingerprint:** `BD17 8F99 E490 DE78 E91E  1981 500F 66A9 0297 AB13` (`Mikhail Kriya <nanoweb.dev@proton.me>`)
  * **Import:** `curl -fsSL https://github.com/nanoweb-dev.gpg | gpg --import && git tag -v <tag>`
* **Fail-Closed Updates & Bundles:** `eterna update` targets CalVer release tags and aborts on missing or mismatched `install.sh.sha256` (`--dev` opts into `master`). `vendor_core_<ver>_linux-<arch>.tar.gz` bundles are verified against `SHA256SUMS` (individual tarballs are not separately PGP-signed).
* **Verification Boundaries:** Tag source archives (`archive/refs/tags/<ver>.tar.gz`), lazy single-tool URL downloads (`config/packages.sh`, `config/installer.sh`), and `dbip-city-lite.mmdb` do not currently ship pinned SHA-256 manifests. Optional stacks (`docker`, `k3s`, `crowdsec`) use official upstream HTTPS installers only when explicitly selected. For minimal isolated installs, pass `--minimal --no=optional --no=security`.

---

## Network & Zero-Telemetry Boundaries

* **Zero Telemetry:** Core Bash scripts contain no analytics, tracking, or telemetry beacons. Idle workspace sessions (`tmux`, `micro`, `btop`, `nnn`, `fzf`, `zoxide`, `glow`, `tt`) emit zero outbound traffic.
* **Outbound Connections Occur Only For:**
  1. `eterna update`, OS package managers, lazy tool fetches, or first-run `dbip-city-lite.mmdb` GeoIP download.
  2. Explicit user invocation of network tools (`gping`, `doggo`, `speedtest-go`, `nuclei`, `trivy`, `bore`, opted-in `crowdsec`, or manual Server Exposure queries to `ipinfo.io`, `internetdb.shodan.io`, and Spamhaus DNSBL).
  3. **Let's Encrypt ACME (`eterna cert issue` / `eterna-web`):** Uses `certbot certonly --standalone` for `<ip>.sslip.io` only when port `80/tcp` is free. If UFW blocks `80/tcp`, prompts `[y/N]` to open it for ~5–15s and removes the rule on exit. Under 1:1 NAT, `cert_query_external_ip()` queries `https://api.ipify.org`. *(Note: issuing `<ip>.sslip.io` records the server IP in public Certificate Transparency logs.)*
* **Independent Audit:**
  ```bash
  sudo ss -tulpn | grep -E 'ttyd|:9009'
  sudo tcpdump -i any 'not port 22 and not port 9009 and not port 53 and not port 123' -nn -c 10
  ```
* Report any unexpected outbound call from a bundled upstream binary to `nanoweb.dev@proton.me`.

---

## Web Interface & Threat Model

* **Single-Operator Model:** `eterna-web` runs `tmux` via `ttyd` under the invoking UID (not a multi-tenant sandbox).
* **Loopback-First Binding:** Without TLS or `--insecure`, `eterna-web` binds `127.0.0.1:9009` on native Linux (WSL2 uses wildcard binding for Windows `localhost` forwarding). Plain HTTP on public IPs is blocked unless `--insecure` is passed.
* **Public vs Local Mode:** `eterna web --local` binds `127.0.0.1:9009` and persists `WEB_MODE="local"` (`--public` restores public mode). When UFW is active in public mode, `:9009` is opened on start (tracked via `~/.config/eterna/.ufw_9009_auto`) and closed on `eterna web stop` / `eterna kill`.
* **Authentication & Hardening:**
  * **Passphrase:** 4-word **EFF Large Wordlist** DiceWare phrase (~51.7 bits entropy via `/dev/urandom`), stored in `~/.config/eterna/auth.env` (`chmod 600`), hidden from `eterna status` (`eterna pw` displays it).
  * **Rate Limiting:** `ttyd` has no built-in brute-force lockout. On public deployments, use an SSH tunnel (`ssh -L 9009:127.0.0.1:9009 user@host`), restrict `:9009` by source IP in UFW, or place a reverse proxy / CrowdSec / Fail2ban in front.
  * **Shared-Host Caveat:** `ttyd` passes `-c user:pass` on the command line (`/proc/<pid>/cmdline`). On shared multi-user hosts, mount `/proc` with `hidepid=2` or terminate auth at a reverse proxy (`--auth-header`).

---

## Terminal & Host Isolation

* **Escape Injection Guard:** `tmux` sets `allow-passthrough off` globally; Yazi previews invoke `chafa` with `--passthrough none --animate off --probe off`.
* **Permissions & Lockout Guard:** Private keys (`privkey.pem`) and `auth.env` use `chmod 600`; `~/.config/eterna/user/` uses `chmod 700`. `uninstall.sh` enforces a Safety Blacklist (`openssh-server`, `sudo`, `ufw`, `curl`) even on `--hard` uninstall.
* **Scope:** Installs in user space (`~/.config/eterna`, `~/.local/bin/eterna`) with a guarded `# ETERNA: bashrc-additions` block. System-wide changes (`sudo` for `apt`, UFW, Docker, K3s, CrowdSec, `certbot`) require explicit confirmation or `--with=`/`--yes`.

---

## AI Agent Access (`eterna-ai`)

* **No Built-In AI / Standard SSH Only:** ETERNA bundles no AI models, API clients, or background daemons. External AI agents connect only over standard SSH—either under the operator's session for live tab-by-tab `tmux` collaboration, or via the optional isolated `eterna-ai` account created manually from the `Terminal (Bash)` setup menu.
* **Strict Auth & Single-Tier Isolation:** `eterna-ai` has no password (`passwd -l`), accepts SSH keys only, and uses a single `sudoers` rule per role (no `sudo`/`wheel` group overlap): `Read-Only` (no `sudo`), `Guided` (read-only diagnostics via `eterna-ai-guided`), or `Admin` (`NOPASSWD: ALL` via `eterna-ai-admin`).
* **No Private Keys on Node:** Ephemeral key generation displays the private key once (with `OSC 52` clipboard transfer) and immediately deletes it from disk, leaving only the public key on the server.
* **Local-First Docs & Gated Workflow:** Agents resolve version-pinned instructions locally in `~/.config/eterna/docs/en/ai/` first (falling back to GitHub `raw` / `--help` / `llms.txt`) and must pass the gated reading order (Node Context → Tab Guide → Ops/Service/Checklist) before taking action.
* **Enforcement Boundary:** Behavioral guardrails live in [AI_PROTOCOL.md](docs/en/ai/AI_PROTOCOL.md); hard security is enforced by Unix permissions, `tmux` socket isolation, and `sudoers`.

---

## Web Push & Alerts (VAPID)

* **Loopback Upstream Proxy:** When `eterna-moon` is installed, `eterna-web` runs `ttyd` on `127.0.0.1:9010` behind `eterna-moon push-proxy` on `:9009` to serve same-origin `/sw.js` and `/api/push/*` while forwarding HTTP and WebSocket (`/ws`) traffic.
* **Shared Authentication & TLS:** `/sw.js` and all `/api/push/*` endpoints enforce the same `eterna pw` Basic Auth credentials using constant-time comparison (`crypto/subtle.ConstantTimeCompare`). In `--public` mode, `push-proxy` terminates TLS using the configured certificate/key pair.
* **Key & Subscription Storage:** VAPID ECDSA P-256 keys (`~/.local/share/eterna-moon/vapid.json`), browser subscriptions (`subscriptions.json`), and alert settings (`alerts.conf`) are stored locally with `chmod 600`. Expired push endpoints (`404`/`410`) are automatically pruned.
* **End-to-End Encrypted Delivery:** Payloads sent to browser push relays (e.g., FCM/Mozilla/Apple) are encrypted with RFC 8291 and signed with VAPID (RFC 8292). No third-party ETERNA relay server or telemetry is involved; optional `WEBHOOK_URL` dispatch is opt-in and local to `collect.sh`.
* **Browser Secure Context Requirement:** Native PWA Push requires `--public` (HTTPS) or `--local` (`127.0.0.1`). Plain HTTP (`--insecure`) cannot register Service Workers or browser Push.
