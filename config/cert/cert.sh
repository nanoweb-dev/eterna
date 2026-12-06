#!/usr/bin/env bash
# ETERNA SSL & Certificate Manager
# Automates Let's Encrypt certificates via sslip.io for public VDS servers,
# and provides zero-config fallback to localhost for private/test environments.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

_sudo() {
    if [ "${EUID:-$(id -u)}" -eq 0 ]; then "$@"; else sudo "$@"; fi
}

C_GRAY='\033[38;5;244m'
C_VIOLET='\033[38;5;99m'
C_CYAN='\033[38;5;117m'
C_GREEN='\033[32m'
C_YELLOW='\033[33m'
C_RED='\033[31m'
C_BOLD='\033[1m'
C_RESET='\033[0m'

SSL_DIR="$HOME/.config/eterna/ssl"
CERT_FILE="$SSL_DIR/cert.pem"
KEY_FILE="$SSL_DIR/privkey.pem"

for _sp in "$SCRIPT_DIR/../themes/default/spinners.sh" "$HOME/.config/eterna/config/themes/default/spinners.sh"; do
    if [ -f "$_sp" ]; then
        # shellcheck source=/dev/null
        source "$_sp"
        break
    fi
done
unset _sp

# Check if an IPv4 address belongs to a private / local / loopback subnet
cert_is_private_ip() {
    local ip="$1"
    [[ -z "$ip" ]] && return 0
    [[ "$ip" =~ ^127\. ]] && return 0
    [[ "$ip" =~ ^10\. ]] && return 0
    [[ "$ip" =~ ^192\.168\. ]] && return 0
    [[ "$ip" =~ ^169\.254\. ]] && return 0
    if [[ "$ip" =~ ^172\.([0-9]+)\. ]]; then
        local o2="${BASH_REMATCH[1]}"
        if (( o2 >= 16 && o2 <= 31 )); then
            return 0
        fi
    fi
    if [[ "$ip" =~ ^100\.([0-9]+)\. ]]; then
        local o2="${BASH_REMATCH[1]}"
        if (( o2 >= 64 && o2 <= 127 )); then
            return 0
        fi
    fi
    return 1
}

# Detect public routable IPv4 on network interfaces
cert_detect_ip() {
    # 1. First probe interface IPs directly assigned by VDS provider
    if command -v ip &>/dev/null; then
        local ips
        ips=$(ip -4 addr show scope global 2>/dev/null | awk '$1 == "inet" {print $2}' | cut -d'/' -f1)
        for ip in $ips; do
            if ! cert_is_private_ip "$ip"; then
                echo "$ip"
                return 0
            fi
        done
    fi

    # 2. Check external IP via public resolver (timeout 2s) for 1:1 NAT clouds (e.g. AWS EC2)
    # Only queried if explicitly requested or on demand, to preserve offline speed.
    return 1
}

