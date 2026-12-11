# ETERNA Shell Environment Integration (~/.bashrc)
# Sourced on interactive shell startup to integrate host commands with ETERNA tmux panels.
# Redirects direct invocations of micro, btop, and nnn directly to their active tmux panes.

# Prepend ~/.local/bin so bundled binaries (e.g. tmux) override older host packages
if [ -d "$HOME/.local/bin" ]; then
  case ":$PATH:" in
    "$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
  esac
fi

# Prevent accidental Ctrl+D from exiting interactive shells and collapsing tmux layouts
set -o ignoreeof 2>/dev/null || true
export IGNOREEOF=1000

# Default editor wrapper for tmux pane synchronization
unset VISUAL
export EDITOR=~/.config/eterna/stack/core/wrappers/micro_wrapper.sh

# Match web panel TrueColor palette for shell prompt inside ETERNA tmux sessions only
if [ -n "${TMUX:-}" ] && [ -n "${PS1:-}" ]; then
  PS1='\[\033[1;38;2;35;209;139m\]\u@\h\[\033[0m\]:\[\033[1;38;2;59;142;234m\]\w\[\033[0m\]\$ '
fi

# Terminal pager defaults (only set PAGER=bat when installed)
if command -v bat >/dev/null 2>&1; then
  export PAGER=bat
elif command -v batcat >/dev/null 2>&1; then
  export PAGER=batcat
fi
export BAT_THEME="Monokai Extended"

# Core navigation aliases (Debian/Ubuntu fdfind fallback without shadowing vendor fd)
alias ll='ls -lha --color=auto'
if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
  alias fd='fdfind'
fi

# Zoxide smart directory jumper integration
if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init bash)"
fi

# ETERNA Interceptor Wrappers: redirect commands to target tmux panes
alias micro="~/.config/eterna/stack/core/wrappers/micro_wrapper.sh"
alias btop="~/.config/eterna/stack/core/wrappers/btop_wrapper.sh"
alias nnn="~/.config/eterna/stack/core/wrappers/nnn_wrapper.sh"

# ETERNA Interactive Menu & Frame Control
menu() {
  if [ -n "${ETERNA_FRAME_SCRIPT:-}" ] && [ -f "$ETERNA_FRAME_SCRIPT" ]; then
    exec bash "$ETERNA_FRAME_SCRIPT"
  elif [ "${ETERNA_STARTUP_LOOP:-0}" = "1" ] || [ "${ETERNA_FRAME_RELOADABLE:-0}" = "1" ] || grep -qE "launch\.sh" "/proc/$PPID/cmdline" 2>/dev/null; then
    exit
  else
    local _w_script="$HOME/.config/eterna/stack/core/wrappers/startup_wrapper.sh"
    if [ -x "$_w_script" ]; then
      "$_w_script" "$@"
    else
      local _s_script="$HOME/.config/eterna/stack/core/tabs/01-terminal/01-bash/launch.sh"
      [ -f "$_s_script" ] && bash "$_s_script" "$@"
    fi
  fi
}
alias reload='menu'
alias restart='menu'
alias ui='menu'
