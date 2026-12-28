#!/bin/bash

# Copyright (c) 2026 Mikhail Kriya (nanoweb-dev) <nanoweb.dev@proton.me>
# SPDX-License-Identifier: LicenseRef-ETERNA
# See LICENSE.md in the project root for full license terms.

# CRITICAL: All 'split-window' and 'select-pane' calls must pass '-t $SESSION'.
# Sourced during hot reload under $TMUX; omitting -t applies splits to the active pane.

# setup.sh — Core Stack session builder
# Sourced by bin/eterna after environment and locale resolution.

# Guard: never run directly
if [ -z "$SESSION" ] || [ -z "$STACK_DIR" ]; then
  echo -e "\n  \033[31m⚠️ setup.sh must be sourced from bin/eterna, not run directly.\033[0m"
  echo -e "  \033[38;5;244mUse: eterna\033[0m\n"
  exit 1
fi

# Load user theme (TMUX colors, TUI palette, THEME_MD_FILE)
_SETTINGS_FILE="$BASE_DIR/config/settings.sh"
[ -f "$_SETTINGS_FILE" ] && source "$_SETTINGS_FILE"
_THEME="${THEME:-default}"
_THEME_FILE="$BASE_DIR/config/themes/${_THEME}/theme.sh"
# Fall back to default theme when configured theme does not exist
[ -f "$_THEME_FILE" ] || _THEME_FILE="$BASE_DIR/config/themes/default/theme.sh"
[ -f "$_THEME_FILE" ] && source "$_THEME_FILE"
_MD_THEME="$BASE_DIR/${THEME_MD_FILE:-config/themes/default/markdown/default.json}"

# Helper: set pane title and launch frame content
_launch_frame() {
  local FRAME_DIR="$1"
  local PANE_TITLE="$2"

  tmux set-option -p -t $SESSION @custom_pane_title "$PANE_TITLE"

  if [ -f "$FRAME_DIR/launch.sh" ]; then
    tmux send-keys -t $SESSION "cd ~; clear; while true; do bash $FRAME_DIR/launch.sh \"$LANG_DIR\" \"$BASE_DIR\"; sleep 0.5; done" C-m
  elif [ -f "$FRAME_DIR/$LANG_DIR/content.md" ]; then
    tmux send-keys -t $SESSION "cd ~; bash -c 'trap \"\" SIGINT SIGQUIT SIGTSTP; while true; do clear; export PAGER=less LESS=\"-r -+F -~\"; glow -s \"$_MD_THEME\" -w 75 -p \"$FRAME_DIR/$LANG_DIR/content.md\"; sleep 0.1; done'" C-m
  elif [ -f "$FRAME_DIR/$LANG_DIR/content.txt" ]; then
    tmux send-keys -t $SESSION "cd ~; while true; do clear; cat \"$FRAME_DIR/$LANG_DIR/content.txt\"; read -r; done" C-m
  else
    tmux send-keys -t $SESSION "cd ~; while true; do clear; sleep 1; done" C-m
  fi
}

# Helper: pane title lookup
_pane_title() {
  local KEY="$1"
  echo "${PANE_TITLES[$KEY]:-  $KEY }"
}

# Helper: tab name lookup
_tab_name() {
  local KEY="$1"
  echo "${TAB_NAMES[$KEY]:-$KEY}"
}

TAB="$STACK_DIR/tabs"
W_KILL_PROMPT="${W_KILL_PROMPT:-Close ETERNA? (y/n)}"

# Global tmux options (set once per session)
tmux set-option -g default-terminal "tmux-256color"
tmux set-option -ag terminal-overrides ",xterm-256color:Tc,xterm*:Tc,xterm*:rep@"
tmux set-option -s -a terminal-features '*:!ccolour' 2>/dev/null || true
# Match web panel background (#1e1e1e) instead of host terminal default
tmux set-option -g window-style "bg=${TMUX_WINDOW_BG:-#1e1e1e},fg=${TMUX_WINDOW_FG:-#d4d4d4}"
tmux set-option -g window-active-style "bg=${TMUX_WINDOW_BG:-#1e1e1e},fg=${TMUX_WINDOW_FG:-#d4d4d4}"
# True-color passthrough for hex window styles
if ! tmux show-options -s terminal-features 2>/dev/null | grep -qF '*:RGB'; then
  tmux set-option -s -a terminal-features '*:RGB' 2>/dev/null || true
