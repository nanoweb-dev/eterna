#!/bin/bash
# ETERNA NNN Directory Synchronization Daemon
# Runs in the background of the Main tab (02-main). Listens to NNN's FIFO pipe and
# synchronizes the active directory with the adjacent terminal pane.
# FIFO path + ownership self-heal (shared with wrappers/nnn_launcher.sh)
. "$(dirname "${BASH_SOURCE[0]}")/nnn-fifo.sh"
. "$(dirname "${BASH_SOURCE[0]}")/nnn-parse.sh"
[ -d "$HOME/.local/bin" ] && export PATH="$HOME/.local/bin:$PATH"

# Fresh FIFO on every session start — drop stale buffered data
rm -f "$FIFO_PATH" 2>/dev/null || true
mkfifo "$FIFO_PATH" 2>/dev/null || true
[ -p "$FIFO_PATH" ] || { echo "ETERNA: nnn FIFO unavailable: $FIFO_PATH" >&2; exit 1; }

LAST_DIR=""
FIRST_RUN=1

# Continuous FIFO consumer loop
while true; do
    while read -r path; do
        # Extract active directory: NNN_FIFO outputs hovered item; active directory is its parent.
        # Verified against NNN process cwd from procfs to avoid jumping into hovered child folders.
        NNN_PID=$(pgrep -f "nnn -d" | head -n 1)
        dir=""
        if [ -n "$NNN_PID" ] && [ -d "/proc/$NNN_PID/cwd" ]; then
            dir=$(readlink "/proc/$NNN_PID/cwd" 2>/dev/null)
        fi
        if [ -z "$dir" ] || [ ! -d "$dir" ]; then
            dir="$(dirname "$path")"
        fi
        
        if [ "$dir" != "$LAST_DIR" ]; then
            # Track directory change timestamp for smart-click.sh to prevent double-navigation
            nnn_now_ms > /tmp/nnn-last-dir-change 2>/dev/null
            echo "$dir" > /tmp/nnn-known-cwd 2>/dev/null
            
            # GUARD: Skip initial automatic selection on NNN startup
            if [ "$FIRST_RUN" = "1" ]; then
                FIRST_RUN=0
                LAST_DIR="$dir"
                continue
            fi
            
            # Debounce: cancel previous timer while scrolling rapidly
            if [ -n "$LAST_CMD_PID" ]; then
                kill -9 "$LAST_CMD_PID" 2>/dev/null
            fi
            
            # Background debounce timer: cd to directory if cursor rests for 300ms
            (
                sleep 0.3
                pane_has_pager() {
                    local queue="$1" p children c comm
                    while [ -n "$queue" ]; do
                        p="${queue%% *}"
                        if [ "$queue" = "$p" ]; then queue=""; else queue="${queue#* }"; fi
                        children=$(pgrep -P "$p" 2>/dev/null || true)
                        for c in $children; do
                            comm=$(cat "/proc/$c/comm" 2>/dev/null || true)
                            case "$comm" in
                                less|glow) return 0 ;;
                            esac
                            queue="${queue:+$queue }$c"
                        done
                    done
                    return 1
                }
                # Exit first-run welcome pager (glow/less) so launch.sh prints welcome + bash prompt.
                pane_pid=$(tmux display-message -p -t user_env:1.0 '#{pane_pid}' 2>/dev/null || true)
                if [ -n "$pane_pid" ] && pane_has_pager "$pane_pid"; then
                    tmux send-keys -t user_env:1.0 q 2>/dev/null || true
                    for _i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
                        sleep 0.1
                        pane_has_pager "$pane_pid" || break
                    done
                    sleep 0.3
                fi
                escaped_dir=$(printf %q "$dir")
                tmux send-keys -t user_env:1.0 C-u " cd $escaped_dir" C-m 2>/dev/null || true
            ) &
            LAST_CMD_PID=$!
            # Suppress bash "Killed" job notice in logs
            disown "$LAST_CMD_PID" 2>/dev/null
            
            LAST_DIR="$dir"
        fi
    done < "$FIFO_PATH"
done
