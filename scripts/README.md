# Helper scripts
These are diagnostic and backup templates, not a one-click licensed installer.

- `bash scripts/preflight.sh` — read-only diagnostics, no software changes. Missing tools are reported, not treated as vendor certification.
- `bash scripts/check-tcp.sh DB_HOST 1521` — simple network check (not DB authentication).
- `scripts/oracle-backup.sh` — Oracle user only, after RMAN configuration; writes backup files and log. Does not delete archive logs or backups. Check storage and test restore. Optional ORACLE_HOME, ORACLE_SID, BACKUP_DIR environment overrides.

Review all paths and settings first; use controlled non-production testing.
