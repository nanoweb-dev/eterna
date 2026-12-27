#!/usr/bin/env bash

# Copyright (c) 2026 Mikhail Kriya (nanoweb-dev) <nanoweb.dev@proton.me>
# SPDX-License-Identifier: LicenseRef-ETERNA
# See LICENSE file in the project root for full license terms.

# Version: v26.12.4
# ETERNA installer — thin orchestrator.
#
# Pipeline:
#   1. Platform detection and environment checks
#   2. Flag parsing (-min, --with=, --no=, --lang=, --stack=, --theme=, --yes, --help)
#   3. Manifest load (config/packages.sh — all URLs/packages live there)
#   4. Isolated install steps: system -> vendor -> lazy (full) -> optional stack
#   5. Environment configuration (files, chmod, symlink)
#   6. Final wizard: interface language (stack is fixed to "core" silently)
#
# Modes:
#   full (default) — everything: system + vendor-core + vendor-extra + all lazy
#   -min/--minimal — base system + vendor-core only (lazy/vendor-extra via Lazy i-menu)
# 
set -eo pipefail

export PATH="$PATH:/usr/local/sbin:/usr/sbin:/sbin"
export TERM="${TERM:-xterm-256color}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Execute privileged command directly as root or via sudo
_sudo() {
    if [ "${EUID:-$(id -u)}" -eq 0 ]; then
        "$@"
    else
        sudo "$@"
    fi
}

# ETERNA on GitHub — THE one place to update if the account/repo is renamed
# vendor_fetch_bundle() prints ETERNA_RELEASES on failure; config/packages.sh
# derives its tarball URL from ETERNA_GITHUB (its fallback stays in sync).
ETERNA_GITHUB_USER="${ETERNA_GITHUB_USER:-nanoweb-dev}"
ETERNA_GITHUB="${ETERNA_GITHUB:-https://github.com/${ETERNA_GITHUB_USER}/eterna}"
ETERNA_RELEASES="${ETERNA_RELEASES:-${ETERNA_GITHUB}/releases}"
ETERNA_RELEASE_FALLBACK="v26.12.4"

# ETERNA brand colors — hardcode fallback for fresh `curl | bash` runs (no
# files exist yet). config/themes/default/theme.sh is the single source of
# truth for the CLI palette and overrides these values when present.
NEON_GREEN='\033[38;2;35;209;139m'
DARK_GRAY='\033[38;5;236m'
GRAY='\033[38;5;244m'
VIOLET='\033[38;5;99m'
RESET='\033[0m'
BOLD='\033[1m'
YELLOW='\033[33m'
GREEN='\033[32m'
CYAN='\033[38;5;117m'
RED='\033[31m'

# CLI palette from the active theme (repo copy -> installed copy -> fallback)
for _eterna_theme in \
    "$SCRIPT_DIR/config/themes/default/theme.sh" \
    "$HOME/.config/eterna/config/themes/default/theme.sh"; do
    [ -f "$_eterna_theme" ] || continue
    # shellcheck source=/dev/null
    . "$_eterna_theme"
    break
done
unset _eterna_theme

# ASCII logo — the leading blank line adds a bit of breathing room at the top
ETERNA_LOGO="
 ${NEON_GREEN}${BOLD}
  :::::::::: ::::::::::: :::::::::: :::::::::  ::::    :::     :::
 :+:            :+:     :+:        :+:    :+: :+:+:   :+:   :+: :+:
 +:+            +:+     +:+        +:+    +:+ :+:+:+  +:+  +:+   +:+
 +:+            +:+     +:+        :+:    :+: :+:+:+  +:+  +:+   +:+
 +#++:++#       +#+     +#++:++#   +#++:++#:  +#+ +:+ +#+ +#++:++#++:
 +#+            +#+     +#+        +#+    +#+ +#+  +#+#+# +#+     +#+
 #+#            #+#     #+#        #+#    #+# #+#   #+#+# #+#     #+#
 ##########     ###     ########## ###    ### ###    #### ###     ###  ${RESET}"

rm -f /tmp/eterna_failed_deps

# Scratch space + guaranteed cleanup
# Every temporary artifact lives in TMP_DIR; the EXIT trap drops it and the
# failure report, kills a runaway spinner and ALWAYS restores the cursor —
# the terminal and /tmp stay clean after any exit (success, error, Ctrl+C).
# WHY: Debian 13 mounts /tmp on tmpfs (RAM); use /var/tmp when /tmp is tmpfs to prevent OOM on 1 GiB nodes.
_tmp_base="${TMPDIR:-/tmp}"
if [ -z "${TMPDIR:-}" ] && df -T /tmp 2>/dev/null | awk 'NR==2{print $2}' | grep -qx "tmpfs"; then
    _tmp_base="/var/tmp"
fi
TMP_DIR="$(mktemp -d "${_tmp_base}/eterna.XXXXXX")"
SUDO_KEEPALIVE_PID=""
cleanup_on_exit() {
    [ -n "${SUDO_KEEPALIVE_PID:-}" ] && kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    [ -n "${SPINNER_PID:-}" ] && kill -9 "$SPINNER_PID" 2>/dev/null
    rm -rf "$TMP_DIR"
    rm -f /tmp/eterna_failed_deps
    tput cnorm 2>/dev/null || true
    return 0
}
trap cleanup_on_exit EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# 1. PLATFORM DETECTION AND ENVIRONMENT CHECKS
detect_platform() {
    OS_ID="unknown"
    OS_ID_LIKE=""
    if [ -f /etc/os-release ]; then
        # shellcheck source=/dev/null
        . /etc/os-release
        OS_ID="${ID:-unknown}"
        OS_ID_LIKE="${ID_LIKE:-}"
    fi
    OS_ARCH=$(uname -m)

    if   command -v apt-get &>/dev/null; then PKG_MANAGER="apt"
    elif command -v pacman  &>/dev/null; then PKG_MANAGER="pacman"
    elif command -v dnf     &>/dev/null; then PKG_MANAGER="dnf"
    elif command -v zypper  &>/dev/null; then PKG_MANAGER="zypper"
    else PKG_MANAGER="unknown"
    fi

    if [ "$PKG_MANAGER" = "unknown" ]; then
        echo "Error: no supported package manager (apt/pacman/dnf/zypper) found." >&2
        exit 1
    fi

    # Soft init check: systemd is NOT installed, only detected when present.
    INIT_SYSTEM="none"
    if command -v systemctl &>/dev/null; then INIT_SYSTEM="systemctl"; fi

    # Container / alternative init: service enablement is skipped, logged only.
    RUNNING_IN_CONTAINER=0
    [ -f /.dockerenv ] && RUNNING_IN_CONTAINER=1
    if [ -r /proc/1/comm ] && ! grep -qx "systemd" /proc/1/comm 2>/dev/null; then
        RUNNING_IN_CONTAINER=1
    fi

    OS_FAMILY="other"
    case " ${OS_ID} ${OS_ID_LIKE} " in
        *" debian "*|*" ubuntu "*|*" raspbian "*) OS_FAMILY="debian" ;;
        *" fedora "*|*" rhel "*|*" centos "*)   OS_FAMILY="rhel" ;;
        *" arch "*)                              OS_FAMILY="arch" ;;
        *" suse "*|*" opensuse "*)               OS_FAMILY="suse" ;;
    esac
}

# Shared retry and lock-wait options for unstable mirrors and background apt jobs
CURL_RETRY_OPTS=(--connect-timeout 10 --max-time 600 --retry 3 --retry-delay 2)
APT_LOCK_OPT=(-o DPkg::Lock::Timeout=60)

check_environment() {
    # Best effort: bootstrap the two tools the installer itself needs
    if ! command -v curl &>/dev/null || ! command -v tar &>/dev/null; then
        local _s=""
        [ "${EUID:-$(id -u)}" -ne 0 ] && command -v sudo &>/dev/null && _s="sudo"
        run_with_spinner "Preparing prerequisites" bash -c "
            case '$PKG_MANAGER' in
                apt)    $_s env DEBIAN_FRONTEND=noninteractive apt-get update -qq ${APT_LOCK_OPT[*]} >/dev/null 2>&1 && touch /tmp/eterna_apt_updated || true
                        $_s env DEBIAN_FRONTEND=noninteractive apt-get install -yq --no-install-recommends ${APT_LOCK_OPT[*]} curl tar >/dev/null 2>&1 || true ;;
                pacman) $_s pacman -S --noconfirm --needed curl tar >/dev/null 2>&1 || true ;;
                dnf)    $_s dnf install -y curl tar >/dev/null 2>&1 || true ;;
                zypper) $_s zypper install -y curl tar >/dev/null 2>&1 || true ;;
            esac
        " || true
    fi
    if ! command -v curl &>/dev/null; then
        echo "Error: curl is required to run the installer." >&2
        exit 1
    fi
    if ! command -v tar &>/dev/null; then
        echo "Error: tar is required to run the installer." >&2
        exit 1
    fi
}

# 2. FLAG PARSING
OPT_MINIMAL=0          # base system + vendor-core only (-min / --minimal)
OPT_YES=0              # assume "yes" for optional-stack prompts
OPT_SILENT=0           # unattended core/minimal install (--no=optional --lang=en -y)
OPT_UPDATE=0           # in-place update mode (silent, preserves user data/settings)
OPT_DEV=0              # install/update from master HEAD instead of latest release tag
OPT_REF=""             # explicit release tag override (--ref=TAG)
SOURCE_DIR=""          # resolved program root (local repo or unpacked release tarball)
PROGRESS_STEP=1        # current header step (redrawn by every slide)
OPT_INSTALL_OPTIONAL=()   # forced packages, expanded from --with=LIST
OPT_SKIP_OPTIONAL=0     # never run the optional stage (git/docker/k8s/security)
OPT_SKIP_STACKS=0       # never prompt for the k8s stack (--no=k8s)
OPT_SKIP_SECURITY=0     # never show the security menu (--no=security)
OPT_LANG=""             # --lang=en|ru — interface language (skips the wizard)
OPT_STACK=""            # --stack=NAME — silent stack selection
OPT_THEME=""            # --theme=NAME — CLI theme pack (validated after copy)
# Stacks selectable via --stack= (single source for parsing and select_stack)
AVAILABLE_STACKS=(core)

usage() {
    cat <<EOF
ETERNA installer

Usage: bash install.sh [options]

Options:
  (none)              Full install: system + vendor (core+extra) + all lazy packages
  --update            In-place update: zero prompts, preserves user data (notes, auth, certs, settings)
  --dev               Install early experimental build from master instead of latest release
  --silent            Unattended install: zero prompts, English UI, skips optional stack
  -min, --minimal     Base system + vendor-core only (lazy tools via Lazy i-menu)
  -w, --with=LIST     Install now without prompts, comma-separated:
                        git, docker, k8s, crowdsec, fail2ban, ufw-hardening,
                        unattended-upgrades
                        aliases: k3s/k9s -> k8s, ufw -> ufw-hardening
                        presets: optional (git+docker+crowdsec), security, all
  --no=LIST           Never prompt: optional (git/docker/k8s/security), k8s, security
  --lang=LANG         Interface language (en|ru) — replaces the wizard question
  --stack=NAME        Stack choice, silent (core)
  --theme=NAME        Theme pack from config/themes/ (default)
  -y, --yes           Answer "yes" to all interactive prompts
  -h, --help          Show this help

Separators "=" and ":" are interchangeable: --with=git,docker == --with:git,docker
EOF
}