fi
# Passthrough disabled for security; hardened chafa preview is used
tmux set-option -g allow-passthrough off 2>/dev/null || true
# Suppress terminal bells (e.g. readline C-u in nnn-sync) so host OS does not beep
tmux set-option -g bell-action none
tmux set-option -g visual-bell off
tmux set-option -g mouse on
# Vi mode includes cursor character natively (lastex = ex + 1)
tmux set-option -g mode-keys vi
# LMB in NNN file list: first click on unfocused NNN only activates focus;
# click on already-focused NNN opens highlighted (>), 2nd click opens hovered item cleanly via SecondClick1Pane;
# header (tabs/path, y<2) and footer (filter/status, y>=h-2) clicks always pass through to NNN.
_NNN_ACTIVE="#{&&:#{m:*NNN*,#{@custom_pane_title}},#{&&:#{!:#{pane_in_mode}},#{==:#{cursor_flag},0}}}"
_NNN_BARS="#{||:#{e|<:#{mouse_y},2},#{e|>=:#{mouse_y},#{e|-:#{pane_height},2}}}"
_YAZI_ACTIVE="#{&&:#{m:*YAZI*,#{@custom_pane_title}},#{&&:#{!:#{pane_in_mode}},#{&&:#{==:#{alternate_on},1},#{==:#{cursor_flag},0}}}}"
_YAZI_BARS="#{||:#{e|<:#{mouse_y},1},#{e|>=:#{mouse_y},#{e|-:#{pane_height},1}}}"
_YAZI_MID="#{&&:#{e|>=:#{mouse_x},#{e|/:#{pane_width},8}},#{&&:#{e|<:#{mouse_x},#{e|/:#{pane_width},2}},#{!:${_YAZI_BARS}}}}"
tmux bind-key -n MouseDown1Pane "run-shell -b \"$STACK_DIR/scripts/nnn-open.sh '#{pane_id}' 'LMB' '#{mouse_y}' '#{pane_active}'\" ; if-shell -F -t = \"#{&&:${_YAZI_ACTIVE},${_YAZI_MID}}\" \"run-shell -b \\\"$STACK_DIR/scripts/yazi-click.sh '#{pane_id}' 'lmb' '#{pane_active}'\\\"\" ; select-pane -t = ; if-shell -F -t = \"#{&&:#{||:#{!:${_NNN_ACTIVE}},${_NNN_BARS}},#{||:#{!:${_YAZI_ACTIVE}},#{!:${_YAZI_MID}}}}\" \"if-shell -F -t = \\\"#{mouse_any_flag}\\\" \\\"send -M\\\"\""
tmux bind-key -n SecondClick1Pane "if-shell -F -t = \"${_NNN_ACTIVE}\" \"run-shell \\\"rm -f /tmp/nnn-lmb-pending\\\" ; if-shell -F -t = \\\"${_NNN_BARS}\\\" \\\"if-shell -F -t = \\\\\\\"#{mouse_any_flag}\\\\\\\" \\\\\\\"send -M\\\\\\\"\\\" \\\"select-pane -t = ; run-shell \\\\\\\"$STACK_DIR/scripts/smart-click.sh '#{pane_id}' '#{mouse_x}' '#{mouse_y}'\\\\\\\"\\\"\" \"if-shell -F -t = \\\"#{&&:${_YAZI_ACTIVE},${_YAZI_MID}}\\\" \\\"send -M ; run-shell -b \\\\\\\"$STACK_DIR/scripts/yazi-click.sh '#{pane_id}' 'dbl'\\\\\\\"\\\" \\\"if-shell -F -t = \\\\\\\"#{mouse_any_flag}\\\\\\\" \\\\\\\"send -M\\\\\\\"\\\"\""
tmux bind-key -n MouseDrag1Pane "if-shell -F -t = \"#{m:*NNN*,#{@custom_pane_title}}\" \"run-shell \\\"rm -f /tmp/nnn-lmb-pending\\\"\" ; if-shell -F -t = \"#{m:*YAZI*,#{@custom_pane_title}}\" \"run-shell \\\"rm -f /tmp/yazi-lmb-pending\\\"\" ; if -F '#{mouse_any_flag}' 'send -M' 'copy-mode -M'"
tmux bind-key -n DoubleClick1Pane "if-shell -F -t = \"#{&&:#{!:${_NNN_ACTIVE}},#{!:#{&&:${_YAZI_ACTIVE},${_YAZI_MID}}}}\" \"select-pane -t = ; run-shell \\\"$STACK_DIR/scripts/smart-click.sh '#{pane_id}' '#{mouse_x}' '#{mouse_y}'\\\"\""
# Right-click: parent directory in NNN/YAZI listing mode, clipboard paste elsewhere (or in prompts)
tmux bind-key -n MouseDown3Pane "select-pane -t = ; if-shell -F -t = \"${_NNN_ACTIVE}\" \"run-shell \\\"$STACK_DIR/scripts/nnn-open.sh '#{pane_id}' 'Back'\\\"\" \"if-shell -F -t = \\\"${_YAZI_ACTIVE}\\\" \\\"send-keys Left\\\" \\\"run-shell \\\\\\\"$STACK_DIR/scripts/auto-copy.sh paste '#{pane_id}'\\\\\\\"\\\"\""
for _ev in SecondClick3Pane TripleClick3Pane; do
  tmux bind-key -n "$_ev" "if-shell -F -t = \"${_NNN_ACTIVE}\" \"run-shell \\\"$STACK_DIR/scripts/nnn-open.sh '#{pane_id}' 'Back'\\\"\" \"if-shell -F -t = \\\"${_YAZI_ACTIVE}\\\" \\\"send-keys Left\\\"\""
