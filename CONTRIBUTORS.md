# Contributing to ETERNA

> [!IMPORTANT]
> **Contributor License Agreement ([LICENSE.md §2](LICENSE.md#L29-L35)):** By submitting a Pull Request, patch, or other contribution, you grant the copyright holder a **perpetual, worldwide, non-exclusive, no-charge, royalty-free, irrevocable, and sublicensable** license to use, reproduce, modify, distribute, and commercially monetize your contribution as part of ETERNA.

---

## 1. Scope & Supply-Chain Policy

- **Accepted in PRs:** Declarative Bash scripts, tmux/tool configs, i-menu frames, and documentation (`bin/`, `stack/`, `config/`, `docs/`).
- **Prohibited in PRs:** Compiled binaries, `.tar.gz`/`.zip` archives, or third-party executables. New upstream tools must be declared via manifest metadata and reviewed by maintainers.

---

## 2. Supported Platforms & Compatibility

- **Primary Supported:** Linux — **Debian** and **Ubuntu** (`apt`, `x86_64`) and their direct derivatives (`ID_LIKE` matching `debian`/`ubuntu`).
- **Planned (Guarded Only):** **RHEL / Rocky / Fedora** (`dnf`) and `ARM64`. Changes for planned platforms must stay isolated behind `PKG_MANAGER` / `OS_FAMILY` guards and must never break Debian/Ubuntu.
- **Out of Scope / Unsupported:** Alpine (`musl`/`apk`), BSD, macOS, and non-Bash shells. PRs introducing Alpine/Arch-specific workarounds that degrade Debian/Ubuntu stability will be rejected.
- Guard host-specific facilities (such as `systemd` or `ufw`) so minimal/container environments degrade gracefully instead of failing.
- Keep package operations strictly sequential (never parallelize `apt`/`dnf` or GitHub downloads).

---

## 3. Code & Comment Style

ETERNA follows a concise, engineering-first Bash style (Google Shell conventions + Conventional Commits + terse technical copy):

- **Language:** Code, comments, CLI output, and error messages must be **English only**. Localized UI frames live in `ru/` and `en/` with 1-to-1 structural parity.
- **Comments (Why > What):** Keep blocks to 1–3 lines explaining invariants, race guards, or upstream quirks. No ASCII divider banners (`===`, `---`, `###`). Use standard semantic tags where appropriate:
  - `# CRITICAL:` — invariants that must never be altered or renamed
  - `# WHY:` — non-obvious architectural rationale
  - `# GUARD:` — concurrency, lock, or signal safety
  - `# WORKAROUND:` — upstream tool or terminal quirk
  - `# NOTE:` — non-obvious contract or format
- **Safety & Hygiene:**
  - Preserve existing copyright and SPDX headers verbatim.
  - Never use `eval` on user input; prefer Bash arrays and `printf '%q'`.
  - Never invoke `sudo` during menu rendering.
  - Clear input variables before `read -e`, and guard frames inside supervisor loops so tools never drop to an unintended bare shell.
- **UI Consistency:**
  - Use theme variables from `config/themes/default/theme.sh` (`C_*` in frames, `GRAY`/`GREEN`/etc. in CLI).
  - Keep menu items concise, action-first, and scannable; use strictly one space after emojis/symbols (`✔ Done`, `⚠️ Warning`).
  - Pager frames (`less`) must export `LESS="-r --mouse -+F -~ +g"`.

---

## 4. Commit Convention

Use **Conventional Commits** (`<type>(<scope>): <short English action>`):

- `feat`: new frame, stack, CLI subcommand, or integration
- `fix`: bug fix, terminal quirk workaround, or reliability guard
- `perf`: startup, installer, or runtime optimization
- `docs`: documentation updates
- `style`: formatting, spacing, or UI alignment
- `refactor`: code restructuring without behavior change
- `chore`: routine maintenance

---

## 5. Pull Request Requirements

Every Pull Request must include:
1. A clear summary of **what** changed and **why**.
2. A **reproducible test case** (for bug fixes) and verification notes on the tested OS/distro.
3. Passing syntax checks (`bash -n` on all modified `.sh` files).
4. Confirmation of the Contributor License Agreement in [PULL_REQUEST_TEMPLATE.md](.github/PULL_REQUEST_TEMPLATE.md).
