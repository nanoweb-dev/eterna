#!/bin/bash
# ETERNA Frame Installer — lazy on-demand tool installation
# 
# Usage (source this file in launch.sh):
#
#   source "$HOME/.config/eterna/config/installer.sh"
#
#   # Binary from the unpacked vendor home (VENDOR_HOME/bin):
#   eterna_install_tool "nmap"   "pkg" "nmap"
#   eterna_install_tool "doggo"  "bin" "doggo" "https://github.com/.../doggo_linux_amd64.tar.gz" "doggo"
#
# Signature:
#   eterna_install_tool <cmd> <type> <display_name> [url] [bin_in_archive]
#
#   <cmd>           — command to check (command -v <cmd>)
#   <type>          — "pkg" (system package manager) | "bin" (binary/tar from VENDOR_HOME or URL)
#   <display_name>  — human-readable name shown to user (e.g. "nmap")
#   [pkg_name]      — package name for pkg_install (only for type=pkg)
#   [url]           — download URL (only for type=bin, used if no vendor bundle found)
#   [bin_in_archive]— path to binary inside tar.gz (only for type=bin with tar)
#
# Sudo password input:
#   default         — native sudo prompt (hidden input)
#   ETERNA_SUDO_STARS=1 — asterisk-masked input (3 attempts)
# 

export PATH="$PATH:/usr/local/sbin:/usr/sbin:/sbin"

# Load theme + spinner
if [ -z "$C_GRAY" ]; then
    THEME_FILE="$HOME/.config/eterna/config/theme.sh"
    [ -f "$THEME_FILE" ] && source "$THEME_FILE"
fi

# Spinners ship with the theme; fall back to the default theme's copy
SPINNERS_FILE="$HOME/.config/eterna/config/themes/${THEME:-default}/spinners.sh"
[ -f "$SPINNERS_FILE" ] || SPINNERS_FILE="$HOME/.config/eterna/config/themes/default/spinners.sh"
[ -f "$SPINNERS_FILE" ] && source "$SPINNERS_FILE"

# Detect package manager (mirrors install.sh logic)
_eterna_detect_pkg_manager() {
    if   command -v apt-get &>/dev/null; then echo "apt"
    elif command -v pacman  &>/dev/null; then echo "pacman"
    elif command -v dnf     &>/dev/null; then echo "dnf"
    elif command -v zypper  &>/dev/null; then echo "zypper"
    else echo "unknown"
    fi
}

# Detect base OS family via /etc/os-release ID and ID_LIKE (debian|rhel|arch|suse|other)
_eterna_detect_os_family() {
    local os_id="" os_like=""
    if [ -f /etc/os-release ]; then
        # shellcheck source=/dev/null
        . /etc/os-release
        os_id="${ID:-}"
        os_like="${ID_LIKE:-}"
    fi
    case " ${os_id} ${os_like} " in
        *" debian "*|*" ubuntu "*|*" raspbian "*) echo "debian" ;;
        *" fedora "*|*" rhel "*|*" centos "*)   echo "rhel" ;;
        *" arch "*)                              echo "arch" ;;
        *" suse "*|*" opensuse "*)               echo "suse" ;;
        *)                                       echo "other" ;;
    esac
}

# Manifest (single source of truth for packages, URLs, vendor layout)
ETERNA_MANIFEST_LOADED=0
_eterna_load_manifest() {
    [ "$ETERNA_MANIFEST_LOADED" = "1" ] && return 0
    local manifest="$HOME/.config/eterna/config/packages.sh"
    [ -f "$manifest" ] || manifest="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/packages.sh"
    if [ -f "$manifest" ]; then
        # shellcheck source=/dev/null
        . "$manifest"
        ETERNA_MANIFEST_LOADED=1
    fi
    return 0
}

# Resolve a manifest field for a command: _eterna_manifest_field <cmd> <index>
_eterna_manifest_field() {
    _eterna_load_manifest
    [ "$ETERNA_MANIFEST_LOADED" = "1" ] || return 1
    manifest_field "$1" "$2"
}

# Execute privileged command directly as root or via sudo
_eterna_sudo() {
    if [ "${EUID:-$(id -u)}" -eq 0 ]; then
        "$@"
    else
        sudo "$@"
    fi
}

