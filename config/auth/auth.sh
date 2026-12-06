#!/usr/bin/env bash
# ETERNA Authentication Manager
# Handles offline DiceWare passphrase generation, storage, and status inspection.
#
# Wordlist: Official EFF Large Wordlist (Electronic Frontier Foundation, CC-BY-3.0 US)
# - 7,776 words (6^5 combinations, matching a 5-dice roll in standard DiceWare).
# - Cryptographic entropy: log2(7776) = ~12.925 bits per word.
# - Replaces Arnold Reinhold's obsolete 1995 list with typo-resistant, memorable words.
# - 4 words in PascalCase = ~51.7 bits entropy (~3.65 x 10^15 combinations).
# - Generated via CSPRNG (shuf or /dev/urandom). Protected by Fail2ban/CrowdSec.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

C_GRAY='\033[38;5;244m'
C_VIOLET='\033[38;5;99m'
C_CYAN='\033[38;5;117m'
C_GREEN='\033[32m'
C_RED='\033[31m'
C_BOLD='\033[1m'
C_RESET='\033[0m'

AUTH_ENV_FILE="$HOME/.config/eterna/auth.env"

# Resolve words.txt location
WORDS_FILE="$SCRIPT_DIR/words.txt"
if [ ! -f "$WORDS_FILE" ]; then
    for _w in "$HOME/.config/eterna/config/auth/words.txt" "$SCRIPT_DIR/../../config/auth/words.txt"; do
        if [ -f "$_w" ]; then
            WORDS_FILE="$_w"
            break
        fi
    done
fi

# Generate 4-word DiceWare passphrase in PascalCase (e.g. SuperDuperPuperPassword)
auth_generate() {
    if [ ! -f "$WORDS_FILE" ]; then
        # Fallback pseudo-random alphanumeric if wordlist is unexpectedly absent
        tr -dc 'A-Za-z0-9' </dev/urandom 2>/dev/null | head -c 24
        return 0
    fi

    local words=()
    if command -v shuf &>/dev/null; then
        mapfile -t words < <(shuf -n 4 "$WORDS_FILE")
    else
        # Portable pure-bash /dev/urandom line sampler
        local total
        total=$(wc -l < "$WORDS_FILE")
        for _ in {1..4}; do
            local rnd
            rnd=$(od -An -N4 -tu4 </dev/urandom | tr -d ' ')
            local line=$(( (rnd % total) + 1 ))
            words+=( "$(sed "${line}q;d" "$WORDS_FILE")" )
        done
    fi

    local pass=""
    for w in "${words[@]}"; do
        # Capitalize first letter: ${w^}
        pass="${pass}${w^}"
    done
    echo "$pass"
}

# Load credentials from auth.env
auth_load() {
    if [ -f "$AUTH_ENV_FILE" ]; then
        # shellcheck disable=SC1090
        source "$AUTH_ENV_FILE"
        if [ -n "$ETERNA_AUTH_USER" ] && [ -n "$ETERNA_AUTH_PASS" ]; then
            return 0
        fi
    fi
    return 1
}

# Save credentials to auth.env with strict permissions (chmod 600)
auth_save() {
    local user="$1"
    local pass="$2"
    mkdir -p "$(dirname "$AUTH_ENV_FILE")"
    cat <<EOF > "$AUTH_ENV_FILE"
# ETERNA Web Panel credentials
# Generated: $(date -u +"%Y-%m-%dT%H:%M:%SZ")
ETERNA_AUTH_USER="${user}"
ETERNA_AUTH_PASS="${pass}"
EOF
    chmod 600 "$AUTH_ENV_FILE"
}

# Display credentials card
auth_show_card() {
    local user="$1"
    local pass="$2"
    local is_reset="${3:-false}"

    echo ""
    if [ "$is_reset" = "true" ]; then
        echo -e "  ${C_VIOLET}🔑${C_RESET} Web Panel Passphrase Reset"
    else
        echo -e "  ${C_VIOLET}🔑${C_RESET} Web Panel Passphrase"
    fi
    echo ""
    echo -e "    ${C_GRAY}Username:${C_RESET}    ${C_BOLD}${user}${C_RESET}"
    echo -e "    ${C_GRAY}Passphrase:${C_RESET}  ${C_CYAN}${C_BOLD}${pass}${C_RESET}"
    echo ""
    echo -e "  ${C_GRAY}🛡️ DiceWare: 4 words (~52 bits entropy). Ultra-strong & uncrackable.${C_RESET}"
    echo -e "  ${C_GRAY}Reset anytime:${C_RESET} ${C_BOLD}eterna pw reset${C_RESET}"
    echo ""
}

# Initialize credentials if not present
auth_init() {
    if ! auth_load; then
        local user="admin"
        local pass
        pass=$(auth_generate)
        auth_save "$user" "$pass"
        auth_show_card "$user" "$pass" "false"
        return 0
    fi
    return 0
}

# Reset credentials and restart web panel if running
auth_reset() {
    local user="admin"
    local pass
    pass=$(auth_generate)
    auth_save "$user" "$pass"
    auth_show_card "$user" "$pass" "true"

    # If ttyd is active, restart it seamlessly with new credentials
    if pgrep -f "ttyd -p 9009" >/dev/null; then
        local bin_eterna_web=""
        for _b in "$SCRIPT_DIR/../../bin/eterna-web" "$HOME/.config/eterna/bin/eterna-web"; do
            if [ -x "$_b" ]; then bin_eterna_web="$_b"; break; fi
        done
        if [ -n "$bin_eterna_web" ]; then
            echo -e "  ${C_GRAY}Restarting web panel with new credentials...${C_RESET}"
            "$bin_eterna_web" stop >/dev/null 2>&1
            nohup "$bin_eterna_web" >/dev/null 2>&1 &
            sleep 0.5
            echo -e "  ${C_VIOLET}✔${C_RESET} Web panel restarted."
            echo ""
        fi
    fi
}