# Flag helpers (every error aborts at once: unattended runs fail loudly)
flag_error() {
    printf 'Error: %s\n' "$1" >&2
    printf 'Run "bash install.sh --help" for usage.\n' >&2
    exit 1
}

# Value guard for the space-separated form (--with LIST): the value must exist
# and must not look like another flag.
flag_need_value() {
    [ $# -ge 2 ] || flag_error "missing value: $1"
    [ "${2#-}" = "$2" ] || flag_error "missing value: $1"
    return 0
}

# --with=LIST -> forced keys understood by opt_forced(). Presets and aliases are
# expanded here; an unknown name aborts the run instead of silently installing
# something else.
flag_with() {
    local list="$1" item
    local -a items=()
    [ -n "$list" ] || flag_error "--with requires a list"
    IFS=',' read -ra items <<< "$list"
    for item in ${items[@]+"${items[@]}"}; do
        [ -n "$item" ] || continue
        case "$item" in
            optional)  flag_add git; flag_add docker; flag_add crowdsec ;;
            security)  flag_add crowdsec; flag_add fail2ban; flag_add ufw-hardening; flag_add unattended-upgrades ;;
            all)       flag_add git; flag_add docker; flag_add k8s; flag_add crowdsec; flag_add fail2ban; flag_add ufw-hardening; flag_add unattended-upgrades ;;
            git|docker|crowdsec|fail2ban) flag_add "$item" ;;
            k8s|k3s|k9s) flag_add "k8s" ;;
            ufw|ufw-hardening) flag_add "ufw-hardening" ;;
            unattended|unattended-upgrades) flag_add "unattended-upgrades" ;;
            *) flag_error "unknown package in --with: $item
Valid: git, docker, k8s, crowdsec, fail2ban, ufw-hardening, unattended-upgrades
Presets: optional, security, all" ;;
        esac
    done
    return 0
}

# Append one forced key, skipping duplicates (overlapping presets are fine).
flag_add() {
    opt_forced "$1" || OPT_INSTALL_OPTIONAL+=("$1")
    return 0
}

# --no=LIST -> groups that are never prompted for.
flag_no() {
    local list="$1" item
    local -a items=()
    [ -n "$list" ] || flag_error "--no requires a list"
    IFS=',' read -ra items <<< "$list"
    for item in ${items[@]+"${items[@]}"}; do
        [ -n "$item" ] || continue
        case "$item" in
            optional)   OPT_SKIP_OPTIONAL=1; OPT_SKIP_STACKS=1 ;;
            k8s|stacks) OPT_SKIP_STACKS=1 ;;
            security)   OPT_SKIP_SECURITY=1 ;;
            *) flag_error "unknown group in --no: $item
Valid: optional (git/docker/k8s/security), k8s, security" ;;
        esac
    done
    return 0
}

flag_lang() {
    case "$1" in
        en|ru) OPT_LANG="$1" ;;
        *)     flag_error "unknown language: $1 (valid: en, ru)" ;;
    esac
}

flag_stack() {
    local s
    for s in ${AVAILABLE_STACKS[@]+"${AVAILABLE_STACKS[@]}"}; do
        [ "$1" = "$s" ] && { OPT_STACK="$1"; return 0; }
    done
    flag_error "unknown stack: $1 (valid: ${AVAILABLE_STACKS[*]})"
}

flag_theme() {
    [ -n "$1" ] || flag_error "--theme requires a theme name"
    OPT_THEME="$1"
    return 0
}

parse_flags() {
    while [ $# -gt 0 ]; do
        case "$1" in
            --update)        OPT_UPDATE=1; OPT_YES=1 ;;
            --dev)           OPT_DEV=1 ;;
            --silent)        OPT_SILENT=1 ;;
            --ref=*)         OPT_REF="${1#--ref=}" ;;
            --ref:*)         OPT_REF="${1#--ref:}" ;;
            --ref)           flag_need_value "$@"; OPT_REF="$2"; shift ;;
            -min|--minimal)  OPT_MINIMAL=1 ;;
            -y|--yes)        OPT_YES=1 ;;
            -h|--help)       usage; exit 0 ;;

            # Packages: --with=LIST (--with:LIST and -w LIST work the same)
            --with=*)        flag_with "${1#--with=}" ;;
            --with:*)        flag_with "${1#--with:}" ;;
            --with|-w)       flag_need_value "$@"; flag_with "$2"; shift ;;
            -w=*)            flag_with "${1#-w=}" ;;
            -w:*)            flag_with "${1#-w:}" ;;
            -w?*)            flag_with "${1#-w}" ;;

            # Skip groups: --no=LIST
            --no=*)          flag_no "${1#--no=}" ;;
            --no:*)          flag_no "${1#--no:}" ;;
            --no)            flag_need_value "$@"; flag_no "$2"; shift ;;

            # Settings
            --lang=*)        flag_lang "${1#--lang=}" ;;
            --lang:*)        flag_lang "${1#--lang:}" ;;
            --lang)          flag_need_value "$@"; flag_lang "$2"; shift ;;
            --stack=*)       flag_stack "${1#--stack=}" ;;
            --stack:*)       flag_stack "${1#--stack:}" ;;
            --stack)         flag_need_value "$@"; flag_stack "$2"; shift ;;
            --theme=*)       flag_theme "${1#--theme=}" ;;
            --theme:*)       flag_theme "${1#--theme:}" ;;
            --theme)         flag_need_value "$@"; flag_theme "$2"; shift ;;

            *)               flag_error "unknown option: $1" ;;
        esac
        shift
    done

    # Contradictory flags must fail loudly, never silently skip forced packages
    if [ "$OPT_SKIP_OPTIONAL" -eq 1 ] && [ ${#OPT_INSTALL_OPTIONAL[@]} -gt 0 ]; then
        flag_error "--no=optional skips the stage where --with=LIST installs — remove one of them"
    fi
    if [ "$OPT_SKIP_STACKS" -eq 1 ] && opt_forced "k8s"; then
        flag_error "--no=k8s conflicts with k8s in --with=LIST"
    fi
    if [ "$OPT_SILENT" -eq 1 ]; then
        OPT_YES=1
        [ -z "$OPT_LANG" ] && OPT_LANG="en"
        if [ ${#OPT_INSTALL_OPTIONAL[@]} -eq 0 ]; then
            OPT_SKIP_OPTIONAL=1
            OPT_SKIP_STACKS=1
        fi
    fi
    return 0
}

# GUARD: Detect existing installations to prevent accidental overwrites.
# WHY: Direct re-installs should not blindly overwrite user configs; point to --update or uninstall.
check_existing_installation() {
    [ "$OPT_UPDATE" -eq 1 ] && return 0

    local is_installed=0
    if [ -x "$HOME/.config/eterna/bin/eterna" ] || [ -d "$HOME/.config/eterna/stack" ] || command -v eterna &>/dev/null; then
        is_installed=1
    fi
    [ "$is_installed" -eq 0 ] && return 0

    local ver=""
    if command -v eterna &>/dev/null; then
        ver=$(eterna -v 2>/dev/null | grep -oE 'v[0-9]{2}\.[0-9]{2}\.[0-9]+' | head -n1 || true)
    fi
    [ -z "$ver" ] && [ -f "$HOME/.config/eterna/CHANGELOG.md" ] && \
        ver=$(grep -m1 '^## \[' "$HOME/.config/eterna/CHANGELOG.md" | tr -d '[]# ' || true)

    echo ""
    if ! command -v eterna &>/dev/null && [ ! -L "$HOME/.local/bin/eterna" ]; then
        echo -e "  ${YELLOW}⚠️ Incomplete ETERNA installation detected.${RESET}"
        echo ""
        if [ -f "$HOME/.config/eterna/uninstall.sh" ]; then
            echo -e "  ${GRAY}Clean up:${RESET} ${BOLD}bash ~/.config/eterna/uninstall.sh --hard${RESET}"
        else
            echo -e "  ${GRAY}Clean up:${RESET} ${BOLD}rm -rf ~/.config/eterna ~/.cache/eterna${RESET}"
        fi
        echo ""
        exit 1
    fi

    echo -e "  ${YELLOW}⚠️ ETERNA is already installed${RESET}${ver:+ (${ver})}."
    echo ""
    echo -e "  ${GRAY}Update:${RESET}     ${BOLD}eterna update${RESET}  ${GRAY}(or bash install.sh --update)${RESET}"
    echo -e "  ${GRAY}Uninstall:${RESET}  ${BOLD}eterna -u${RESET}      ${GRAY}[soft | hard]${RESET}"
    echo ""
    exit 1
}

# Download and extract source tarball with clear network/HTTP vs archive error reporting.
_fetch_and_extract_tarball() {
    local url="$1" dest_dir="$2" tar_path="$3" strict="${4:-1}"
    local err_file="$TMP_DIR/curl_err.log" http_code="" rc=0
    http_code=$(curl -fsSL -w '%{http_code}' "${CURL_RETRY_OPTS[@]}" "$url" -o "$tar_path" 2>"$err_file") || rc=$?
    if [ "$rc" -ne 0 ]; then
        local err_msg
        err_msg=$(cat "$err_file" 2>/dev/null || true)
        rm -f "$err_file"
        if [ "$strict" -eq 1 ]; then
            case "$http_code" in
                502|503|504)
                    echo "Error: upstream/GitHub is temporarily unavailable (HTTP $http_code). Retry later." >&2 ;;
                404)
                    echo "Error: source archive not found (HTTP 404): $url" >&2 ;;
                *)
                    echo "Error: network/download failed (${err_msg:-curl exit $rc}): $url" >&2 ;;
            esac
            exit 1
        fi
        return 1
    fi
    rm -f "$err_file"
    if ! tar -xzf "$tar_path" -C "$dest_dir" --strip-components=1 2>/dev/null; then
        if [ "$strict" -eq 1 ]; then
            echo "Error: downloaded source archive is corrupted or incomplete ($url)." >&2
            exit 1
        fi
        return 1
    fi
    return 0
}

