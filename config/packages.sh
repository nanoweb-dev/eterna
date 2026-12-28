#!/usr/bin/env bash
# ETERNA dependency manifest — declarative only, no side effects.
# Sourced by install.sh, uninstall.sh and config/installer.sh.
#
# Every record is a "|"-separated string:
#   1  name          - program name (unique key)
#   2  category      - system | vendor-core | vendor-extra | lazy
#   3  stream        - for "system": core (always) | optional (flag/confirm)
#                      for everything else: "-"
#   4  method        - pkg (package manager) | url (download/unpack)
#   5  apt           - Debian/Ubuntu package name ("," = alternatives) or "-"
#   6  pacman        - Arch package name ("," = alternatives) or "-"
#   7  vendor_bin    - file name inside the unpacked VENDOR_HOME/bin or "-"
#   8  target        - install path for binaries (usually /usr/local/bin)
#   9  unpack        - raw | tar | zip | tbz | "-" (how the URL archive opens)
#   10 path_in_archive - path inside the archive, "-" for raw single binaries
#   11 url           - fallback download URL (arch aliases expanded) or "-"
#   12 upstream      - upstream repository URL (for THIRD_PARTY_LICENSES.md)
#   13 license       - SPDX id or "System Package"
#
# Install order / mode rules:
#   full (no flags) = system(core+optional confirm) + vendor-core + vendor-extra + all lazy
#   --minimal       = system(core) + vendor-core
# 

# Vendor bundle: version pin, source and install home
# ETERNA_VENDOR_VERSION — the ONLY place the vendor version is pinned.
# Never auto-detect it from disk: a stale vendor_v* dir would silently win and
# the installer would ship old binaries on a new release.
# Bump together with: install.sh "# Version:", ui/manifest.json, archive names
# in .local/archives/<ver>/ and the SHA256SUMS file (see RULES.md).
: "${ETERNA_VENDOR_VERSION:=v26.12.0}"

# VENDOR_SOURCE — where the release assets come from. Two shapes, one variable:
#   directory : <dir>/vendor_core_${ETERNA_VENDOR_VERSION}_linux-<arch>.tar.gz + SHA256SUMS
#   URL base  : <base>/vendor_core_${ETERNA_VENDOR_VERSION}_linux-<arch>.tar.gz + SHA256SUMS
# Local builds use .local/archives when present; remote installs fall back to GitHub Releases.
if [ -z "${VENDOR_SOURCE:-}" ]; then
    if [ -d "${SOURCE_DIR:-$SCRIPT_DIR}/.local/archives/${ETERNA_VENDOR_VERSION}" ]; then
        VENDOR_SOURCE="${SOURCE_DIR:-$SCRIPT_DIR}/.local/archives/${ETERNA_VENDOR_VERSION}"
    else
        VENDOR_SOURCE="https://github.com/${ETERNA_GITHUB_USER:-nanoweb-dev}/eterna/releases/download/${ETERNA_VENDOR_VERSION}"
    fi
fi

# VENDOR_HOME — unpack target, no root required. bin/ holds the binaries,
# licenses/ the license texts shipped with the bundle.
: "${VENDOR_HOME:=$HOME/.config/eterna/vendor/${ETERNA_VENDOR_VERSION}}"

# ~/.local/bin — symlinks to VENDOR_HOME/bin land here (added to PATH by the hook)
: "${ETERNA_LOCAL_BIN:=$HOME/.local/bin}"

: "${ETERNA_BIN_DIR:=/usr/local/bin}"

# Installer infrastructure URLs (moved here from install.sh)
# Vendor bundle URL is NOT hardcoded here: it comes from VENDOR_SOURCE
# (local directory in dev, GitHub Releases base when published).
# Repo URLs come from install.sh (ETERNA_GITHUB header — the ONE place to
# update on a rename); the fallback only matters when this file is sourced
# outside the installer (standalone uninstall never consumes the tarball URL).
ETERNA_DEV_TARBALL_URL="${ETERNA_GITHUB:-https://github.com/nanoweb-dev/eterna}/archive/refs/heads/master.tar.gz"
ETERNA_REPO_TARBALL_URL="${ETERNA_REPO_TARBALL_URL:-${ETERNA_GITHUB:-https://github.com/nanoweb-dev/eterna}/archive/refs/tags/${ETERNA_RELEASE_TAG:-v26.12.5}.tar.gz}"
ETERNA_DOCKER_INSTALL_URL="https://get.docker.com"
# Crowdsec official PackageCloud repositories
ETERNA_CROWDSEC_REPO_DEB="https://packagecloud.io/install/repositories/crowdsec/crowdsec/script.deb.sh"
ETERNA_CROWDSEC_REPO_RPM="https://packagecloud.io/install/repositories/crowdsec/crowdsec/script.rpm.sh"

