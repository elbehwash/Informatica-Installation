#!/usr/bin/env bash
set -euo pipefail
umask 077
[[ "$(id -un)" == oracle ]] || { echo 'Run as oracle after approved RMAN configuration.' >&2; exit 1; }
export ORACLE_HOME="${ORACLE_HOME:-/u01/app/oracle/product/19c/dbhome_1}"
export ORACLE_SID="${ORACLE_SID:-INFACDB}"
export PATH="$ORACLE_HOME/bin:$PATH"
BACKUP_DIR="${BACKUP_DIR:-/u04/backup}"
[[ "$BACKUP_DIR" == /* && "$BACKUP_DIR" =~ ^[A-Za-z0-9_/.-]+$ ]] || { echo 'Invalid backup directory' >&2; exit 2; }
[[ -d "$BACKUP_DIR" && -w "$BACKUP_DIR" ]] || { echo "Backup destination unavailable: $BACKUP_DIR" >&2; exit 1; }
mkdir -p "$BACKUP_DIR/logs"
log="$BACKUP_DIR/logs/rman_$(date +%Y%m%d_%H%M%S)_$$.log"
"$ORACLE_HOME/bin/rman" target / log="$log" <<RMAN
WHENEVER SQLERROR EXIT SQL.SQLCODE;
WHENEVER RMAN ERROR EXIT FAILURE;
BACKUP DATABASE FORMAT '$BACKUP_DIR/%d_%T_%U.bkp' PLUS ARCHIVELOG FORMAT '$BACKUP_DIR/%d_%T_%U.arc.bkp';
BACKUP CURRENT CONTROLFILE FORMAT '$BACKUP_DIR/%d_%T_%U.ctl.bkp';
BACKUP SPFILE FORMAT '$BACKUP_DIR/%d_%T_%U.spfile.bkp';
REPORT OBSOLETE;
EXIT;
RMAN
printf 'RMAN completed; review %s and verify restore.\n' "$log"
