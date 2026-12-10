#!/bin/bash
# on-attach.sh — Core Stack
# Runs on client-attached and client-resized tmux hooks.
# Forces correct pane proportions (top 60% / bottom 40%) for split tabs.

SESSION="user_env"
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"

# Re-apply terminal background on attach/resize after tmux enters alternate screen
_bg=$(tmux show-options -gv window-style 2>/dev/null | sed -n 's/.*bg=\([^,]*\).*/\1/p')
_bg="${_bg:-#1e1e1e}"
for _tty in $(tmux list-clients -F '#{client_tty}' 2>/dev/null); do
  [ -w "$_tty" ] && printf '\033]11;%s\033\\' "$_bg" > "$_tty" 2>/dev/null || true
done

# 60/40 tab layouts (panel indexes after REORDER):
# Home (1), Disk (2), Network (5)
for WIN in 1 2 5; do
  tmux resize-pane -t "${SESSION}:${WIN}.0" -y 60% 2>/dev/null || true
done