done
# Middle-click (scroll press): open currently selected (>) item in NNN, or focus pane cleanly
tmux bind-key -n MouseDown2Pane "select-pane -t = ; if-shell -F -t = \"#{&&:#{m:*NNN*,#{@custom_pane_title}},#{&&:#{!:#{pane_in_mode}},#{==:#{cursor_flag},0}}}\" \"run-shell \\\"$STACK_DIR/scripts/nnn-open.sh '#{pane_id}' 'Enter'\\\"\""
for _ev in DoubleClick2Pane SecondClick2Pane TripleClick2Pane MouseUp2Pane; do
  tmux bind-key -n "$_ev" "if-shell -F -t = \"#{&&:#{m:*NNN*,#{@custom_pane_title}},#{&&:#{!:#{pane_in_mode}},#{==:#{cursor_flag},0}}}\" \"run-shell \\\"$STACK_DIR/scripts/nnn-open.sh '#{pane_id}' 'Enter'\\\"\""
done
tmux bind-key -n WheelUpPane "select-pane -t = ; if-shell -F -t = \"#{||:#{pane_in_mode},#{mouse_any_flag}}\" \"send-keys -M\" \"if-shell -F -t = \\\"#{alternate_on}\\\" \\\"send-keys -N 3 Up\\\" \\\"copy-mode -e\\\"\""
tmux bind-key -n WheelDownPane "select-pane -t = ; if-shell -F -t = \"#{||:#{pane_in_mode},#{mouse_any_flag}}\" \"send-keys -M\" \"if-shell -F -t = \\\"#{alternate_on}\\\" \\\"send-keys -N 3 Down\\\"\""

# Auto-copy on selection release; closes copy-mode immediately
tmux bind-key -T copy-mode-vi MouseDragEnd1Pane send-keys -X copy-pipe-and-cancel "$STACK_DIR/scripts/auto-copy.sh '#{pane_id}' '#{mouse_x}' '#{mouse_y}' '#{client_name}'"
tmux bind-key -T copy-mode MouseDragEnd1Pane send-keys -X copy-pipe-and-cancel "$STACK_DIR/scripts/auto-copy.sh '#{pane_id}' '#{mouse_x}' '#{mouse_y}' '#{client_name}'"
tmux bind-key -T copy-mode-vi MouseDragEnd1Border send-keys -X copy-pipe-and-cancel "$STACK_DIR/scripts/auto-copy.sh '#{pane_id}' '#{mouse_x}' '#{mouse_y}' '#{client_name}'"
tmux bind-key -T copy-mode MouseDragEnd1Border send-keys -X copy-pipe-and-cancel "$STACK_DIR/scripts/auto-copy.sh '#{pane_id}' '#{mouse_x}' '#{mouse_y}' '#{client_name}'"

