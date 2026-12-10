#!/usr/bin/env bash

# Copyright (c) 2026 Mikhail Kriya (nanoweb-dev) <nanoweb.dev@proton.me>
# SPDX-License-Identifier: LicenseRef-ETERNA
# See LICENSE file in the project root for full license terms.

# ETERNA uninstaller — removes ETERNA environment, never the host system.
#
# Modes:
#   --soft  : ETERNA files, symlinks, vendor binaries, cache and local configs.
#             OS packages are NEVER touched.
#   --hard  : soft + lazy-category packages and ETERNA-specific utilities.
#             No purge, no autoremove, Safety Blacklist enforced.
#             Exact removal list + mandatory "yes" confirmation.
#   (none)  : interactive menu — 1) Soft (default)  2) Hard  0) Cancel
#
# Safety: ETERNA_PROTECTED_PKGS (config/packages.sh) can never be removed.
# 
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

_sudo() {
    if [ "${EUID:-$(id -u)}" -eq 0 ]; then "$@"; else sudo "$@"; fi
}
MODE=""
CLI_MODE=0
OPT_YES=0

# ETERNA brand colors — hardcode fallback; config/themes/default/theme.sh is
# the single source of truth for the CLI palette (same as install.sh).
# NOTE: uninstall.sh prints colors inside read -p prompts too, which do not
# interpret \033 sequences — values are expanded to real ESC bytes below.
GRAY="\033[38;5;244m"
GREEN="\033[32m"
NEON_GREEN="\033[38;2;35;209;139m"
VIOLET="\033[38;5;99m"
RED="\033[31m"
YELLOW="\033[33m"
BOLD="\033[1m"
RESET="\033[0m"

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

# Expand literal \033 sequences to real ESC bytes (read -p compatibility)
GRAY=$(printf '%b' "$GRAY")
GREEN=$(printf '%b' "$GREEN")
NEON_GREEN=$(printf '%b' "$NEON_GREEN")
VIOLET=$(printf '%b' "$VIOLET")
RED=$(printf '%b' "$RED")
YELLOW=$(printf '%b' "$YELLOW")
BOLD=$(printf '%b' "$BOLD")
RESET=$(printf '%b' "$RESET")

SPINNER_PID=""

run_with_spinner() {
    local msg="$1"
    shift
    (
        local delay=0.08
        local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
        local i=0
        tput civis 2>/dev/null || true
        while true; do
            local frame="${frames[i]}"
            i=$(( (i + 1) % 10 ))
            printf "\r\033[K  %b%s%b %b%s%b" "${NEON_GREEN}" "$frame" "${RESET}" "${GRAY}" "$msg" "${RESET}"
            sleep "$delay"
        done
    ) &
    SPINNER_PID=$!
    local _cmd_code=0
    "$@" >/dev/null 2>&1 || _cmd_code=$?
    kill -9 "$SPINNER_PID" 2>/dev/null || true
    wait "$SPINNER_PID" 2>/dev/null || true
    SPINNER_PID=""
    printf "\r\033[K"
    tput cnorm 2>/dev/null || true
    return "$_cmd_code"
}

SUDO_KEEPALIVE_PID=""
cleanup_on_exit() {
    [ -n "${SUDO_KEEPALIVE_PID:-}" ] && kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    if [ -n "${SPINNER_PID:-}" ]; then
        kill -9 "$SPINNER_PID" 2>/dev/null || true
        wait "$SPINNER_PID" 2>/dev/null || true
        SPINNER_PID=""
    fi
    tput cnorm 2>/dev/null || true
}
trap cleanup_on_exit EXIT INT TERM

# Manifest (categories, vendor binaries, Safety Blacklist)
load_manifest() {
    local manifest="$SCRIPT_DIR/config/packages.sh"
    [ -f "$manifest" ] || manifest="$HOME/.config/eterna/config/packages.sh"
    if [ -f "$manifest" ]; then
        # shellcheck source=/dev/null
        . "$manifest"
    else
        echo -e "\n  ${RED}Error: config/packages.sh not found — aborting.${RESET}\n" >&2
        exit 1
    fi
}