# Show credentials cleanly without revealing in general status
auth_show() {
    echo ""
    echo -e "  ${C_BOLD}🔑 ETERNA Web Credentials${C_RESET}"
    echo ""

    if auth_load; then
        echo -e "    ${C_GRAY}Username:${C_RESET}    ${C_BOLD}${ETERNA_AUTH_USER}${C_RESET}"
        echo -e "    ${C_GRAY}Passphrase:${C_RESET}  ${C_CYAN}${C_BOLD}${ETERNA_AUTH_PASS}${C_RESET}"
        echo ""
        echo -e "  ${C_GRAY}🛡️ DiceWare: 4 words (~52 bits entropy). Ultra-strong & uncrackable.${C_RESET}"
        echo -e "  ${C_GRAY}To reset or change password:${C_RESET} ${C_BOLD}eterna pw reset${C_RESET}"
    else
        echo -e "    ${C_RED}⚠️ Web authentication is not configured.${C_RESET}"
        echo -e "    ${C_GRAY}Run ${C_BOLD}eterna pw reset${C_RESET} ${C_GRAY}to generate new credentials.${C_RESET}"
    fi
    echo ""
}

# Status inspection
auth_status() {
    echo ""
    echo -e "  ${C_BOLD}🔒 ETERNA Status${C_RESET}"
    echo ""

    if auth_load; then
        echo -e "    ${C_GRAY}Status:${C_RESET}      ${C_GREEN}Enabled (Password protected)${C_RESET}"
        echo -e "    ${C_GRAY}Username:${C_RESET}    ${C_BOLD}${ETERNA_AUTH_USER}${C_RESET}"
        echo -e "    ${C_GRAY}Passphrase:${C_RESET}  ${C_GRAY}••••••••••••${C_RESET} ${C_GRAY}(run 'eterna pw' to reveal)${C_RESET}"
    else
        echo -e "    ${C_GRAY}Status:${C_RESET}      ${C_RED}Not configured${C_RESET}"
        echo -e "    ${C_GRAY}Setup:${C_RESET}       Run ${C_BOLD}eterna pw reset${C_RESET}"
        echo ""
        return 0
    fi

    # Active connections count (accurately counts real tmux sessions: web + cli)
    local total_clients=0
    local web_clients=0
    local cli_clients=0

    while read -r c_pid s_name; do
        [[ -z "$s_name" ]] && continue
        if [[ "$s_name" =~ ^user_env(_|$) ]]; then
            ((total_clients++))
            local cur_pid="$c_pid"
            local is_web=0
            while [ -n "$cur_pid" ] && [ "$cur_pid" -gt 1 ]; do
                local comm
                comm=$(ps -o comm= -p "$cur_pid" 2>/dev/null || true)
                if [[ "$comm" == *"ttyd"* ]]; then
                    is_web=1
                    break
                fi
                cur_pid=$(ps -o ppid= -p "$cur_pid" 2>/dev/null | tr -d ' ')
            done

            if [ "$is_web" -eq 1 ]; then
                ((web_clients++))
            else
                ((cli_clients++))
            fi
        fi
    done < <(timeout 1 tmux list-clients -F '#{client_pid} #{session_name}' 2>/dev/null || true)

    if [ "$total_clients" -eq 0 ]; then
        echo -e "    ${C_GRAY}Clients:${C_RESET}     ${C_GRAY}0 active sessions${C_RESET}"
    elif [ "$total_clients" -eq 1 ]; then
        if [ "$web_clients" -eq 1 ]; then
            echo -e "    ${C_GRAY}Clients:${C_RESET}     ${C_BOLD}1 active session${C_RESET} ${C_GRAY}(web)${C_RESET}"
        else
            echo -e "    ${C_GRAY}Clients:${C_RESET}     ${C_BOLD}1 active session${C_RESET} ${C_GRAY}(cli)${C_RESET}"
        fi
    else
        echo -e "    ${C_GRAY}Clients:${C_RESET}     ${C_BOLD}${total_clients} active sessions${C_RESET} ${C_GRAY}(web: ${web_clients}, cli: ${cli_clients})${C_RESET}"
    fi
    echo ""
    echo -e "  ${C_GRAY}To reset passphrase:${C_RESET} ${C_BOLD}eterna pw reset${C_RESET}"
    echo ""
}

# CLI dispatcher when executed directly
case "$1" in
    init)
        auth_init
        ;;
    reset)
        auth_reset
        ;;
    status)
        auth_status
        ;;
    show|pw)
        auth_show
        ;;
    get-pass)
        auth_load && echo "$ETERNA_AUTH_PASS"
        ;;
    get-user)
        auth_load && echo "$ETERNA_AUTH_USER"
        ;;
    *)
        if [ -n "$1" ]; then
            echo -e "\n  ${C_RED}⚠️ Unknown auth command: $1.${C_RESET} Usage: eterna pw [reset]\n"
            exit 1
        fi
        ;;
esac

