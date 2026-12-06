#!/bin/bash
# ETERNA theme loader — sources the active theme selected by `eterna theme <name>`.
# Frames, installer.sh and spinners.sh source this file instead of a concrete
# theme file, so a theme switch applies everywhere without editing launch.sh.
_ET_SETTINGS="$HOME/.config/eterna/config/settings.sh"
[ -f "$_ET_SETTINGS" ] && source "$_ET_SETTINGS"

_ET_THEME="${THEME:-default}"
_ET_THEME_FILE="$HOME/.config/eterna/config/themes/${_ET_THEME}/theme.sh"
# Fall back to the default theme when the configured one does not exist
[ -f "$_ET_THEME_FILE" ] || _ET_THEME_FILE="$HOME/.config/eterna/config/themes/default/theme.sh"
[ -f "$_ET_THEME_FILE" ] && source "$_ET_THEME_FILE"

unset _ET_SETTINGS _ET_THEME _ET_THEME_FILE