# 3. SOURCE & MANIFEST
# WHY: Remote runs (curl | bash) and `eterna update` must install the latest
# release tag by default rather than pulling unreleased commits from master.
prepare_source() {
    if [ "$OPT_DEV" -eq 0 ] && [ -z "$OPT_REF" ] && \
       [ -d "$SCRIPT_DIR/bin" ] && [ -d "$SCRIPT_DIR/stack" ] && [ -f "$SCRIPT_DIR/config/packages.sh" ]; then
        SOURCE_DIR="$SCRIPT_DIR"
        return 0
    fi

    # Local dev repo with explicit --dev/--ref, or standalone curl/update script
    if [ -d "$SCRIPT_DIR/.git" ] && [ "$OPT_DEV" -eq 0 ] && [ -z "$OPT_REF" ]; then
        SOURCE_DIR="$SCRIPT_DIR"
        return 0
    fi

    local tarball_url="" release_tag=""
    if [ "$OPT_DEV" -eq 1 ]; then
        tarball_url="${ETERNA_GITHUB}/archive/refs/heads/master.tar.gz"
    else
        release_tag="$OPT_REF"
        if [ -z "$release_tag" ]; then
            release_tag="$(timeout 5 curl -fsSL "https://api.github.com/repos/${ETERNA_GITHUB_USER}/eterna/releases/latest" 2>/dev/null \
                | grep '"tag_name":' | head -n 1 | sed -E 's/.*"tag_name":\s*"([^"]+)".*/\1/' || true)"
        fi
        if [ -z "$release_tag" ]; then
            local _rel_eff
            _rel_eff="$(timeout 5 curl -fsSLI -o /dev/null -w '%{url_effective}' "${ETERNA_RELEASES}/latest" 2>/dev/null || true)"
            case "$_rel_eff" in
                */releases/tag/v*) release_tag="${_rel_eff##*/}" ;;
            esac
        fi
        [ -z "$release_tag" ] && release_tag="$ETERNA_RELEASE_FALLBACK"
        ETERNA_RELEASE_TAG="$release_tag"
        tarball_url="${ETERNA_GITHUB}/archive/refs/tags/${release_tag}.tar.gz"
    fi

    mkdir -p "$TMP_DIR/repo"
    _fetch_and_extract_tarball "$tarball_url" "$TMP_DIR/repo" "$TMP_DIR/repo.tar.gz" 1
    SOURCE_DIR="$TMP_DIR/repo"

    if [ -f "$SOURCE_DIR/config/themes/default/theme.sh" ]; then
        # shellcheck source=/dev/null
        . "$SOURCE_DIR/config/themes/default/theme.sh"
    fi
}

load_manifest() {
    local manifest="${SOURCE_DIR:-$SCRIPT_DIR}/config/packages.sh"
    if [ ! -f "$manifest" ]; then
        manifest="$HOME/.config/eterna/config/packages.sh"
    fi
    if [ ! -f "$manifest" ]; then
        echo "Error: package manifest not found (config/packages.sh)." >&2
        exit 1
    fi
    # shellcheck source=/dev/null
    . "$manifest"
}

# SHARED HELPERS
SPINNER_MSG_FILE="/tmp/eterna_spinner_msg"

_spinner_set_msg() {
    printf '%s\n' "$1" > "$SPINNER_MSG_FILE" 2>/dev/null || true
}

run_with_spinner() {
    local msg="$1"
    shift
    _spinner_set_msg "$msg"
    (
        local delay=0.08
        local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
        local i=0 cur_msg="$msg"
        tput civis 2>/dev/null || true 2>/dev/null || true
        while true; do
            local frame="${frames[i]}"
            i=$(( (i + 1) % 10 ))
            if [ -s "$SPINNER_MSG_FILE" ]; then
                IFS= read -r cur_msg < "$SPINNER_MSG_FILE" 2>/dev/null || cur_msg="$msg"
            fi
            printf "\r\033[K  %b%s%b %b%s%b" "${NEON_GREEN}" "$frame" "${RESET}" "${GRAY}" "$cur_msg" "${RESET}"
            sleep "$delay"
        done
    ) &
    SPINNER_PID=$!          # global: cleanup_on_exit() kills it if we abort
    local _cmd_code=0
    "$@" >/dev/null 2>&1 || _cmd_code=$?
    kill -9 "$SPINNER_PID" 2>/dev/null || true
    wait "$SPINNER_PID" 2>/dev/null || true
    SPINNER_PID=""
    rm -f "$SPINNER_MSG_FILE" 2>/dev/null || true
    printf "\r\033[K"
    tput cnorm 2>/dev/null || true
    return "$_cmd_code"
}

# Check if a controlling terminal is available (works even under `curl | bash`).
has_tty() {
    [ -t 1 ] && (: </dev/tty) 2>/dev/null
}

# CRITICAL: Package management operations must execute strictly sequentially.
# WHY: Avoids database lock collisions (/var/lib/dpkg/lock, db.lck) and distributor throttling.
# Install packages through the native manager with batch fast-path and per-package fallback.
# Usage: pkg_install <name> [name ...]
# Each name may be a comma list of alternatives (first success wins).
pkg_install() {
    [ "$#" -eq 0 ] && return 0

    local pkg batch_pkgs=() fallback_pkgs=()
    for pkg in "$@"; do
        if [[ "$pkg" == *","* ]]; then
            fallback_pkgs+=("$pkg")
        else
            batch_pkgs+=("$pkg")
        fi
    done

    if [ "${#batch_pkgs[@]}" -gt 1 ]; then
        local batch_ok=1
        case "$PKG_MANAGER" in
            apt)    _sudo nice -n 10 env DEBIAN_FRONTEND=noninteractive apt-get install -yq --no-install-recommends "${APT_LOCK_OPT[@]}" "${batch_pkgs[@]}" >/dev/null 2>&1 && batch_ok=0 ;;
            pacman) _sudo nice -n 10 pacman -S --noconfirm --needed "${batch_pkgs[@]}" >/dev/null 2>&1 && batch_ok=0 ;;
            dnf)    _sudo nice -n 10 dnf install -y "${batch_pkgs[@]}" >/dev/null 2>&1 && batch_ok=0 ;;
            zypper) _sudo nice -n 10 zypper install -y "${batch_pkgs[@]}" >/dev/null 2>&1 && batch_ok=0 ;;
        esac
        if [ "$batch_ok" -eq 0 ]; then
            set -- ${fallback_pkgs[@]+"${fallback_pkgs[@]}"}
            [ "$#" -eq 0 ] && return 0
        fi
    fi

    for pkg in "$@"; do
        local alternatives="" alt installed=1
        IFS=',' read -ra alternatives <<< "$pkg"
        for alt in "${alternatives[@]}"; do
            case "$PKG_MANAGER" in
                apt)    if _sudo nice -n 10 env DEBIAN_FRONTEND=noninteractive apt-get install -yq --no-install-recommends "${APT_LOCK_OPT[@]}" "$alt" >/dev/null 2>&1; then installed=0; break; fi ;;
                pacman) if _sudo nice -n 10 pacman -S --noconfirm --needed "$alt" >/dev/null 2>&1; then installed=0; break; fi ;;
                dnf)    if _sudo nice -n 10 dnf install -y "$alt" >/dev/null 2>&1; then installed=0; break; fi ;;
                zypper) if _sudo nice -n 10 zypper install -y "$alt" >/dev/null 2>&1; then installed=0; break; fi ;;
            esac
        done
        if [ "$installed" -ne 0 ]; then
            manifest_failed "$pkg" "package manager install failed"
        fi
    done
    return 0
}

# Locate a binary inside the unpacked vendor home (VENDOR_HOME/bin).
# Usage: vendor_find <vendor_bin_name> -> path or empty
vendor_find() {
    local name="$1"
    if [ -f "$VENDOR_HOME/bin/$name" ]; then
        printf '%s\n' "$VENDOR_HOME/bin/$name"
        return 0
    fi
    return 1
}

# Vendor bundle: fetch from VENDOR_SOURCE, verify SHA256, unpack
# VENDOR_SOURCE (config/packages.sh) is either a local directory (dev) or a
# GitHub Releases URL base (publish). Assets per architecture:
#   vendor_core_<ver>_linux-<arch>.tar.gz  +  SHA256SUMS
# The checksum file is a separate release asset — never inside the archive.
vendor_fetch_bundle() {
    local archive="vendor_core_${ETERNA_VENDOR_VERSION}_linux-${A_VENDOR_ARCH}.tar.gz"
    local work="$HOME/.config/eterna/.cache/vendor"
    local src="$VENDOR_SOURCE" sums="" got=0

    # Already unpacked for this version — nothing to do
    if [ -d "$VENDOR_HOME/bin" ] && [ -n "$(ls -A "$VENDOR_HOME/bin" 2>/dev/null)" ]; then
        return 0
    fi

    mkdir -p "$work"

    # 1) Acquire archive + SHA256SUMS (local copy or download)
    case "$src" in
        http://*|https://*)
            run_with_spinner "Downloading vendor bundle ${ETERNA_VENDOR_VERSION} (${A_VENDOR_ARCH})" bash -c "
                curl -fsSL ${CURL_RETRY_OPTS[*]} '$src/$archive' -o '$work/$archive' 2>/dev/null || exit 1
                curl -fsSL --connect-timeout 10 --max-time 60 --retry 3 --retry-delay 2 '$src/SHA256SUMS' -o '$work/SHA256SUMS' 2>/dev/null || true
            " && [ -s "$work/$archive" ] && got=1 || true
            ;;
        *)
            if [ -f "$src/$archive" ]; then
                cp "$src/$archive" "$work/$archive" && got=1
            fi
            [ -f "$src/SHA256SUMS" ] && cp "$src/SHA256SUMS" "$work/SHA256SUMS"
            ;;
    esac

    if [ "$got" -ne 1 ]; then
        echo -e "  ${GRAY}Vendor bundle not found: $src/$archive${RESET}"
        echo -e "  ${GRAY}Set VENDOR_SOURCE to a local directory or the GitHub Releases URL base.${RESET}"
        manifest_failed "vendor-bundle" "source not found: $src/$archive"
        return 1
    fi

    # 2) Strict integrity check (spinner during hash check, visible errors on failure)
    if [ ! -s "$work/SHA256SUMS" ]; then
        echo -e "  ${GRAY}ERROR: SHA256SUMS not found next to the archive.${RESET}" >&2
        echo -e "  ${GRAY}Aborting installation. Please download the release directly from:${RESET}" >&2
        echo -e "  ${GRAY}${ETERNA_RELEASES}${RESET}" >&2
        rm -f "$work/$archive"
        exit 1
    fi
    local expected_sum
    expected_sum=$(tr -d '\r' < "$work/SHA256SUMS" | awk -v f="$archive" '($2 == f || $2 == "*" f) && $1 ~ /^[a-fA-F0-9]{64}$/ {print $1 "  " f; exit}')
    if [ -n "$expected_sum" ] && run_with_spinner "Verifying archive integrity (SHA-256)" bash -c "cd '$work' && printf '%s\n' '$expected_sum' | sha256sum --status -c -"; then
        slide_out "  🛡️ ${GRAY}Integrity verified: all checksums match (SHA-256).${RESET}"
    else
        echo -e "  ${GRAY}ERROR: CHECKSUM MISMATCH DETECTED!${RESET}" >&2
        echo -e "  ${GRAY}Aborting installation. Please download the release directly from:${RESET}" >&2
        echo -e "  ${GRAY}${ETERNA_RELEASES}${RESET}" >&2
        rm -f "$work/$archive" "$work/SHA256SUMS"
        exit 1
    fi

    # 3) Unpack into VENDOR_HOME (bin/ + licenses/), no root required.
    #    Stale vendor versions are dropped so a new release never mixes with
    #    binaries from an older one.
    local old
    for old in "$HOME/.config/eterna"/vendor/v*; do
        [ -d "$old" ] && [ "$old" != "$VENDOR_HOME" ] && rm -rf "$old"
    done
    mkdir -p "$VENDOR_HOME"
    if ! tar -xzf "$work/$archive" -C "$VENDOR_HOME" 2>/dev/null; then
        manifest_failed "vendor-bundle" "unpack failed: $work/$archive"
        return 1
    fi
    chmod +x "$VENDOR_HOME/bin/"* 2>/dev/null || true
    rm -f "$work/$archive" "$work/SHA256SUMS"
    return 0
}

