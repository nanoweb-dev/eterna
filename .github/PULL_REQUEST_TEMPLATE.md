## Summary
<!-- Briefly describe what this Pull Request changes, why it is needed, and a reproducible test case for bug fixes. -->

## Target Platform / Distro
- [ ] Debian / Ubuntu (`apt`, `x86_64`) — primary supported
- [ ] RHEL / Rocky / Fedora (`dnf`) — planned (must keep `apt` paths untouched)
- [ ] Cross-distro / UI / Docs

## Verification & Tests
<!-- Describe how you tested these changes (e.g., OS/version, container/VDS test, expected vs actual behavior). -->
- [ ] Syntax check passed (`bash -n` on all modified `.sh` files)
- [ ] Reproducible test case / steps verified on target environment

## Checklist
- [ ] Pure text/script changes only (no compiled binaries or archives)
- [ ] Does not break other distros (uses `PKG_MANAGER` / `OS_FAMILY` guards where applicable)
- [ ] Follows [CONTRIBUTORS.md](CONTRIBUTORS.md) (English comments/CLI text, concise why-over-what comments, no `eval` on user input)
- [ ] Locale parity preserved (`ru/` and `en/` frames updated together, if applicable)

## License Agreement (Required)
- [ ] **Contributor License Agreement ([LICENSE.md §2](LICENSE.md#L29-L35)):** By submitting this Pull Request, I confirm that I have the right to submit this contribution and grant the copyright holder a perpetual, worldwide, non-exclusive, no-charge, royalty-free, irrevocable, and sublicensable license to use, reproduce, modify, distribute, and commercially monetize it as part of ETERNA.
