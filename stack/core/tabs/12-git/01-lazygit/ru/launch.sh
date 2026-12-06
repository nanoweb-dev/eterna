#!/bin/bash
# i-menu: combined
# LazyGit repository manager — Russian locale

THEME_FILE="$HOME/.config/eterna/config/theme.sh"
[ -f "$THEME_FILE" ] && source "$THEME_FILE"
INSTALLER_FILE="$HOME/.config/eterna/config/installer.sh"
[ -f "$INSTALLER_FILE" ] && source "$INSTALLER_FILE"

_reset_tty() {
  stty sane iutf8 2>/dev/null
  printf '\033[?1000l\033[?1002l\033[?1003l\033[?1006l\033[?25h' 2>/dev/null
}

trap '_reset_tty; exec bash "$0"' SIGINT
trap '' SIGTSTP

while true; do
  _reset_tty
  clear
  echo ""
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 🐙 СИСТЕМА ВЕРСИЙ (LAZYGIT) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} lazygit ${C_RESET} ${C_GRAY}— TUI для управления Git-репозиториями.${C_RESET}"
  echo ""

  echo -e "${C_YELLOW}Выберите действие:${C_RESET}"
  echo -e "  ${C_GREEN}1)${C_RESET} Открыть репозиторий            ${C_GRAY}(поиск git-проектов)${C_RESET}"
  echo -e "  ${C_GREEN}2)${C_RESET} Клонировать репозиторий        ${C_GRAY}(git clone по URL)${C_RESET}"
  echo -e "  ${C_GREEN}3)${C_RESET} Создать репозиторий            ${C_GRAY}(git init в папке)${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Мышь: клик по панелям, выбор коммитов, скролл${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[Tab] / [1-5]       — Сменить панель (файлы, ветки, коммиты)${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Просмотр diff и изменений${C_RESET}"
  echo -e "  ${C_GRAY}[/]                 — Фильтр списка${C_RESET}"
  echo -e "  ${C_GRAY}[+] / [_]           — Режим экрана${C_RESET}"
  echo -e "  ${C_GRAY}[Space] / [a]       — В индекс / Все файлы (stage)${C_RESET}"
  echo -e "  ${C_GRAY}[c]                 — Создать коммит${C_RESET}"
  echo -e "  ${C_GRAY}[P] / [p]           — Отправить / Получить (push / pull)${C_RESET}"
  echo -e "  ${C_GRAY}[n] / [m] / [r]     — Новая ветка / Merge / Rebase${C_RESET}"
  echo -e "  ${C_GRAY}[z] / [Ctrl+Z]      — Отменить / Вернуть${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+R]            — Недавний репозиторий${C_RESET}"
  echo -e "  ${C_GRAY}[x] / [?]           — Меню действий / Справка${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Выход${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Ваш выбор: " CHOICE

  case "$CHOICE" in
    clear|c|q|Q) continue ;;
    1|2|3) ;;
    *) continue ;;
  esac

  # Ensure binary installed
  if ! command -v lazygit &>/dev/null; then
    if [ -f "$INSTALLER_FILE" ]; then
      eterna_install_tool "lazygit" "bin" "lazygit" || { sleep 2; continue; }
    fi
  fi

  case "$CHOICE" in
    1)
      clear
      echo ""
      echo -e "  ${C_CYAN}Поиск Git-репозиториев в системе...${C_RESET}"

      RAW_CHOICE=$( _eterna_build_git_repo_list "ru" | fzf --prompt="Репозиторий > " || true )
      REPO_PATH=$(_eterna_parse_fzf_choice "$RAW_CHOICE")

      if [ -z "$REPO_PATH" ]; then
        continue
      fi

      if [ "$REPO_PATH" = "__MANUAL__" ]; then
        echo ""
        read -e -p "  Введите путь к репозиторию: " MANUAL_PATH
        [ -z "$MANUAL_PATH" ] && continue
        MANUAL_PATH="${MANUAL_PATH/#\~/$HOME}"
        TARGET_DIR="$MANUAL_PATH"
      else
        TARGET_DIR="$REPO_PATH"
      fi

      if [ -d "$TARGET_DIR" ]; then
        (cd "$TARGET_DIR" && TERM=xterm-256color lazygit)
        _reset_tty
      else
        echo -e "  ${C_RED}Каталог не найден: $TARGET_DIR${C_RESET}"
        sleep 2
      fi
      ;;

    2)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} КЛОНИРОВАНИЕ РЕПОЗИТОРИЯ ${C_RESET}"
      echo ""
      read -e -p "  URL репозитория (git clone): " CLONE_URL
      [ -z "$CLONE_URL" ] && continue
      CLEAN_URL="${CLONE_URL%/}"
      DEFAULT_NAME="$(basename "$CLEAN_URL" .git)"
      DEFAULT_NAME="${DEFAULT_NAME:-repo}"
      echo ""
      echo -e "  ${C_CYAN}Выберите папку для размещения ($DEFAULT_NAME)...${C_RESET}"

      RAW_TARGET=$( {
        printf "%-18s\t%s\n" "[ ⚡ По умолчанию ]" "$HOME/$DEFAULT_NAME"
        _eterna_build_dir_list "ru"
      } | fzf --prompt="Папка для $DEFAULT_NAME > " || true )
      TARGET_CHOICE=$(_eterna_parse_fzf_choice "$RAW_TARGET")

      if [ -z "$TARGET_CHOICE" ]; then
        continue
      fi

      if [ "$TARGET_CHOICE" = "__MANUAL__" ]; then
        echo ""
        read -e -p "  Целевая папка [$HOME/$DEFAULT_NAME]: " TARGET_CLONE
        TARGET_CLONE="${TARGET_CLONE:-$HOME/$DEFAULT_NAME}"
        TARGET_CLONE="${TARGET_CLONE/#\~/$HOME}"
      elif [[ "$RAW_TARGET" == *"[ ⚡"* ]]; then
        TARGET_CLONE="$TARGET_CHOICE"
      else
        TARGET_CLONE="$TARGET_CHOICE/$DEFAULT_NAME"
      fi

      mkdir -p "$(dirname "$TARGET_CLONE")"
      echo ""
      echo -e "  ${C_CYAN}Клонирование в $TARGET_CLONE...${C_RESET}"
      git clone "$CLONE_URL" "$TARGET_CLONE"
      if [ $? -eq 0 ] && [ -d "$TARGET_CLONE" ]; then
        (cd "$TARGET_CLONE" && TERM=xterm-256color lazygit)
        _reset_tty
      else
        echo ""
        echo -e "  ${C_RED}Ошибка клонирования репозитория.${C_RESET}"
        sleep 2
      fi
      ;;

    3)
      clear
      echo ""
      echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} СОЗДАНИЕ РЕПОЗИТОРИЯ ${C_RESET}"
      echo ""
      echo -e "  ${C_CYAN}Поиск каталогов для нового репозитория...${C_RESET}"

      RAW_DIR=$( _eterna_build_dir_list "ru" | fzf --prompt="Каталог > " || true )
      CHOSEN_DIR=$(_eterna_parse_fzf_choice "$RAW_DIR")

      if [ -z "$CHOSEN_DIR" ]; then
        continue
      fi

      if [ "$CHOSEN_DIR" = "__MANUAL__" ]; then
        echo ""
        read -e -p "  Путь для нового репозитория: " NEW_REPO_DIR
        [ -z "$NEW_REPO_DIR" ] && continue
        NEW_REPO_DIR="${NEW_REPO_DIR/#\~/$HOME}"
      else
        echo ""
        echo -e "  ${C_GRAY}Выбран каталог:${C_RESET} ${C_BOLD}$CHOSEN_DIR${C_RESET}"
        read -e -p "  Имя новой папки [Enter для $CHOSEN_DIR]: " SUBDIR
        if [ -n "$SUBDIR" ]; then
          NEW_REPO_DIR="$CHOSEN_DIR/$SUBDIR"
        else
          NEW_REPO_DIR="$CHOSEN_DIR"
        fi
      fi

      mkdir -p "$NEW_REPO_DIR"
      git -C "$NEW_REPO_DIR" init
      echo -e "  ${C_GREEN}Репозиторий инициализирован в $NEW_REPO_DIR${C_RESET}"
      sleep 1
      (cd "$NEW_REPO_DIR" && TERM=xterm-256color lazygit)
      _reset_tty
      ;;
  esac
done