# Optional stacks: Kubernetes
ETERNA_K3S_INSTALL_URL="https://get.k3s.io"                        # official installer
KUBECTL_VERSION="v1.31.3"
K9S_VERSION="v0.51.0"


# Architecture aliases (expanded when this file is sourced)
OS_ARCH="${OS_ARCH:-$(uname -m)}"
if [ "$OS_ARCH" = "aarch64" ] || [ "$OS_ARCH" = "arm64" ]; then
    A_X86="aarch64";  A_AMD64="arm64";  A_LINUX64="linux-arm64"; A_GO="arm64"
    A_RUST="aarch64"; A_LINUX_X86="Linux_arm64"; A_MUSL="aarch64"
    A_DUF="arm64";    A_XRAY="arm64-v8a"; A_VENDOR_ARCH="arm64"; A_CROC="Linux-ARM64"
    A_MICRO="linux-arm64"; A_LAZYGIT="linux_arm64"; A_TMUX_ARCH="arm64"
else
    A_X86="x86_64";   A_AMD64="amd64";  A_LINUX64="linux64";     A_GO="amd64"
    A_RUST="x86_64";  A_LINUX_X86="Linux_x86_64"; A_MUSL="x86_64"
    A_DUF="x86_64";   A_XRAY="64";      A_VENDOR_ARCH="amd64";   A_CROC="Linux-64bit"
    A_MICRO="linux64-static"; A_LAZYGIT="linux_x86_64"; A_TMUX_ARCH="x86_64"
fi

# Package manager detection
if [ -z "${PKG_MANAGER:-}" ]; then
    if   command -v apt-get &>/dev/null; then PKG_MANAGER="apt"
    elif command -v pacman  &>/dev/null; then PKG_MANAGER="pacman"
    elif command -v dnf     &>/dev/null; then PKG_MANAGER="dnf"
    elif command -v zypper  &>/dev/null; then PKG_MANAGER="zypper"
    else PKG_MANAGER="unknown"
    fi
fi

# Distro family (debian = apt-based with unattended-upgrades support)
OS_ID="${OS_ID:-unknown}"
if [ "$OS_ID" = "unknown" ] && [ -f /etc/os-release ]; then
    # shellcheck source=/dev/null
    . /etc/os-release
    OS_ID="${ID:-unknown}"
fi
OS_FAMILY="other"
case "$OS_ID" in
    debian|ubuntu|linuxmint|pop|raspbian) OS_FAMILY="debian" ;;
esac
case "${ID_LIKE:-}" in
    *debian*|*ubuntu*) [ "$OS_FAMILY" = "other" ] && OS_FAMILY="debian" ;;
esac

