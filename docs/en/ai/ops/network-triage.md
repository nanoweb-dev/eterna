<!--
Purpose: Standard operating procedure for bounded network diagnostics.
Usage: Consult when diagnosing DNS, latency, routing, or port reachability.
Editable: Read-Only (Reference).
-->
# Ops: Network Triage

- **Listeners:** `ss -tulpn` (check local bindings and conflicts).
- **DNS:** `doggo <domain>` or `dig +short <domain>`.
- **Loopback HTTP:** `curl -fsSI http://127.0.0.1:<port>/`.
- **Guardrails:** Never run `nmap` port sweeps, `oha` load tests, or `nuclei`/`ffuf` against third-party hosts.
- **Ref:** `ss --help`, `doggo --help`