# Provide transparent sudo fallback in sourced frames when running as root on minimal systems without sudo
if [ "${EUID:-$(id -u)}" -eq 0 ] && ! command -v sudo &>/dev/null; then
    sudo() {
        while [ "${1:-}" = "-n" ] || [ "${1:-}" = "-v" ]; do shift; done
        [ $# -eq 0 ] && return 0
        "$@"
    }
fi

# Install via system package manager
_eterna_pkg_install() {
    local pkg="$1"
    local mgr
    mgr=$(_eterna_detect_pkg_manager)

    case "$mgr" in
        apt)    _eterna_sudo env DEBIAN_FRONTEND=noninteractive apt-get install -yq -o DPkg::Lock::Timeout=60 "$pkg" >/dev/null 2>&1 ;;
        pacman) _eterna_sudo pacman -S --noconfirm --needed "$pkg" >/dev/null 2>&1 ;;
        dnf)    _eterna_sudo dnf install -y "$pkg" >/dev/null 2>&1 ;;
        zypper) _eterna_sudo zypper install -y "$pkg" >/dev/null 2>&1 ;;
        *)      return 1 ;;
    esac
}

# Pre-authorize sudo BEFORE spinner (shared by pkg AND bin paths)
# Without this the bin path hangs: sudo prompts inside run_with_spinner, whose
# output is swallowed to /dev/null — the user sees a frozen spinner.
# Default: native sudo prompt (hidden input, indented to layout).
# Set ETERNA_SUDO_STARS=1 for asterisk-masked input (3 attempts).
_eterna_preauth_sudo() {
    [ "${EUID:-$(id -u)}" -eq 0 ] && return 0
    if ! sudo -n true 2>/dev/null; then
        if [ "${ETERNA_SUDO_STARS:-0}" != "1" ]; then
            # Default sudo form — input is not echoed at all.
            # Leading 2 spaces indent sudo's own prompt to the layout.
            printf "  "
            sudo true || { echo -e "  ${C_RED}Ошибка sudo.${C_RESET}"; echo ""; sleep 2; return 1; }
        else
            local _pass="" _ch="" _attempt=0
            while [ "$_attempt" -lt 3 ]; do
                _pass=""
                echo -ne "  ${C_GRAY}Пароль:${C_RESET} "
                while IFS= read -rsn1 _ch </dev/tty; do
                    [ -z "$_ch" ] && break
                    if [ "$_ch" = $'\x7f' ] || [ "$_ch" = $'\x08' ]; then
                        [ -n "$_pass" ] && _pass="${_pass%?}" && printf '\b \b'
                        continue
                    fi
                    _pass="${_pass}${_ch}"
                    printf '*'
                done
                printf '\n'
                if printf '%s\n' "$_pass" | sudo -S -v 2>/dev/null; then
                    break
                fi
                _attempt=$((_attempt + 1))
                [ "$_attempt" -lt 3 ] && echo -e "  ${C_RED}Неверный пароль.${C_RESET}"
            done
            if [ "$_attempt" -ge 3 ]; then
                echo -e "  ${C_RED}Ошибка sudo.${C_RESET}"
                echo ""
                sleep 2
                return 1
            fi
        fi
        # One blank line between password input and install output
        echo ""
    fi
    return 0
}

# Vendor home (unpacked bundle: VENDOR_HOME/bin)
# VENDOR_HOME comes from the manifest (config/packages.sh) — the same pin the
# installer uses, so lazy installs never pick a stale vendor version.
_eterna_vendor_dir() {
    _eterna_load_manifest
    if [ -n "${VENDOR_HOME:-}" ]; then
        echo "$VENDOR_HOME/bin"
        return 0
    fi
    # Manifest unavailable — fall back to the default layout
    echo "$HOME/.config/eterna/vendor/${ETERNA_VENDOR_VERSION:-v26.12.0}/bin"
}

