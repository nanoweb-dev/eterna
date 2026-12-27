<!--
Purpose: Overview of Tab 08 (Security) and its 4 frames.
Usage: Read before interacting with `security` (@7) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 08: `security`

> **Focus:** Firewall, packet inspection, intrusion prevention, and security auditing.

## Frames
1. **`01-ufw` (Firewall Manager):**
   - Interactive `ufw` status, rule management, and port control.
   - **Zero-Lockout:** Never enable UFW or delete SSH rules without verifying active SSH port allowance first (`Admin` confirmation required).
2. **`02-termshark` (Packet Inspector):**
   - TUI packet capture (`termshark` / `tshark`). Inspect only with confirmation; clean up captures after use.
3. **`03-crowdsec` (IDS/IPS):**
   - CrowdSec decisions, alerts, and bouncer status (`cscli`).
4. **`04-audit` (Security Scanners):**
   - Menu for `trivy`, `gitleaks`, `lynis`, `rkhunter`.
   - **Guardrail:** Resource-heavy; run on production only with confirmation and never echo discovered secrets.

## References
- Ops guide: `docs/en/ai/ops/firewall-ufw.md`
- Local: `ufw status`, `cscli --help`
