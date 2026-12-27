<!--
Purpose: Overview of Tab 03 (Diagnostics) and its 4 frames.
Usage: Read before interacting with `diagnostics` (@2) panes.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 03: `diagnostics`

> **Focus:** Network, DNS, HTTP, and local load diagnostics.

## Frames
1. **`01-nmap` (Port & Host Scanner):**
   - Interactive wrapper for `nmap` port/service checks.
   - **Guardrail:** Strictly forbidden against third-party hosts without explicit written authorization. Localhost (`127.0.0.1`) or owned nodes only.
2. **`02-doggo` (DNS Client):**
   - Fast DNS lookup tool (`doggo`) supporting UDP/TCP/DoH/DoT. Safe for `Read-Only`/`Guided` DNS checks.
3. **`03-httpie` (HTTP Client):**
   - Interactive `http` / `https` request builder (`httpie`).
   - **Guardrail:** No unsolicited bulk requests or scraping loops against external targets.
4. **`04-oha` (HTTP Load Generator):**
   - High-concurrency HTTP load tester (`oha`).
   - **Guardrail:** **Strictly `http://127.0.0.1/` / local loopback only** — never target external URLs (VDS abuse/ban risk).

## References
- Local: `nmap --help`, `doggo --help`, `http --help`, `oha --help`
