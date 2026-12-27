<!--
Purpose: Standard operating reference for Docker containers, compose stacks, and logs.
Usage: Read before inspecting or managing Docker workloads on a node.
Editable: Read-Only (Reference).
-->
# Service: `docker`

- **Read-Only / Guided:**
  - `docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'`
  - `docker logs --tail 50 <container>`
  - `docker system df`
- **Admin (confirm per action):**
  - `docker compose up -d` / `docker restart <container>`
- **Safety:** Never run `docker system prune -a --volumes` or `docker rm -f` without explicit confirmation (data loss risk).
- **Ref:** `docker --help` | [Docker Docs `llms.txt`](https://docs.docker.com/llms.txt)