# MouseDown1Pane cancels copy-mode to prevent stuck search prompt
tmux bind-key -T copy-mode-vi MouseDown1Pane "select-pane ; send-keys -X cancel"
tmux bind-key -T copy-mode MouseDown1Pane "select-pane ; send-keys -X cancel"
tmux bind-key -T copy-mode-vi MouseDown2Pane "select-pane ; send-keys -X cancel"
tmux bind-key -T copy-mode MouseDown2Pane "select-pane ; send-keys -X cancel"
tmux bind-key -T copy-mode-vi MouseUp1Pane send-keys -X cancel
tmux bind-key -T copy-mode MouseUp1Pane send-keys -X cancel
# GUARD: Cancel copy-mode search and forward slash directly to pane
tmux bind-key -T copy-mode-vi / "send-keys -X cancel ; send-keys /"
tmux bind-key -T copy-mode / "send-keys -X cancel ; send-keys /"
tmux set-option -s escape-time 0
tmux bind-key -n Escape if-shell -F "#{&&:#{window_zoomed_flag},#{!=:#{@is_dot},1}}" "resize-pane -Z" "send-keys Escape"
# GUARD: Block Ctrl+D only at bare shell prompts (allow DuplicateLine/etc. in fullscreen TUIs)
tmux bind-key -n C-d if-shell -F '#{&&:#{m:*sh*,#{pane_current_command}},#{!:#{alternate_on}}}' '' 'send-keys C-d'
# WORKAROUND: Upstream nnn blocks NNN_OPENER on 0-byte files; route Enter/Right through $EDITOR
tmux bind-key -n Enter if-shell -F '#{&&:#{m:*NNN*,#{@custom_pane_title}},#{!:#{pane_in_mode}}}' "run-shell \"$STACK_DIR/scripts/nnn-open.sh '#{pane_id}' 'Enter'\"" "send-keys Enter"
tmux bind-key -n KPEnter if-shell -F '#{&&:#{m:*NNN*,#{@custom_pane_title}},#{!:#{pane_in_mode}}}' "run-shell \"$STACK_DIR/scripts/nnn-open.sh '#{pane_id}' 'KPEnter'\"" "send-keys KPEnter"
tmux bind-key -n Right if-shell -F '#{&&:#{m:*NNN*,#{@custom_pane_title}},#{!:#{pane_in_mode}}}' "run-shell \"$STACK_DIR/scripts/nnn-open.sh '#{pane_id}' 'Right'\"" "send-keys Right"
# Map 'r' in NNN listing mode to single-item inline rename (C-r) instead of batch-rename temp file
tmux bind-key -n r if-shell -F '#{&&:#{m:*NNN*,#{@custom_pane_title}},#{&&:#{!:#{pane_in_mode}},#{==:#{cursor_flag},0}}}' "send-keys C-r" "send-keys r"
tmux set-option -g message-style "bg=${TMUX_MESSAGE_BG:-red},fg=${TMUX_MESSAGE_FG:-white},fill=${TMUX_MESSAGE_BG:-red}"
# GUARD: Differentiate C-x between Web (silent kill for reconnect) and CLI (y/n confirmation prompt)
tmux bind-key -n C-x if-shell -F '#{==:#{@is_web},1}' 'kill-session' "confirm-before -p '$W_KILL_PROMPT' kill-session"
# Tab & pane navigation shortcuts without prefix
tmux bind-key -n S-Left previous-window
tmux bind-key -n S-Right next-window
tmux bind-key -n S-Up choose-tree -Zw
tmux bind-key -n S-Down choose-tree -Zw
tmux bind-key -n BTab select-pane -t :.+
tmux bind-key -n M-WheelUpPane previous-window
tmux bind-key -n M-WheelDownPane next-window
# WORKAROUND: cursor-style requires tmux >= 3.4; ignore on older distros (e.g. Ubuntu 22.04 tmux 3.2a).
tmux set-option -g cursor-style blinking-block 2>/dev/null || true
tmux set-option -g status-left " "
tmux set-option -g status-left-length 20
tmux set-option -g window-status-format "#{?@is_dot,, #W #[bg=${TMUX_STATUS_BG:-green}]#[fg=${TMUX_STATUS_FG:-black}] }"
tmux set-option -g window-status-current-format "#{?@is_dot,, #W #[bg=${TMUX_STATUS_BG:-green}]#[fg=${TMUX_STATUS_FG:-black}] }"
tmux set-option -g window-status-separator ""
tmux set-option -g window-status-current-style "bg=${TMUX_ACTIVE_WIN_BG:-black},fg=${TMUX_ACTIVE_WIN_FG:-green}"
tmux set-option -g status-style "bg=${TMUX_STATUS_BG:-green},fg=${TMUX_STATUS_FG:-black}"
tmux set-option -g @moon_color "#23D18B"
tmux set-option -g status-right-length 40
tmux set-option -g status-right "#[range=user|moon]#{?#{==:#{@raw_name},moon},#[bg=${TMUX_ACTIVE_WIN_BG:-black}],#[bg=#1d6e52]}#[fg=#{@moon_color}] ● #[norange]#[bg=${TMUX_STATUS_BG:-green},fg=${TMUX_STATUS_FG:-black}] %d %b %Y | %H:%M "
tmux bind-key -n MouseDown1Status if-shell -F "#{==:#{mouse_status_range},moon}" "select-window -t :Moon" "select-window -t ="
tmux bind-key -n MouseDown1StatusRight if-shell -F "#{==:#{mouse_status_range},moon}" "select-window -t :Moon" ""
tmux set-option -g pane-border-status top
tmux set-option -g pane-border-format " [ #{@custom_pane_title} ] "
tmux set-option -g pane-active-border-style "fg=${TMUX_ACTIVE_BORDER_FG:-green},bg=${TMUX_WINDOW_BG:-#1e1e1e}"
tmux set-option -g pane-border-style "fg=${TMUX_INACTIVE_BORDER_FG:-colour240},bg=${TMUX_WINDOW_BG:-#1e1e1e}"
tmux set-option -g allow-rename off
tmux set-window-option -g automatic-rename off

