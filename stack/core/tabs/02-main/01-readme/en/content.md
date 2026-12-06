# 🚀 GETTING STARTED

Welcome! **ETERNA** is a lightweight Linux management environment that combines the speed of a terminal with the power of a modern web panel.

> **📥 Install as an app:**  
> **Windows / Linux / macOS:** click the 🖥️⬇️ icon in the address bar.  
> **Smartphone / Tablet:** browser menu → "Add to Home Screen".

### 🧊 Interface
- ↔️ **Fullscreen:** double-click the selected program (press `ESC` to exit).
- 🖱️ **Smart Mouse:** auto-copy text (LMB) / paste (RMB).
- ♾️ **Persistent Session:** closing the program preserves all windows.
- 🔄 **Reset Windows:** run `eterna reset` in case of any issues.

### 📊 Monitoring (btop — Top Right)
- ▶️ **Processes:**
  - **Select process:** mouse click
  - **Details:** <kbd>Enter</kbd>
  - **Stop:**
    - `terminate` (or <kbd>t</kbd>) — graceful shutdown (safe)
    - `kill` (or <kbd>k</kbd>) — force kill (if the process is frozen)
  - **Search:** click `filter` (or <kbd>f</kbd>)
- 🧩 **View:**
  - **Change sorting:** `←` `→` arrow keys
  - **Tree view:** click `tree` (or <kbd>e</kbd>)
  - **Panels:** <kbd>1</kbd> CPU, <kbd>2</kbd> RAM, <kbd>3</kbd> Network, <kbd>4</kbd> Processes
  - **Presets:** <kbd>p</kbd>
  - **Menu:** <kbd>Esc</kbd>

### 📝 Code Editor (micro — Bottom Right)
> 🔮 **Magic:** this editor opens automatically when clicking files in the file manager, or by running `micro` from any window!

- **Mouse:** full mouse support
- ⚠️ **Hotkeys:** EN only, some only in console
- **File:** Open (<kbd>Ctrl+O</kbd>) / Save (<kbd>Ctrl+S</kbd>) / Close (<kbd>Ctrl+Q</kbd>)
- **Lines:** New line (<kbd>Enter</kbd>) / Delete (<kbd>Ctrl+K</kbd>) / Duplicate (<kbd>Ctrl+D</kbd>)
- **Text:** Select all (<kbd>Ctrl+A</kbd>)
- **Find:** (<kbd>Ctrl+F</kbd>)
  - Next match (<kbd>Ctrl+N</kbd>) / Previous match (<kbd>Ctrl+P</kbd>)
- **Actions:** Undo (<kbd>Ctrl+Z</kbd>) / Redo (<kbd>Ctrl+Y</kbd>)
- **Misc:** New tab (<kbd>Ctrl+T</kbd>) / Help (<kbd>Ctrl+G</kbd>)

### 📂 File Manager (nnn — Bottom Left)

> 🔮 **Magic:** the terminal automatically navigates to the active directory opened in the NNN file browser!

- **Mouse:**
  - LMB — open selected;
  - LMB x2 — open under cursor;
  - RMB — back;
  - Top bar — back;
  - Bottom bar — search by name;
- ⚠️ **Hotkeys:** EN only
- **Tabs:** <kbd>1</kbd>, <kbd>2</kbd>, <kbd>3</kbd>, <kbd>4</kbd> (or <kbd>Tab</kbd>)
- **Navigation:** <kbd>←</kbd>, <kbd>→</kbd> / <kbd>Enter</kbd> (open)
- **Search / Filter:** <kbd>/</kbd> (clear with <kbd>Esc</kbd>)
- **Show hidden files:** <kbd>.</kbd>
- **Create file:** <kbd>n</kbd>, then:
  - <kbd>f</kbd> File, <kbd>d</kbd> Directory, <kbd>s</kbd> Symlink
- **Rename:** <kbd>r</kbd>
- **Delete:** <kbd>x</kbd> (then <kbd>y</kbd> to confirm)
- **Bookmarks:** <kbd>b</kbd>, then:
  - <kbd>\`</kbd> Home `~`
  - <kbd>/</kbd> Root `/`
  - <kbd>w</kbd> Web `/var/www`
  - <kbd>o</kbd> Docker `/opt`
  - <kbd>n</kbd> Nginx `/etc/nginx`
  - <kbd>l</kbd> Logs `/var/log`
  - <kbd>e</kbd> System `/etc`
  - <kbd>c</kbd> Config `~/.config`

> 📚 **Instructions:** want to learn how to use the terminal and built-in CLI tools? Check out the *Guide* tab.
