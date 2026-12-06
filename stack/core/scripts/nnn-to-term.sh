#!/bin/bash
# ETERNA NNN Plugin (bound to 't')
# Injects the currently selected file path directly into the active bash terminal pane (user_env:0.0).
# Escapes special characters and whitespace identical to bash Tab completion.
escaped_path=$(printf %q "$1")
tmux send-keys -t user_env:0.0 "$escaped_path "