# Check external IP via public resolver (strictly 2s timeout)
cert_query_external_ip() {
    local ext_ip=""
    if command -v curl &>/dev/null; then
        ext_ip=$(timeout 2 curl -4s --max-time 2 https://api.ipify.org 2>/dev/null || true)
    fi
    if [[ "$ext_ip" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]] && ! cert_is_private_ip "$ext_ip"; then
        echo "$ext_ip"
        return 0
    fi
    return 1
}

# Extract primary DNS name (SAN first, then CN) from a PEM certificate
_cert_extract_domain() {
    local cert="$1"
    command -v openssl &>/dev/null || return 1
    [ -f "$cert" ] || return 1

    local san_list first_exact="" first_any="" entry
    san_list=$(openssl x509 -noout -ext subjectAltName -in "$cert" 2>/dev/null \
        | tr ',' '\n' | sed -n 's/^[[:space:]]*DNS:[[:space:]]*//p')
    for entry in $san_list; do
        [ -z "$first_any" ] && first_any="$entry"
        if [[ "$entry" != \*.* ]]; then
            first_exact="$entry"
            break
        fi
    done
    if [ -n "$first_exact" ]; then
        echo "$first_exact"
        return 0
    fi
    if [ -n "$first_any" ]; then
        echo "$first_any"
        return 0
    fi

    local cn
    cn=$(openssl x509 -noout -subject -in "$cert" 2>/dev/null | sed -n 's/.*CN[[:space:]]*=[[:space:]]*\([^,/]*\).*/\1/p' | head -n 1 | xargs)
    [ -n "$cn" ] && { echo "$cn"; return 0; }
    return 1
}

# Build domain name: active certificate domain first, else <ip>.sslip.io or localhost
cert_get_domain() {
    if cert_is_valid; then
        local cert_dom
        cert_dom=$(_cert_extract_domain "$CERT_FILE" || true)
        if [ -n "$cert_dom" ]; then
            echo "$cert_dom"
            return 0
        fi
    fi
    local ip
    ip=$(cert_detect_ip)
    if [ -n "$ip" ]; then
        echo "${ip//./-}.sslip.io"
        return 0
    fi
    echo "localhost"
}

# Check if a valid certificate exists and is not expired
cert_is_valid() {
    if [ -f "$CERT_FILE" ] && [ -f "$KEY_FILE" ]; then
        if command -v openssl &>/dev/null; then
            # Check if certificate expires within 2 days (172800 seconds)
            if openssl x509 -checkend 172800 -noout -in "$CERT_FILE" &>/dev/null; then
                return 0
            fi
        else
            return 0
        fi
    fi
    return 1
}

# Copy a validated fullchain + privkey pair into ~/.config/eterna/ssl/
_cert_install_pair() {
    local src_cert="$1" src_key="$2"
    mkdir -p "$SSL_DIR"
    _sudo cp -L "$src_cert" "$CERT_FILE"
    _sudo cp -L "$src_key" "$KEY_FILE"
    _sudo chown "$(id -u):$(id -g)" "$CERT_FILE" "$KEY_FILE"
    chmod 644 "$CERT_FILE"
    chmod 600 "$KEY_FILE"
}

# Discover valid non-expiring certificates in /etc/letsencrypt/live/
# Outputs lines: "<domain>|<fullchain_path>|<privkey_path>"
_cert_find_host_certs() {
    [ -d /etc/letsencrypt ] || return 1
    command -v openssl &>/dev/null || return 1

    # Avoid unexpected sudo prompts in non-interactive shells without cached credentials
    if [ "${EUID:-$(id -u)}" -ne 0 ] && [ ! -r /etc/letsencrypt/live ]; then
        if ! sudo -n true 2>/dev/null && [ ! -t 0 ] && ! (: </dev/tty) 2>/dev/null; then
            return 1
        fi
    fi

    _sudo sh -c '
        [ -d /etc/letsencrypt/live ] || exit 0
        for d in /etc/letsencrypt/live/*/; do
            [ -f "${d}fullchain.pem" ] && [ -f "${d}privkey.pem" ] || continue
            openssl x509 -checkend 172800 -noout -in "${d}fullchain.pem" >/dev/null 2>&1 || continue
            name="${d%/}"
            name="${name##*/}"
            printf "%s|%s|%s\n" "$name" "${d}fullchain.pem" "${d}privkey.pem"
        done
    ' 2>/dev/null || true
}

# Import a custom certificate pair (e.g. nginx/caddy/manual certs)
cert_use() {
    local src_cert="$1" src_key="$2"
    if [ -z "$src_cert" ] || [ -z "$src_key" ]; then
        echo -e "\n  ${C_RED}⚠️ Missing certificate paths.${C_RESET} Usage: eterna cert use <fullchain.pem> <privkey.pem>\n" >&2
        return 1
    fi
    if ! _sudo test -f "$src_cert" || ! _sudo test -f "$src_key"; then
        echo -e "\n  ${C_RED}⚠️ Certificate or key file not found.${C_RESET}\n" >&2
        return 1
    fi
    if command -v openssl &>/dev/null; then
        if ! _sudo openssl x509 -checkend 172800 -noout -in "$src_cert" >/dev/null 2>&1; then
            echo -e "\n  ${C_RED}⚠️ Certificate is invalid or expires within 48h: ${src_cert}${C_RESET}\n" >&2
            return 1
        fi
    fi
    _cert_install_pair "$src_cert" "$src_key" || return 1
    local domain
    domain=$(cert_get_domain)
    echo -e "\n  ${C_VIOLET}✔${C_RESET} SSL certificate imported: ${C_CYAN}https://${domain}:9009/${C_RESET}\n"
    return 0
}