# Active instances guard (prevent uninstall while running)
check_running_instances() {
    if [ -n "${TMUX:-}" ]; then
        echo -e "\n  ${RED}⛔ ETERNA cannot be uninstalled from inside its own console session.${RESET}"
        echo -e "  ${GRAY}Please exit or detach from the console first.${RESET}\n"
        exit 1
    fi

    # Auto-stop any running ETERNA instances before proceeding
    if pgrep -f "[t]tyd -p 9009" >/dev/null || timeout 1 tmux has-session -t user_env 2>/dev/null || tmux list-sessions -F '#{session_name}' 2>/dev/null | grep -qE '^user_env(_|$)'; then
        echo -e "\n  ${YELLOW}⚠️ Active ETERNA processes detected.${RESET}"
        echo -e "  ${GRAY}Stopping web panel and console session before uninstall...${RESET}"
        pkill -9 -f "ttyd -p 9009" 2>/dev/null || true
        pkill -9 -f "ttyd -p 2222" 2>/dev/null || true
        fuser -k 9009/tcp 2>/dev/null || true
        for s in $(tmux list-sessions -F '#{session_name}' 2>/dev/null | grep -E '^user_env(_|$)'); do
            timeout 1 tmux kill-session -t "$s" 2>/dev/null || true
        done
        if timeout 1 tmux has-session -t user_env 2>/dev/null; then
            timeout 2 tmux kill-session -t user_env 2>/dev/null || true
            timeout 1 tmux kill-server 2>/dev/null || true
        fi
        rm -f "$HOME/.cache/eterna/eterna_init.lock" 2>/dev/null || true
        sleep 0.3
        echo -e "  ${VIOLET}✔${RESET} All processes stopped.\n"
    fi
}

# Flags / interactive menu
usage() {
    cat <<'EOF'
ETERNA uninstaller

Usage: bash uninstall.sh [--soft | --hard [-y] | -h]

  --soft   Remove ETERNA environment only (files, symlinks, vendor binaries,
           cache, local configs). OS packages are not touched. No prompts.
  --hard   Soft + lazy packages and ETERNA-specific utilities (no purge).
           Via CLI flag: full removal without prompts. Safety Blacklist enforced.
  -y, --yes Assume "yes" to all confirmations.
  (none)   Interactive menu: 1) Soft (default)  2) Hard  0) Cancel
EOF
}

parse_args() {
    while [ $# -gt 0 ]; do
        case "$1" in
            --soft) MODE="soft"; CLI_MODE=1 ;;
            --hard) MODE="hard"; CLI_MODE=1 ;;
            -y|--yes) OPT_YES=1 ;;
            -h|--help) usage; exit 0 ;;
            *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
        esac
        shift
    done
}

# Interactive input (same contract as install.sh read_choice())
# Visible cursor; the ACCEPTED value is replayed in green; ESC falls back to
# the default; invalid input gets a red *Invalid choice* and re-asks.
# Usage: read_choice <pattern> <default>   -> REPLY
read_choice() {
    local pattern="$1" def="$2" input=""
    while true; do
        printf "  Your choice: "
        input=""
        # -echoctl: ESC and arrow keys must not flash a literal "^[" while
        # the line edit is in progress (the guard below still sees the raw ESC)
        stty -echoctl </dev/tty 2>/dev/null || true
        read -r input </dev/tty 2>/dev/null || input=""
        stty echoctl </dev/tty 2>/dev/null || true
        # ESC (bare or arrow-key sequence) = skip: fall back to the default
        case "$input" in $'\033'*) input="" ;; esac
        [ -n "$input" ] || input="$def"
        if [[ "$input" =~ $pattern ]]; then
            printf '\033[1A\033[K  Your choice: %s%s%s%s\n' "$GREEN" "$BOLD" "$input" "$RESET"
            REPLY="$input"
            return 0
        fi
        printf '\033[1A\033[K  Your choice: %s%s%s\n' "$GRAY" "$input" "$RESET"
        printf '  %s*Invalid choice*%s\n\n' "$RED" "$RESET"
    done
}

interactive_menu() {
    echo ""
    echo -e "  ${RED}Select uninstall mode:${RESET}"
    echo -e "  [1] Soft ${GRAY}(default) — ETERNA files, symlinks, vendor binaries${RESET}"
    echo -e "  [2] Hard ${GRAY}— soft + lazy packages (Safety Blacklist enforced)${RESET}"
    echo -e "  ${GRAY}[0] Cancel${RESET}"
    echo ""
    read_choice '^([012])$' 1
    case "$REPLY" in
        2) MODE="hard" ;;
        0) MODE="" ;;
        1) MODE="soft" ;;
    esac
}

# Safety Blacklist check
is_protected() {
    local pkg="$1" p
    for p in "${ETERNA_PROTECTED_PKGS[@]}"; do
        [ "$p" = "$pkg" ] && return 0
    done
    return 1
}