# PATH hook: ~/.local/bin into ~/.bashrc / ~/.zshrc (idempotent)
# Marker keeps uninstall.sh able to remove exactly this line.
vendor_path_hook() {
    local rc hook
    hook="case \":\$PATH:\" in \"$ETERNA_LOCAL_BIN:\"*) ;; *) export PATH=\"$ETERNA_LOCAL_BIN:\$PATH\" ;; esac  # ETERNA: vendor PATH"
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [ -f "$rc" ] || continue
        if grep -qF "ETERNA: vendor PATH" "$rc" 2>/dev/null; then
            sed -i '/ETERNA: vendor PATH/d' "$rc" 2>/dev/null || true
        fi
        printf '%s\n' "$hook" >> "$rc"
    done
    case ":$PATH:" in
        "$ETERNA_LOCAL_BIN:"*) ;;
        *) export PATH="$ETERNA_LOCAL_BIN:$PATH" ;;
    esac
    return 0
}

# Symlink one vendor binary into ~/.local/bin (no root needed).
vendor_link_bin() {
    local name="$1" src="$VENDOR_HOME/bin/${2:-$1}"
    [ -f "$src" ] || return 1
    mkdir -p "$ETERNA_LOCAL_BIN"
    ln -sf "$src" "$ETERNA_LOCAL_BIN/$name"
    return 0
}

# Install one "url" manifest record: local vendor bundle first, URL fallback.
# Usage: install_url_record <name>
install_url_record() {
    local name="$1"
    local vendor_bin target unpack path url
    vendor_bin=$(manifest_field "$name" 7)
    target=$(manifest_field "$name" 8)
    unpack=$(manifest_field "$name" 9)
    path=$(manifest_field "$name" 10)
    url=$(manifest_field "$name" 11)

    command -v "$name" &>/dev/null && return 0

    # 1) Vendor bundle (offline path): unpack into VENDOR_HOME/bin, symlink
    #    into ~/.local/bin — no root, no /usr/local/bin writes.
    local local_vendor
    if local_vendor=$(vendor_find "$vendor_bin"); then
        if vendor_link_bin "$name" "$vendor_bin"; then
            return 0
        fi
        manifest_failed "$name" "cannot link vendor binary into $ETERNA_LOCAL_BIN"
        return 1
    fi

    # 2) URL fallback
    if [ -z "$url" ] || [ "$url" = "-" ]; then
        manifest_failed "$name" "no vendor binary and no URL"
        return 1
    fi

    # Every temporary file lives in TMP_DIR — cleanup_on_exit() removes them
    # on success, on failure and on Ctrl+C (no per-branch rm needed).
    case "$unpack" in
        raw)
            curl -fsSL "${CURL_RETRY_OPTS[@]}" "$url" -o "$TMP_DIR/$name" 2>/dev/null \
                && _sudo install -m 0755 "$TMP_DIR/$name" "$target/$name" 2>/dev/null \
                || { rm -f "$TMP_DIR/$name"; manifest_failed "$name" "download failed: $url"; return 1; }
            rm -f "$TMP_DIR/$name"
            ;;
        tar)
            rm -rf "$TMP_DIR/untar" && mkdir -p "$TMP_DIR/untar"
            curl -fsSL "${CURL_RETRY_OPTS[@]}" "$url" -o "$TMP_DIR/install.tar.gz" 2>/dev/null \
                && tar -xzf "$TMP_DIR/install.tar.gz" -C "$TMP_DIR/untar" 2>/dev/null \
                && _sudo install -m 0755 "$TMP_DIR/untar/$path" "$target/$name" 2>/dev/null \
                || { rm -rf "$TMP_DIR/install.tar.gz" "$TMP_DIR/untar"; manifest_failed "$name" "tar unpack failed: $url ($path)"; return 1; }
            rm -rf "$TMP_DIR/install.tar.gz" "$TMP_DIR/untar"
            ;;
        tbz)
            rm -rf "$TMP_DIR/untar" && mkdir -p "$TMP_DIR/untar"
            curl -fsSL "${CURL_RETRY_OPTS[@]}" "$url" -o "$TMP_DIR/install.tbz" 2>/dev/null \
                && tar -xjf "$TMP_DIR/install.tbz" -C "$TMP_DIR/untar" 2>/dev/null \
                && _sudo install -m 0755 "$TMP_DIR/untar/$path" "$target/$name" 2>/dev/null \
                || { rm -rf "$TMP_DIR/install.tbz" "$TMP_DIR/untar"; manifest_failed "$name" "tbz unpack failed: $url ($path)"; return 1; }
            rm -rf "$TMP_DIR/install.tbz" "$TMP_DIR/untar"
            ;;
        zip)
            rm -rf "$TMP_DIR/unzip"
            curl -fsSL "${CURL_RETRY_OPTS[@]}" "$url" -o "$TMP_DIR/install.zip" 2>/dev/null \
                && unzip -q -o "$TMP_DIR/install.zip" "$path" -d "$TMP_DIR/unzip/" 2>/dev/null \
                && _sudo install -m 0755 "$TMP_DIR/unzip/$path" "$target/$name" 2>/dev/null \
                || { rm -rf "$TMP_DIR/install.zip" "$TMP_DIR/unzip"; manifest_failed "$name" "zip unpack failed: $url ($path)"; return 1; }
            rm -rf "$TMP_DIR/install.zip" "$TMP_DIR/unzip"
            ;;
        *)
            manifest_failed "$name" "unknown unpack method: $unpack"
            return 1
            ;;
    esac
    return 0
}

# Install one manifest record by category-driven dispatch.
# Usage: install_record <name>
install_record() {
    local name="$1" method
    method=$(manifest_field "$name" 4)
    case "$method" in
        pkg)
            local check_bin="$name"
            [ "$name" = "openssh" ] && check_bin="ssh"
            command -v "$check_bin" &>/dev/null && return 0
            local pkg_idx pkg_name
            if [ "$PKG_MANAGER" = "apt" ]; then pkg_idx=5; else pkg_idx=6; fi
            pkg_name=$(manifest_field "$name" "$pkg_idx")
            if [ -z "$pkg_name" ] || [ "$pkg_name" = "-" ]; then
                manifest_failed "$name" "no package name for $PKG_MANAGER"
                return 1
            fi
            pkg_install "$pkg_name"
            # Fallback: package manager failed or has no package -> try the URL
            if ! command -v "$name" &>/dev/null \
                && [ -n "$(manifest_field "$name" 11)" ] && [ "$(manifest_field "$name" 11)" != "-" ]; then
                if install_url_record "$name" 2>/dev/null; then
                    # URL fallback succeeded — drop the stale package-manager
                    # failure so report_failures does not list it
                    if [ -f /tmp/eterna_failed_deps ]; then
                        sed -i "/^${name}$/d;/^${pkg_name}$/d" /tmp/eterna_failed_deps 2>/dev/null || true
                    fi
                fi
            fi
            ;;
        url)
            install_url_record "$name"
            ;;
        *)
            manifest_failed "$name" "unknown method: $method"
            return 1
            ;;
    esac
    return 0
}

