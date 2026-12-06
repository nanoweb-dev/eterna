#!/usr/bin/env bash
# ETERNA Notes Provisioner
# Single source of truth for initializing ~/.config/eterna/user/notes.md
# Guaranteed owner-only permissions (0700 dir, 0600 file).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
USER_DIR="$HOME/.config/eterna/user"
NOTES_FILE="$USER_DIR/notes.md"

# Locate notes.template.md
TEMPLATE_FILE="$SCRIPT_DIR/notes.template.md"
[ -f "$TEMPLATE_FILE" ] || TEMPLATE_FILE="$HOME/.config/eterna/config/notes/notes.template.md"

notes_init() {
    mkdir -p "$USER_DIR"
    chmod 700 "$USER_DIR" 2>/dev/null || true

    if [ ! -f "$NOTES_FILE" ]; then
        if [ -f "$TEMPLATE_FILE" ]; then
            cp "$TEMPLATE_FILE" "$NOTES_FILE"
        else
            cat << 'EOF' > "$NOTES_FILE"
# 🔒 ADMIN NOTES

Personal server notes, credentials, and tasks.
Owner-only (chmod 600).

> Plaintext storage. Do not store master passwords or banking data.
EOF
        fi
        chmod 600 "$NOTES_FILE" 2>/dev/null || true
    else
        chmod 600 "$NOTES_FILE" 2>/dev/null || true
    fi
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    notes_init
fi
