#!/bin/bash
# ETERNA Yazi Trash Restore Helper
# Restores files from ~/.local/share/Trash/files back to their original paths according to .trashinfo

python3 -c '
import os, sys, urllib.parse

trash_dir = os.path.expanduser("~/.local/share/Trash")
restored = []
errors = []

for arg in sys.argv[1:]:
    name = os.path.basename(arg)
    info_path = os.path.join(trash_dir, "info", f"{name}.trashinfo")
    file_path = os.path.join(trash_dir, "files", name)

    if not os.path.exists(file_path):
        continue
    if not os.path.exists(info_path):
        errors.append(f"{name}: нет метаданных .trashinfo")
        continue

    orig_path = None
    with open(info_path, "r", encoding="utf-8", errors="replace") as f:
        for line in f:
            if line.startswith("Path="):
                orig_path = urllib.parse.unquote(line.strip().split("=", 1)[1])
                break

    if not orig_path:
        errors.append(f"{name}: исходный путь не найден")
        continue

    try:
        os.makedirs(os.path.dirname(orig_path), exist_ok=True)
        # Atomically restore file back to original location
        os.replace(file_path, orig_path)
        try:
            os.remove(info_path)
        except OSError:
            pass
        restored.append(os.path.basename(orig_path))
    except Exception as e:
        errors.append(f"{name}: {e}")

if restored:
    if len(restored) <= 2:
        print("Восстановлено: " + ", ".join(restored))
    else:
        print(f"Успешно восстановлено файлов: {len(restored)}")
if errors:
    print("Ошибка: " + "; ".join(errors), file=sys.stderr)
    sys.exit(1)
' "$@"
