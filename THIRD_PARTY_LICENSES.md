# Third-Party Software and Licenses

ETERNA bundles pre-compiled binaries for reliability and offline use. All distributed software remains the property of its respective authors and is licensed under its original open-source terms.

### Distribution Categories
- **system** — installed via the host package manager (`apt` / `pacman`), **not bundled or redistributed by ETERNA**.
- **vendor-core / vendor-extra** — standalone MIT, BSD-2-Clause, and Apache-2.0 binaries bundled in the offline vendor archive with complete upstream license and `NOTICE` texts (`licenses/`).
- **lazy (bundled)** — permissive frame/shell utilities included in the offline vendor archive for reliability.
- **lazy (upstream URL)** — tools **not bundled, hosted, or redistributed by ETERNA**; fetched directly from their official upstream GitHub Releases during Full installation or on frame launch.

Complete license texts (and `NOTICE` files where applicable) for vendored binaries are shipped directly inside the bundle (`licenses/<name>-LICENSE.txt`) and linked to their upstream repositories below. License texts for in-repo assets are stored in [`LICENSES/`](LICENSES/).

---

## Vendored binaries

| Utility | Version | Category | Author / Copyright | Upstream Repository | License | Local License File |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **ttyd** | 1.7.7 | vendor-core | © Shuanglei Tao | [tsl0922/ttyd](https://github.com/tsl0922/ttyd) | MIT (static `-DLWS_WITH_HTTP2=OFF`: libwebsockets MIT, OpenSSL Apache-2.0, libuv MIT, json-c MIT, zlib, musl MIT) | [upstream LICENSE](https://github.com/tsl0922/ttyd/blob/master/LICENSE) · `licenses/ttyd-LICENSE.txt` |
| **btop** | v1.4.8 | vendor-core | © 2021 aristocratos (Jakob P. Liljenberg) | [aristocratos/btop](https://github.com/aristocratos/btop) | Apache-2.0 | [upstream LICENSE](https://github.com/aristocratos/btop/blob/v1.4.8/LICENSE) · `licenses/btop-LICENSE.txt` |
| **nnn** | v5.3 | vendor-core | © 2014 Lazaros Koromilas et al. | [jarun/nnn](https://github.com/jarun/nnn) | BSD-2-Clause | [upstream LICENSE](https://github.com/jarun/nnn/blob/v5.3/LICENSE) · `licenses/nnn-LICENSE.txt` |
| **micro** | v2.0.15 | vendor-core | © 2016 Zachary Yedidia | [zyedidia/micro](https://github.com/zyedidia/micro) | MIT | [upstream LICENSE](https://github.com/zyedidia/micro/blob/v2.0.15/LICENSE) · `licenses/micro-LICENSE.txt` |
| **fzf** | v0.77.0 | vendor-core | © 2013 Junegunn Choi | [junegunn/fzf](https://github.com/junegunn/fzf) | MIT | [upstream LICENSE](https://github.com/junegunn/fzf/blob/v0.77.0/LICENSE) · `licenses/fzf-LICENSE.txt` |
| **glow** | v3.1.0 | vendor-core | © 2019 Charmbracelet, Inc. | [charmbracelet/glow](https://github.com/charmbracelet/glow) | MIT | [upstream LICENSE](https://github.com/charmbracelet/glow/blob/v3.1.0/LICENSE) · `licenses/glow-LICENSE.txt` |
| **zoxide** | v0.11.0 | vendor-core | © 2020 Ajeet D'Souza | [ajeetdsouza/zoxide](https://github.com/ajeetdsouza/zoxide) | MIT | [upstream LICENSE](https://github.com/ajeetdsouza/zoxide/blob/v0.11.0/LICENSE) · `licenses/zoxide-LICENSE.txt` |
| **tt** | v0.4.2 | vendor-core | © 2019 Aetnaeus (lemnos) | [lemnos/tt](https://github.com/lemnos/tt) | MIT | [upstream LICENSE](https://github.com/lemnos/tt/blob/master/LICENSE) · `licenses/tt-LICENSE.txt` |
| **eterna-moon** | v0.1.0 | vendor-core | © 2026 Mikhail Kriya (nanoweb-dev) | [nanoweb-dev/eterna-moon](https://github.com/nanoweb-dev/eterna-moon) | MIT (Go deps: MIT, BSD-3-Clause — see [THIRD_PARTY_LICENSES.md](https://github.com/nanoweb-dev/eterna-moon/blob/main/THIRD_PARTY_LICENSES.md)) | [upstream LICENSE](https://github.com/nanoweb-dev/eterna-moon/blob/main/LICENSE) · `licenses/eterna-moon-LICENSE.txt` · `licenses/eterna-moon-NOTICE.txt` |
| **bat** | v0.27.0 | vendor-extra | © 2018-2023 bat contributors | [sharkdp/bat](https://github.com/sharkdp/bat) | MIT (dual MIT/Apache-2.0) | [upstream LICENSE-MIT](https://github.com/sharkdp/bat/blob/v0.27.0/LICENSE-MIT) · `licenses/bat-LICENSE.txt` · `licenses/bat-NOTICE.txt` |
| **lnav** | v0.14.1 | vendor-extra | © 2007 Timothy Stack | [tstack/lnav](https://github.com/tstack/lnav) | BSD-2-Clause | [upstream LICENSE](https://github.com/tstack/lnav/blob/v0.14.1/LICENSE) · `licenses/lnav-LICENSE.txt` |
| **tmux** *(fallback)* | v3.8 | vendor-core | © Various Authors | [tmux/tmux-builds](https://github.com/tmux/tmux-builds) | ISC (static: libevent BSD-3-Clause, ncurses MIT-X11, utf8proc/musl MIT) | [`LICENSES/tmux-ISC.txt`](LICENSES/tmux-ISC.txt) · `licenses/tmux-LICENSE.txt` · `licenses/tmux-NOTICE.txt` |

> *Note on `ttyd` & `nnn`:* `ttyd` (`1.7.7`) is built statically from unmodified `tsl0922/ttyd` source with `-DLWS_WITH_HTTP2=OFF` (`libwebsockets 4.3.3`) so TLS endpoints serve clean `HTTP/1.1` + WebSocket without HTTP/2 `401` stream stalls (`ERR_HTTP2_PROTOCOL_ERROR`). `nnn` (`v5.3`) is built statically (`musl` + `O_NORL=1`) from unmodified `jarun/nnn` source without `O_CTX8` for the native 4-context layout.

---

## Lazy (i-menu frame tools)

### Panel tools (included in offline vendor archive)

| Utility | Version | Author / Copyright | Upstream Repository | License | Local License File |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **croc** | v11.7.5 | © 2017 Zack Scholl | [schollz/croc](https://github.com/schollz/croc) | MIT | [upstream LICENSE](https://github.com/schollz/croc/blob/v11.7.5/LICENSE) · `licenses/croc-LICENSE.txt` |
| **dust** | v1.2.8 | © 2018 bootandy | [bootandy/dust](https://github.com/bootandy/dust) | Apache-2.0 | [upstream LICENSE](https://github.com/bootandy/dust/blob/v1.2.8/LICENSE) · `licenses/dust-LICENSE.txt` |
| **duf** | v0.9.1 | © 2020 Christian Muehlhaeuser | [muesli/duf](https://github.com/muesli/duf) | MIT | [upstream LICENSE](https://github.com/muesli/duf/blob/v0.9.1/LICENSE) · `licenses/duf-LICENSE.txt` |
| **yazi** | v26.9.1 | © 2023 sxyazi | [sxyazi/yazi](https://github.com/sxyazi/yazi) | MIT | [upstream LICENSE](https://github.com/sxyazi/yazi/blob/v26.9.1/LICENSE) · `licenses/yazi-LICENSE.txt` |
| **procs** | v0.14.12 | © 2019 dalance | [dalance/procs](https://github.com/dalance/procs) | MIT | [upstream LICENSE](https://github.com/dalance/procs/blob/v0.14.12/LICENSE) · `licenses/procs-LICENSE.txt` |
| **systemctl-tui** | v0.9.2 | © 2023 Reilly Wood | [rgwood/systemctl-tui](https://github.com/rgwood/systemctl-tui) | MIT | [upstream LICENSE](https://github.com/rgwood/systemctl-tui/blob/v0.9.2/LICENSE) · `licenses/systemctl-tui-LICENSE.txt` |
| **gping** | gping-v1.21.0 | © 2021 Tom Forbes | [orf/gping](https://github.com/orf/gping) | MIT | [upstream LICENSE](https://github.com/orf/gping/blob/gping-v1.21.0/LICENSE) · `licenses/gping-LICENSE.txt` |
| **speedtest-go** | v1.8.3 | © 2016 showwin | [showwin/speedtest-go](https://github.com/showwin/speedtest-go) | MIT | [upstream LICENSE](https://github.com/showwin/speedtest-go/blob/v1.8.3/LICENSE) · `licenses/speedtest-go-LICENSE.txt` |
| **trippy** | v0.13.0 | © 2022 fujiapple852 | [fujiapple852/trippy](https://github.com/fujiapple852/trippy) | Apache-2.0 | [upstream LICENSE](https://github.com/fujiapple852/trippy/blob/0.13.0/LICENSE) · `licenses/trippy-LICENSE.txt` |
| **bandwhich** | v0.23.1 | © 2019 Aram Drevekenin | [imsnif/bandwhich](https://github.com/imsnif/bandwhich) | MIT | [upstream LICENSE](https://github.com/imsnif/bandwhich/blob/v0.23.1/LICENSE.md) · `licenses/bandwhich-LICENSE.txt` |
| **oha** | v1.17.0 | © 2020 hatoo | [hatoo/oha](https://github.com/hatoo/oha) | MIT | [upstream LICENSE](https://github.com/hatoo/oha/blob/v1.17.0/LICENSE) · `licenses/oha-LICENSE.txt` |

### On-demand upstream tools (NOT bundled or redistributed by ETERNA)
> *ETERNA does NOT package, host, mirror, or redistribute these binaries. Each tool is downloaded directly by the user from its official upstream GitHub release during Full installation or upon explicit frame launch.*

| Utility | Version | Author / Copyright | Upstream Repository | License | Upstream License |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **doggo** | v1.5.0 | © 2021 Karan Sharma | [mr-karan/doggo](https://github.com/mr-karan/doggo) | GPL-3.0 | [upstream LICENSE](https://github.com/mr-karan/doggo/blob/v1.5.0/LICENSE) |
| **cloudflared** | latest | © Cloudflare, Inc. | [cloudflare/cloudflared](https://github.com/cloudflare/cloudflared) | Apache-2.0 | [upstream LICENSE](https://github.com/cloudflare/cloudflared/blob/master/LICENSE) |
| **xray** | v26.12.22 | © 2020 XTLS Authors | [XTLS/Xray-core](https://github.com/XTLS/Xray-core) | MPL-2.0 | [upstream LICENSE](https://github.com/XTLS/Xray-core/blob/v26.12.22/LICENSE) |
| **wgcf** | v2.3.1 | © 2020 ViRb3 | [ViRb3/wgcf](https://github.com/ViRb3/wgcf) | MIT | [upstream LICENSE](https://github.com/ViRb3/wgcf/blob/v2.3.1/LICENSE) |
| **wireproxy** | v1.1.3 | © 2026 Tsz Fung Wong | [whyvl/wireproxy](https://github.com/whyvl/wireproxy) | ISC | [upstream LICENSE](https://github.com/whyvl/wireproxy/blob/v1.1.3/LICENSE) |
| **bore** | v0.6.0 | © 2022 Eric Zhang | [ekzhang/bore](https://github.com/ekzhang/bore) | MIT | [upstream LICENSE](https://github.com/ekzhang/bore/blob/v0.6.0/LICENSE) |
| **atac** | v0.24.0 | © 2023 Julien Caposiena | [Julien-cpsn/ATAC](https://github.com/Julien-cpsn/ATAC) | MIT | [upstream LICENSE](https://github.com/Julien-cpsn/ATAC/blob/v0.24.0/LICENSE) |
| **lazysql** | v0.7.0 | © 2023 jorgerojas26 | [jorgerojas26/lazysql](https://github.com/jorgerojas26/lazysql) | MIT | [upstream LICENSE](https://github.com/jorgerojas26/lazysql/blob/v0.7.0/LICENSE.txt) |
| **lazygit** | v0.69.0 | © 2018 Jesse Duffield | [jesseduffield/lazygit](https://github.com/jesseduffield/lazygit) | MIT | [upstream LICENSE](https://github.com/jesseduffield/lazygit/blob/v0.69.0/LICENSE) |
| **ttt** | v2.0.0 | © 2024 Eugenio Enko | [eugenioenko/ttt](https://github.com/eugenioenko/ttt) | MIT | [upstream LICENSE](https://github.com/eugenioenko/ttt/blob/v2.0.0/LICENSE) |
| **lazydocker** | v0.25.2 | © 2019 Jesse Duffield | [jesseduffield/lazydocker](https://github.com/jesseduffield/lazydocker) | MIT | [upstream LICENSE](https://github.com/jesseduffield/lazydocker/blob/v0.25.2/LICENSE) |
| **k9s** | v0.51.0 | © 2019 Fernand Galiana | [derailed/k9s](https://github.com/derailed/k9s) | Apache-2.0 | [upstream LICENSE](https://github.com/derailed/k9s/blob/v0.51.0/LICENSE) |
| **trivy** | v0.77.0 | © 2019 Aqua Security | [aquasecurity/trivy](https://github.com/aquasecurity/trivy) | Apache-2.0 | [upstream LICENSE](https://github.com/aquasecurity/trivy/blob/v0.77.0/LICENSE) · `licenses/trivy-NOTICE.txt` |
| **nuclei** | v3.11.1 | © 2020 ProjectDiscovery | [projectdiscovery/nuclei](https://github.com/projectdiscovery/nuclei) | MIT | [upstream LICENSE](https://github.com/projectdiscovery/nuclei/blob/v3.11.1/LICENSE.md) |
| **ffuf** | v2.3.0 | © 2019 Joona Hoikkala | [ffuf/ffuf](https://github.com/ffuf/ffuf) | MIT | [upstream LICENSE](https://github.com/ffuf/ffuf/blob/v2.3.0/LICENSE) |

### Shell utilities — cheatsheet tools (included in offline vendor archive)

| Utility | Version | Author / Copyright | Upstream Repository | License | Local License File |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **ripgrep** (`rg`) | 16.0.0 | © 2015 Andrew Gallant | [BurntSushi/ripgrep](https://github.com/BurntSushi/ripgrep) | MIT | [upstream LICENSE-MIT](https://github.com/BurntSushi/ripgrep/blob/16.0.0/LICENSE-MIT) · `licenses/ripgrep-LICENSE.txt` |
| **fd** | v10.5.2 | © 2017-present The fd developers | [sharkdp/fd](https://github.com/sharkdp/fd) | MIT | [upstream LICENSE-MIT](https://github.com/sharkdp/fd/blob/v10.5.2/LICENSE-MIT) · `licenses/fd-LICENSE.txt` |
| **tealdeer** (`tldr`) | v1.9.1 | © 2015-2021 Danilo Bargen and contributors | [dbrgn/tealdeer](https://github.com/dbrgn/tealdeer) | MIT | [upstream LICENSE-MIT](https://github.com/dbrgn/tealdeer/blob/v1.9.1/LICENSE-MIT) · `licenses/tealdeer-LICENSE.txt` |
| **fx** | 40.0.2 | © 2018 Anton Medvedev | [antonmedv/fx](https://github.com/antonmedv/fx) | MIT | [upstream LICENSE](https://github.com/antonmedv/fx/blob/40.0.2/LICENSE) · `licenses/fx-LICENSE.txt` |
| **sd** | v1.1.0 | © 2018 Gregory | [chmln/sd](https://github.com/chmln/sd) | MIT | [upstream LICENSE](https://github.com/chmln/sd/blob/v1.1.0/LICENSE) · `licenses/sd-LICENSE.txt` |
| **viddy** | v1.3.1 | © 2021 Takumasa Sakao (@sachaos) | [sachaos/viddy](https://github.com/sachaos/viddy) | MIT | [upstream LICENSE](https://github.com/sachaos/viddy/blob/v1.3.1/LICENSE) · `licenses/viddy-LICENSE.txt` |
| **jq** | jq-1.8.2 | © 2012 Stephen Dolan | [jqlang/jq](https://github.com/jqlang/jq) | MIT | [upstream COPYING](https://github.com/jqlang/jq/blob/jq-1.8.2/COPYING) · `licenses/jq-LICENSE.txt` |
| **yq** | v4.55.1 | © 2017 Mike Farah | [mikefarah/yq](https://github.com/mikefarah/yq) | MIT | [upstream LICENSE](https://github.com/mikefarah/yq/blob/v4.55.1/LICENSE) · `licenses/yq-LICENSE.txt` |
| **delta** | 0.25.0 | © 2020 Dan Davison | [dandavison/delta](https://github.com/dandavison/delta) | MIT | [upstream LICENSE](https://github.com/dandavison/delta/blob/0.25.0/LICENSE) · `licenses/delta-LICENSE.txt` |

### System packages (installed via apt / pacman — not bundled by ETERNA)

| Package | Category | Author / Upstream | License | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **nmap** | lazy | [nmap/nmap](https://github.com/nmap/nmap) | NPSL | *System Package* — subject to NPSL commercial redistribution terms |
| **httpie** | lazy | [httpie/cli](https://github.com/httpie/cli) | BSD-3-Clause | *System Package* |
| **proxychains4** | lazy | [rofl0r/proxychains-ng](https://github.com/rofl0r/proxychains-ng) | GPL-2.0 | *System Package* |
| **termshark** | lazy | [gcla/termshark](https://github.com/gcla/termshark) | MIT | *System Package* |
| **lynis** | lazy | [CISOfy/lynis](https://github.com/CISOfy/lynis) | GPL-3.0 | *System Package* |
| **testssl.sh** | lazy | [drwetter/testssl.sh](https://github.com/drwetter/testssl.sh) | GPL-2.0 | *System Package* |
| **chafa** | lazy | [hpjansson/chafa](https://github.com/hpjansson/chafa) | LGPL-3.0 | *System Package* — terminal graphics generator (Yazi image preview fallback) · `licenses/chafa-LICENSE.txt` |
| **rkhunter** | lazy | [rkhunter](https://rkhunter.sourceforge.net) | GPL-2.0 | *System Package* — rootkit & binary integrity scanner |

---

## System packages

| Package | Category | Author / Upstream | License | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **tmux** | system | [tmux/tmux](https://github.com/tmux/tmux) | ISC | *System Package* (when host `tmux < 3.4`, installer links the static v3.8 fallback from `vendor_core`; see [Vendored binaries](#vendored-binaries)) |
| **openssh** | system | [openssh/openssh-portable](https://github.com/openssh/openssh-portable) | BSD | *System Package* |
| **ufw** | system | [Launchpad ufw](https://launchpad.net/ufw) | GPL-3.0 | *System Package* |
| **unattended-upgrades** | system | [mvo5/unattended-upgrades](https://github.com/mvo5/unattended-upgrades) | GPL-2.0 | *System Package* (Debian/Ubuntu only) |
| **certbot** | system | [certbot/certbot](https://github.com/certbot/certbot) | Apache-2.0 | *System Package* |
| **curl** | system | [curl/curl](https://github.com/curl/curl) | curl | *System Package* |
| **zip / unzip / tar** | system | Info-ZIP / GNU tar | Info-ZIP / GPL-3.0 | *System Package* |
| **git** | system (optional) | [git/git](https://github.com/git/git) | GPL-2.0 | *System Package* |
| **docker** | system (optional) | [moby/moby](https://github.com/moby/moby) | Apache-2.0 | *System Package* |
| **crowdsec** | system (optional) | [crowdsecurity/crowdsec](https://github.com/crowdsecurity/crowdsec) | MIT | *System Package* (official PackageCloud repo) |
| **fail2ban** | system (optional) | [fail2ban/fail2ban](https://github.com/fail2ban/fail2ban) | GPL-2.0 | *System Package* |

### Optional stacks: Kubernetes

| Component | Stack | Author / Upstream | License | Notes |
| :--- | :--- | :--- | :--- | :--- |
| **k3s** | k8s | © Rancher Labs — [k3s-io/k3s](https://github.com/k3s-io/k3s) | Apache-2.0 | Official installer `get.k3s.io`, requires systemd |

---

**Web UI, Icons & Assets:**
* **xterm.js** (`ui/index.html`) — Terminal emulator frontend bundled via `ttyd`, licensed under the *MIT License*. Upstream: [xtermjs/xterm.js](https://github.com/xtermjs/xterm.js).
* **App Icon** (`ui/static/icons/`, `docs/assets/`) — Modified vector geometry and color palette from Android Open Source Project (AOSP) Graphic Assets, licensed under the *Apache License, Version 2.0* ([`LICENSES/Apache-2.0.txt`](LICENSES/Apache-2.0.txt)).
* **EFF Large Wordlist** (`config/auth/words.txt`) — © Electronic Frontier Foundation, licensed under [CC-BY-3.0 US](https://creativecommons.org/licenses/by/3.0/us/) ([`LICENSES/CC-BY-3.0-US.txt`](LICENSES/CC-BY-3.0-US.txt)). High-entropy wordlist for DiceWare passphrases. Upstream: [eff.org/dice](https://www.eff.org/dice).
* **Glamour Dracula Style** (`config/themes/default/markdown/default.json`) — Markdown theme modified from [charmbracelet/glamour](https://github.com/charmbracelet/glamour) (*MIT License*, [`LICENSES/glamour-MIT.txt`](LICENSES/glamour-MIT.txt)).
* **Catppuccin Mocha Palette** (`config/yazi/theme.toml`) — Yazi theme colors adapted from [catppuccin/catppuccin](https://github.com/catppuccin/catppuccin) (*MIT License*, [`LICENSES/catppuccin-MIT.txt`](LICENSES/catppuccin-MIT.txt)).
* **lnav Built-in Themes** (`config/lnav/themes/`) — Bundled `default` and `solarized-dark` theme definitions from [tstack/lnav](https://github.com/tstack/lnav) (*BSD-2-Clause*, [`LICENSES/lnav-BSD-2-Clause.txt`](LICENSES/lnav-BSD-2-Clause.txt)) and Solarized (*MIT License*).
* **DB-IP City Lite** (`~/.config/eterna/config/trippy/dbip-city-lite.mmdb`) — IP geolocation database downloaded on demand by the user from [db-ip.com](https://db-ip.com/db/download/ip-to-city-lite) for Trippy world map view (not bundled in ETERNA), licensed under [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) ([`LICENSES/CC-BY-4.0.txt`](LICENSES/CC-BY-4.0.txt)).
* **SecLists (`common.txt`)** (`~/.config/eterna/config/ffuf/common.txt`) — Web content discovery wordlist downloaded on demand from [danielmiessler/SecLists](https://github.com/danielmiessler/SecLists), licensed under the *MIT License*.

---

All product names, logos, and brands are property of their respective owners and used for identification only. For attribution updates or licensing inquiries, contact `nanoweb.dev@proton.me`.
