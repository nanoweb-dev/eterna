# Security Policy

## Supported Versions

| Version | Supported |
| :---    | :---      |
| 26.12.x | Yes       |
| < 26.12 | No        |

---

## Reporting a Vulnerability & Scope

Please report security vulnerabilities or supply-chain anomalies confidentially to:

✉️ **`nanoweb.dev@proton.me`** (PGP fingerprint below)

* **Target Acknowledgement:** Within 72 hours (best-effort maintainer review).
* **Disclosure:** Coordinated disclosure following a patched release. Please include a description, attack vector, affected version, and PoC if available.
* **In Scope:** ETERNA core scripts, interactive frames, installer (`install.sh`), launcher (`bin/eterna`, `bin/eterna-web`), auth/cert helpers, maintainer-built static `ttyd` (`-DLWS_WITH_HTTP2=OFF`), and maintainer-packaged vendor archive integrity.
* **Out of Scope:** Vulnerabilities originating inside unmodified third-party upstream binaries (unless distributed stale by ETERNA), `--insecure` HTTP usage, or scenarios requiring compromised local `root` / same-UID access.

---

## Security Guarantees & Architecture

### Supply Chain & Checksum Verification
* **Transparent Install Redirect:** `eterna.nanoweb.dev` provides a direct HTTPS 302 redirect to GitHub Releases (`releases/latest/download/install.sh`) without intermediate proxies or payload rewriting.
* **Inspect Before Executing:** Security-conscious operators should verify the installer checksum before execution rather than piping directly:
  ```bash
  curl -sI https://eterna.nanoweb.dev | grep -i location
  curl -fsSLO https://github.com/nanoweb-dev/eterna/releases/latest/download/install.sh
  curl -fsSLO https://github.com/nanoweb-dev/eterna/releases/latest/download/install.sh.sha256
  sha256sum -c install.sh.sha256
  ```
* **Release Signing Key (PGP):** Release commits and Git tags are signed with the maintainer key (`Verified` on GitHub):
  * **Fingerprint:** `BD17 8F99 E490 DE78 E91E  1981 500F 66A9 0297 AB13` (`Mikhail Kriya <nanoweb.dev@proton.me>`)
  * **Public Key:** `curl -fsSL https://github.com/nanoweb-dev.gpg | gpg --import` (then verify with `git tag -v <tag>`)
* **Release-Pinned Updates (Fail-Closed):** Standard installations and `eterna update` target published CalVer release tags (`install.sh.sha256` is verified before execution; missing or mismatched checksums abort the update). Experimental `master` updates require explicit opt-in (`eterna update --dev`).
* **Vendor Archive Checksums:** `vendor_core_<ver>_linux-<arch>.tar.gz` bundles are verified against `SHA256SUMS` during `install.sh`; mismatches delete the archive and abort execution. (Note: `SHA256SUMS` ensures download integrity; individual vendor tarballs are not separately PGP-signed.)
* **Honest Verification Boundaries:**
  * GitHub tag source archives (`archive/refs/tags/<ver>.tar.gz`), lazy single-tool fallback URL downloads (`config/packages.sh`, `config/installer.sh`), and `dbip-city-lite.mmdb` do not currently carry pinned SHA-256 manifests.
  * Opt-in third-party infrastructure stacks (`docker` via `get.docker.com`, `k3s` via `get.k3s.io`, `crowdsec` via PackageCloud) use official upstream installer scripts over HTTPS and execute only when explicitly selected.
  * For minimal, isolated cluster evaluation without optional stacks or host firewall changes, pass `--minimal --no=optional --no=security`.

---

### Zero-Telemetry & External Network Boundaries
* **First-Party Engine Guarantee:** The ETERNA core engine (scripts, interactive frames, menus, wrappers, and launchers) is 100% source-available Bash containing zero tracking code, analytics, or telemetry beacons.
* **Core Workspace Offline Isolation:** Core workspace tools (`tmux`, `micro`, `btop`, `nnn`, `fzf`, `zoxide`, `glow`, `tt`) operate locally using standard I/O, `/proc`, and local Unix domain sockets. Idle sessions emit zero external network traffic.
* **Explicit External Network Calls:** Outbound connections occur only for:
  1. **Package / Update Operations:** `eterna update` (GitHub Releases / API), OS package managers, lazy tool fetches, or `dbip-city-lite.mmdb` downloads on first GeoIP invocation.
  2. **On-Demand Network Tools:** Explicit invocation of network tools (e.g., `gping`, `doggo`, `speedtest-go`, `nuclei`, `trivy`, `bore`, or opted-in `crowdsec`).
  3. **SSL Certificate Automation (`eterna cert issue` / `eterna-web` with `certbot`):** If a public IP is detected and no certificate exists, `certbot certonly --standalone` runs via Let's Encrypt ACME using `<ip>.sslip.io` (temporarily binds port `80/tcp`). Before binding, ETERNA verifies port `80` is free (refusing to interrupt an existing web server or fall back to unencrypted public HTTP). If UFW is active and blocks `80/tcp`, ETERNA prompts for explicit `[y/N]` consent to open `80/tcp` for ~5–15 seconds during ACME validation and removes the rule immediately on completion or exit. If no public IP is bound to local NICs (e.g. 1:1 NAT), `cert_query_external_ip()` queries `https://api.ipify.org`.
  * **Certificate Transparency Notice:** Issuing a Let's Encrypt certificate via `<ip>.sslip.io` permanently records that `<ip>.sslip.io` hostname (and thus the server IP) in public Certificate Transparency logs.