# Export tab name to window title for URL synchronization
tmux set-option -g set-titles on
tmux set-option -g set-titles-string "ETERNA_TAB:#{@raw_name}"

# Tab 01: Terminal (vertical split: left clean bash, right startup setup)
# Reuses initial window 0 created by bin/eterna
tmux rename-window -t $SESSION:0 "$(_tab_name 01-terminal)"
tmux set-window-option -t $SESSION:0 @raw_name "terminal"

tmux split-window -b -t $SESSION:0 -h -l 50%

# Left: clean bash (pane 0)
tmux select-pane -t $SESSION:0.0
_launch_frame "$TAB/01-terminal/02-bash" "$(_pane_title 01-terminal/02-bash)"

# Right: startup setup (pane 1, waits for initial input drain)
tmux select-pane -t $SESSION:0.1
tmux set-option -p -t $SESSION:0.1 @custom_pane_title "$(_pane_title 01-terminal/01-bash)"
# NOTE: Target by window name and pane .1 because reorder block shifts numeric indices
(sleep 4; tmux send-keys -t "${SESSION_BACKUP:-$SESSION}:$(_tab_name 01-terminal).1" "cd ~; bash $TAB/01-terminal/01-bash/launch.sh" C-m) &

# Setup nnn plugin symlink
mkdir -p ~/.config/nnn/plugins
ln -snf "$BASE_DIR/stack/core/scripts/nnn-to-term.sh" ~/.config/nnn/plugins/nnn-to-term.sh

# Tab 02: Main (active at startup, 2x2 grid)
# CRITICAL: Never rename '02-main' or '01-readme'; must remain default startup destination.
tmux new-window -t $SESSION -n "$(_tab_name 02-main)"
tmux set-window-option -t $SESSION:"$(_tab_name 02-main)" @raw_name "main"
tmux set-environment -g -u -t $SESSION VISUAL

# Split horizontally: top 60% / bottom 40%
tmux split-window -t $SESSION -v -l 40%

# Top row
tmux select-pane -t $SESSION -U
tmux split-window -t $SESSION -h -l 50%

# Top-left: readme
tmux select-pane -t $SESSION -L
_launch_frame "$TAB/02-main/01-readme" "$(_pane_title 02-main/01-readme)"

# Top-right: btop
tmux select-pane -t $SESSION -R
_launch_frame "$TAB/02-main/02-btop" "$(_pane_title 02-main/02-btop)"

# Bottom row
tmux select-pane -t $SESSION -D
tmux split-window -t $SESSION -h -l 50%

# Bottom-left: nnn
tmux select-pane -t $SESSION -L
tmux send-keys -t $SESSION "bash $STACK_DIR/scripts/nnn-sync.sh >/dev/null 2>&1 &" C-m
tmux send-keys -t $SESSION "clear" C-m
_launch_frame "$TAB/02-main/03-nnn" "$(_pane_title 02-main/03-nnn)"

# Bottom-right: micro
tmux select-pane -t $SESSION -R
_launch_frame "$TAB/02-main/04-micro" "$(_pane_title 02-main/04-micro)"

# Return focus to top-left (readme pane)
tmux select-pane -t $SESSION -U
tmux select-pane -t $SESSION -L

# Tab 03: Diagnostics (2x2 grid)
tmux new-window -t $SESSION -n "$(_tab_name 03-diagnostics)"
tmux set-window-option -t $SESSION:"$(_tab_name 03-diagnostics)" @raw_name "diagnostics"