# Records
# Allow-list rule: only entries listed in THIRD_PARTY_LICENSES.md are active.
# Everything else stays here COMMENTED OUT (not deleted) until the user adds
# the license row and approves the utility — then uncomment the record.
PKG_MANIFEST=(
    # ── SYSTEM / core stream (always installed) ──────────────────────────────
    "openssh|system|core|pkg|openssh-server|openssh|-|-|-|-|-|https://github.com/openssh/openssh-portable|BSD"
    "unattended-upgrades|system|core|pkg|unattended-upgrades|-|-|-|-|-|-|https://github.com/mvo5/unattended-upgrades|GPL-2.0"
    "certbot|system|core|pkg|certbot|certbot|-|-|-|-|-|https://github.com/certbot/certbot|Apache-2.0"

    "zip|system|core|pkg|zip|zip|-|-|-|-|-|https://github.com/madler/zip|Info-ZIP"
    "unzip|system|core|pkg|unzip|unzip|-|-|-|-|-|https://github.com/madler/unzip|BSD-3-Clause"
    "ufw|system|core|pkg|ufw|ufw|-|-|-|-|-|https://launchpad.net/ufw|GPL-3.0"
    "tar|system|core|pkg|tar|tar|-|-|-|-|-|https://www.gnu.org/software/tar/|GPL-3.0"
    "curl|system|core|pkg|curl|curl|-|-|-|-|-|https://github.com/curl/curl|curl"

    "tmux|system|core|pkg|tmux|tmux|-|${ETERNA_BIN_DIR}|tar|tmux|https://github.com/tmux/tmux-builds/releases/download/v3.8/tmux-3.8-linux-${A_TMUX_ARCH}.tar.gz|https://github.com/tmux/tmux|ISC"

    # ── SYSTEM / optional stream (docker, git, crowdsec) ────────────────────
    "git|system|optional|pkg|git|git|-|-|-|-|-|https://github.com/git/git|GPL-2.0"
    "docker|system|optional|pkg|docker.io|docker|-|-|-|-|-|https://github.com/moby/moby|Apache-2.0"
    "crowdsec|system|optional|pkg|crowdsec|crowdsec|-|-|-|-|-|https://github.com/crowdsecurity/crowdsec|MIT"
    "fail2ban|system|optional|pkg|fail2ban|fail2ban|-|-|-|-|-|https://github.com/fail2ban/fail2ban|GPL-2.0"

    # ── SYSTEM / optional group: k8s (k3s) ─────────────────────────────────
    # kubectl dropped from THIRD_PARTY_LICENSES.md — kept commented, not deleted.
    # "kubectl|system|optional|url|kubectl|kubectl|kubectl|${ETERNA_BIN_DIR}|raw|-|https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${A_AMD64}/kubectl|https://github.com/kubernetes/kubernetes|Apache-2.0"
    "k3s|system|optional|pkg|-|-|k3s|${ETERNA_BIN_DIR}|raw|-|-|https://github.com/k3s-io/k3s|Apache-2.0"

    # ── VENDOR-CORE (mandatory micro utilities, always installed) ───────────
    "ttyd|vendor-core|-|url|ttyd|ttyd|ttyd|${ETERNA_BIN_DIR}|raw|-|https://github.com/tsl0922/ttyd/releases/download/1.7.7/ttyd.${A_X86}|https://github.com/tsl0922/ttyd|MIT"
    "micro|vendor-core|-|url|micro|micro|micro|${ETERNA_BIN_DIR}|tar|micro-2.0.15/micro|https://github.com/zyedidia/micro/releases/download/v2.0.15/micro-2.0.15-${A_MICRO}.tar.gz|https://github.com/zyedidia/micro|MIT"
    "nnn|vendor-core|-|url|nnn|nnn|nnn|${ETERNA_BIN_DIR}|tar|nnn-static|https://github.com/jarun/nnn/releases/download/v5.3/nnn-static-5.3.${A_X86}.tar.gz|https://github.com/jarun/nnn|BSD-2-Clause"
    "btop|vendor-core|-|url|btop|btop|btop|${ETERNA_BIN_DIR}|tar|btop/bin/btop|https://github.com/aristocratos/btop/releases/download/v1.4.8/btop-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/aristocratos/btop|Apache-2.0"
    "fzf|vendor-core|-|url|fzf|fzf|fzf|${ETERNA_BIN_DIR}|tar|fzf|https://github.com/junegunn/fzf/releases/download/v0.77.0/fzf-0.77.0-linux_${A_GO}.tar.gz|https://github.com/junegunn/fzf|MIT"
    "glow|vendor-core|-|url|glow|glow|glow|${ETERNA_BIN_DIR}|tar|glow_3.1.0_${A_LINUX_X86}/glow|https://github.com/charmbracelet/glow/releases/download/v3.1.0/glow_3.1.0_${A_LINUX_X86}.tar.gz|https://github.com/charmbracelet/glow|MIT"
    "zoxide|vendor-core|-|url|zoxide|zoxide|zoxide|${ETERNA_BIN_DIR}|tar|zoxide|https://github.com/ajeetdsouza/zoxide/releases/download/v0.11.0/zoxide-0.11.0-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/ajeetdsouza/zoxide|MIT"
    # Typing trainer, installed silently with the base set.
    # Dictionaries, aliases and stats stay isolated inside ~/.config/eterna/config/tt/.
    "tt|vendor-core|-|url|tt|tt|tt|${ETERNA_BIN_DIR}|raw|-|https://github.com/lemnos/tt/releases/download/v0.4.2/tt-linux|https://github.com/lemnos/tt|MIT"
    "eterna-moon|vendor-core|-|url|eterna-moon|eterna-moon|eterna-moon|${ETERNA_BIN_DIR}|raw|-|https://github.com/nanoweb-dev/eterna-moon/releases/download/v0.1.0/eterna-moon|https://github.com/nanoweb-dev/eterna-moon|MIT"

    # ── VENDOR-EXTRA (extended stack, full install only) ────────────────────
    "bat|vendor-extra|-|url|bat|bat|bat|${ETERNA_BIN_DIR}|tar|bat-v0.27.0-${A_X86}-unknown-linux-musl/bat|https://github.com/sharkdp/bat/releases/download/v0.27.0/bat-v0.27.0-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/sharkdp/bat|MIT"
    "lnav|vendor-extra|-|url|lnav|lnav|lnav|${ETERNA_BIN_DIR}|zip|lnav-0.14.1/lnav|https://github.com/tstack/lnav/releases/download/v0.14.1/lnav-0.14.1-linux-musl-${A_X86}.zip|https://github.com/tstack/lnav|BSD-2-Clause"

    # ── LAZY / frame binaries (installed on demand, forced in full mode) ────
    "croc|lazy|-|url|croc|croc|croc|${ETERNA_BIN_DIR}|tar|croc|https://github.com/schollz/croc/releases/download/v11.7.5/croc_v11.7.5_${A_CROC}.tar.gz|https://github.com/schollz/croc|MIT"
    "yazi|lazy|-|url|yazi|yazi|yazi|${ETERNA_BIN_DIR}|zip|yazi-${A_X86}-unknown-linux-gnu/yazi|https://github.com/sxyazi/yazi/releases/download/v26.9.1/yazi-${A_X86}-unknown-linux-gnu.zip|https://github.com/sxyazi/yazi|MIT"
    "ya|lazy|-|url|yazi|yazi|ya|${ETERNA_BIN_DIR}|zip|yazi-${A_X86}-unknown-linux-gnu/ya|https://github.com/sxyazi/yazi/releases/download/v26.9.1/yazi-${A_X86}-unknown-linux-gnu.zip|https://github.com/sxyazi/yazi|MIT"
    "dust|lazy|-|url|dust|dust|dust|${ETERNA_BIN_DIR}|tar|dust-v1.2.8-${A_X86}-unknown-linux-gnu/dust|https://github.com/bootandy/dust/releases/download/v1.2.8/dust-v1.2.8-${A_X86}-unknown-linux-gnu.tar.gz|https://github.com/bootandy/dust|Apache-2.0"
    "duf|lazy|-|url|duf|duf|duf|${ETERNA_BIN_DIR}|tar|duf|https://github.com/muesli/duf/releases/download/v0.9.1/duf_0.9.1_linux_${A_DUF}.tar.gz|https://github.com/muesli/duf|MIT"
    "procs|lazy|-|url|procs|procs|procs|${ETERNA_BIN_DIR}|zip|procs|https://github.com/dalance/procs/releases/download/v0.14.12/procs-v0.14.12-${A_X86}-linux.zip|https://github.com/dalance/procs|MIT"
    "systemctl-tui|lazy|-|url|systemctl-tui|systemctl-tui|systemctl-tui|${ETERNA_BIN_DIR}|tar|systemctl-tui|https://github.com/rgwood/systemctl-tui/releases/download/v0.9.2/systemctl-tui-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/rgwood/systemctl-tui|MIT"
    "bandwhich|lazy|-|url|bandwhich|bandwhich|bandwhich|${ETERNA_BIN_DIR}|tar|bandwhich|https://github.com/imsnif/bandwhich/releases/download/v0.23.1/bandwhich-v0.23.1-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/imsnif/bandwhich|MIT"
    "gping|lazy|-|url|gping|gping|gping|${ETERNA_BIN_DIR}|tar|gping|https://github.com/orf/gping/releases/download/gping-v1.21.0/gping-Linux-musl-${A_X86}.tar.gz|https://github.com/orf/gping|MIT"
    "doggo|lazy|-|url|doggo|doggo|doggo|${ETERNA_BIN_DIR}|tar|doggo|https://github.com/mr-karan/doggo/releases/download/v1.5.0/doggo-linux-${A_X86}.tar.gz|https://github.com/mr-karan/doggo|GPL-3.0"
    "speedtest-go|lazy|-|url|speedtest-go|speedtest-go|speedtest-go|${ETERNA_BIN_DIR}|tar|speedtest-go|https://github.com/showwin/speedtest-go/releases/download/v1.8.3/speedtest-go_1.8.3_${A_LINUX_X86}.tar.gz|https://github.com/showwin/speedtest-go|MIT"
    "oha|lazy|-|url|oha|oha|oha|${ETERNA_BIN_DIR}|raw|-|https://github.com/hatoo/oha/releases/download/v1.17.0/oha-linux-${A_AMD64}|https://github.com/hatoo/oha|MIT"
    "trip|lazy|-|url|trippy|trippy|trip|${ETERNA_BIN_DIR}|tar|trippy-0.13.0-${A_X86}-unknown-linux-musl/trip|https://github.com/fujiapple852/trippy/releases/download/0.13.0/trippy-0.13.0-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/fujiapple852/trippy|Apache-2.0"
    "trippy|lazy|-|url|trippy|trippy|trip|${ETERNA_BIN_DIR}|tar|trippy-0.13.0-${A_X86}-unknown-linux-musl/trip|https://github.com/fujiapple852/trippy/releases/download/0.13.0/trippy-0.13.0-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/fujiapple852/trippy|Apache-2.0"
    "bore|lazy|-|url|bore|bore|bore|${ETERNA_BIN_DIR}|tar|bore|https://github.com/ekzhang/bore/releases/download/v0.6.0/bore-v0.6.0-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/ekzhang/bore|MIT"
    "cloudflared|lazy|-|url|cloudflared|cloudflared|cloudflared|${ETERNA_BIN_DIR}|raw|-|https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${A_AMD64}|https://github.com/cloudflare/cloudflared|Apache-2.0"
    "xray|lazy|-|url|xray|xray-core|xray|${ETERNA_BIN_DIR}|zip|xray|https://github.com/XTLS/Xray-core/releases/download/v26.12.22/Xray-linux-${A_XRAY}.zip|https://github.com/XTLS/Xray-core|MPL-2.0"
    "wgcf|lazy|-|url|wgcf|wgcf|wgcf|${ETERNA_BIN_DIR}|raw|-|https://github.com/ViRb3/wgcf/releases/download/v2.3.1/wgcf_2.3.1_linux_${A_AMD64}|https://github.com/ViRb3/wgcf|MIT"
    "wireproxy|lazy|-|url|wireproxy|wireproxy|wireproxy|${ETERNA_BIN_DIR}|tar|wireproxy|https://github.com/whyvl/wireproxy/releases/download/v1.1.3/wireproxy_linux_${A_AMD64}.tar.gz|https://github.com/whyvl/wireproxy|ISC"
    "atac|lazy|-|url|atac|atac|atac|${ETERNA_BIN_DIR}|tar|atac|https://github.com/Julien-cpsn/ATAC/releases/download/v0.24.0/atac-v0.24.0-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/Julien-cpsn/ATAC|MIT"
    "lazysql|lazy|-|url|lazysql|lazysql|lazysql|${ETERNA_BIN_DIR}|tar|lazysql|https://github.com/jorgerojas26/lazysql/releases/download/v0.7.0/lazysql_${A_LINUX_X86}.tar.gz|https://github.com/jorgerojas26/lazysql|MIT"
    "lazygit|lazy|-|url|lazygit|lazygit|lazygit|${ETERNA_BIN_DIR}|tar|lazygit|https://github.com/jesseduffield/lazygit/releases/download/v0.69.0/lazygit_0.69.0_${A_LAZYGIT}.tar.gz|https://github.com/jesseduffield/lazygit|MIT"
    "ttt|lazy|-|url|ttt|ttt|ttt|${ETERNA_BIN_DIR}|raw|-|https://github.com/eugenioenko/ttt/releases/download/v2.0.0/ttt-linux-${A_AMD64}|https://github.com/eugenioenko/ttt|MIT"
    "lazydocker|lazy|-|url|lazydocker|lazydocker|lazydocker|${ETERNA_BIN_DIR}|tar|lazydocker|https://github.com/jesseduffield/lazydocker/releases/download/v0.25.2/lazydocker_0.25.2_${A_LINUX_X86}.tar.gz|https://github.com/jesseduffield/lazydocker|MIT"
    "k9s|lazy|-|url|k9s|k9s|k9s|${ETERNA_BIN_DIR}|tar|k9s|https://github.com/derailed/k9s/releases/download/${K9S_VERSION}/k9s_Linux_${A_AMD64}.tar.gz|https://github.com/derailed/k9s|Apache-2.0"
    "trivy|lazy|-|url|trivy|trivy|trivy|${ETERNA_BIN_DIR}|tar|trivy|https://github.com/aquasecurity/trivy/releases/download/v0.77.0/trivy_0.77.0_${A_CROC}.tar.gz|https://github.com/aquasecurity/trivy|Apache-2.0"
    "nuclei|lazy|-|url|nuclei|nuclei|nuclei|${ETERNA_BIN_DIR}|zip|nuclei|https://github.com/projectdiscovery/nuclei/releases/download/v3.11.1/nuclei_3.11.1_linux_${A_GO}.zip|https://github.com/projectdiscovery/nuclei|MIT"
    "ffuf|lazy|-|url|ffuf|ffuf|ffuf|${ETERNA_BIN_DIR}|tar|ffuf|https://github.com/ffuf/ffuf/releases/download/v2.3.0/ffuf_2.3.0_linux_${A_GO}.tar.gz|https://github.com/ffuf/ffuf|MIT"

    # ── LAZY / shell utilities (cheatsheet tools, vendor-bundled) ────────────
    "rg|lazy|-|url|rg|rg|rg|${ETERNA_BIN_DIR}|tar|ripgrep-16.0.0-${A_X86}-unknown-linux-musl/rg|https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/ripgrep-16.0.0-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/BurntSushi/ripgrep|MIT"
    "fd|lazy|-|url|fd|fd|fd|${ETERNA_BIN_DIR}|tar|fd-v10.5.2-${A_X86}-unknown-linux-musl/fd|https://github.com/sharkdp/fd/releases/download/v10.5.2/fd-v10.5.2-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/sharkdp/fd|MIT"
    "tldr|lazy|-|url|tldr|tldr|tldr|${ETERNA_BIN_DIR}|raw|-|https://github.com/dbrgn/tealdeer/releases/download/v1.9.1/tealdeer-linux-${A_X86}-musl|https://github.com/dbrgn/tealdeer|MIT"
    "fx|lazy|-|url|fx|fx|fx|${ETERNA_BIN_DIR}|raw|-|https://github.com/antonmedv/fx/releases/download/40.0.2/fx_linux_${A_AMD64}|https://github.com/antonmedv/fx|MIT"
    "sd|lazy|-|url|sd|sd|sd|${ETERNA_BIN_DIR}|tar|sd-v1.1.0-${A_X86}-unknown-linux-musl/sd|https://github.com/chmln/sd/releases/download/v1.1.0/sd-v1.1.0-${A_X86}-unknown-linux-musl.tar.gz|https://github.com/chmln/sd|MIT"
    "viddy|lazy|-|url|viddy|viddy|viddy|${ETERNA_BIN_DIR}|tar|viddy|https://github.com/sachaos/viddy/releases/download/v1.3.1/viddy-v1.3.1-linux-${A_X86}.tar.gz|https://github.com/sachaos/viddy|MIT"
    "jq|lazy|-|url|jq|jq|jq|${ETERNA_BIN_DIR}|raw|-|https://github.com/jqlang/jq/releases/download/jq-1.8.2/jq-linux-${A_AMD64}|https://github.com/jqlang/jq|MIT"
    "yq|lazy|-|url|yq|yq|yq|${ETERNA_BIN_DIR}|raw|-|https://github.com/mikefarah/yq/releases/download/v4.55.1/yq_linux_${A_AMD64}|https://github.com/mikefarah/yq|MIT"
    "delta|lazy|-|url|git-delta|git-delta|delta|${ETERNA_BIN_DIR}|tar|delta-0.25.0-${A_X86}-unknown-linux-gnu/delta|https://github.com/dandavison/delta/releases/download/0.25.0/delta-0.25.0-${A_X86}-unknown-linux-gnu.tar.gz|https://github.com/dandavison/delta|MIT"

    # ── LAZY / frame packages (cannot ship as a static binary) ──────────────
    "nmap|lazy|-|pkg|nmap|nmap|-|-|-|-|-|https://github.com/nmap/nmap|NPSL"
    "http|lazy|-|pkg|httpie|httpie|-|-|-|-|-|https://github.com/httpie/cli|BSD-3-Clause"
    "proxychains4|lazy|-|pkg|proxychains4|proxychains-ng|-|-|-|-|-|https://github.com/rofl0r/proxychains-ng|GPL-2.0"
    "termshark|lazy|-|pkg|termshark|termshark|-|-|-|-|-|https://github.com/gcla/termshark|MIT"
    "lynis|lazy|-|pkg|lynis|lynis|-|-|-|-|-|https://github.com/CISOfy/lynis|GPL-3.0"
    "testssl.sh|lazy|-|pkg|testssl.sh|testssl.sh|-|-|-|-|-|https://github.com/drwetter/testssl.sh|GPL-2.0"
    "chafa|lazy|-|pkg|chafa|chafa|-|-|-|-|-|https://github.com/hpjansson/chafa|LGPL-3.0"
    "rkhunter|lazy|-|pkg|rkhunter|rkhunter|-|-|-|-|-|https://rkhunter.sourceforge.net|GPL-2.0"
    # "goaccess|lazy|-|pkg|goaccess|goaccess|-|-|-|-|-|https://github.com/allinurl/goaccess|MIT"
    # "tshark|lazy|-|pkg|tshark|wireshark-cli|-|-|-|-|-|https://github.com/wireshark/wireshark|GPL-2.0"

)

