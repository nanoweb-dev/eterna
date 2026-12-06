#!/bin/bash
# i-menu: direct
# Micro text editor — direct launch

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

_reset_tty() {
  [ -t 0 ] && stty sane iutf8 2>/dev/null || true
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '_reset_tty' SIGINT
trap '' SIGTSTP

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Configure micro settings & keybindings:
MICRO_CONFIG_DIR="$HOME/.config/micro"
MICRO_SETTINGS="$MICRO_CONFIG_DIR/settings.json"
MICRO_BINDINGS="$MICRO_CONFIG_DIR/bindings.json"
mkdir -p "$MICRO_CONFIG_DIR"

if [ -d "$SCRIPT_DIR/syntax" ]; then
  mkdir -p "$MICRO_CONFIG_DIR/syntax"
  cp -u "$SCRIPT_DIR/syntax/"*.yaml "$MICRO_CONFIG_DIR/syntax/" 2>/dev/null || true
fi

python3 -c "
import json
sp = '$MICRO_SETTINGS'
try:
    with open(sp) as f: sd = json.load(f)
except Exception: sd = {}
changed = False
defaults = {
    'colorscheme': 'monokai',
    'truecolor': 'on',
    'tabsize': 4,
    'mouse': True,
    'keymenu': True,
    'filemanager.openonstart': False
}
for k, v in defaults.items():
    if k not in sd:
        sd[k] = v
        changed = True
if changed:
    with open(sp, 'w') as f: json.dump(sd, f, indent=4)
" 2>/dev/null || true

if [ -f "$MICRO_BINDINGS" ]; then
  python3 -c "
import json
p = '$MICRO_BINDINGS'
try:
    with open(p) as f: d = json.load(f)
except Exception: d = {}
changed = False
if d.get('Ctrl-q') != 'Quit': d['Ctrl-q'] = 'Quit'; changed = True
if d.get('Ctrl-d') in (None, 'None'): d['Ctrl-d'] = 'DuplicateLine'; changed = True
if changed:
    with open(p, 'w') as f: json.dump(d, f, indent=4)
" 2>/dev/null || true
else
  echo '{"Ctrl-q": "Quit", "Ctrl-d": "DuplicateLine"}' > "$MICRO_BINDINGS"
fi

while true; do
  _reset_tty
  cd ~
  clear
  \micro
  _reset_tty
  sleep 0.2
done