# 4. INSTALL STEPS (isolated functions, called in order by the orchestrator)
install_system() {
    # Batch-install missing core system packages in one pass
    local to_install=()
    local name
    while IFS= read -r name; do
        [ -z "$name" ] && continue
        local check_bin="$name"
        [ "$name" = "openssh" ] && check_bin="ssh"
        command -v "$check_bin" &>/dev/null && continue

        local pkg_idx pkg_name
        if [ "$PKG_MANAGER" = "apt" ]; then pkg_idx=5; else pkg_idx=6; fi
        pkg_name=$(manifest_field "$name" "$pkg_idx")
        if [ -n "$pkg_name" ] && [ "$pkg_name" != "-" ]; then
            to_install+=("$pkg_name")
        else
            install_record "$name" || true
        fi
    done < <(manifest_system_core_names)

    if [ ${#to_install[@]} -gt 0 ]; then
        # Refresh the package index once if needed (recover interrupted dpkg first)
        if [ "$PKG_MANAGER" = "apt" ]; then
            _sudo dpkg --configure -a >/dev/null 2>&1 || true
            if [ ! -f /tmp/eterna_apt_updated ]; then
                _sudo apt-get update -qq "${APT_LOCK_OPT[@]}" >/dev/null 2>&1 && touch /tmp/eterna_apt_updated || true
            fi
        fi
        pkg_install "${to_install[@]}" >/dev/null 2>&1 || true
    fi

    # Always prefer the bundled static tmux v3.8 from vendor_core so all distros share
    # identical layout/behavior; fall back to URL download only if host tmux is missing or < 3.4.
    if vendor_find "tmux" >/dev/null 2>&1; then
        vendor_link_bin "tmux" "tmux" || true
        export PATH="$ETERNA_LOCAL_BIN:$PATH"
    else
        local _tmux_ok=0
        if command -v tmux &>/dev/null; then
            local _tv _tmaj _tmin
            _tv=$(tmux -V 2>/dev/null | sed -n 's/^tmux[[:space:]]*\([0-9]*\.[0-9]*\).*/\1/p')
            _tmaj="${_tv%%.*}"; _tmin="${_tv#*.}"
            if [ -n "$_tmaj" ] && [ -n "$_tmin" ] && { [ "$_tmaj" -gt 3 ] || { [ "$_tmaj" -eq 3 ] && [ "$_tmin" -ge 4 ]; }; }; then
                _tmux_ok=1
            fi
        fi
        if [ "$_tmux_ok" -eq 0 ]; then
            install_url_record "tmux" || true
            export PATH="$ETERNA_LOCAL_BIN:$PATH"
        fi
    fi

    # Soft init check — never install systemd itself
    if [ "$INIT_SYSTEM" = "none" ]; then
        echo -e "  ${GRAY}ℹ systemctl not found (alternative init/container) — service enablement skipped.${RESET}"
    fi
}

# Install both vendor categories in one pass (full mode)
install_vendor_full() {
    install_vendor vendor-core || true
    install_vendor vendor-extra || true
    return 0
}

# Extra setup shipped with the base set: dictionaries + shell aliases for the
# typing trainer. Output is suppressed so the install screen stays clean.
install_tt_extras() {
    local script
    for script in \
        "${SOURCE_DIR:-$SCRIPT_DIR}/config/tt/install.sh" \
        "$HOME/.config/eterna/config/tt/install.sh"; do
        [ -f "$script" ] || continue
        if bash "$script" >/dev/null 2>&1; then
            return 0
        fi
    done
    manifest_failed "tt" "config/tt/install.sh failed"
    return 1
}

# Names of system records for the "core" stream
manifest_system_core_names() {
    local rec
    for rec in "${PKG_MANIFEST[@]}"; do
        [ "$(printf '%s' "$rec" | cut -d'|' -f2)" = "system" ] || continue
        [ "$(printf '%s' "$rec" | cut -d'|' -f3)" = "core" ] || continue
        printf '%s\n' "${rec%%|*}"
    done
}

# CRITICAL: Upstream artifact downloads must execute serially, never in parallel.
# WHY: Prevents HTTP 429 rate-limiting from GitHub / CDNs and mirror socket drops.
install_vendor() {
    local category="$1" rec name
    while IFS= read -r rec; do
        [ -z "$rec" ] && continue
        name="${rec%%|*}"
        # Failures are logged by manifest_failed — keep installing the rest
        install_url_record "$name" || true
    done < <(manifest_records "$category")
}

install_lazy_all() {
    local rec name method pkg_idx pkg_name
    local -a to_install_names=() to_install_pkgs=() url_names=()

    while IFS= read -r rec; do
        [ -z "$rec" ] && continue
        name="${rec%%|*}"
        method=$(manifest_field "$name" 4)
        case "$method" in
            pkg)
                command -v "$name" &>/dev/null && continue
                if [ "$PKG_MANAGER" = "apt" ]; then pkg_idx=5; else pkg_idx=6; fi
                pkg_name=$(manifest_field "$name" "$pkg_idx")
                if [ -z "$pkg_name" ] || [ "$pkg_name" = "-" ]; then
                    manifest_failed "$name" "no package name for $PKG_MANAGER"
                    continue
                fi
                to_install_names+=("$name")
                to_install_pkgs+=("$pkg_name")
                ;;
            *)
                url_names+=("$name")
                ;;
        esac
    done < <(manifest_records "lazy")

    local pkg_total=${#to_install_pkgs[@]}
    local url_total=${#url_names[@]}
    local total=$((pkg_total + url_total))
    local done_count=0

    if [ "$pkg_total" -gt 0 ]; then
        _spinner_set_msg "Installing lazy frame packages (0/${total})"
        pkg_install "${to_install_pkgs[@]}" || true
        done_count=$pkg_total
        local i
        for i in "${!to_install_names[@]}"; do
            name="${to_install_names[$i]}"
            pkg_name="${to_install_pkgs[$i]}"
            if ! command -v "$name" &>/dev/null \
                && [ -n "$(manifest_field "$name" 11)" ] && [ "$(manifest_field "$name" 11)" != "-" ]; then
                _spinner_set_msg "Installing lazy frame packages (${done_count}/${total})"
                if install_url_record "$name" 2>/dev/null; then
                    if [ -f /tmp/eterna_failed_deps ]; then
                        sed -i "/^${name}$/d;/^${pkg_name}$/d" /tmp/eterna_failed_deps 2>/dev/null || true
                    fi
                fi
            fi
        done
    fi

    for name in ${url_names[@]+"${url_names[@]}"}; do
        done_count=$((done_count + 1))
        _spinner_set_msg "Installing lazy frame packages (${done_count}/${total})"
        # Failures are logged by manifest_failed — keep installing the rest
        install_record "$name" || true
    done
}

# Security menu: "Security & IPS:"
# Replaces the old crowdsec y/N prompt.
# (translated to English and restyled to the installer menu format: yellow
# "Title:" + green "[N]" items + gray descriptions). Runtime counterpart is the
# raw security TUI in stack/core/tabs/01-terminal/01-bash/launch.sh.
# Multi-select: "1 3" or "1,3"; 0 / empty skips the section.

# CrowdSec: official PackageCloud repository (no blind curl | bash) + service
sec_crowdsec() {
    if command -v crowdsec &>/dev/null; then
        slide_out "  ${GRAY}ℹ CrowdSec is already installed — skipped.${RESET}"
        return 0
    fi
    if ! run_with_spinner "Installing CrowdSec" install_crowdsec_repo; then
        manifest_failed "crowdsec" "PackageCloud repo setup failed"
        slide_out "  ${GRAY}⚠️ CrowdSec skipped (unsupported repo or install failed).${RESET}"
        return 0
    fi
    if command -v crowdsec &>/dev/null; then
        enable_services crowdsec
        slide_out "  ${VIOLET}✔${RESET} CrowdSec installed."
    else
        slide_out "  ${GRAY}⚠️ CrowdSec skipped (package unavailable for ${OS_ID}).${RESET}"
    fi
    return 0
}

# Fail2ban: package + ETERNA sshd jail (consent config) + service
sec_fail2ban() {
    local fresh=0
    if command -v fail2ban-client &>/dev/null; then
        slide_out "  ${GRAY}ℹ Fail2ban is already installed — jail config refreshed.${RESET}"
    else
        run_with_spinner "Installing Fail2ban" install_record fail2ban || return 0
        fresh=1
    fi
    local src="${SOURCE_DIR:-$SCRIPT_DIR}/config/fail2ban/jail.d/eterna.local"
    local dst="/etc/fail2ban/jail.d/eterna.local"
    if [ -f "$src" ]; then
        _sudo mkdir -p /etc/fail2ban/jail.d \
            && _sudo install -m 0644 "$src" "$dst" \
            || { manifest_failed "fail2ban" "cannot install jail config to $dst"; return 0; }
    fi
    run_with_spinner "Starting Fail2ban" enable_services fail2ban || true
    if [ "$fresh" -eq 1 ] && command -v fail2ban-client &>/dev/null; then
        slide_out "  ${VIOLET}✔${RESET} Fail2ban installed (sshd jail configured)."
    fi
    return 0
}

# UFW hardening: default deny incoming, SSH allowed BEFORE the firewall goes up.
# Never removes existing rules — an already active firewall only gains the
# idempotent SSH rule.
sec_ufw_hardening() {
    if ! command -v ufw &>/dev/null; then
        run_with_spinner "Installing UFW firewall" install_record ufw || true
        if ! command -v ufw &>/dev/null; then
            manifest_failed "ufw" "cannot install ufw"
            slide_out "  ${GRAY}⚠️ UFW skipped (package install failed).${RESET}"
            return 0
        fi
    fi

    # Detect the real SSH port first — never risk locking ourselves out
    local ssh_port=""
    # pipefail-safe probes: a missing sshd falls through to the next one
    # instead of aborting the run; awk reads the whole stream (an early exit
    # would turn into SIGPIPE/141 under pipefail).
    if ! ssh_port=$(_sudo sshd -T 2>/dev/null | awk '/^port /{print $2}'); then ssh_port=""; fi
    if [ -z "$ssh_port" ] && ! ssh_port=$(sshd -T 2>/dev/null | awk '/^port /{print $2}'); then ssh_port=""; fi
    [ -z "$ssh_port" ] && ssh_port=$(awk '/^[[:space:]]*Port[[:space:]]+[0-9]+/{print $2; exit}' /etc/ssh/sshd_config 2>/dev/null) || true
    [ -z "$ssh_port" ] && ssh_port=22

    if _sudo ufw status 2>/dev/null | grep -q "^Status: active"; then
        _sudo ufw allow "$ssh_port/tcp" >/dev/null 2>&1 || true
        slide_out "  ${GRAY}ℹ UFW already active — SSH port ${ssh_port} allowed, existing rules untouched.${RESET}"
        return 0
    fi

    _sec_ufw_apply() {
        local p="$1"
        _sudo ufw default deny incoming  >/dev/null 2>&1 || true
        _sudo ufw default allow outgoing >/dev/null 2>&1 || true
        # SSH rule MUST land before the firewall is switched on (lockout guard)
        _sudo ufw allow "$p/tcp" >/dev/null 2>&1 || return 2
        _sudo ufw --force enable >/dev/null 2>&1 || return 3
    }
    local _ufw_rc=0
    run_with_spinner "Configuring UFW firewall" _sec_ufw_apply "$ssh_port" || _ufw_rc=$?
    if [ "$_ufw_rc" -eq 2 ]; then
        manifest_failed "ufw" "cannot allow SSH port $ssh_port — firewall NOT enabled"; return 0
    elif [ "$_ufw_rc" -ne 0 ]; then
        manifest_failed "ufw" "ufw enable failed"; return 0
    fi
    slide_out "  ${VIOLET}✔${RESET} UFW enabled: default deny incoming, SSH (${ssh_port}/tcp) open."
    slide_out "  ${GRAY}ℹ Backend iptables/nftables — extra ports stay closed, existing services keep working.${RESET}"
    return 0
}

# Unattended-Upgrades (opt-in): copy ETERNA's apt policies so critical CVEs
# are patched silently, without auto-reboot. Debian/Ubuntu only.
sec_unattended_upgrades() {
    if [ "$OS_FAMILY" != "debian" ] || [ "$PKG_MANAGER" != "apt" ]; then
        slide_out "  ${GRAY}ℹ Unattended-Upgrades: Debian/Ubuntu only — skipped.${RESET}"
        return 0
    fi
    if ! command -v unattended-upgrade &>/dev/null; then
        run_with_spinner "Installing Unattended-Upgrades" install_record unattended-upgrades || true
        if ! command -v unattended-upgrade &>/dev/null; then
            manifest_failed "unattended-upgrades" "cannot install unattended-upgrades"
            return 0
        fi
    fi
    local entry src dst
    for entry in "${ETERNA_MANAGED_CONFIGS[@]}"; do
        src="${SOURCE_DIR:-$SCRIPT_DIR}/${entry%%|*}"
        dst="${entry#*|}"
        [ -f "$src" ] || continue
        if _sudo install -m 0644 "$src" "$dst" 2>/dev/null; then
            slide_out "  ${VIOLET}✔${RESET} Unattended-Upgrades configured: $(basename "$dst")."
        else
            manifest_failed "$(basename "$dst")" "cannot install config to $dst"
        fi
    done
    # Ensure systemd timers are active on stripped cloud VPS images (ignore if cron-only)
    if [ "$INIT_SYSTEM" != "none" ] && [ "$RUNNING_IN_CONTAINER" -eq 0 ]; then
        _sudo systemctl enable --now apt-daily.timer apt-daily-upgrade.timer >/dev/null 2>&1 || true
    fi
    return 0
}

# Security menu (IPS). Forced items from --with= install without prompting;
# --no=security / --yes / non-interactive runs never show the menu, but an
# explicit --with= still applies. Each answer is a slide:
# HR rule -> menu -> screen wipe -> green confirmed digit + outcome lines.
install_security_menu() {
    local forced_any=0
    if opt_forced "crowdsec"; then sec_crowdsec || true; forced_any=1; fi
    if opt_forced "fail2ban"; then sec_fail2ban || true; forced_any=1; fi
    if opt_forced "ufw-hardening"; then sec_ufw_hardening || true; forced_any=1; fi
    if opt_forced "unattended-upgrades"; then sec_unattended_upgrades || true; forced_any=1; fi
    [ "$forced_any" -eq 1 ] && return 0

    [ "$OPT_SKIP_SECURITY" -eq 1 ] && return 0
    [ "$OPT_YES" -eq 1 ] && return 0
    ! has_tty && return 0

    local sec1="" tok
    local -a toks=()

    slide_start
    echo -e "  ${YELLOW}Security & IPS:${RESET}"
    echo -e "  [1] Hardening UFW / nftables"
    echo -e "     ${GRAY}Core firewall rules: keeps unnecessary ports closed by default.${RESET}"
    echo -e "  [2] Unattended-Upgrades ${GRAY}(OS / Kernel Patching)${RESET}"
    echo -e "     ${GRAY}Silent security updates: auto-patches critical CVEs without reboots.${RESET}"
    echo -e "  [3] Fail2ban ${GRAY}(Lightweight IPS)${RESET}"
    echo -e "     ${GRAY}Brute-force shield: scans logs to temporarily ban abusers in your firewall.${RESET}"
    echo -e "  [4] CrowdSec ${GRAY}(1.5+ GiB RAM)${RESET}"
    echo -e "     ${GRAY}Global community blocklist: pre-emptively blocks known malicious IPs.${RESET}"
    echo -e "  ${GREEN}[5]${RESET} Recommended ${GRAY}(Lightweight)${RESET}"
    echo -e "     ${GRAY}UFW + Unattended-Upgrades + Fail2ban${RESET}"
    echo -e "  ${RED}[6]${RESET} All (+ CrowdSec) ${GRAY}(1.5+ GiB RAM)${RESET}"
    echo -e "     ${GRAY}UFW + Unattended-Upgrades + CrowdSec${RESET}"
    echo -e "  ${GRAY}[0] Skip${RESET}"
    echo ""
    echo -e "  ${GRAY}Multi-select: 1 2 3 or 1,2,3${RESET}"
    read_choice '^(0|[1-6]([ ,]+[1-6])*)$' 0
    sec1="$REPLY"
    slide_clear
    slide_answer
    if [ "$sec1" != "0" ]; then
        # "5) Recommended" -> 1,2,3; "6) All (+ CrowdSec)" -> 1,2,4
        case " ${sec1//,/ } " in *" 5 "*) sec1="${sec1},1,2,3" ;; esac
        case " ${sec1//,/ } " in *" 6 "*) sec1="${sec1},1,2,4" ;; esac
        read -ra toks <<< "${sec1//,/ }"
        local _seen_sec=""
        for tok in ${toks[@]+"${toks[@]}"}; do
            case " $_seen_sec " in *" $tok "*) continue ;; esac
            _seen_sec="$_seen_sec $tok"
            case "$tok" in
                1) sec_ufw_hardening || true ;;
                2) sec_unattended_upgrades || true ;;
                3) sec_fail2ban || true ;;
                4) sec_crowdsec || true ;;
            esac
        done
    else
        slide_out "  ${GRAY}ℹ Security & IPS skipped.${RESET}"
    fi
    return 0
}

