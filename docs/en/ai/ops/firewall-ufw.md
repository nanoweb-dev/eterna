<!--
Purpose: Standard operating procedure for UFW firewall rules.
Usage: Consult before adding, deleting, or toggling UFW rules.
Editable: Read-Only (Reference).
-->
# Ops: Firewall (UFW)

- **Read-Only Check:** `sudo ufw status numbered` (safe in `Guided`).
- **Zero-Lockout Rule:** Never run `ufw enable` or `ufw reset` without first confirming active SSH port rule (`ufw allow <ssh_port>/tcp`).
- **Temporary Ports:** Port `80/tcp` for Let's Encrypt ACME must be closed immediately after cert issuance.
- **Web Panel (`9009/tcp`):** Open only in public HTTPS mode; local mode binds `127.0.0.1:9009` without UFW changes.
- **Ref:** `ufw --help` | `man ufw`