tmux split-window -t $SESSION -v -l 50%
tmux select-pane -t $SESSION -U
tmux split-window -t $SESSION -h -l 50%

# Top-left: doggo
tmux select-pane -t $SESSION -L
_launch_frame "$TAB/03-diagnostics/02-doggo" "$(_pane_title 03-diagnostics/02-doggo)"

# Top-right: httpie
tmux select-pane -t $SESSION -R
_launch_frame "$TAB/03-diagnostics/03-httpie" "$(_pane_title 03-diagnostics/03-httpie)"

tmux select-pane -t $SESSION -D
tmux split-window -t $SESSION -h -l 50%

# Bottom-left: nmap
tmux select-pane -t $SESSION -L
_launch_frame "$TAB/03-diagnostics/01-nmap" "$(_pane_title 03-diagnostics/01-nmap)"

# Bottom-right: oha
tmux select-pane -t $SESSION -R
_launch_frame "$TAB/03-diagnostics/04-oha" "$(_pane_title 03-diagnostics/04-oha)"

# Return focus to HTTPie (top-right pane)
tmux select-pane -t $SESSION -U

# Tab 04: Network (2x2 grid)
tmux new-window -t $SESSION -n "$(_tab_name 04-network)"
tmux set-window-option -t $SESSION:"$(_tab_name 04-network)" @raw_name "network"

tmux split-window -t $SESSION -v -l 40%

# Top row
tmux select-pane -t $SESSION -U
tmux split-window -t $SESSION -h -l 50%

# Bottom row
tmux select-pane -t $SESSION -D
tmux split-window -t $SESSION -h -l 50%

# Top-left: gping
tmux select-pane -t $SESSION -t 0
_launch_frame "$TAB/04-network/01-gping" "$(_pane_title 04-network/01-gping)"

# Top-right: trippy
tmux select-pane -t $SESSION -t 1
_launch_frame "$TAB/04-network/03-trippy" "$(_pane_title 04-network/03-trippy)"

# Bottom-left: speedtest
tmux select-pane -t $SESSION -t 2
_launch_frame "$TAB/04-network/02-speedtest" "$(_pane_title 04-network/02-speedtest)"

# Bottom-right: bandwhich
tmux select-pane -t $SESSION -t 3
_launch_frame "$TAB/04-network/04-bandwhich" "$(_pane_title 04-network/04-bandwhich)"

# Focus on ICMP client (gping)
tmux select-pane -t $SESSION -t 0

# Tab 05: Disk (2x2 grid)
tmux new-window -t $SESSION -n "$(_tab_name 05-disk)"
tmux set-window-option -t $SESSION:"$(_tab_name 05-disk)" @raw_name "disk"

tmux split-window -t $SESSION -v -l 40%
tmux select-pane -t $SESSION -U
tmux split-window -t $SESSION -h -l 50%
tmux select-pane -t $SESSION -D
tmux split-window -t $SESSION -h -l 50%

# Top-left: duf
tmux select-pane -t $SESSION -t 0
_launch_frame "$TAB/05-disk/03-duf" "$(_pane_title 05-disk/03-duf)"

# Top-right: yazi
tmux select-pane -t $SESSION -t 1
_launch_frame "$TAB/05-disk/01-yazi" "$(_pane_title 05-disk/01-yazi)"

# Bottom-left: dust
tmux select-pane -t $SESSION -t 2
_launch_frame "$TAB/05-disk/02-dust" "$(_pane_title 05-disk/02-dust)"

# Bottom-right: croc
tmux select-pane -t $SESSION -t 3
_launch_frame "$TAB/05-disk/04-croc" "$(_pane_title 05-disk/04-croc)"

# Focus on file manager (yazi)
tmux select-pane -t $SESSION -t 1

# Tab 06: Services (left 1/3, right 2/3)
tmux new-window -t $SESSION -n "$(_tab_name 06-services)"
tmux set-window-option -t $SESSION:"$(_tab_name 06-services)" @raw_name "services"

tmux split-window -t $SESSION -h -l 58%
tmux split-window -t $SESSION -v -l 50%

tmux select-pane -t $SESSION -t 0
tmux split-window -t $SESSION -v -l 50%

# Top-left: timers
tmux select-pane -t $SESSION -t 0
_launch_frame "$TAB/06-services/01-timers" "$(_pane_title 06-services/01-timers)"

# Bottom-left: notes
tmux select-pane -t $SESSION -t 1
_launch_frame "$TAB/06-services/03-notes" "$(_pane_title 06-services/03-notes)"

