#!/bin/bash
# i-menu: command
# CROC Interactive UI — English locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Block exit on Ctrl+C and pause on Ctrl+Z
trap 'exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🔄 FILE TRANSFER (CROC) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} croc ${C_RESET} ${C_GRAY}— secure P2P file transfer between machines (E2E).${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Select action:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Send file or directory"
  echo -e "     ${C_GRAY}Generates a secret passphrase for the recipient.${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Receive data via passphrase"
  echo -e "     ${C_GRAY}Saves files to ~/Downloads or displays text.${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Send text"
  echo -e "     ${C_GRAY}Send a password or secret text without creating a file.${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Your choice: " CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
    1|2|3) ;;  # valid — fall through
    *) continue ;;
  esac

  # Lazy install: fires only after user picks an action, not on frame open.
  # croc — static binary (MIT) from vendor bundle or GitHub release.
  eterna_install_tool "croc" "bin" "croc" \
    "https://github.com/schollz/croc/releases/download/v11.6.7/croc_v11.6.7_${A_CROC:-Linux-64bit}.tar.gz" "croc" || continue

  # Clean screen on action selection (requested for croc)
  clear
  echo ""

  # Build command based on choice
  CMD=""
  case "$CHOICE" in
    1)
      FILE_PATH=""
      if command -v fzf &>/dev/null; then
        echo -e "${C_YELLOW}Select file or directory to send:${C_RESET}"
        echo -e "${C_GRAY}ℹ Use arrows to select file, Enter — confirm, Esc — cancel.${C_RESET}"
        echo ""
        RAW_CHOICE=$( _eterna_build_file_list "en" | fzf --prompt="File or folder > " || true )
        SELECTED=$(_eterna_parse_fzf_choice "$RAW_CHOICE")
        if [ "$SELECTED" = "__MANUAL__" ]; then
          echo ""
          echo -e "${C_YELLOW}Enter path to file or directory ${C_GRAY}(e.g. ~/archive.tar.gz):${C_RESET}"
          read -e -p "> " FILE_PATH
        elif [ -n "$SELECTED" ]; then
          FILE_PATH="$SELECTED"
        else
          # Esc or cancel in fzf
          continue
        fi
      else
        echo -e "${C_YELLOW}Enter path to file or directory ${C_GRAY}(e.g. ~/archive.tar.gz):${C_RESET}"
        read -e -p "> " FILE_PATH
      fi

      [[ -z "$FILE_PATH" || "$FILE_PATH" == "clear" ]] && continue

      # Expand leading tilde
      FILE_PATH="${FILE_PATH/#\~/$HOME}"

      if [ ! -e "$FILE_PATH" ]; then
        echo ""
        echo -e "  ${C_RED}[!] Error: File or directory '$FILE_PATH' not found.${C_RESET}"
        echo ""
        sleep 2
        continue
      fi

      CMD="croc send $(printf '%q' "$FILE_PATH")"
      ;;
    2)
      echo -e "${C_YELLOW}Enter secret passphrase ${C_GRAY}(e.g. 1234-code-word or Enter to prompt):${C_RESET}"
      CODE=""; read -e -p "> " CODE
      [[ "$CODE" == "clear" ]] && continue

      mkdir -p "$HOME/Downloads"
      if [ -n "$CODE" ]; then
        CMD="cd \"$HOME/Downloads\" && CROC_SECRET=$(printf '%q' "$CODE") croc"
      else
        CMD="cd \"$HOME/Downloads\" && croc"
      fi
      ;;
    3)
      echo -e "${C_YELLOW}Enter text or password to send:${C_RESET}"
      TEXT_MSG=""; read -e -p "> " TEXT_MSG
      [[ -z "$TEXT_MSG" || "$TEXT_MSG" == "clear" ]] && continue

      CMD="croc send --text $(printf '%q' "$TEXT_MSG")"
      ;;
  esac

  clear
  echo -e "${C_CYAN}Running: $CMD${C_RESET}"
  echo -e "${C_GRAY}ℹ To abort, press Ctrl+C${C_RESET}"
  echo ""

  case "$CHOICE" in
    1) croc send "$FILE_PATH" ;;
    2) (cd "$HOME/Downloads" && if [ -n "$CODE" ]; then CROC_SECRET="$CODE" croc; else croc; fi) ;;
    3) croc send --text "$TEXT_MSG" ;;
  esac

  echo ""
  echo -e "${C_GRAY}-----------------------------------------${C_RESET}"
  echo ""
  echo -e -n "${C_GRAY}Press Enter to return to menu...${C_RESET}" && read -e -r
done

