<!--
Purpose: Overview of Tab 11 (Database).
Usage: Read before interacting with `database` (@10) pane.
Editable: Read-Only (Reference) — update only when tab frames change.
-->
# Tab 11: `database`

> **Focus:** Interactive TUI SQL client (`lazysql`).

## Frames
1. **`01-lazysql` (`lazysql`):**
   - Connects to PostgreSQL, MySQL/MariaDB, SQLite, or MSSQL to browse tables and run queries.
   - **Guardrail:** Never run `DROP`, `DELETE`, `TRUNCATE`, or schema migrations on production databases without explicit `Admin` confirmation and backup verification.

## References
- Upstream: [jorgerojas26/lazysql](https://github.com/jorgerojas26/lazysql)
- Local: `lazysql --help`
