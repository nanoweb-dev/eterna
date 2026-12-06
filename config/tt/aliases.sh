# ETERNA typing trainer wrappers and aliases.
# Sourced from ~/.bashrc (and ~/.zshrc) by config/tt/install.sh.
# Dictionaries live in ~/.config/eterna/config/tt/<lang>.txt (top-1000 frequency words).

# Clear any legacy aliases before defining wrapper functions
unalias tt tt-en tt-ru tt-es tt-de tt-pt tt-zen tt-time tt-hard tt-stat tt-s 2>/dev/null || true

_eterna_tt() {
    local lang="${1:-en}"
    shift 2>/dev/null || true
    local mode="${1:-zen}"
    local data_dir="$HOME/.config/eterna/config/tt"
    local stats="$data_dir/stats.csv"
    local dict="$data_dir/${lang}.txt"
    local base_opts=(-bold -blockcursor -w 55 -csv)

    mkdir -p "$data_dir"

    case "$mode" in
        -z|zen|z|"")
            if [ -f "$dict" ]; then
                shuf -n 50 "$dict" | command tt -n 50 "${base_opts[@]}" >> "$stats"
            else
                command tt -n 50 "${base_opts[@]}" >> "$stats"
            fi
            ;;
        -t|time|t)
            if [ -f "$dict" ]; then
                shuf -n 100 "$dict" | command tt -t 30 -showwpm "${base_opts[@]}" >> "$stats"
            else
                command tt -t 30 -showwpm "${base_opts[@]}" >> "$stats"
            fi
            ;;
        -h|hard|hardcore)
            if [ -f "$dict" ]; then
                shuf -n 80 "$dict" | command tt -n 80 -t 45 -noskip -nobackspace -highlight1 -showwpm "${base_opts[@]}" >> "$stats"
            else
                command tt -n 80 -t 45 -noskip -nobackspace -highlight1 -showwpm "${base_opts[@]}" >> "$stats"
            fi
            ;;
        -s|stat|stats|s)
            tt-stat
            ;;
        --help|help)
            echo "ETERNA Typing Trainer (tt)"
            echo ""
            echo "Usage:"
            echo "  tt [mode]           English practice (default)"
            echo "  tt-ru [mode]        Russian practice"
            echo "  tt-es|de|pt [mode]  Other languages"
            echo ""
            echo "Modes (from easy to hardcore):"
            echo "  (none) | -z | zen   Zen mode (untimed, 50 words, calm)"
            echo "  -t | time           30-second speed sprint (live WPM)"
            echo "  -h | hard           Hardcore marathon (80 words in 45s, no Backspace)"
            echo ""
            echo "Statistics:"
            echo "  tt stat | tt -s     View recent typing records & WPM"
            ;;
        *)
            echo "Unknown mode: '$mode'"
            echo "Available modes: -z (zen), -t (time), -h (hard), -s (stat)"
            echo "Run 'tt --help' for details."
            return 1
            ;;
    esac
}

tt() { _eterna_tt en "$@"; }
tt-en() { _eterna_tt en "$@"; }
tt-ru() { _eterna_tt ru "$@"; }
tt-es() { _eterna_tt es "$@"; }
tt-de() { _eterna_tt de "$@"; }
tt-pt() { _eterna_tt pt "$@"; }

alias tt-zen='tt -z'
alias tt-time='tt -t'
alias tt-hard='tt -h'
alias tt-s='tt -s'

tt-stat() {
    local stats="$HOME/.config/eterna/config/tt/stats.csv"
    if [ ! -s "$stats" ]; then
        echo "No typing test statistics recorded yet."
        echo "Run 'tt' or 'tt-ru' to complete your first test!"
        return 0
    fi
    awk -F, 'BEGIN {printf "%-17s %-5s %-16s %-9s\n", "DATE", "WPM", "PROGRESS", "ACCURACY"} /^test,/ {w = int($2); bars = int(w / 5); if (w > 0 && bars == 0) bars = 1; if (bars > 15) bars = 15; bar_str = ""; for (i = 0; i < bars; i++) bar_str = bar_str "█"; printf "%-17s %-5d %-16s %-9s\n", strftime("%Y-%m-%d %H:%M", $5), w, bar_str, $4 "%"}' "$stats" 2>/dev/null | {
        read -r header
        echo "$header"
        tail -n 10
    }
}