# Main public function
# eterna_install_tool <cmd> <type> <display_name> [pkg_name|url] [bin_in_archive]
# Returns 0 if tool is available after the call, 1 if user declined or install failed.
eterna_install_tool() {
    local cmd="$1"
    local type="$2"          # "pkg" | "bin"
    local display="$3"
    local pkg_or_url="${4:-$cmd}"
    local bin_in_archive="${5:-}"

    # Already installed — nothing to do
    if command -v "$cmd" &>/dev/null; then
        return 0
    fi

    # ── One-line install notice (no confirmation prompt) ─────────────────────
    echo ""
    echo -e "  ${C_GRAY}📦 Установка ${C_CODE_BG}${C_CODE_FG} ${display} ${C_RESET}${C_GRAY}...${C_RESET}"

    # ── Pre-authorize sudo BEFORE any install step (pkg AND bin need root writes)
    _eterna_preauth_sudo || return 1

    if [ "$type" = "pkg" ]; then
        # System package — name from the manifest when it knows this command
        local pkg_name="$pkg_or_url"
        local _idx _manifest_pkg
        if [ "$(_eterna_detect_pkg_manager)" = "apt" ]; then _idx=5; else _idx=6; fi
        _manifest_pkg=$(_eterna_manifest_field "$cmd" "$_idx" 2>/dev/null || true)
        if [ -n "$_manifest_pkg" ] && [ "$_manifest_pkg" != "-" ]; then
            pkg_name="${_manifest_pkg%%,*}"
        fi

        # Skip apt update if lists are fresh (< 1 hour)
        local mgr; mgr=$(_eterna_detect_pkg_manager)
        local _s=""; [ "${EUID:-$(id -u)}" -ne 0 ] && _s="sudo"
        if [ "$mgr" = "apt" ]; then
            local lists_age=$(( $(date +%s) - $(stat -c %Y /var/lib/apt/lists 2>/dev/null || echo 0) ))
            if [ "$lists_age" -gt 3600 ]; then
                run_with_spinner "Обновление индекса пакетов" bash -c '
                    _s="$1"
                    ${_s:+$_s }apt-get update -qq -o DPkg::Lock::Timeout=60 >/dev/null 2>&1
                ' _ "$_s"
            fi
        fi

        run_with_spinner "Установка ${display}" _eterna_pkg_install "$pkg_name"

    else
        # Binary — vendor bundle first, then manifest URL, then caller URL
        local vendor_dir vendor_name vendor_bin url archive_path
        local _s=""; [ "${EUID:-$(id -u)}" -ne 0 ] && _s="sudo"
        vendor_dir=$(_eterna_vendor_dir)

        # Manifest knows the bundle file name and the download URL
        vendor_name=$(_eterna_manifest_field "$cmd" 7 2>/dev/null || true)
        [ -z "$vendor_name" ] || [ "$vendor_name" = "-" ] && vendor_name="$cmd"
        vendor_bin="${vendor_dir}/${vendor_name}"

        if [ -f "$vendor_bin" ]; then
            # Install from local bundle (no internet needed)
            run_with_spinner "Установка ${display} из бандла ETERNA" \
                bash -c '
                    _s="$1"; _vbin="$2"; _cmd="$3"
                    ${_s:+$_s }install -m 0755 "$_vbin" "/usr/local/bin/$_cmd"
                ' _ "$_s" "$vendor_bin" "$cmd"
        else
            local unpack
            url="$pkg_or_url"
            archive_path="$bin_in_archive"
            if [ "$url" = "$cmd" ] || [ -z "$url" ]; then
                # No caller URL — resolve it from the manifest
                url=$(_eterna_manifest_field "$cmd" 11 2>/dev/null || true)
                [ -z "$archive_path" ] && archive_path=$(_eterna_manifest_field "$cmd" 10 2>/dev/null || true)
            fi
            unpack=$(_eterna_manifest_field "$cmd" 9 2>/dev/null || true)
            if [ -z "$unpack" ] || [ "$unpack" = "-" ]; then
                case "$url" in
                    *.zip) unpack="zip" ;;
                    *.tar.bz2|*.tbz2|*.tbz) unpack="tbz" ;;
                    *.tar.gz|*.tgz|*.tar.xz|*.txz) unpack="tar" ;;
                    *) [ -n "$archive_path" ] && [ "$archive_path" != "-" ] && unpack="tar" || unpack="raw" ;;
                esac
            fi
            [ "$unpack" != "raw" ] && { [ -z "$archive_path" ] || [ "$archive_path" = "-" ]; } && archive_path="$cmd"

            if [ -n "$url" ] && [ "$url" != "-" ]; then
                if [ "$unpack" = "raw" ]; then
                    # Single binary
                    run_with_spinner "Загрузка ${display}" \
                        bash -c '
                            _s="$1"; _url="$2"; _cmd="$3"
                            _tmp=$(mktemp "${TMPDIR:-/tmp}/eterna_dl.XXXXXX") || exit 1
                            curl -fsSL --connect-timeout 10 --max-time 600 --retry 3 --retry-delay 2 "$_url" -o "$_tmp" 2>/dev/null \
                                && ${_s:+$_s }install -m 0755 "$_tmp" "/usr/local/bin/$_cmd" 2>/dev/null
                            _rc=$?; rm -f "$_tmp"; exit "$_rc"
                        ' _ "$_s" "$url" "$cmd"
                else
                    # Archive (zip, tbz, or tar.*) with path inside
                    run_with_spinner "Загрузка ${display}" \
                        bash -c '
                            _s="$1"; _url="$2"; _apath="$3"; _cmd="$4"; _unpack="$5"
                            _tmp=$(mktemp -d "${TMPDIR:-/tmp}/eterna_dl.XXXXXX") || exit 1
                            _rc=1
                            if curl -fsSL --connect-timeout 10 --max-time 600 --retry 3 --retry-delay 2 "$_url" -o "$_tmp/pkg" 2>/dev/null; then
                                case "$_unpack" in
                                    zip)
                                        unzip -q -o "$_tmp/pkg" "$_apath" -d "$_tmp/out" 2>/dev/null \
                                            && ${_s:+$_s }install -m 0755 "$_tmp/out/$_apath" "/usr/local/bin/$_cmd" 2>/dev/null
                                        _rc=$?
                                        ;;
                                    tbz)
                                        tar -xjf "$_tmp/pkg" -C "$_tmp" 2>/dev/null \
                                            && ${_s:+$_s }install -m 0755 "$_tmp/$_apath" "/usr/local/bin/$_cmd" 2>/dev/null
                                        _rc=$?
                                        ;;
                                    *)
                                        tar -xf "$_tmp/pkg" -C "$_tmp" 2>/dev/null \
                                            && ${_s:+$_s }install -m 0755 "$_tmp/$_apath" "/usr/local/bin/$_cmd" 2>/dev/null
                                        _rc=$?
                                        ;;
                                esac
                            fi
                            rm -rf "$_tmp"; exit "$_rc"
                        ' _ "$_s" "$url" "$archive_path" "$cmd" "$unpack"
                fi
            else
                clear
                echo ""
                echo -e "  ${C_RED}[!] Ошибка: Не удалось установить «${display}».${C_RESET}"
                echo ""
                echo -e "      ${C_GRAY}Пожалуйста, установите его вручную через терминал.${C_RESET}"
                echo ""
                sleep 3
                return 1
            fi
        fi
    fi

    # ── Verify ────────────────────────────────────────────────────────────────
    if command -v "$cmd" &>/dev/null; then
        # Clear all install output, show only the checkmark briefly
        clear
        echo ""
        echo -e "  ${C_GREEN}✔ Программа «${display}» успешно установлена.${C_RESET}"
        sleep 1.2
        return 0
    else
        clear
        echo ""
        echo -e "  ${C_RED}[!] Ошибка: Не удалось установить «${display}».${C_RESET}"
        echo ""
        echo -e "      ${C_GRAY}Пожалуйста, установите его вручную через терминал.${C_RESET}"
        echo ""
        sleep 3
        return 1
    fi
}

