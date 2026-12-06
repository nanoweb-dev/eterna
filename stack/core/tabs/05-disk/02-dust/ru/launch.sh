#!/bin/bash
# i-menu: command
# Dust disk usage analyzer — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"

INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

# Block exit on Ctrl+C and pause on Ctrl+Z
trap 'exec bash "$0"' SIGINT
trap '' SIGTSTP

# Abort idle fzf on terminal/pane resize so the loop clears and redraws the header above it
FZF_RESIZE_BIND=()
if command -v fzf &>/dev/null && printf 'a\n' | fzf --filter='a' --bind 'resize:abort' >/dev/null 2>&1; then
  FZF_RESIZE_BIND=(--bind "resize:abort")
fi

while true; do
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌳 РАЗМЕР КАТАЛОГОВ (DUST) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} dust ${C_RESET} ${C_GRAY}— анализ занятого места внутри директорий и файлов.${C_RESET}"
  echo ""

  TARGET_DIR=""

  # Step 1: Select directory (FZF or manual fallback)
  if command -v fzf &>/dev/null; then
    RAW_CHOICE=$( _eterna_build_dir_list "ru" | fzf --prompt="Каталог > " --height=-6 "${FZF_RESIZE_BIND[@]}" || true )
    SELECTED=$(_eterna_parse_fzf_choice "$RAW_CHOICE")

    if [ -z "$SELECTED" ]; then
      continue
    elif [ "$SELECTED" = "__MANUAL__" ]; then
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌳 РАЗМЕР КАТАЛОГОВ (DUST) ${C_RESET}"
      echo ""
      echo -e "  ${C_YELLOW}Ручной ввод пути для анализа:${C_RESET}"
      echo -e "  ${C_GRAY}Введите путь (~, /, /var/log или ~/projects), 0 — отмена${C_RESET}"
      echo ""
      read -e -p "  Путь к каталогу: " TARGET_DIR
      echo ""
    else
      TARGET_DIR="$SELECTED"
    fi
  else
    echo -e "${C_YELLOW}Ручной ввод пути для анализа:${C_RESET}"
    echo -e "${C_GRAY}Введите путь (~, /, /var/log или ~/projects), 0 — отмена${C_RESET}"
    echo ""
    read -e -p "  Путь к каталогу: " TARGET_DIR
    echo ""
  fi

  [[ -z "$TARGET_DIR" || "$TARGET_DIR" == "0" || "$TARGET_DIR" == "q" || "$TARGET_DIR" == "clear" || "$TARGET_DIR" == "c" ]] && continue

  # Tilde expansion (~ and ~/path -> $HOME)
  TARGET_DIR="${TARGET_DIR/#\~/$HOME}"

  # Validate target directory
  if [ ! -d "$TARGET_DIR" ]; then
    clear
    echo ""
    echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌳 РАЗМЕР КАТАЛОГОВ (DUST) ${C_RESET}"
    echo ""
    echo -e "  ${C_RED}❌ Каталог не найден: ${TARGET_DIR}${C_RESET}"
    echo ""
    sleep 2.5
    continue
  fi

  # Step 2: Choose tree depth
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌳 РАЗМЕР КАТАЛОГОВ (DUST) ${C_RESET}"
  echo ""
  echo -e "  ${C_YELLOW}Выбран каталог:${C_RESET} ${C_BOLD}${TARGET_DIR}${C_RESET}"
  echo ""
  echo -e "${C_YELLOW}Выберите глубину вложенности (depth):${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} 1 уровень ${C_GRAY}(-d 1: только прямые потомки)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} 2 уровня ${C_GRAY}(-d 2: компактный обзор)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} 3 уровня ${C_GRAY}(-d 3: подробный анализ)${C_RESET}"
  echo -e "  ${C_GREEN}4)${C_RESET} Авто ${C_GRAY}(по умолчанию: адаптивно под высоту окна)${C_RESET}"
  echo -e "  ${C_GREEN}5)${C_RESET} Вся глубина ${C_GRAY}(-d 5: детальное дерево)${C_RESET}"
  echo -e "  ${C_GREEN}0)${C_RESET} Отмена ${C_GRAY}(назад к выбору каталога)${C_RESET}"
  echo ""
  read -e -p "Ваш выбор [4]: " DEPTH_CHOICE

  DEPTH_ARG=""
  case "$DEPTH_CHOICE" in
    1)    DEPTH_ARG="-d 1" ;;
    2)    DEPTH_ARG="-d 2" ;;
    3)    DEPTH_ARG="-d 3" ;;
    ""|4) DEPTH_ARG="" ;;
    5)    DEPTH_ARG="-d 5" ;;
    0|q|c|clear) continue ;;
    *)    DEPTH_ARG="" ;;
  esac

  # Lazy install: fires only after user picks action, not on frame open
  _eterna_load_manifest 2>/dev/null || true
  eterna_install_tool "dust" "bin" "dust" \
    "https://github.com/bootandy/dust/releases/download/v1.2.8/dust-v1.2.8-${A_X86:-x86_64}-unknown-linux-gnu.tar.gz" "dust-v1.2.8-${A_X86:-x86_64}-unknown-linux-gnu/dust" || continue

  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🌳 РАЗМЕР КАТАЛОГОВ (DUST) ${C_RESET}"
  echo ""
  echo -e "  ${C_YELLOW}Сканирование каталога:${C_RESET} ${C_BOLD}${TARGET_DIR}${C_RESET}"
  [ -n "$DEPTH_ARG" ] && echo -e "  ${C_GRAY}Глубина:${C_RESET} ${DEPTH_ARG}"
  echo -e "  ${C_GRAY}Подождите, идёт подсчёт размеров файлов...${C_RESET}"
  echo ""

  # Unprivileged vs root execution
  CMD_ARGS=()
  [ -n "$DEPTH_ARG" ] && read -ra CMD_ARGS <<< "$DEPTH_ARG"
  CMD_ARGS+=("$TARGET_DIR")
  if [[ "$TARGET_DIR" == "$HOME"* ]] || [ -w "$TARGET_DIR" ]; then
    dust "${CMD_ARGS[@]}"
  else
    sudo "$(command -v dust)" "${CMD_ARGS[@]}"
  fi

  echo -e "\n${C_GRAY}-----------------------------------------${C_RESET}"
  echo -e -n "${C_GRAY}Нажмите Enter, чтобы вернуться к выбору каталога...${C_RESET}" && read -e -r
done