# Optional stack in "scale" order: git -> docker -> kubernetes -> security.
# Every step is a slide (HR rule + menu + green digit, then the screen clears
# and only the outcome lines remain).
install_optional_stack() {
    [ "$OPT_SKIP_OPTIONAL" -eq 1 ] && return 0
    # Update mode: never prompt for optional stack; existing tools keep running
    [ "$OPT_UPDATE" -eq 1 ] && return 0

    install_git_docker
    [ "$OPT_SKIP_STACKS" -eq 1 ] || install_k8s_step
    install_security_menu
    return 0
}

# git — plain package; docker — official convenience script.
# Skip messages only print interactively: piped runs stay silent (old behavior).
install_git_docker() {
    if command -v git &>/dev/null; then
        slide_out "  ${GRAY}ℹ Git is already installed — skipped.${RESET}"
    elif opt_forced "git" || ask_slide "Git" "Install" "Version control system (recommended)."; then
        run_with_spinner "Installing Git" pkg_install git || true
        command -v git &>/dev/null && slide_out "  ${VIOLET}✔${RESET} Git installed."
    else
        has_tty && slide_out "  ${GRAY}ℹ Git skipped.${RESET}"
    fi

    if command -v docker &>/dev/null; then
        slide_out "  ${GRAY}ℹ Docker is already installed — skipped.${RESET}"
    elif opt_forced "docker" || ask_slide "Docker ${GRAY}(1+ GiB RAM)${RESET}" "Install" "Container platform — official install script (1-3 min)."; then
        run_with_spinner "Installing Docker (this may take 1-3 minutes)" bash -c "
            set -eo pipefail
            _S=''; [ \"\$(id -u)\" -ne 0 ] && _S='sudo'
            curl -fsSL --connect-timeout 10 --max-time 600 --retry 3 --retry-delay 2 '$ETERNA_DOCKER_INSTALL_URL' | \$_S sh
            if command -v systemctl >/dev/null 2>&1 && [ ! -f /.dockerenv ]; then
                \$_S systemctl enable --now docker >/dev/null 2>&1 || true
            fi
            \$_S usermod -aG docker \"\$USER\" >/dev/null 2>&1 || true
        " || manifest_failed "docker" "install script failed"
        command -v docker &>/dev/null && slide_out "  ${VIOLET}✔${RESET} Docker installed."
    else
        has_tty && slide_out "  ${GRAY}ℹ Docker skipped.${RESET}"
    fi
    return 0
}

# Kubernetes slide: K3s cluster (k9s installs lazily via Tab 15 or full mode).
install_k8s_step() {
    if opt_forced "k8s"; then
        install_k8s_stack
        return 0
    fi
    if ask_slide "Kubernetes (K3s) ${GRAY}(2+ GiB RAM)${RESET}" "Install" "Official lightweight CNCF Kubernetes cluster."; then
        install_k8s_stack
        if command -v k3s &>/dev/null; then
            slide_out "  ${VIOLET}✔${RESET} Kubernetes (K3s) installed."
        fi
    else
        has_tty && slide_out "  ${GRAY}ℹ Kubernetes (K3s) skipped.${RESET}"
    fi
    return 0
}

# Interactive helpers
# ask_yes <label> -> 0 when the user (or --yes) confirms
ask_yes() {
    local label="$1" reply=""
    [ "$OPT_YES" -eq 1 ] && return 0
    ! has_tty && return 1
    echo -ne "  ${NEON_GREEN}➤${RESET} ${BOLD}${label}?${RESET} ${GRAY}[y/N]:${RESET} "
    tput cnorm 2>/dev/null || true
    read -r reply </dev/tty || reply=""
    tput civis 2>/dev/null || true 2>/dev/null || true
    [[ "$reply" =~ ^[Yy]$ ]] || return 1
    echo -ne "\033[1A\033[2K"
    return 0
}

# opt_forced <key> -> 0 when the package was forced via --with=LIST
opt_forced() {
    local key="$1" f
    for f in ${OPT_INSTALL_OPTIONAL[@]+"${OPT_INSTALL_OPTIONAL[@]}"}; do
        [ "$f" = "$key" ] && return 0
    done
    return 1
}

# Slide UI: fixed header + mobile zone
# The header (logo, progress bar, steps) is redrawn IN PLACE before every
# slide and everything below it is wiped. A saved cursor row (ESC 7/8) goes
# stale as soon as the screen scrolls — that used to pile up old HR rules and
# unanswered questions between slides. The zone under the header is "mobile":
# One slide at a time lives there (RULES.md -> Slides).
slide_start() {
    draw_progress "$PROGRESS_STEP" --inplace
    slide_hr
}

# Wipe the question (and everything else in the mobile zone): the answered
# question disappears, its answer replay + outcome lines are printed right
# after the header (the "result slide").
slide_clear() {
    draw_progress "$PROGRESS_STEP" --inplace
    slide_hr
}

# Confirmed answer replayed in green after the question was wiped, so the user
# still sees which digit was accepted. Indented like the rest of the slide —
# every installer line starts at column 2.
slide_answer() {
    echo -e "  Your choice: ${GREEN}${BOLD}${REPLY}${RESET}"
}

# Outcome line (kept as a helper so call sites stay uniform).
slide_out() { echo -e "$1"; }

# HR rule: the header output already ends with one blank line, so the rule
# needs no extra blank above it — and the slide title follows IMMEDIATELY
# (no blank line after the rule: HR + title read as one monolithic block).
slide_hr() {
    echo -e "  ${GRAY}────────────────────────────────────────${RESET}"
}

# Digit prompt with a visible blinking cursor. The ACCEPTED digit is replayed
# in green right under the header; ESC skips (falls back to the default);
# a wrong answer gets red *Invalid choice* + an empty line and re-asks.
# Validation happens BEFORE any side effect.
# Usage: read_choice <pattern> <default>   -> REPLY
read_choice() {
    local pattern="$1" def="$2" input=""
    while true; do
        echo -ne "  Your choice: "
        tput cnorm
        input=""
        # -echoctl: ESC and arrow keys must not flash a literal "^[" while the
        # line edit is in progress (the guard below still sees the raw ESC).
        stty -echoctl </dev/tty 2>/dev/null || true
        read -r input </dev/tty || input=""
        stty echoctl </dev/tty 2>/dev/null || true
        tput civis 2>/dev/null || true
        # ESC (bare or arrow-key sequence) = skip: fall back to the default.
        case "$input" in $'\033'*) input="" ;; esac
        [ -n "$input" ] || input="$def"
        if [[ "$input" =~ $pattern ]]; then
            echo -e "\033[1A\033[K  Your choice: ${GREEN}${BOLD}${input}${RESET}"
            REPLY="$input"
            return 0
        fi
        echo -e "\033[1A\033[K  Your choice: ${GRAY}${input}${RESET}"
        echo -e "  ${RED}*Invalid choice*${RESET}"
        echo ""
    done
}

# Single-question slide: [1] action / [0] Skip (gray, no "(default)").
# Returns 0 when the user (or --yes) picks 1. After the answer the question is
# wiped and the accepted digit is replayed in green; the caller prints outcome
# lines right below it.
# Usage: ask_slide <title> <action> <gray description>
ask_slide() {
    local title="$1" action="$2" desc="$3"
    [ "$OPT_SILENT" -eq 1 ] && return 1
    [ "$OPT_YES" -eq 1 ] && return 0
    ! has_tty && return 1
    slide_start
    echo -e "  ${YELLOW}${title}:${RESET}"
    echo -e "  [1] ${action}"
    echo -e "     ${GRAY}${desc}${RESET}"
    echo -e "  ${GRAY}[0] Skip${RESET}"
    echo ""
    read_choice '^[01]$' 0
    slide_clear
    [ "$REPLY" = "1" ]
}