# Shared FZF Helpers (clean, unified, two-column layout)

# Build standard directory list (2-column layout: label\tpath)
_eterna_build_dir_list() {
    local lang="${1:-ru}"
    if [ "$lang" = "ru" ]; then
        echo -e "[ Ввести путь вручную ]"
    else
        echo -e "[ Enter path manually ]"
    fi
    printf "%-14s\t%s\n" "Home (~)" "$HOME"

    # User subdirectories in HOME (1st level only, skip noise) right after Home
    for _d in "$HOME"/*; do
        [ -d "$_d" ] || continue
        local _b
        _b="$(basename "$_d")"
        [[ "$_b" == Downloads || "$_b" == snap || "$_b" == go || "$_b" == temp_* || "$_b" == .* ]] && continue
        printf "%-14s\t%s\n" "$_b" "$_d"
    done

    printf "%-14s\t%s\n" "Root (/)" "/"
    [ -d "$HOME/Downloads" ] && printf "%-14s\t%s\n" "Downloads" "$HOME/Downloads"
    [ -d "/var/lib/docker" ] && printf "%-14s\t%s\n" "Docker" "/var/lib/docker"
    [ -d "/var/log" ]        && printf "%-14s\t%s\n" "Logs" "/var/log"
    [ -d "/var/www" ]        && printf "%-14s\t%s\n" "Web" "/var/www"
    [ -d "$HOME/.config" ]   && printf "%-14s\t%s\n" "Config" "$HOME/.config"
    [ -d "/etc" ]            && printf "%-14s\t%s\n" "System/etc" "/etc"
    [ -d "/tmp" ]            && printf "%-14s\t%s\n" "Temp" "/tmp"
}

# Build standard file/folder list for transfers and pickers
_eterna_build_file_list() {
    local lang="${1:-ru}"
    if [ "$lang" = "ru" ]; then
        echo -e "[ ✍ Ввести путь вручную ]"
    else
        echo -e "[ ✍ Enter path manually ]"
    fi
    [ -d "$HOME/Downloads" ] && printf "%-14s\t%s\n" "Downloads" "$HOME/Downloads"

    for _f in "$HOME"/*; do
        [ -e "$_f" ] || continue
        local _base
        _base="$(basename "$_f")"
        [[ "$_base" == snap || "$_base" == go || "$_base" == temp_* || "$_base" == *Identifier || "$_base" == Downloads || "$_base" == .* ]] && continue
        if [ -d "$_f" ]; then
            printf "%-14s\t%s\n" "📁 $_base" "$_f"
        else
            printf "%-14s\t%s\n" "📄 $_base" "$_f"
        fi
    done

    if [ -d "$HOME/Downloads" ]; then
        for _f in "$HOME/Downloads"/*; do
            [ -e "$_f" ] || continue
            local _base
            _base="$(basename "$_f")"
            [[ "$_base" == *Identifier || "$_base" == .* ]] && continue
            if [ -d "$_f" ]; then
                printf "%-14s\t%s\n" "📁 $_base" "$_f"
            else
                printf "%-14s\t%s\n" "📄 $_base" "$_f"
            fi
        done
    fi
}

# Parse choice from FZF (extracts clean path from 2-column format)
_eterna_parse_fzf_choice() {
    local choice="$1"
    [ -z "$choice" ] && return 0
    if [[ "$choice" == *"[ Ввести"* || "$choice" == *"[ Enter"* || "$choice" == *"[ ✍"* ]]; then
        echo "__MANUAL__"
        return 0
    fi
    local p
    p=$(printf '%s' "$choice" | cut -f2)
    if [ -n "$p" ] && [ "$p" != "$choice" ]; then
        echo "$p"
    else
        echo "$choice"
    fi
}

# Build standard Git repositories list
_eterna_build_git_repo_list() {
    local lang="${1:-ru}"
    if [ "$lang" = "ru" ]; then
        echo -e "[ Ввести путь вручную ]"
    else
        echo -e "[ Enter path manually ]"
    fi
    [ -d "$HOME/demo-repo/.git" ] && printf "%-16s\t%s\n" "⎇ demo-repo" "$HOME/demo-repo"
    find "$HOME" -maxdepth 4 -type d -name ".git" 2>/dev/null | \
        grep -vE '/mnt|/node_modules/|/\.local/|/\.config/|/\.nvm/|/\.cache/|/\.cargo/|demo-repo' | \
        sed 's|/\.git$||' | sort -u | while read -r repo; do
            [ -d "$repo" ] || continue
            local b="$(basename "$repo")"
            printf "%-16s\t%s\n" "⎇ $b" "$repo"
        done
}

# Build standard SQLite database files list
_eterna_build_sqlite_list() {
    local lang="${1:-ru}"
    if [ "$lang" = "ru" ]; then
        echo -e "[ ✍ Ввести путь к файлу вручную ]"
    else
        echo -e "[ ✍ Enter file path manually ]"
    fi
    find "$HOME" -maxdepth 4 -type f \( -name "*.db" -o -name "*.sqlite" -o -name "*.sqlite3" \) 2>/dev/null | \
        grep -vE '/\.local/|/\.cache/|/\.cargo/|/node_modules/' | head -n 40 | while read -r dbfile; do
            local b="$(basename "$dbfile")"
            printf "%-18s\t%s\n" "🗄️ $b" "$dbfile"
        done
}

# Build standard syslog files list
_eterna_build_syslog_list() {
    local lang="${1:-ru}"
    if [ "$lang" = "ru" ]; then
        echo -e "[ ✍ Ввести путь вручную ]"
    else
        echo -e "[ ✍ Enter path manually ]"
    fi
    local log_dir="${LOGDIR:-/var/log}"
    local f fname
    for f in "$log_dir"/syslog "$log_dir"/messages "$log_dir"/kern.log "$log_dir"/auth.log "$log_dir"/dmesg "$log_dir"/daemon.log "$log_dir"/boot.log; do
        if [ -f "$f" ]; then
            fname="$(basename "$f")"
            printf "%-18s\t%s\n" "🪵 $fname" "$f"
        fi
    done
    find "$log_dir" -maxdepth 2 -type f ! -name "*.gz" ! -name "*.xz" ! -name "*.[0-9]*" ! -name "*.old" 2>/dev/null | while read -r f; do
        case "$f" in
            */syslog|*/messages|*/kern.log|*/auth.log|*/dmesg|*/daemon.log|*/boot.log) continue ;;
        esac
        fname="$(basename "$f")"
        printf "%-18s\t%s\n" "📄 $fname" "$f"
    done | sort -u
}