# Offer existing host SSL certificates before touching port 80.
# Return codes: 0 = imported, 1 = none found / non-interactive, 2 = issue new, 3 = cancelled
cert_import_host() {
    local target_ip="$1"
    local -a certs=()
    local line
    while IFS= read -r line; do
        [ -n "$line" ] && certs+=("$line")
    done < <(_cert_find_host_certs)

    [ "${#certs[@]}" -eq 0 ] && return 1

    # Non-interactive run: auto-reuse exact matching sslip.io cert if present
    if [ ! -t 0 ] && ! (: </dev/tty) 2>/dev/null; then
        if [ -n "$target_ip" ]; then
            local expected="${target_ip//./-}.sslip.io"
            for line in "${certs[@]}"; do
                local c_name="${line%%|*}"
                local rest="${line#*|}"
                local c_cert="${rest%%|*}"
                local c_key="${rest#*|}"
                if [ "$c_name" = "$expected" ]; then
                    _cert_install_pair "$c_cert" "$c_key" && return 0
                fi
            done
        fi
        return 1
    fi

    echo ""
    echo -e "  ${C_YELLOW}Existing SSL certificate(s) found on this node:${C_RESET}"
    local idx=1
    for line in "${certs[@]}"; do
        local c_name="${line%%|*}"
        echo -e "    ${C_GREEN}[${idx}]${C_RESET} ${C_BOLD}${c_name}${C_RESET} ${C_GRAY}(/etc/letsencrypt/live/${c_name})${C_RESET}"
        ((idx++))
    done
    local issue_idx="$idx"
    local sslip_hint="${target_ip:+${target_ip//./-}.sslip.io}"
    echo -e "    ${C_GREEN}[${issue_idx}]${C_RESET} Issue new certificate ${C_GRAY}(${sslip_hint:-sslip.io} · uses port 80)${C_RESET}"
    echo -e "    ${C_GRAY}[0] Cancel${C_RESET}"
    echo ""

    local choice=""
    read -r -p "  Your choice [1]: " choice </dev/tty || choice=""
    choice="${choice:-1}"

    if [ "$choice" = "0" ]; then
        return 3
    fi
    if [ "$choice" = "$issue_idx" ]; then
        return 2
    fi
    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -lt "$issue_idx" ]; then
        local picked="${certs[$((choice - 1))]}"
        local p_name="${picked%%|*}"
        local p_rest="${picked#*|}"
        local p_cert="${p_rest%%|*}"
        local p_key="${p_rest#*|}"
        if _cert_install_pair "$p_cert" "$p_key"; then
            local active_dom
            active_dom=$(cert_get_domain)
            echo -e "\n  ${C_VIOLET}✔${C_RESET} Using existing SSL certificate (${C_BOLD}${active_dom:-$p_name}${C_RESET}) — port 80 not required."
            return 0
        fi
        return 1
    fi

    echo -e "\n  ${C_RED}*Invalid choice*${C_RESET}\n"
    return 3
}