# Enable systemd units only when a real init is present (soft check).
enable_services() {
    local unit
    for unit in "$@"; do
        if [ "$INIT_SYSTEM" = "none" ] || [ "$RUNNING_IN_CONTAINER" = 1 ]; then
            echo -e "  ${GRAY}ℹ systemctl not available — skipped: $unit${RESET}"
            continue
        fi
        _sudo systemctl enable --now "$unit" >/dev/null 2>&1 \
            || manifest_failed "$unit" "systemctl enable --now failed"
    done
    return 0
}

# Optional stack: Kubernetes (K3s; k9s installs lazily via Tab 15 or full mode)
# kubectl was dropped from THIRD_PARTY_LICENSES.md — not installed anymore.
install_k8s_stack() {
    if command -v k3s &>/dev/null; then return 0; fi
    if [ "$INIT_SYSTEM" = "none" ] || [ "$RUNNING_IN_CONTAINER" = 1 ]; then
        manifest_failed "k3s" "requires systemd — alternative init/container detected"
        return 0
    fi
    run_with_spinner "Installing k3s" bash -c "set -o pipefail; _S=''; [ \"\$(id -u)\" -ne 0 ] && _S='sudo'; curl -sfSL --connect-timeout 10 --max-time 600 --retry 3 --retry-delay 2 '$ETERNA_K3S_INSTALL_URL' | \$_S sh -" \
        || manifest_failed "k3s" "official installer failed"
    return 0
}

# Crowdsec: add the official PackageCloud repo + key, then install the package.
install_crowdsec_repo() {
    if ! command -v crowdsec &>/dev/null; then
        case "$PKG_MANAGER" in
            apt)
                curl -fsSL "${CURL_RETRY_OPTS[@]}" "$ETERNA_CROWDSEC_REPO_DEB" \
                    | _sudo bash >/dev/null 2>&1 || return 1
                pkg_install crowdsec
                if ! command -v crowdsec &>/dev/null; then
                    _sudo rm -f /etc/apt/sources.list.d/crowdsec_crowdsec.list 2>/dev/null || true
                    return 1
                fi
                ;;
            dnf|zypper)
                curl -fsSL "${CURL_RETRY_OPTS[@]}" "$ETERNA_CROWDSEC_REPO_RPM" \
                    | _sudo bash >/dev/null 2>&1 || return 1
                pkg_install crowdsec
                ;;
            pacman)
                # No official PackageCloud repo for Arch — try the regular repo first
                if _sudo pacman -S --noconfirm --needed crowdsec >/dev/null 2>&1; then
                    return 0
                fi
                manifest_failed "crowdsec" "no official repository for pacman; install manually"
                return 1
                ;;
            *)
                manifest_failed "crowdsec" "unsupported package manager: $PKG_MANAGER"
                return 1
                ;;
        esac
    fi
    return 0
}

# 5. ENVIRONMENT CONFIGURATION
configure_env() {
    # Stop leftover web processes from any previous corrupted runs
    pkill -u "$(id -u)" -f "ttyd -p 9009" 2>/dev/null || true
    chmod +x "$HOME/.config/eterna/bin/"* 2>/dev/null || true
    find "$HOME/.config/eterna/stack" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
    find "$HOME/.config/eterna/config" -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
    # eterna launcher: user-level symlink + system-wide symlink (immediate PATH availability) + PATH hook
    mkdir -p "$ETERNA_LOCAL_BIN"
    ln -sf "$HOME/.config/eterna/bin/eterna" "$ETERNA_LOCAL_BIN/eterna"
    _sudo ln -sf "$HOME/.config/eterna/bin/eterna" /usr/local/bin/eterna 2>/dev/null || true
    _sudo ln -sf "$HOME/.config/eterna/bin/sshmon" /usr/local/bin/sshmon 2>/dev/null || true
    vendor_path_hook

    # Secure user directory for admin notes and personal storage (0700)
    local notes_helper="$HOME/.config/eterna/config/notes/notes.sh"
    [ -f "$notes_helper" ] || notes_helper="${SOURCE_DIR:-$SCRIPT_DIR}/config/notes/notes.sh"
    [ -f "$notes_helper" ] && bash "$notes_helper" 2>/dev/null || true

    # bashrc additions (wrappers + aliases) — guarded so a stale line can never
    # break a shell once the program files are gone (uninstall.sh removes it)
    local rc add_line
    add_line="[ -f \"$HOME/.config/eterna/stack/core/scripts/bashrc-additions.sh\" ] && . \"$HOME/.config/eterna/stack/core/scripts/bashrc-additions.sh\"  # ETERNA: bashrc-additions"
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [ -f "$rc" ] || continue
        grep -qF "ETERNA: bashrc-additions" "$rc" 2>/dev/null || printf '%s\n' "$add_line" >> "$rc"
    done
}

_sync_program_tree() {
    local src="$1" dst="$2"
    local src_real dst_real
    src_real="$(cd "$src" 2>/dev/null && pwd -P || true)"
    dst_real="$(cd "$dst" 2>/dev/null && pwd -P || true)"
    if [ -n "$src_real" ] && [ "$src_real" != "$dst_real" ]; then
        # Replace program-only directories cleanly so removed/renamed files do not linger
        # and running scripts keep their unlinked inode safely.
        rm -rf "$dst/bin" "$dst/stack" "$dst/ui" "$dst/docs/en/ai" 2>/dev/null || true
    fi
    cp -r "$src/bin" "$src/stack" "$src/config" "$src/ui" "$dst/" 2>/dev/null || true
    if [ -d "$src/docs/en/ai" ]; then
        mkdir -p "$dst/docs/en"
        cp -r "$src/docs/en/ai" "$dst/docs/en/" 2>/dev/null || true
    fi
    local f
    for f in uninstall.sh LICENSE.md THIRD_PARTY_LICENSES.md CHANGELOG.md; do
        [ -f "$src/$f" ] && cp "$src/$f" "$dst/$f" 2>/dev/null || true
    done
}

copy_program_files() {
    local target_dir="$HOME/.config/eterna"
    mkdir -p "$target_dir"

    # Backup user settings from existing settings.sh if present
    local saved_locale="" saved_theme="" saved_stack="" saved_mode="" saved_web_mode=""
    if [ -f "$target_dir/config/settings.sh" ]; then
        saved_locale=$(grep -E '^LOCALE=' "$target_dir/config/settings.sh" | cut -d'=' -f2 | tr -d '"' || true)
        saved_theme=$(grep -E '^THEME=' "$target_dir/config/settings.sh" | cut -d'=' -f2 | tr -d '"' || true)
        saved_stack=$(grep -E '^STACK=' "$target_dir/config/settings.sh" | cut -d'=' -f2 | tr -d '"' || true)
        saved_mode=$(grep -E '^INSTALL_MODE=' "$target_dir/config/settings.sh" | cut -d'=' -f2 | tr -d '"' || true)
        saved_web_mode=$(grep -E '^WEB_MODE=' "$target_dir/config/settings.sh" | cut -d'=' -f2 | tr -d '"' || true)
    fi

    local src_root="${SOURCE_DIR:-$SCRIPT_DIR}"
    if [ -d "$src_root/bin" ] && [ -d "$src_root/stack" ]; then
        _sync_program_tree "$src_root" "$target_dir"
    else
        # Tarball download fallback: unpack to a clean tmp dir first, never unpack directly over target
        # to ensure user/*, auth.env, ssl/ remain untouched.
        local tmp_unpack="$TMP_DIR/repo_unpack"
        mkdir -p "$tmp_unpack"
        if _fetch_and_extract_tarball "$ETERNA_REPO_TARBALL_URL" "$tmp_unpack" "$tmp_unpack/repo.tar.gz" 0; then
            _sync_program_tree "$tmp_unpack" "$target_dir"
        fi
        rm -rf "$tmp_unpack"
    fi

    # Restore user settings if they existed
    [ -n "$saved_locale" ] && persist_setting LOCALE "$saved_locale"
    [ -n "$saved_theme" ]  && persist_setting THEME "$saved_theme"
    [ -n "$saved_stack" ]  && persist_setting STACK "$saved_stack"
    [ -n "$saved_mode" ]     && persist_setting INSTALL_MODE "$saved_mode"
    [ -n "$saved_web_mode" ] && persist_setting WEB_MODE "$saved_web_mode"

    # Drop legacy theme and scheduler locations from installs older than current layout
    rm -rf "$target_dir/config/theme" "$target_dir/themes" "$target_dir/config/scheduler"
}

# 6. FINAL WIZARD (always the last step)
# AVAILABLE_STACKS is the single source for --stack= validation; "core" is the
# only stack so far, the hook stays so alternatives can be added later.
select_stack() {
    STACK_CHOICE="${OPT_STACK:-${AVAILABLE_STACKS[0]}}"
}

# Persist one setting into settings.sh (workspace copy + installed copy).
# Usage: persist_setting STACK|LOCALE|THEME <value>
persist_setting() {
    local key="$1" value="$2" file
    for file in "${SOURCE_DIR:-$SCRIPT_DIR}/config/settings.sh" "$HOME/.config/eterna/config/settings.sh"; do
        [ -f "$file" ] || continue
        sed -i "s/^${key}=.*/${key}=\"${value}\"/" "$file"
    done
    return 0
}

# Flag-provided settings (--lang/--stack/--theme): validate and persist without
# prompting. Called right after copy_program_files so even a `curl | bash` run
# has the files to validate --theme against; unattended runs need no tty.
apply_flag_settings() {
    if [ -n "$OPT_THEME" ]; then
        if [ ! -d "${SOURCE_DIR:-$SCRIPT_DIR}/config/themes/$OPT_THEME" ] \
            && [ ! -d "$HOME/.config/eterna/config/themes/$OPT_THEME" ]; then
            local themes
            themes=$(ls -1 "${SOURCE_DIR:-$SCRIPT_DIR}/config/themes" \
                         "$HOME/.config/eterna/config/themes" 2>/dev/null | sort -u \
                     | tr '\n' ' ' | sed 's/ $//') || themes=""
            flag_error "unknown theme: $OPT_THEME (available: ${themes:-none})"
        fi
        persist_setting THEME "$OPT_THEME"
    fi
    [ -n "$OPT_LANG" ]  && persist_setting LOCALE "$OPT_LANG"
    [ -n "$OPT_STACK" ] && persist_setting STACK "$OPT_STACK"
    return 0
}

