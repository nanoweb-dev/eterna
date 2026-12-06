# 🚀 ETERNA Install Flags

Source of truth: [`install.sh`](../../install.sh) → `usage()`.

| Flag | Action |
|---|---|
| *(no flags)* | Full install: system + vendor (core+extra) + all lazy packages |
| `--update` | In-place update: zero prompts, preserves user data (notes, auth, certs, settings), restarts interface |
| `-min`, `--minimal` | Base system + vendor-core only (lazy tools come via Lazy TUI) |
| `-w`, `--with=LIST` | Install right now, no prompts; comma-separated list: `git`, `docker`, `k8s` (aliases `k3s`, `k9s`), `crowdsec`, `fail2ban`, `ufw-hardening` (alias `ufw`), `unattended-upgrades` (alias `unattended`) |
| — | `--with=` presets: `optional` = git+docker+crowdsec; `security` = the whole security set; `all` = everything listed above + k8s |
| `--no=LIST` | Never offer these groups: `optional` (the entire optional stage), `k8s`, `security` (silences the menu only — an explicit `--with=` still installs) |
| `--lang=LANG` | Interface language: `en` / `ru` — writes `LOCALE` into settings without asking (replaces `--no-wizard`) |
| `--stack=NAME` | Select the stack silently: `core` |
| `--theme=NAME` | Theme pack from `config/themes/` (e.g. `default`) |
| `-y`, `--yes` | Answer "yes" to all remaining questions |
| `-h`, `--help` | Show help |

Both separators `=` and `:` are accepted: `--with=git,docker` ≡ `--with:git,docker`.
The short form works too: `-w git,docker` / `-w=git,docker` / `-w:git,docker`.

An unknown name in `--with=` / `--no=` / `--lang=` / `--stack=` → **fast error**
listing the valid values: an unattended run fails immediately instead of silently
installing the wrong thing. Contradictions (`--no=optional` + `--with=...`,
`--no=k8s` + `k8s` in `--with=`) are also caught during flag parsing.

## Examples

```bash
# Unattended VDS preinstall: base + git/docker/k8s, Russian UI, zero prompts
curl -fsSL https://raw.githubusercontent.com/nanoweb-dev/eterna/master/install.sh \
  | bash -s -- -min -w=git,docker,k8s --lang=ru -y

# Everything at once
bash install.sh -w=all --lang=en

# Never offer anything optional
bash install.sh --no=optional -y

# In-place update (non-destructive, zero prompts)
curl -fsSL https://raw.githubusercontent.com/nanoweb-dev/eterna/master/install.sh | bash -s -- --update
```

Flags are passed to the installer via `bash -s --`:

```bash
curl -fsSL https://raw.githubusercontent.com/nanoweb-dev/eterna/master/install.sh | bash -s -- -min
```

## Uninstall

Source of truth: [`uninstall.sh`](../../uninstall.sh) → `usage()`.

| Command / Flag | Mode | Prompt Behavior |
|---|---|---|
| `eterna -u` *(no flags)* | Interactive menu | Shows menu: `[1] Soft (default)  [2] Hard  [0] Cancel`. Selecting `[2] Hard` asks confirmation (`Type yes`) to guard against accidental menu choice. |
| `eterna -u soft` / `bash uninstall.sh --soft` | Soft uninstall | **Zero prompts.** Cleans ETERNA environment only (configs, symlinks, vendor binaries, cache). System packages are never touched. |
| `eterna -u hard` / `bash uninstall.sh --hard` | Hard uninstall | **Zero prompts (full wipe).** Removes ETERNA environment plus its lazy system packages (`nmap`, `httpie`, `proxychains4`, `lynis`, etc.). Protected packages (`openssh-server`, `ufw`, `git`, `docker`, `sudo`) are never removed. |

### Examples

```bash
# Interactive selection
eterna -u

# Remote / unattended / headless uninstall (zero prompts):
eterna -u soft   # Keep system packages, remove ETERNA only
eterna -u hard   # Full removal without questions (wipes ETERNA and its lazy OS packages)
```