# Issue Let's Encrypt certificate via certbot standalone on sslip.io domain
cert_issue() {
    local target_ip="$1"
    if [ -z "$target_ip" ]; then
        target_ip=$(cert_detect_ip)
        if [ -z "$target_ip" ]; then
            echo -e "\n  ${C_GRAY}Detecting external IP (2s timeout)...${C_RESET}"
            target_ip=$(cert_query_external_ip || true)
        fi
    fi

    if [ -z "$target_ip" ] || cert_is_private_ip "$target_ip"; then
        echo -e "\n  ${C_GRAY}ℹ Local or private network detected. SSL skipped (PWA works on localhost).${C_RESET}\n"
        return 0
    fi

    local domain="${target_ip//./-}.sslip.io"

    # Check if port 80 is occupied
    if command -v ss &>/dev/null && ss -tlpn 2>/dev/null | grep -qE '[:.]80[[:space:]]'; then
        local _p80_proc
        _p80_proc=$(ss -tlpn 2>/dev/null | awk '/[:.]80[[:space:]]/ {print $NF; exit}' | sed -n 's/.*users:(("\([^"]*\)".*/\1/p')
        echo ""
        echo -e "  ${C_RED}⚠️ Port 80 is already in use${_p80_proc:+ (${_p80_proc})}.${C_RESET}"
        echo -e "  ${C_GRAY}Temporarily stop the service on port 80, then run: ${C_BOLD}eterna cert issue${C_RESET}"
        echo -e "  ${C_GRAY}Or reuse an existing certificate: ${C_BOLD}eterna cert use <fullchain.pem> <privkey.pem>${C_RESET}"
        echo ""
        echo -e "  ${C_RED}⚠️${C_RESET} ${C_GRAY}Quick test without SSL (unencrypted HTTP):${C_RESET} ${C_BOLD}eterna -w --insecure${C_RESET}"
        echo ""
        return 1
    fi

    if ! command -v certbot &>/dev/null; then
        echo -e "\n  ${C_RED}⚠️ Certbot is not installed.${C_RESET} Install with: sudo apt install -y certbot\n"
        return 1
    fi

    # GUARD: If UFW is active and blocks 80/tcp, ask explicit consent to open it for ~5-15s only
    local _ufw_temp_80=0 _ufw_active=0
    if command -v ufw &>/dev/null && _sudo ufw status 2>/dev/null | grep -q "^Status: active"; then
        _ufw_active=1
        if ! _sudo ufw status 2>/dev/null | grep -qE "^80(/tcp)?[[:space:]]+ALLOW"; then
            echo ""
            echo -e "  ${C_YELLOW}⚠️ UFW firewall is blocking port 80/tcp.${C_RESET}"
            echo -e "  ${C_GRAY}Let's Encrypt needs port 80/tcp open briefly (~5-15s) to verify this node.${C_RESET}"
            echo -e "  ${C_GRAY}Port 80/tcp will be closed automatically right after verification.${C_RESET}"
            echo ""
            if [ ! -t 0 ] && ! (: </dev/tty) 2>/dev/null; then
                echo -e "  ${C_RED}⚠️ Non-interactive session: cannot prompt to open port 80/tcp.${C_RESET}\n"
                return 1
            fi
            local _ufw_reply=""
            read -r -p "  Temporarily open port 80/tcp in UFW? [y/N]: " _ufw_reply </dev/tty || _ufw_reply=""
            if [[ ! "$_ufw_reply" =~ ^[Yy]$ ]]; then
                echo -e "\n  ${C_GRAY}ℹ Port 80/tcp left closed. SSL issuance cancelled.${C_RESET}\n"
                return 1
            fi
            if _sudo ufw allow 80/tcp >/dev/null 2>&1; then
                _ufw_temp_80=1
            else
                echo -e "\n  ${C_RED}⚠️ Failed to open port 80/tcp in UFW.${C_RESET}\n"
                return 1
            fi
        fi
    fi

    _cert_cleanup_ufw() {
        if [ "${_ufw_temp_80:-0}" -eq 1 ]; then
            _sudo ufw delete allow 80/tcp >/dev/null 2>&1 || true
            _ufw_temp_80=0
            echo -e "  ${C_VIOLET}✔${C_RESET} ${C_GRAY}Port 80/tcp closed in UFW.${C_RESET}"
        fi
    }
    trap '_cert_cleanup_ufw' RETURN INT TERM HUP

    local cert_log _cert_rc=0
    cert_log="$(mktemp)"
    _run_certbot() {
        _sudo certbot certonly --standalone \
            --non-interactive \
            --agree-tos \
            --register-unsafely-without-email \
            -d "$domain" >"$cert_log" 2>&1
    }
    if command -v run_with_spinner &>/dev/null; then
        run_with_spinner "Requesting SSL certificate (${domain})" _run_certbot || _cert_rc=$?
    else
        echo -e "\n  ${C_GRAY}Requesting SSL certificate (${domain})...${C_RESET}"
        _run_certbot || _cert_rc=$?
    fi

    if [ "$_cert_rc" -eq 0 ]; then

        local le_dir="/etc/letsencrypt/live/$domain"
        _cert_install_pair "$le_dir/fullchain.pem" "$le_dir/privkey.pem"
        rm -f "$cert_log"

        _cert_cleanup_ufw
        trap - RETURN INT TERM HUP
        echo -e "  ${C_VIOLET}✔${C_RESET} SSL certificate issued: ${C_CYAN}https://${domain}:9009/${C_RESET}\n"
        return 0
    else
        _cert_cleanup_ufw
        trap - RETURN INT TERM HUP
        echo ""
        echo -e "  ${C_RED}⚠️ Failed to issue SSL certificate.${C_RESET}"
        echo ""
        if [ -s "$cert_log" ]; then
            grep -E "Detail:|Hint:|error|failed" "$cert_log" 2>/dev/null | head -n 4 | sed 's/^/    /'
        fi
        rm -f "$cert_log"
        echo ""
        return 1
    fi
}