# Interactive slide: choose Full or Minimal installation mode.
# Skipped when -min / --minimal was already supplied via CLI or stdin is not a tty.
# Sets OPT_MINIMAL=1 when the user picks [2]; everything else defaults to Full.
install_mode_slide() {
    if [ "$OPT_UPDATE" -eq 1 ]; then
        local _cur_mode=""
        [ -f "$HOME/.config/eterna/config/settings.sh" ] && \
            _cur_mode=$(grep -E '^INSTALL_MODE=' "$HOME/.config/eterna/config/settings.sh" | cut -d'=' -f2 | tr -d '"' || true)
        [ "$_cur_mode" = "minimal" ] && OPT_MINIMAL=1
        return 0
    fi
    if [ "$OPT_MINIMAL" -eq 1 ]; then
        persist_setting INSTALL_MODE "minimal"
        return 0
    fi
    if [ "$OPT_YES" -eq 1 ] || ! has_tty; then
        persist_setting INSTALL_MODE "full"
        return 0
    fi

    slide_start
    echo -e "  ${YELLOW}Installation mode:${RESET}"
    echo -e "  [1] Minimal"
    echo -e "      ${GRAY}Base environment + lazy-load packages on first run.${RESET}"
    echo -e "  [2] Full"
    echo -e "      ${GRAY}Pre-install all packages upfront.${RESET}"
    echo -e "  ${GRAY}[0] Skip  (Minimal)${RESET}"
    echo ""
    read_choice '^[012]$' 1
    slide_clear
    case "$REPLY" in
        2)
            persist_setting INSTALL_MODE "full"
            slide_out "  ${GRAY}Full mode selected.${RESET}"
            ;;
        *)
            OPT_MINIMAL=1
            persist_setting INSTALL_MODE "minimal"
            slide_out "  ${GRAY}Minimal mode selected.${RESET}"
            ;;
    esac
    return 0
}

run_wizard() {
    [ "$OPT_UPDATE" -eq 1 ] && return 0   # In update mode: preserve existing language & stack
    [ -n "$OPT_LANG" ] && return 0       # --lang= fixed the language — nothing to ask
    [ "$OPT_YES" -eq 1 ] && return 0      # unattended yes skips wizard
    ! has_tty && return 0

    select_stack

    slide_start
    echo -e "  ${YELLOW}Interface language:${RESET}"
    echo -e "  [1] English (en)"
    echo -e "  [2] Русский (ru)"
    echo ""
    # 0 (like ESC / empty) falls back to the default — English
    read_choice '^[012]$' 1
    case "$REPLY" in
        2) LOCALE_CHOICE="ru" ;;
        *) LOCALE_CHOICE="en" ;;
    esac

    # Persist stack + language (workspace copy and installed copy)
    persist_setting STACK "$STACK_CHOICE"
    persist_setting LOCALE "$LOCALE_CHOICE"
}

# PROGRESS UI
SUMMARY_STEPS=(
    "Building ETERNA environment..."
    "Installing dependencies..."
    "Configuring CLI interfaces..."
)

# draw_progress <step> [--inplace]
#   default   — clear the screen and draw the header (phase transitions)
#   --inplace — redraw the header over the current screen and wipe everything
#               below it (used by every slide: immune to scroll, no flicker)
draw_progress() {
    local current=$1
    local mode="${2:-}"
    local total=5
    local display_current=$current
    PROGRESS_STEP=$current       # slides re-draw the header at this step
    if [ "$display_current" -gt "$total" ]; then display_current=$total; fi

    local width=40
    local filled=$((display_current * width / total))
    local empty=$((width - filled))
    local percent=$((display_current * 100 / total))

    if [ "$mode" = "--inplace" ]; then
        printf '\033[H'          # home: the header overwrites itself in place
    else
        clear 2>/dev/null || true
    fi
    echo -e "$ETERNA_LOGO\n"
    echo -e "  ${GRAY}Essential Terminal Environment for Remote Node Administration${RESET}\n"

    printf "  "
    for ((i=0; i<filled; i++)); do printf "${NEON_GREEN}━"; done
    for ((i=0; i<empty; i++)); do printf "${DARK_GRAY}━"; done
    printf "${RESET}  %3d%%\n\n" $percent

    # Map 5 internal phases to 3 progressive summary lines (completed + active only)
    local vis_step=1
    if [ "$current" -ge 6 ]; then
        vis_step=4
    elif [ "$current" -eq 5 ]; then
        vis_step=3
    elif [ "$current" -ge 2 ]; then
        vis_step=2
    fi

    local i step_num
    for i in "${!SUMMARY_STEPS[@]}"; do
        step_num=$((i + 1))
        if [ "$step_num" -lt "$vis_step" ]; then
            echo -e "  ${VIOLET}✔${RESET} ${GRAY}${SUMMARY_STEPS[$i]}${RESET}"
        elif [ "$step_num" -eq "$vis_step" ]; then
            echo -e "  ${NEON_GREEN}➤${RESET} ${BOLD}${SUMMARY_STEPS[$i]}${RESET}"
        else
            echo -e "    ${DARK_GRAY}${SUMMARY_STEPS[$i]}${RESET}"
        fi
    done
    echo ""
    if [ "$mode" = "--inplace" ]; then
        printf '\033[J'          # wipe the mobile zone below the header
    fi
    printf '\0337'   # save cursor: the top of the mobile slide zone
}

report_failures() {
    if [ -s /tmp/eterna_failed_deps ]; then
        local hint
        case "$PKG_MANAGER" in
            apt)    hint="sudo apt install" ;;
            pacman) hint="sudo pacman -S" ;;
            dnf)    hint="sudo dnf install" ;;
            zypper) hint="sudo zypper install" ;;
            *)      hint="" ;;
        esac

        echo -e "  ${BOLD}\033[38;5;208m⚠️ Some optional dependencies failed to install:\n${RESET}"
        sort /tmp/eterna_failed_deps | uniq | while read -r dep; do
            echo -e "      🔴 ${GRAY}${dep}${RESET}"
        done

        # Manual hint so the workspace stays usable without re-running setup
        local pkg_deps=() dep
        while IFS= read -r dep; do
            [ -z "$dep" ] && continue
            [ "$(manifest_field "$dep" 4)" = "url" ] && continue
            pkg_deps+=("$dep")
        done < <(sort -u /tmp/eterna_failed_deps)
        if [ -n "$hint" ] && [ "${#pkg_deps[@]}" -gt 0 ]; then
            echo -e "\n  ${GRAY}You can install them manually to unlock these features, e.g.:${RESET}"
            echo -e "  ${BOLD}${hint} ${pkg_deps[*]}${RESET}"
        fi

        echo -e "\n  ${GRAY}Please report this to the developer along with your OS info:${RESET}"
        echo -e "  ${GRAY}OS: ${OS_ID} ${OS_ARCH}${RESET}"
        echo -e "  ${GRAY}Force launch:${RESET} ${BOLD}source ~/.bashrc && eterna${RESET}\n"
    fi
}

# ORCHESTRATOR
main() {
    detect_platform
    parse_flags "$@"
    check_existing_installation
    check_environment
    prepare_source
    load_manifest

    # Request sudo up front for non-root users so password prompts never break screen rendering
    if [ "${EUID:-$(id -u)}" -ne 0 ]; then
        if ! command -v sudo &>/dev/null; then
            echo "Error: sudo is required when running as a non-root user." >&2
            exit 1
        fi
        echo -e "${GRAY}Administrator privileges are required to proceed:${RESET}"
        sudo -p $'\b\b' -v
        while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
        SUDO_KEEPALIVE_PID=$!
    fi

    tput civis 2>/dev/null || true

    draw_progress 1
    copy_program_files
    # --lang/--stack/--theme: validate + persist now that the files exist
    apply_flag_settings
    # Interactive: choose Full vs Minimal (skipped when -min was passed or non-interactive)
    install_mode_slide

    draw_progress 2
    # Clear stale apt-update marker on in-place update so newly added system deps resolve cleanly
    [ "$OPT_UPDATE" -eq 1 ] && rm -f /tmp/eterna_apt_updated
    # Vendor bundle: fetch + SHA256 verify + unpack (strict, no spinner)
    vendor_fetch_bundle || true
    run_with_spinner "Installing system packages" install_system
    if [ "$OPT_MINIMAL" -eq 0 ]; then
        run_with_spinner "Installing vendor utilities (core + extra)" install_vendor_full
    else
        run_with_spinner "Installing vendor core utilities" install_vendor vendor-core
    fi

    draw_progress 3
    if [ "$OPT_MINIMAL" -eq 0 ]; then
        run_with_spinner "Installing lazy frame packages" install_lazy_all
    fi
    # Base utilities in both modes include the tt extras
    install_tt_extras || true

    draw_progress 4
    # Optional stack (git, docker, k8s, security):
    # Runs without spinner (renders interactive questions or forced packages from --with=)
    install_optional_stack

    draw_progress 5
    configure_env

    # Final step: interactive wizard (language + silent stack selection)
    run_wizard

    # Neat final screen: wipe the wizard slide, redraw 100% with all steps ✔
    # (reference: docs/media/screenshots/init.webp)
    draw_progress 6

    if [ "$OPT_UPDATE" -eq 1 ]; then
        # Avoid killing the user's active terminal/web pane if invoked from inside ETERNA
        local _in_active_eterna=0
        if [ -n "${TMUX:-}" ]; then
            local _cur_tmux_sess
            _cur_tmux_sess="$(tmux display-message -p '#{session_name}' 2>/dev/null || true)"
            [[ "$_cur_tmux_sess" =~ ^user_env(_|$) ]] && _in_active_eterna=1
        fi
        if [ "$_in_active_eterna" -eq 0 ] && command -v eterna &>/dev/null; then
            eterna restart >/dev/null 2>&1 || true
        fi
        if [ "$OPT_DEV" -eq 1 ]; then
            echo -e "  ${VIOLET}✔${RESET} ${NEON_GREEN}${BOLD}ETERNA updated to early experimental update.${RESET}\n"
        else
            echo -e "  ${VIOLET}✔${RESET} ${NEON_GREEN}${BOLD}ETERNA has been successfully updated.${RESET}\n"
        fi
        report_failures
        if [ "$_in_active_eterna" -eq 1 ]; then
            echo -e "  ${GRAY}ℹ Active session detected: run 'eterna restart' outside tmux to apply updates.${RESET}\n"
        else
            echo -e "  ${GRAY}ℹ Layouts changed? Run 'eterna reset' to re-apply pane geometry.${RESET}\n"
        fi
        tput cnorm 2>/dev/null || true
        return 0
    fi

    echo -e "  ${VIOLET}✔${RESET} ${NEON_GREEN}${BOLD}ETERNA is successfully installed.${RESET}\n"
    report_failures

    echo -e "  ${GRAY}Launch${RESET} ${BOLD}console:${RESET}      eterna"
    echo -e "  ${GRAY}Launch${RESET} ${BOLD}web panel:${RESET}    eterna web ${GRAY}(Port 9009)${RESET}\n"

    tput cnorm 2>/dev/null || true
}

main "$@"
