---
paths:
  - "**/*.sql"
---

# SQL migrations

- One file per migration, numbered consecutively (`NNN_short_name.sql`); the next one takes the next number. Never
  renumber or edit a migration that may have been applied: add a new one.
- **Forward-only** unless the project has down migrations. A migration that moves data does it in the same file and
  stays idempotent where it can (`IF NOT EXISTS`, `CREATE OR REPLACE`, `DROP … IF EXISTS`).
- When a table, a column another component reads, or a notification channel changes, update the documented
  contracts and the readers in the same change.