# Top-right: procs
tmux select-pane -t $SESSION -t 2
_launch_frame "$TAB/06-services/04-procs" "$(_pane_title 06-services/04-procs)"

# Bottom-right: systemctl-tui
tmux select-pane -t $SESSION -t 3
_launch_frame "$TAB/06-services/02-systemctl-tui" "$(_pane_title 06-services/02-systemctl-tui)"

# Return focus to procs (top-right pane)
tmux select-pane -t $SESSION -t 2

# Tab 07: Logs (2x2 grid)
tmux new-window -t $SESSION -n "$(_tab_name 07-logs)"
tmux set-window-option -t $SESSION:"$(_tab_name 07-logs)" @raw_name "logs"
tmux split-window -t $SESSION -v -l 50%
tmux select-pane -t $SESSION -U
tmux split-window -t $SESSION -h -l 50%
tmux select-pane -t $SESSION -D
tmux split-window -t $SESSION -h -l 50%

# Top-left: syslog
tmux select-pane -t $SESSION -t 0
_launch_frame "$TAB/07-logs/01-syslog" "$(_pane_title 07-logs/01-syslog)"

# Top-right: web access
tmux select-pane -t $SESSION -t 1
_launch_frame "$TAB/07-logs/03-access" "$(_pane_title 07-logs/03-access)"

# Bottom-left: databases
tmux select-pane -t $SESSION -t 2
_launch_frame "$TAB/07-logs/02-database" "$(_pane_title 07-logs/02-database)"

# Bottom-right: web errors
tmux select-pane -t $SESSION -t 3
_launch_frame "$TAB/07-logs/04-error" "$(_pane_title 07-logs/04-error)"

tmux select-pane -t $SESSION -t 0

# Tab 08: Security (2x2 grid)
tmux new-window -t $SESSION -n "$(_tab_name 08-security)"
tmux set-window-option -t $SESSION:"$(_tab_name 08-security)" @raw_name "security"
tmux split-window -t $SESSION -v -l 50%
tmux select-pane -t $SESSION -U
tmux split-window -t $SESSION -h -l 50%
tmux select-pane -t $SESSION -D
tmux split-window -t $SESSION -h -l 50%

# Top-left: ufw
tmux select-pane -t $SESSION -t 0
_launch_frame "$TAB/08-security/01-ufw" "$(_pane_title 08-security/01-ufw)"

# Top-right: termshark
tmux select-pane -t $SESSION -t 1
_launch_frame "$TAB/08-security/02-termshark" "$(_pane_title 08-security/02-termshark)"

# Bottom-left: crowdsec
tmux select-pane -t $SESSION -t 2
_launch_frame "$TAB/08-security/03-crowdsec" "$(_pane_title 08-security/03-crowdsec)"

# Bottom-right: audit
tmux select-pane -t $SESSION -t 3
_launch_frame "$TAB/08-security/04-audit" "$(_pane_title 08-security/04-audit)"

# Tab 09: Routing (2x2 grid)
tmux new-window -t $SESSION -n "$(_tab_name 09-routing)"
tmux set-window-option -t $SESSION:"$(_tab_name 09-routing)" @raw_name "routing"
tmux split-window -t $SESSION -v -l 50%
tmux select-pane -t $SESSION -U
tmux split-window -t $SESSION -h -l 50%
tmux select-pane -t $SESSION -D
tmux split-window -t $SESSION -h -l 50%

# Top-left: cloudflared
tmux select-pane -t $SESSION -t 0
_launch_frame "$TAB/09-routing/01-cloudflared" "$(_pane_title 09-routing/01-cloudflared)"

# Top-right: xray
tmux select-pane -t $SESSION -t 1
_launch_frame "$TAB/09-routing/02-xray" "$(_pane_title 09-routing/02-xray)"

# Bottom-left: bore
tmux select-pane -t $SESSION -t 2
_launch_frame "$TAB/09-routing/03-bore" "$(_pane_title 09-routing/03-bore)"

# Bottom-right: proxychains
tmux select-pane -t $SESSION -t 3
_launch_frame "$TAB/09-routing/04-proxychains" "$(_pane_title 09-routing/04-proxychains)"

# Tab 10: API
tmux new-window -t $SESSION -n "$(_tab_name 10-api)"
tmux set-window-option -t $SESSION:"$(_tab_name 10-api)" @raw_name "api"
_launch_frame "$TAB/10-api/01-atac" "$(_pane_title 10-api/01-atac)"