# Certificate inspection status
cert_status() {
    echo ""
    echo -e "  ${C_BOLD}🛡️ ETERNA SSL Status${C_RESET}"
    echo ""

    local pub_ip active_dom
    pub_ip=$(cert_detect_ip || true)
    active_dom=$(cert_get_domain)
    if [ -n "$pub_ip" ]; then
        echo -e "    ${C_GRAY}Environment:${C_RESET}  ${C_GREEN}Public Node${C_RESET} (${pub_ip})"
        echo -e "    ${C_GRAY}Domain:${C_RESET}       ${C_BOLD}${active_dom}${C_RESET}"
    else
        echo -e "    ${C_GRAY}Environment:${C_RESET}  ${C_CYAN}Local / Private Network${C_RESET}"
        echo -e "    ${C_GRAY}Domain:${C_RESET}       ${C_BOLD}${active_dom}${C_RESET}"
    fi

    if cert_is_valid; then
        local expiry="Valid"
        if command -v openssl &>/dev/null; then
            expiry=$(openssl x509 -enddate -noout -in "$CERT_FILE" 2>/dev/null | cut -d= -f2)
        fi
        echo -e "    ${C_GRAY}Certificate:${C_RESET}  ${C_GREEN}Active${C_RESET} (${expiry})"
        echo -e "    ${C_GRAY}Paths:${C_RESET}        ~/.config/eterna/ssl/"
    else
        echo -e "    ${C_GRAY}Certificate:${C_RESET}  ${C_GRAY}None (HTTP mode)${C_RESET}"
        if [ -n "$pub_ip" ]; then
            echo -e "    ${C_GRAY}Action:${C_RESET}       Run ${C_BOLD}eterna cert issue${C_RESET} or ${C_BOLD}eterna cert use <cert> <key>${C_RESET}"
        else
            echo -e "    ${C_GRAY}Note:${C_RESET}         PWA installs natively on localhost without SSL"
        fi
    fi
    echo ""
}

# CLI dispatcher
case "$1" in
    issue)
        cert_issue "$2"
        ;;
    use)
        cert_use "$2" "$3"
        ;;
    import-host)
        cert_import_host "$2"
        ;;
    status)
        cert_status
        ;;
    detect-ip)
        cert_detect_ip
        ;;
    get-domain)
        cert_get_domain
        ;;
    is-valid)
        cert_is_valid && exit 0 || exit 1
        ;;
    *)
        if [ -n "$1" ]; then
            echo -e "\n  ${C_RED}⚠️ Unknown cert command: $1.${C_RESET} Usage: eterna cert [status|issue|use]\n"
            exit 1
        fi
        ;;
esac

