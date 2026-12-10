# 🚀 ETERNA Install Flags

Source of truth: [`install.sh`](../../install.sh) → `usage()`.

## ⚡ Quick Start (Unattended)

Pass flags to `curl | bash` via `bash -s --`:

### 1. Minimal Mode (`-min`) *(default)*
Base system + `vendor-core` only (lazy tools install on demand via Lazy TUI), zero prompts:

```bash
curl -fsSL eterna.nanoweb.dev | bash -s -- -min --silent
```

### 2. Full Mode
System packages + full vendor suite + all lazy tools, zero prompts:

```bash
curl -fsSL eterna.nanoweb.dev | bash -s -- --silent
```

### Early Experimental (`--dev`) & Update (`--update`)

```bash
# Unattended dev build from master (Minimal / Full)
curl -fsSL eterna.nanoweb.dev | bash -s -- --dev -min --silent
curl -fsSL eterna.nanoweb.dev | bash -s -- --dev --silent

# In-place update (non-destructive, zero prompts)
curl -fsSL eterna.nanoweb.dev | bash -s -- --update
```

> [!NOTE]
> `--silent` sets `--lang=en`, skips all optional prompts (`git`, `docker`, `k8s`, `security`), and requires zero interaction. You can still combine it with `--lang=ru` or `--with=...`. By contrast, `-y` alone answers "yes" to optional prompts (`git`, `docker`, `k8s`).

---

## 📋 Flags Reference

| Flag | Action |
|---|---|
| *(no flags)* | Full install: system + vendor (`core` + `extra`) + all lazy packages |
| `-min`, `--minimal` | Base system + `vendor-core` only (lazy tools via Lazy TUI) |
| `--silent` | Unattended install: zero prompts, `en` UI (unless `--lang=` set), skips unforced optional stack |
| `--dev` | Install/update from `master` HEAD instead of the latest release tag |
| `--update` | In-place update: zero prompts, preserves user data (notes, auth, certs, settings), restarts interface |
| `-w`, `--with=LIST` | Install immediately without prompts (comma-separated): `git`, `docker`, `k8s` (`k3s`, `k9s`), `crowdsec`, `fail2ban`, `ufw-hardening` (`ufw`), `unattended-upgrades` (`unattended`) |
| — | `--with=` presets: `optional` (`git`+`docker`+`crowdsec`), `security` (full security set), `all` (everything + `k8s`) |
| `--no=LIST` | Never prompt for groups: `optional` (entire optional stage), `k8s`, `security` (silences prompts only; explicit `--with=` still installs) |
| `--lang=LANG` | Interface language: `en` \| `ru` — writes `LOCALE` into settings without asking |
| `--stack=NAME` | Select stack silently: `core` |
| `--theme=NAME` | Theme pack from `config/themes/` (e.g. `default`) |
| `-y`, `--yes` | Answer "yes" to all remaining interactive prompts |
| `-h`, `--help` | Show help |

### Syntax & Validation
- Separators `=` and `:` are interchangeable: `--with=git,docker` ≡ `--with:git,docker`.
- Short `-w` forms: `-w git,docker`, `-w=git,docker`, `-w:git,docker`.
- Unknown values in `--with=`, `--no=`, `--lang=`, `--stack=` or contradictions (`--no=optional` + `--with=...`, `--no=k8s` + `--with=k8s`) abort immediately with a **fast error**.

---

## 🛠️ More Examples

```bash
# Unattended node preinstall: minimal base + git/docker/k8s, English UI, zero prompts
curl -fsSL eterna.nanoweb.dev | bash -s -- -min -w=git,docker,k8s --lang=en -y

# Everything at once (local script)
bash install.sh -w=all --lang=en

# Upstream GitHub release URL with flags
curl -fsSL https://github.com/nanoweb-dev/eterna/releases/latest/download/install.sh \
  | bash -s -- --silent
```

---

## 🗑️ Uninstall

Source of truth: [`uninstall.sh`](../../uninstall.sh) → `usage()`.

| Command / Flag | Mode | Prompt Behavior |
|---|---|---|
| `eterna -u` *(no flags)* | Interactive menu | Shows menu: `[1] Soft (default)  [2] Hard  [0] Cancel`. Selecting `[2] Hard` asks confirmation (`Type yes`) to guard against accidental menu choice. |
| `eterna -u soft` / `bash uninstall.sh --soft` | Soft uninstall | **Zero prompts.** Cleans ETERNA environment only (configs, symlinks, vendor binaries, cache). System packages are never touched. |
| `eterna -u hard` / `bash uninstall.sh --hard` | Hard uninstall | **Zero prompts (full wipe).** Removes ETERNA environment plus its lazy system packages (`nmap`, `httpie`, `proxychains4`, `lynis`, etc.). Protected packages (`openssh-server`, `ufw`, `git`, `docker`, `sudo`) are never removed. |

```bash
# Interactive selection
eterna -u

# Unattended / headless uninstall (zero prompts):
eterna -u soft   # Keep system packages, remove ETERNA only
eterna -u hard   # Full removal without questions (wipes ETERNA and its lazy OS packages)
```