# Tab 11: Databases
tmux new-window -t $SESSION -n "$(_tab_name 11-database)"
tmux set-window-option -t $SESSION:"$(_tab_name 11-database)" @raw_name "database"
_launch_frame "$TAB/11-database/01-lazysql" "$(_pane_title 11-database/01-lazysql)"

# Tab 12: Git
tmux new-window -t $SESSION -n "$(_tab_name 12-git)"
tmux set-window-option -t $SESSION:"$(_tab_name 12-git)" @raw_name "git"
_launch_frame "$TAB/12-git/01-lazygit" "$(_pane_title 12-git/01-lazygit)"

# Tab 16: IDE (ttt)
tmux new-window -t $SESSION -n "$(_tab_name 16-ide)"
tmux set-window-option -t $SESSION:"$(_tab_name 16-ide)" @raw_name "ide"
_launch_frame "$TAB/16-ide/01-ttt" "$(_pane_title 16-ide/01-ttt)"

# Tab 13: Docker
tmux new-window -t $SESSION -n "$(_tab_name 13-docker)"
tmux set-window-option -t $SESSION:"$(_tab_name 13-docker)" @raw_name "docker"
_launch_frame "$TAB/13-docker/01-lazydocker" "$(_pane_title 13-docker/01-lazydocker)"

# Tab 14: Manual (left TMUX, right Terminal)
tmux new-window -t $SESSION -n "$(_tab_name 14-manual)"
tmux set-window-option -t $SESSION:"$(_tab_name 14-manual)" @raw_name "manual"

tmux split-window -t $SESSION -h -l 50%

# Left: frame 1
tmux select-pane -t $SESSION -L
_launch_frame "$TAB/14-manual/01-frame" "$(_pane_title 14-manual/01-frame)"

# Right: frame 2
tmux select-pane -t $SESSION -R
_launch_frame "$TAB/14-manual/02-frame" "$(_pane_title 14-manual/02-frame)"

# Tab 15: K8s
tmux new-window -t $SESSION -n "$(_tab_name 15-k8s)"
tmux set-window-option -t $SESSION:"$(_tab_name 15-k8s)" @raw_name "k8s"
_launch_frame "$TAB/15-k8s/01-k9s" "$(_pane_title 15-k8s/01-k9s)"

# Tab 17: Moon (compact status dot on tab bar, full-window timeline radar)
tmux new-window -t $SESSION -n "$(_tab_name 17-moon)"
tmux set-window-option -t $SESSION:"$(_tab_name 17-moon)" @raw_name "moon"
tmux set-window-option -t $SESSION:"$(_tab_name 17-moon)" @is_dot 1
tmux set-window-option -t $SESSION:"$(_tab_name 17-moon)" @tab_alert 0
tmux set-window-option -t $SESSION:"$(_tab_name 17-moon)" @tab_color "#23D18B"
_launch_frame "$TAB/17-moon/01-moon" "$(_pane_title 17-moon/01-moon)"

# Reorder: bottom panel display order via TAB_ORDER
# Stash windows on temporary high indexes (20+) to avoid swap collisions.
TAB_ORDER=(
  01-terminal
  02-main
  05-disk
  06-services
  07-logs
  04-network
  03-diagnostics
  09-routing
  08-security
  13-docker
  15-k8s
  11-database
  10-api
  12-git
  16-ide
  14-manual
  17-moon
)

_stash_idx=20
for _dir in "${TAB_ORDER[@]}"; do
  tmux move-window -s "$SESSION:$(_tab_name "$_dir")" -t "$SESSION:$_stash_idx" 2>/dev/null || true
  _stash_idx=$((_stash_idx + 1))
done

_final_idx=0
for _dir in "${TAB_ORDER[@]}"; do
  _win="$SESSION:$(_tab_name "$_dir")"
  tmux move-window -s "$_win" -t "$SESSION:$_final_idx" 2>/dev/null || true
  tmux set-window-option -t "$_win" @dir "$_dir" 2>/dev/null || true
  _final_idx=$((_final_idx + 1))
done

# Focus left pane (clean bash) in Terminal tab, then activate start tab (Main)
# CRITICAL: Startup tab must remain '02-main' and initial focus on pane 0 (01-readme).
tmux select-pane -t $SESSION:"$(_tab_name 01-terminal)".0
tmux select-window -t $SESSION:"$(_tab_name 02-main)"
tmux select-pane -t $SESSION:"$(_tab_name 02-main)".0