# Build standard database logs list
_eterna_build_db_log_list() {
    local lang="${1:-ru}"
    if [ "$lang" = "ru" ]; then
        echo -e "[ ✍ Ввести путь вручную ]"
    else
        echo -e "[ ✍ Enter path manually ]"
    fi
    local f fname d dname
    for f in /var/log/postgresql/* /var/log/mysql/* /var/log/mariadb/* /var/log/redis/* /var/log/*log; do
        if [ -f "$f" ] && [ -r "$f" ]; then
            fname="$(basename "$f")"
            printf "%-18s\t%s\n" "🗄️ $fname" "$f"
        fi
    done
    for d in /var/log/postgresql /var/log/mysql /var/log/mariadb /var/log/redis; do
        if [ -d "$d" ]; then
            dname="$(basename "$d")"
            printf "%-18s\t%s\n" "📁 $dname" "$d"
        fi
    done
}

# Build standard web server access logs list
_eterna_build_access_log_list() {
    local lang="${1:-ru}"
    if [ "$lang" = "ru" ]; then
        echo -e "[ ✍ Ввести путь вручную ]"
    else
        echo -e "[ ✍ Enter path manually ]"
    fi
    local f fname
    for f in /var/log/nginx/*access*.log /var/log/apache2/*access*.log \
             /var/log/caddy/*access*.log /var/log/traefik/*access*.log \
             /var/log/*access*.log /var/log/nginx/*.log /var/log/*/*.log /var/log/*.log; do
        if [ -f "$f" ] && [ -r "$f" ]; then
            fname="$(basename "$f")"
            printf "%-18s\t%s\n" "🌐 $fname" "$f"
        fi
    done | sort -u
}

# Build standard web server error logs list
_eterna_build_error_log_list() {
    local lang="${1:-ru}"
    if [ "$lang" = "ru" ]; then
        echo -e "[ ✍ Ввести путь вручную ]"
    else
        echo -e "[ ✍ Enter path manually ]"
    fi
    local f fname
    for f in /var/log/nginx/*error*.log /var/log/apache2/*error*.log \
             /var/log/caddy/*error*.log /var/log/traefik/*error*.log \
             /var/log/*error*.log /var/log/nginx/*.log /var/log/*/*.log /var/log/*.log; do
        if [ -f "$f" ] && [ -r "$f" ]; then
            fname="$(basename "$f")"
            printf "%-18s\t%s\n" "🚨 $fname" "$f"
        fi
    done | sort -u
}


