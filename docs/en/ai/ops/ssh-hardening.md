<!--
Purpose: Standard operating procedure for safe SSH hardening.
Usage: Consult before modifying `/etc/ssh/sshd_config` or `authorized_keys`.
Editable: Read-Only (Reference).
-->
# Ops: SSH Hardening

- **Pre-Flight:** Always verify at least one working public key in `authorized_keys` (`0600`) before disabling `PasswordAuthentication`.
- **Port Changes:** Open the new SSH port in `ufw` **before** restarting `ssh`, and keep port `22` until the new port is tested.
- **Validation:** Always run `sudo sshd -t` before `systemctl reload ssh`.
- **AI User (`eterna-ai`):** Keep password locked (`passwd -l eterna-ai`), store public keys only, and rotate ephemeral keys after chat sessions.
- **Ref:** `man sshd_config` | [OpenSSH Docs](https://www.openssh.com/manual.html)
