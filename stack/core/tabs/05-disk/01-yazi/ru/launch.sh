#!/bin/bash
# i-menu: descriptive
# Yazi terminal file manager — Russian locale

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
  echo -e "  ${C_TITLE_FG}${C_TITLE_BG}${C_BOLD} 📁 ФАЙЛОВЫЙ МЕНЕДЖЕР (YAZI) ${C_RESET}"
  echo ""
  echo -e "  ${C_CODE_BG}${C_CODE_FG} yazi ${C_RESET} ${C_GRAY}— быстрый и мощный файловый менеджер.${C_RESET}"
  echo ""

  echo -e "  ${C_GRAY}Мышь: ЛКМ — открыть, ПКМ — назад, скролл${C_RESET}"
  echo ""
  echo -e "  ${C_GRAY}Горячие клавиши:${C_RESET}"
  echo -e "  ${C_GRAY}[↑] [↓] [←] [→]     — Навигация${C_RESET}"
  echo -e "  ${C_GRAY}[Enter]             — Открыть (в micro)${C_RESET}"
  echo -e "  ${C_GRAY}[Ctrl+O]            — Открыть (выбрать программу)${C_RESET}"
  echo -e "  ${C_GRAY}[a]                 — Создать файл (папку с /)${C_RESET}"
  echo -e "  ${C_GRAY}[r]                 — Переименовать${C_RESET}"
  echo -e "  ${C_GRAY}[c] / [x] / [v]     — Копировать / Вырезать / Вставить${C_RESET}"
  echo -e "  ${C_GRAY}[Space]             — Выделить файл / папку${C_RESET}"
  echo -e "  ${C_GRAY}[Delete] / [u]      — В корзину / Восстановить${C_RESET}"
  echo -e "  ${C_GRAY}[.]                 — Скрытые файлы${C_RESET}"
  echo -e "  ${C_GRAY}[/] / [f]           — Поиск / Фильтр${C_RESET}"
  echo -e "  ${C_GRAY}[t] / [T]           — Вкладки: создать / закрыть (1-9)${C_RESET}"
  # KEEP-LENGTH: LOCAL
  echo -e "  ${C_GRAY}[g] + [t/h/c/e]     — Переход: t-Trash, h-Home, c-Config, e-Eterna${C_RESET}"
  echo -e "  ${C_GRAY}[H] / [L]           — История: H-назад / L-вперед${C_RESET}"
  echo -e "  ${C_GRAY}[z] / [Z]           — Быстрый переход (zoxide / fzf)${C_RESET}"
  echo -e "  ${C_GRAY}[,] + [m/s/a/e]     — Сортировка: m-дата, s-размер, a-имя, e-тип${C_RESET}"
  echo -e "  ${C_GRAY}[:] / [;]           — Команда Bash (с выводом / в фоне)${C_RESET}"
  # echo -e "  ${C_GRAY}[Tab]               — Свойства файла${C_RESET}"
  # echo -e "  ${C_GRAY}[~]                 — Справка${C_RESET}"
  echo -e "  ${C_GRAY}[q]                 — Выйти${C_RESET}"
  echo ""

  CHOICE=""
  read -e -p "Нажмите Enter для запуска... " -r CHOICE

  case "$CHOICE" in
    clear|c) continue ;;
  esac

  # Lazy install: fires only when user triggers launch
  # yazi — static binary (MIT) from vendor bundle or GitHub release.
  eterna_install_tool "yazi" "bin" "yazi" \
    "https://github.com/sxyazi/yazi/releases/download/v26.9.1/yazi-${A_X86}-unknown-linux-gnu.zip" "yazi-${A_X86}-unknown-linux-gnu/yazi" || continue

  # Companion CLI tool 'ya' if available
  if ! command -v ya &>/dev/null && [ -f "$HOME/.config/eterna/vendor/${ETERNA_VENDOR_VERSION:-v26.12.0}/bin/ya" ]; then
    sudo cp "$HOME/.config/eterna/vendor/${ETERNA_VENDOR_VERSION:-v26.12.0}/bin/ya" /usr/local/bin/ya 2>/dev/null || true
  fi

  # chafa — terminal graphics generator for image previews
  eterna_install_tool "chafa" "pkg" "chafa" "chafa" || true

  # WHY: YAZI_CONFIG_HOME isolates ETERNA presets without clobbering user ~/.config/yazi
  # Unset GUI display variables so Yazi doesn't try Überzug++ (fails in WSL/tmux) and uses Chafa
  unset WAYLAND_DISPLAY DISPLAY
  YAZI_CONFIG_HOME="$HOME/.config/eterna/config/yazi" yazi
done