# Safety blacklist (uninstall.sh hard mode must NEVER remove these)
# Protects SSH access, firewall, sudo, package managers and init system.
ETERNA_PROTECTED_PKGS=(
    openssh openssh-client openssh-server ssh sudo bash coreutils util-linux
    apt apt-get apt-utils dpkg pacman libdbus sudo-rs
    ufw iptables nftables firewalld
    curl wget git docker docker.io containerd runc
    systemd systemd-sysv systemd-resolved systemd-timesyncd
    tar zip unzip gzip bzip2 xz-utils
    login passwd shadow
    linux-image linux-headers
)

# System configs copied by the installer (source -> target)
# Used by install.sh (copy) and uninstall.sh (soft/hard cleanup).
ETERNA_MANAGED_CONFIGS=(
    "config/unattended-upgrades/20auto-upgrades|/etc/apt/apt.conf.d/20auto-upgrades"
    "config/unattended-upgrades/50unattended-upgrades-eterna|/etc/apt/apt.conf.d/50unattended-upgrades-eterna"
)

# Consent configs (same "source|target" layout)
# NOT copied on a plain install: each file is placed only when the user picks
# the matching option in the install.sh security menu (fail2ban jail).
# uninstall.sh (soft) removes them by the same marker check as
# ETERNA_MANAGED_CONFIGS.
ETERNA_CONSENT_CONFIGS=(
    "config/fail2ban/jail.d/eterna.local|/etc/fail2ban/jail.d/eterna.local"
)

