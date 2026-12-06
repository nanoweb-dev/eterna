#!/bin/bash
# on-attach.sh — Core Stack
# Runs on client-attached and client-resized tmux hooks.
# Forces correct pane proportions (top 60% / bottom 40%) for split tabs.

SESSION="user_env"

# 60/40 tab layouts (panel indexes after REORDER):
# Home (1), Disk (2), Network (5)
for WIN in 1 2 5; do
  tmux resize-pane -t "${SESSION}:${WIN}.0" -y 60% 2>/dev/null || true
done