# SOFT: ETERNA environment only
uninstall_soft() {
    echo ""
    echo -e "${YELLOW}Soft uninstall — removing ETERNA environment:${RESET}"

    # 1. Symlinks: legacy system link + user-level links into ~/.local/bin
    if [ -L /usr/local/bin/eterna ]; then
        _sudo rm -f /usr/local/bin/eterna
        echo -e "  ${GRAY}removed${RESET} /usr/local/bin/eterna"
    fi
    if [ -L /usr/local/bin/sshmon ]; then
        _sudo rm -f /usr/local/bin/sshmon
        echo -e "  ${GRAY}removed${RESET} /usr/local/bin/sshmon"
    fi

    # 1b. ~/.local/bin + nnn plugin: drop symlinks pointing into ETERNA's own dirs
    #     (vendor home or the installed program files) — never touch real files.
    local link target_link
    if [ -d "$HOME/.local/bin" ]; then
        for link in "$HOME/.local/bin"/*; do
            [ -L "$link" ] || continue
            target_link=$(readlink "$link" 2>/dev/null || true)
            case "$target_link" in
                "$HOME/.config/eterna"/*)
                    rm -f "$link"
                    echo -e "  ${GRAY}removed${RESET} ~/.local/bin/$(basename "$link")"
                    ;;
            esac
        done
    fi
    local nnn_plugin="$HOME/.config/nnn/plugins/nnn-to-term.sh"
    if [ -L "$nnn_plugin" ]; then
        target_link=$(readlink "$nnn_plugin" 2>/dev/null || true)
        case "$target_link" in
            "$HOME/.config/eterna"/*)
                rm -f "$nnn_plugin"
                rmdir "$HOME/.config/nnn/plugins" 2>/dev/null || true
                rmdir "$HOME/.config/nnn" 2>/dev/null || true
                echo -e "  ${GRAY}removed${RESET} ~/.config/nnn/plugins/nnn-to-term.sh"
                ;;
        esac
    fi

    # 1c. PATH hook + bashrc-additions source line in shell rc files
    local rc
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [ -f "$rc" ] || continue
        if grep -q "ETERNA: vendor PATH" "$rc" 2>/dev/null; then
            sed -i '/ETERNA: vendor PATH/d' "$rc"
            echo -e "  ${GRAY}removed${RESET} vendor PATH hook from $(basename "$rc")"
        fi
        # Source line for stack/core/scripts/bashrc-additions.sh (marked by
        # install.sh; legacy unmarked lines are matched by path). Without this
        # the removed file kept breaking every new shell with "No such file".
        if grep -q 'config/eterna/stack/core/scripts/bashrc-additions\.sh' "$rc" 2>/dev/null; then
            sed -i '\#config/eterna/stack/core/scripts/bashrc-additions\.sh#d' "$rc"
            echo -e "  ${GRAY}removed${RESET} bashrc-additions hook from $(basename "$rc")"
        fi
    done

    # 2. Managed + consent system configs (only what the installer copied).
    #    Consent configs (fail2ban jail, nginx Cloudflare Real-IP) are placed
    #    only by the install.sh security menu — same marker check either way.
    local entry dst
    for entry in ${ETERNA_MANAGED_CONFIGS[@]+"${ETERNA_MANAGED_CONFIGS[@]}"} \
                 ${ETERNA_CONSENT_CONFIGS[@]+"${ETERNA_CONSENT_CONFIGS[@]}"}; do
        dst="${entry#*|}"
        if [ -f "$dst" ] && grep -q "ETERNA managed configuration" "$dst" 2>/dev/null; then
            _sudo rm -f "$dst"
            echo -e "  ${GRAY}removed${RESET} $dst"
        fi
    done

    # 2b. Cloudflare Real-IP block inside Caddyfile — remove ONLY the marked
    #     block (the Caddyfile itself belongs to the user / caddy package)
    local caddyfile="/etc/caddy/Caddyfile"
    if [ -f "$caddyfile" ] && grep -q "Cloudflare Real-IP for Caddy (start)" "$caddyfile" 2>/dev/null; then
        if _sudo sed -i '/Cloudflare Real-IP for Caddy (start)/,/Cloudflare Real-IP for Caddy (end)/d' "$caddyfile"; then
            echo -e "  ${GRAY}removed${RESET} Cloudflare Real-IP block from $caddyfile"
        fi
    fi

    # 3. Vendor binaries the installer placed outside ETERNA's own dirs
    local rec name target
    while IFS= read -r rec; do
        [ -z "$rec" ] && continue
        name="${rec%%|*}"
        target=$(printf '%s' "$rec" | cut -d'|' -f8)
        [ "$target" = "-" ] && continue
        # Only remove files that came from the ETERNA bundle (not package manager)
        if [ -f "$target/$name" ] && dpkg -S "$target/$name" >/dev/null 2>&1; then
            continue   # owned by a system package — skip
        fi
        if [ -f "$target/$name" ] && command -v pacman &>/dev/null && pacman -Qo "$target/$name" >/dev/null 2>&1; then
            continue   # owned by an Arch package — skip
        fi
        if [ -f "$target/$name" ]; then
            # Confirmed bundle binary only if it has no package owner
            if ! rpm -qf "$target/$name" >/dev/null 2>&1; then
                _sudo rm -f "$target/$name"
                echo -e "  ${GRAY}removed${RESET} $target/$name"
            fi
        fi
    done < <(manifest_records "vendor-core"; manifest_records "vendor-extra"; manifest_records "lazy")

    # 4. Terminate any lingering background processes before file removal
    local local_uid
    local_uid=$(id -u)
    pkill -u "$local_uid" -f "ttyd -p 9009" 2>/dev/null || true
    pkill -u "$local_uid" -f "ttyd -p 2222" 2>/dev/null || true
    pkill -u "$local_uid" -f "python3 -m http.server 9009" 2>/dev/null || true
    timeout 2 tmux kill-session -t user_env 2>/dev/null || true

    # 5. Program files, cache and local configs
    rm -rf "$HOME/.config/eterna"
    rm -rf "$HOME/.cache/eterna"
    echo -e "  ${GRAY}removed${RESET} ~/.config/eterna, ~/.cache/eterna"

    # 5. Typing-trainer leftovers: rc hook line + legacy dictionary dir
    local rc
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
        [ -f "$rc" ] || continue
        if grep -q "ETERNA: config/tt/aliases.sh" "$rc" 2>/dev/null; then
            sed -i '/ETERNA: config\/tt\/aliases.sh/d' "$rc"
            echo -e "  ${GRAY}removed${RESET} tt aliases hook from $(basename "$rc")"
        fi
    done
    if [ -d "$HOME/.config/tt" ]; then
        rm -rf "$HOME/.config/tt"
        echo -e "  ${GRAY}removed${RESET} ~/.config/tt"
    fi

    echo ""
    echo -e "  ${VIOLET}✔${RESET} ETERNA has been successfully uninstalled (soft)."
    echo -e "  ${GRAY}System packages (curl, git, docker, ...) were not touched.${RESET}"
    echo ""
}

# HARD: lazy + ETERNA-specific packages (no purge, blacklist enforced)
uninstall_hard() {
    echo ""
    echo -e "${YELLOW}Hard uninstall — collecting lazy and ETERNA-specific packages...${RESET}"

    # Soft first (files, symlinks, configs, vendor binaries)
    uninstall_soft

    # ETERNA-specific optional binaries installed from URLs (kubectl, k9s, ...).
    # Databases and language runtimes are intentionally NOT touched here:
    # they hold user data and toolchains chosen explicitly by the user.
    local rec name target
    while IFS= read -r rec; do
        [ -z "$rec" ] && continue
        name=$(printf '%s' "$rec" | cut -d'|' -f1)
        target=$(printf '%s' "$rec" | cut -d'|' -f8)
        [ "$target" = "-" ] && continue
        [ -f "$target/$name" ] || continue
        _sudo rm -f "$target/$name"
        echo -e "  ${GRAY}removed${RESET} $target/$name"
    done < <(printf '%s\n' "${PKG_MANIFEST[@]}" | awk -F'|' '$3=="optional" && $4=="url"')

    # Collect candidate packages: lazy category via package manager.
    # ONLY method "pkg" counts — URL binaries (termshark, yazi, lazygit, ...)
    # are plain files removed by the soft step above, never apt/pacman packages.
    # Without this filter a URL record whose name collides with a distro
    # package (e.g. termshark vs tshark) would show up twice in this list.
    local candidates=() pkg method c idx
    local -A seen=()
    if [ "$PKG_MANAGER" = "apt" ]; then idx=5; else idx=6; fi

    while IFS= read -r rec; do
        [ -z "$rec" ] && continue
        method=$(printf '%s' "$rec" | cut -d'|' -f4)
        [ "$method" = "pkg" ] || continue
        pkg=$(printf '%s' "$rec" | cut -d'|' -f"$idx")
        [ "$pkg" = "-" ] && continue
        pkg="${pkg%%,*}"
        # One package once, even if several records map to it
        [ -n "${seen[$pkg]:-}" ] && continue
        # Installed?
        case "$PKG_MANAGER" in
            apt)    dpkg -s "$pkg" >/dev/null 2>&1 || continue ;;
            pacman) pacman -Qi "$pkg" >/dev/null 2>&1 || continue ;;
            dnf)    rpm -q "$pkg" >/dev/null 2>&1 || continue ;;
            zypper) rpm -q "$pkg" >/dev/null 2>&1 || continue ;;
            *)      continue ;;
        esac
        is_protected "$pkg" && continue
        seen[$pkg]=1
        candidates+=("$pkg")
    done < <(manifest_records "lazy")

    # Safety Blacklist is also checked against everything that reached the list
    local -A final_seen=()
    local final=()
    for c in ${candidates[@]+"${candidates[@]}"}; do
        is_protected "$c" && continue
        [ -n "${final_seen[$c]:-}" ] && continue
        final_seen[$c]=1
        final+=("$c")
    done

    if [ ${#final[@]} -eq 0 ]; then
        echo ""
        echo -e "  ${VIOLET}✔${RESET} No lazy packages to remove."
        echo ""
        return 0
    fi

    echo ""
    echo -e "  ${RED}The following packages will be removed (no purge):${RESET}"
    for c in "${final[@]}"; do
        echo -e "  - ${GRAY}$c${RESET}"
    done
    echo -e "  ${GRAY}Protected packages (openssh-server, ufw, git, docker, sudo, curl, ...) are never removed.${RESET}"

    # Prompt only in interactive menu mode without -y; CLI flag --hard proceeds immediately
    if [ "$CLI_MODE" != "1" ] && [ "$OPT_YES" != "1" ]; then
        echo ""
        local confirm=""
        read -e -p "  Type 'yes' to confirm removal ${GRAY}(or Enter to keep):${RESET} " confirm
        if [ "$confirm" != "yes" ]; then
            echo ""
            echo -e "  ${GRAY}Aborted — nothing was removed.${RESET}"
            echo ""
            return 1
        fi
    fi

    # CRITICAL: Package removal runs strictly sequentially per package.
    # WHY: Avoids manager lock contention across distros and isolates per-package failure reporting.
    local _s=""; [ "${EUID:-$(id -u)}" -ne 0 ] && _s="sudo"
    for c in "${final[@]}"; do
        run_with_spinner "Removing: $c" bash -c '
            _mgr="$1"; _s="$2"; _pkg="$3"
            case "$_mgr" in
                apt)    ${_s:+$_s }DEBIAN_FRONTEND=noninteractive apt-get remove -yq "$_pkg" >/dev/null 2>&1 ;;
                pacman) ${_s:+$_s }pacman -R --noconfirm "$_pkg" >/dev/null 2>&1 ;;
                dnf)    ${_s:+$_s }dnf remove -y "$_pkg" >/dev/null 2>&1 ;;
                zypper) ${_s:+$_s }zypper remove -y "$_pkg" >/dev/null 2>&1 ;;
            esac
        ' _ "$PKG_MANAGER" "$_s" "$c" || echo "  ${RED}failed:${RESET} $c"
    done

    echo ""
    echo -e "  ${VIOLET}✔${RESET} Hard uninstall finished. No purge was used."
    echo ""
    return 0
}

# Orchestrator
main() {
    parse_args "$@"
    check_running_instances
    load_manifest

    if [ -z "$MODE" ]; then
        interactive_menu
    fi

    if [ -z "$MODE" ]; then
        echo -e "\n  ${GRAY}Cancelled.${RESET}\n"
        exit 0
    fi

    # Request sudo up front for non-root users: a password prompt must never interrupt removal
    if [ "${EUID:-$(id -u)}" -ne 0 ]; then
        if ! command -v sudo &>/dev/null; then
            echo -e "${RED}Error:${RESET} sudo is required when running as a non-root user."
            exit 1
        fi
        echo ""
        echo -e "${GRAY}Administrator privileges are required to proceed:${RESET}"
        if ! sudo -p $'\b\b' -v; then
            echo -e "${RED}Error:${RESET} administrator privileges are required to continue."
            exit 1
        fi
        while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
        SUDO_KEEPALIVE_PID=$!
    fi

    if [ "$MODE" = "hard" ]; then
        uninstall_hard
    else
        uninstall_soft
    fi
}

main "$@"
