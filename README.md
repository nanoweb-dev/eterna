<!-- <p align="center">
  <strong>EN</strong> · PT · ES · DE · <a href="docs/ru/README.md">RU</a> · CN · KO · JP
</p> -->

<p align="center">
  <img src="docs/assets/brand/logo-horizontal.svg" alt="ETERNA Logo" width="600">
</p>

<p align="center">
  <strong>ETERNA</strong> — Lightweight Linux control environment for CLI & Web. The speed of a terminal, the power of a modern workspace.<br>
  <br>
  <em>Code, files, logs, network & security. Git, Docker, K8s and databases.<br>Instant access and total control.</em>
</p>

<p align="center">
  <img src="https://img.shields.io/github/downloads/nanoweb-dev/eterna/total?style=flat&color=8B5CF6&label=downloads" alt="Downloads">
  <img src="https://img.shields.io/badge/telemetry-zero-10B981?style=flat" alt="Zero Telemetry">
</p>

---

<p align="center">
  <img src="docs/assets/screenshots/animated/tabs_2300ms.webp" alt="ETERNA Tabs Demo" width="800"><br>
  <br>
  <a href="docs/en/SHOWCASE.md">🔭 <strong>Showcase →</strong></a>
</p>


## 🌌 Overview

Linux console tools in a single, structured workspace. Entry points:

- **Terminal (SSH)**: Strictly inside an SSH session, zero external ports exposed.
- **Web Panel (HTTPS)**: In a browser or as a standalone PWA — via public HTTPS or local SSH tunnel (zero ports exposed).


## ⚡ Features

- **Modern Stack**: High-performance TUI tools in Go, Rust, and C — preconfigured out of the box.
- **UX**: Mouse clicks, scrolling, and tabs — like a desktop OS directly in your terminal or browser.
- **Auditable Engine**: The core, panels, and interactive menus are clean, transparent Bash.
- **[AI Protocol](docs/en/ai/AI_PROTOCOL.md)** *(optional)*: Connect your AI agent via SSH to assist in your live terminal (Read-Only, Guided, Admin).
- **Zero-Telemetry**: No hidden agents, tracking, or background network activity.


## 💻 System Requirements

- **OS:** Linux — Ubuntu/Debian *(planned: Alma/Rocky/Fedora)*
- **Architecture:** `x86_64` *(planned: `ARM64`)*
- **Client:** Any SSH terminal · Chromium/Safari for PWA mode
- **Display:** Minimum `1280x720` (16:9)


## 🚀 Installation


**Quick Install:**
```bash
curl -fsSL eterna.nanoweb.dev | bash
```

**Or Upstream:**
```bash
curl -fsSL https://github.com/nanoweb-dev/eterna/releases/latest/download/install.sh | bash
```

<p align="center">
  <img src="docs/assets/screenshots/init.webp" alt="ETERNA Installation" width="400">
</p>

🔗 **[Installer Flags](docs/en/FLAGS-INIT.md)** — unattended deployment and presets.  
🔒 **[Security Policy](SECURITY.md)** — SHA-256, PGP, and threat model.


> 🔄 **Update:** `eterna update` — preserves settings, certificates, and notes.

### Usage

```bash
eterna                 # Start CLI session
eterna stop            # Disconnect CLI session

eterna web             # Start Web Panel (auto-modes)
eterna web stop        # Stop Web Panel
eterna web --local     # Localhost only 127.0.0.1 (SSH tunnel / VPN)
eterna web --public    # Public access with SSL (HTTPS)
eterna web --insecure  # Plain HTTP without SSL (testing)

eterna status          # Service status
eterna pw              # Show Web Panel password
eterna pw reset        # Generate new password
eterna cert status     # SSL status
eterna cert issue      # Issue Let's Encrypt certificate

eterna restart         # Reset interface
eterna kill            # Terminate all sessions (CLI + Web)

eterna update          # Update ETERNA
eterna locale          # Switch language

eterna --version       # Version
eterna --help          # Command help
eterna --uninstall     # Uninstall (soft/hard)
```


## 🏆 Stack

ETERNA stands on the shoulders of giants: the project unifies high-performance open-source tools built in Go, Rust, and C. The speed and responsiveness of this workspace are the credit of the authors behind these components.

🔗 **[THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)** — full registry of components, upstream repositories, and licenses.


## 💎 Support

ETERNA is engineered and maintained by an independent developer. If this workspace saves you time and streamlines your server operations — consider supporting development.

- **USDT (TRON / TRC20):**  
  `TT8LPEeKrH9QhCWsScyjWNmgaBPpNSryds`
- **ETH / USDC / USDT (Ethereum, Base, Arbitrum, Polygon):**  
  `0xAe289e0f33B0FA01B4a5F6F16A56e2c39b52e605`
- **Bitcoin (BTC):**  
  `bc1qedlr4dc93xhpgknu73zwtvjprk69uuy4dl69lg`


## ⚖️ License

ETERNA is distributed under a [Source-Available License](LICENSE.md).

- Free for personal and internal corporate server management.
- Commercial use or redistribution (SaaS/MSP, paid hosting, client provisioning, commercial courses, or OS images & hardware appliances) requires a commercial license from the copyright holder.

Commercial licensing, partnerships, and educational inquiries: `nanoweb.dev@proton.me`

---

<!-- do not translate -->
<p align="center" translate="no">
  <em>Built for infinite midnight nodes 🌌</em>
</p>