# Manifest accessors
# manifest_field <name> <index>  -> field value (empty if not found)
manifest_field() {
    local rec
    for rec in "${PKG_MANIFEST[@]}"; do
        [ "${rec%%|*}" = "$1" ] || continue
        printf '%s\n' "$rec" | cut -d'|' -f"$2"
        return 0
    done
    return 1
}

# manifest_records <category> -> one record per line
manifest_records() {
    local cat="$1" rec
    for rec in "${PKG_MANIFEST[@]}"; do
        [ "$(printf '%s' "$rec" | cut -d'|' -f2)" = "$cat" ] && printf '%s\n' "$rec"
    done
    return 0
}

# manifest_pkg_names <category> -> package names for the active PKG_MANAGER
manifest_pkg_names() {
    local cat="$1" rec name idx
    if [ "$PKG_MANAGER" = "apt" ]; then idx=5; else idx=6; fi
    while IFS= read -r rec; do
        [ -z "$rec" ] && continue
        name=$(printf '%s' "$rec" | cut -d'|' -f"$idx")
        [ "$name" = "-" ] && continue
        # First name is primary; alternatives are handled by pkg_install
        printf '%s\n' "${name%%,*}"
    done < <(manifest_records "$cat")
}

# manifest_failed <name> <reason> -> strict, informative error log
manifest_failed() {
    echo "[manifest] $1 failed on ${OS_ID}/${PKG_MANAGER}: $2" >&2
    echo "$1" >> /tmp/eterna_failed_deps
}