* **Independent Verification:**
  ```bash
  # Inspect listening sockets (default localhost mode binds 127.0.0.1:9009)
  sudo ss -tulpn | grep -E 'ttyd|:9009'

  # Verify zero idle outbound traffic (excluding OS DNS/NTP background noise & inbound scans)
  sudo tcpdump -i any 'not port 22 and not port 9009 and not port 53 and not port 123' -nn -c 10
  ```
* **Upstream Telemetry Reporting:** ETERNA does not author third-party binaries. Report any undocumented outbound call from a bundled/lazy upstream tool to `nanoweb.dev@proton.me` for removal or sandboxing.

---

### Web Interface & Threat Model
* **Single-Operator Shell Model:** `eterna-web` spawns an interactive shell (`tmux` via `ttyd`) running under the invoking Linux user UID. It is designed for single-operator administration, not multi-tenant untrusted user isolation.
* **Loopback-First Default & Public IP Guard:**
  * Without TLS (`IS_SSL != true`) and without `--insecure`, `eterna-web` binds `ttyd` strictly to `127.0.0.1:9009` (`-i 127.0.0.1`) on native Linux hosts so VPC/LAN neighbors cannot sniff plain HTTP (under WSL2 local workstation mode, wildcard binding is used so Windows `localhost` forwarding reaches port `9009`).
  * **Loopback-Only Mode (`eterna web --local`):** Explicitly binds `ttyd` to `127.0.0.1:9009`, skips opening `9009/tcp` in UFW, and persists `WEB_MODE="local"` in `config/settings.sh` (switch back with `eterna web --public`). On first interactive `eterna -w`, the launcher prompts to choose `Public` or `Local`.
  * On public IPs (`PUB_IP`), plain HTTP startup is blocked by default unless Let's Encrypt TLS is active, `--local` is used, or `--insecure` is explicitly passed. When UFW is active, `eterna-web` automatically opens `9009/tcp` on startup only if it was closed (tracking ownership via `~/.config/eterna/.ufw_9009_auto`) and closes it on `eterna web stop` / `eterna kill`, leaving pre-existing user firewall rules untouched.
  * **Cluster Best Practice:** Keep `:9009` closed in UFW/security groups and access local nodes via SSH tunnel (`ssh -L 9009:127.0.0.1:9009 user@host`), or terminate TLS + authentication at a reverse proxy.
* **DiceWare Passphrase & Storage:** Web passphrases are generated as a **4-word passphrase** from the official **EFF Large Wordlist** (7,776 words) seeded by CSPRNG (`/dev/urandom`, ~51.7 bits entropy), stored in `~/.config/eterna/auth.env` (`chmod 600`), shown once at creation, and excluded from `eterna status` (`eterna pw` displays it on demand).
* **No Built-in Brute-Force Rate Limiting:** `ttyd` enforces HTTP Basic Auth without built-in rate limiting or account lockout. When exposing TLS on a public IP directly, restrict `:9009` by source IP in UFW/security groups, access via SSH tunnel, or place a reverse proxy / CrowdSec / Fail2ban rate-limiter in front.
* **Shared-Host Process Visibility Caveat:** `ttyd` receives Basic Auth credentials via `-c user:pass` on the process command line (`ps aux` / `/proc/<pid>/cmdline`). On shared multi-user Linux systems, mount `/proc` with `hidepid=2` or terminate authentication in front of `ttyd` (`--auth-header`) rather than relying solely on `chmod 600 auth.env`.

---

### Terminal & Multiplexer Isolation
* **Escape Passthrough Disabled:** `tmux` sets `allow-passthrough off` globally to block malicious OSC/DCS escape injection toward the host terminal emulator.
* **Hardened Image Previews:** Yazi previews invoke `chafa` with `--passthrough none`, `--animate off`, and `--probe off` to prevent escape injection, animated GIF resource exhaustion, and terminal capability probing.

---

### Host Protection & Privilege Separation
* **Strict File Permissions:** `auth.env` (`chmod 600`), TLS private keys (`privkey.pem`, `chmod 600`), and `~/.config/eterna/user/` (`chmod 700`) restrict read access for other local accounts.
* **Safety Blacklist:** `uninstall.sh` protects critical remote-access packages (`openssh-server`, `sudo`, `ufw`, `curl`) even during `--hard` uninstalls to prevent VPS lockout.
* **User-Space vs System Boundaries:** ETERNA installs and executes in user space (`~/.config/eterna`, `~/.local/bin/eterna`) and appends a guarded `# ETERNA: bashrc-additions` hook to existing `~/.bashrc` / `~/.zshrc` files (cleaned up on uninstall). System-wide modifications (`sudo` for `/etc/apt`, UFW, Docker, K3s, CrowdSec, or `certbot`) run only upon explicit interactive confirmation or explicit CLI flags (`--with=...` / `--yes`).
