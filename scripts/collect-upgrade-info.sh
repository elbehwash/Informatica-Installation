#!/usr/bin/env bash
# Read-only inventory for Informatica 10.5.6 -> 10.5.11. No credentials required.
set -Eeuo pipefail
umask 077
export LC_ALL=C
VERSION=1.0.0
SOURCE=informatica_1056_server_linux-x64.tar
TARGET=informatica_10511_server_linux-x64.tar
OUT="$PWD"; FLEET=""; SSH_USER=""; STREAM=0; HASH_MEDIA=0; SQL=0
MEDIA=""; OH=""; SID=""; DH=""; DN=""; ROOTS=()
usage() {
  cat <<'HELP'
Usage: bash collect-upgrade-info.sh [options]
  --out-dir DIR       Private output directory (default current directory)
  --scan-root DIR     Additional existing installation root (repeatable)
  --media-dir DIR     Media directory (bounded search)
  --hash-media        Hash exact source/target archives (can be I/O intensive)
  --oracle-sql        Local Oracle metadata queries only, as DB software owner
  --oracle-home DIR   Actual Oracle home (required with --oracle-sql)
  --oracle-sid SID    Actual local Oracle SID (required with --oracle-sql)
  --domain-home DIR   Existing Informatica installation home (non-root)
  --domain-name NAME  Query nodes/services using existing authorized CLI session
  --fleet CSV         Collect every FQDN in hosts.csv via existing SSH access
  --ssh-user USER     SSH login for fleet (no sudo, no password prompts)
  --help              Show usage
Fleet mode performs OS/file metadata inventory only. Run optional Oracle SQL
locally as the database software owner. Review reports before sharing.
HELP
}
die(){ printf 'ERROR: %s\n' "$*" >&2; exit 2; }
needarg(){ [[ $# -ge 2 && -n "$2" && "$2" != --* ]] || die "Missing argument for $1"; }
while (($#)); do
  case "$1" in
    --out-dir) needarg "$@"; OUT=$2; shift 2;;
    --scan-root) needarg "$@"; ROOTS+=("$2"); shift 2;;
    --media-dir) needarg "$@"; MEDIA=$2; shift 2;;
    --hash-media) HASH_MEDIA=1; shift;;
    --oracle-sql) SQL=1; shift;;
    --oracle-home) needarg "$@"; OH=$2; shift 2;;
    --oracle-sid) needarg "$@"; SID=$2; shift 2;;
    --domain-home) needarg "$@"; DH=$2; shift 2;;
    --domain-name) needarg "$@"; DN=$2; shift 2;;
    --fleet) needarg "$@"; FLEET=$2; shift 2;;
    --ssh-user) needarg "$@"; SSH_USER=$2; shift 2;;
    --stream) STREAM=1; shift;; # Internal transport; stdout is archive only
    --help|-h) usage; exit 0;;
    *) die "Unknown option: $1";;
  esac
done
for cmd in timeout tar gzip find stat awk sed sort mktemp hostname date; do
  command -v "$cmd" >/dev/null || die "Missing required command: $cmd"
done
[[ $SQL == 0 || ( -n "$OH" && "$SID" =~ ^[a-zA-Z0-9_+-]+$ ) ]] || die "Oracle SQL requires --oracle-home and --oracle-sid"
[[ $SQL == 0 || $EUID != 0 ]] || die "Run SQL mode as Oracle owner, not root"
[[ $SQL == 1 || ( -z "$OH" && -z "$SID" ) ]] || die "Oracle home/SID require --oracle-sql"
[[ ( -z "$DH" && -z "$DN" ) || ( -n "$DH" && -n "$DN" && $EUID != 0 ) ]] || die "Domain queries require both options and a non-root authorized Informatica account"
[[ -z "$DN" || "$DN" =~ ^[a-zA-Z0-9_.-]+$ ]] || die "Invalid domain name"
[[ -z "$SSH_USER" || -n "$FLEET" ]] || die "--ssh-user requires --fleet"
HOST=$(hostname -f 2>/dev/null || hostname)
HOST=${HOST//[^a-zA-Z0-9._-]/_}; HOST=${HOST:-unknown}
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
WORK=$(mktemp -d "${TMPDIR:-/tmp}/infa-discovery.XXXXXXXX")
trap 'rm -rf -- "$WORK"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
# Output names use mktemp to avoid overwriting existing files / symlinks.
archive() {
  local folder=$1 name=$2 file
  if ((STREAM)); then
    tar -C "$WORK" -czf - "$folder"
  else
    mkdir -p -- "$OUT"
    file=$(mktemp "$OUT/${name}.XXXXXXXX.tar.gz")
    if ! tar -C "$WORK" -czf "$file" "$folder"; then rm -f -- "$file"; return 1; fi
    printf 'Created %s\n' "$file"
  fi
}
if [[ -n "$FLEET" ]]; then
  [[ $STREAM == 0 && $SQL == 0 && $HASH_MEDIA == 0 && ${#ROOTS[@]} == 0 && -z "$MEDIA" && -z "$DH" ]] || die "Fleet cannot use SQL, media, custom roots or stream; run locally for those"
  [[ -r "$FLEET" && "$SSH_USER" =~ ^[a-zA-Z_][a-zA-Z0-9_.-]*$ ]] || die "Provide readable CSV and valid --ssh-user"
  command -v ssh >/dev/null || die "SSH is not installed"
  [[ -f "${BASH_SOURCE[0]}" ]] || die "Fleet mode requires a script file"
  mapfile -t hosts < <(awk -F, 'NR>1 && NF {gsub(/\r/,"",$1); print $1}' "$FLEET")
  [[ ${#hosts[@]} -gt 0 && ${#hosts[@]} -le 100 ]] || die "Inventory must contain 1–100 nodes"
  declare -A seen=()
  for h in "${hosts[@]}"; do
    [[ "$h" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*\.[a-zA-Z0-9]+$ && "$h" != *..* && ${#h} -le 253 ]] || die "Invalid FQDN in inventory: $h"
    [[ ! ${seen[${h,,}]+yes} ]] || die "Duplicate host: $h"
    seen[${h,,}]=1
  done
  bundle="upgrade-discovery-fleet-$STAMP"
  mkdir "$WORK/$bundle"
  printf 'host\tresult\n' > "$WORK/$bundle/fleet-status.tsv"
  fail=0
  for h in "${hosts[@]}"; do
    printf 'Collecting %s ...\n' "$h" >&2
    f="$WORK/$bundle/$h.tar.gz"
    # Known hosts must already be trusted. No sudo, no SSH agent forwarding.
    if timeout 420 ssh -T -o BatchMode=yes -o StrictHostKeyChecking=yes -o ForwardAgent=no -o ConnectTimeout=15 -o ServerAliveInterval=15 -o ServerAliveCountMax=2 -- "$SSH_USER@$h" 'bash -s -- --stream' < "${BASH_SOURCE[0]}" > "$f" 2>/dev/null && tar -tzf "$f" >/dev/null 2>&1; then
      printf '%s\tOK\n' "$h" >> "$WORK/$bundle/fleet-status.tsv"
    else
      rm -f -- "$f"; fail=1
      printf '%s\tFAILED_OR_TIMED_OUT (rerun locally; check SSH/permissions)\n' "$h" >> "$WORK/$bundle/fleet-status.tsv"
    fi
  done
  archive "$bundle" "$bundle"
  exit "$fail"
fi

REPORT="upgrade-discovery-$HOST-$STAMP"; D="$WORK/$REPORT"
mkdir "$D"
printf 'section\tresult\n' > "$D/status.tsv"
status(){ printf '%s\t%s\n' "$1" "$2" >> "$D/status.tsv"; }
# Do not retain arbitrary stderr, environment, command arguments or logs.
capture(){
  local label=$1 rc=0; shift
  if ! command -v "$1" >/dev/null; then status "$label" 'SKIP: command unavailable'; return 0; fi
  timeout 35 "$@" </dev/null > "$D/$label.txt" 2>/dev/null || rc=$?
  status "$label" "exit=$rc"
}
printf 'collector=%s\nexpected_source=%s\nexpected_target=%s\nhost=%s\ncollected_utc=%s\nuid=%s\n' "$VERSION" "$SOURCE" "$TARGET" "$HOST" "$STAMP" "$EUID" > "$D/manifest.txt"
capture os cat /etc/os-release
capture kernel uname -srmo
capture cpu lscpu
capture memory free -m
capture swap swapon --show
capture filesystems df -hPT
capture inodes df -iP
capture mounts findmnt -rno TARGET,FSTYPE
capture block_devices lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT
capture network ip -br addr
capture routes ip route
capture listeners ss -lntup
capture processes ps -eo pid,ppid,user,comm,etime,pcpu,pmem
if [[ -s "$D/processes.txt" ]]; then
  while read -r pid ppid user comm rest; do
    [[ "$pid" =~ ^[0-9]+$ && "${comm,,}" =~ (infa|java|axon|catalog|oracle|tnslsnr|postgres|mongo|solr|nomad|consul|httpd|nginx|tomcat|kafka|zookeeper|pmserver|pmdtm|dx) ]] || continue
    exe=$(readlink "/proc/$pid/exe" 2>/dev/null) || continue
    printf '%s\t%s\t%s\n' "$pid" "$comm" "$exe"
  done < "$D/processes.txt" > "$D/product-executables.txt"
fi
capture time timedatectl
capture selinux getenforce
capture firewall_state firewall-cmd --state
capture firewall_zones firewall-cmd --get-active-zones
capture firewall_ports firewall-cmd --list-all-zones
capture packages rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}.%{ARCH}\n'
capture limits bash -c 'ulimit -a'
capture kernel_settings sysctl vm.swappiness vm.max_map_count fs.file-max kernel.shmmax kernel.shmall net.ipv4.ip_local_port_range
capture service_list systemctl list-units --type=service --all --no-pager --no-legend --plain
if [[ -s "$D/service_list.txt" ]]; then
  # Query status only, never Environment/ExecStart or journal.
  while read -r service _; do
    [[ "$service" =~ ^[a-zA-Z0-9_.@-]+\.service$ ]] || continue
    if [[ "${service,,}" =~ (infa|axon|catalog|oracle|listener|b2b|dx|postgres|mongo|solr|nomad|consul|httpd|nginx|tomcat|kafka|zookeeper) ]]; then
      timeout 10 systemctl show "$service" -p Id -p User -p Group -p ActiveState -p SubState -p MainPID -p FragmentPath </dev/null 2>/dev/null || true
      printf '\n'
    fi
  done < "$D/service_list.txt" > "$D/product-services.txt"
  status product-services 'collected; check individual states'
fi
if [[ -r /etc/oratab ]]; then
  awk -F: '!/^#/ && NF>=2 && $1 ~ /^[a-zA-Z0-9_+.-]+$/ && $2 ~ /^\// {print $1 ":" $2}' /etc/oratab > "$D/oratab.txt"
  status oratab 'collected'
else status oratab 'SKIP: absent or unreadable'; fi

# File paths/metadata only. No private keys, credentials, XML/config contents,
# raw log files, repository rows, customer data, process command lines.
DEFAULT_ROOTS=(/opt /app /apps /u01 /u02 /usr/local /data/informatica /data/axon /software/informatica /home/informatica /home/axon /home/oracle /etc/informatica /etc/ssl /etc/pki /etc/nginx /etc/httpd)
[[ -z "$MEDIA" ]] || ROOTS+=("$MEDIA")
ROOTS+=("${DEFAULT_ROOTS[@]}")
declare -A checked=()
: > "$D/paths.txt"; : > "$D/discovered-versions.txt"; : > "$D/certificates.txt"; : > "$D/media.txt"
for root in "${ROOTS[@]}"; do
  [[ "$root" == /* && "$root" != / ]] || die "Scan roots must be absolute and cannot be /"
  [[ -d "$root" && ! ${checked[$root]+yes} ]] || continue
  checked[$root]=1
  rc=0
  # Do not descend into data/log stores, backups or mounted filesystems.
  timeout 30 find "$root" -xdev -maxdepth 7 \
    \( -type d \( -iname logs -o -iname log -o -iname backup -o -iname backups -o -iname archive -o -iname oradata -o -iname catalogdata -o -iname collections -o -iname node_modules -o -iname .git -o -iname wallets -o -iname wallet \) -prune \) -o \
    \( -type f \( -iname 'infaservice.sh' -o -iname 'infacmd.sh' -o -iname 'infasetup.sh' -o -iname 'pmcmd' -o -iname 'pmrep' -o -iname 'domains.infa' -o -iname 'nodemeta.xml' -o -iname 'server.xml' -o -iname 'version.txt' -o -iname 'version.properties' -o -iname 'build.properties' -o -iname 'config.properties' -o -iname '*axon*backup*.sh' -o -iname 'sqlplus' -o -iname 'opatch' -o -iname 'sqlnet.ora' -o -iname 'tnsnames.ora' -o -iname 'listener.ora' -o -iname '*.crt' -o -iname '*.cer' -o -iname '*.jks' -o -iname '*.p12' -o -iname '*.sso' -o -iname "$SOURCE" -o -iname "$TARGET" \) -print0 \) > "$WORK/found" 2>/dev/null || rc=$?
  status "scan:$root" "exit=$rc"
  while IFS= read -r -d '' f; do
    # Skip symlinks and unsafe path characters for stable line-oriented output.
    [[ -f "$f" && ! -L "$f" && "$f" != *$'\n'* && "$f" != *$'\t'* ]] || continue
    stat -c '%a %U:%G %s %y %n' -- "$f" >> "$D/paths.txt" 2>/dev/null || true
    base=${f##*/}
    case "${base,,}" in
      version.txt|version.properties|build.properties)
        # Exact numeric release tokens only (not arbitrary file content).
        if [[ -r "$f" ]] && [[ $(stat -c %s -- "$f" 2>/dev/null || echo 99999999) -le 65536 ]]; then
          versions=$( (grep -Eio '(^|[^0-9])([0-9]{1,2}\.[0-9]{1,2}\.[0-9]{1,3})(\.[0-9]{1,3})?([^0-9]|$)' -- "$f" || true) | grep -Eo '[0-9]{1,2}\.[0-9]{1,2}\.[0-9]{1,3}(\.[0-9]{1,3})?' | sort -u | head -30 || true)
          [[ -z "$versions" ]] || printf '%s\t%s\n' "$f" "${versions//$'\n'/,}" >> "$D/discovered-versions.txt"
        fi;;
      *.crt|*.cer)
        if [[ -r "$f" ]] && command -v openssl >/dev/null && [[ $(stat -c %s -- "$f" 2>/dev/null || echo 99999999) -le 1048576 ]]; then
          printf '\nFILE %s\n' "$f" >> "$D/certificates.txt"
          timeout 5 openssl x509 -in "$f" -noout -subject -issuer -dates -fingerprint -sha256 -ext subjectAltName </dev/null >> "$D/certificates.txt" 2>/dev/null || printf 'Certificate parse unavailable (check manually)\n' >> "$D/certificates.txt"
        fi;;
      "$SOURCE"|"$TARGET")
        stat -c '%s %y %n' -- "$f" >> "$D/media.txt" 2>/dev/null || true
        if ((HASH_MEDIA)); then
          if ! timeout 1800 sha256sum -- "$f" >> "$D/media.txt" 2>/dev/null; then status "hash:$f" 'FAILED'; fi
        fi;;
    esac
  done < "$WORK/found"
done
for file in paths discovered-versions media; do sort -u "$D/$file.txt" -o "$D/$file.txt"; done
if [[ ! -s "$D/media.txt" ]]; then status media 'NOT FOUND; specify --media-dir'; fi
if [[ ! -s "$D/discovered-versions.txt" ]]; then status versions 'NOT FOUND; verify Administrator/installed product UI'; fi

if [[ -n "$DH" ]]; then
  cli="$DH/isp/bin/infacmd.sh"
  [[ -x "$cli" ]] || die "infacmd.sh not found in specified home"
  # Authentication must already be configured by the operator in this shell
  # (Kerberos or the vendor-supported session environment). No password args.
  # Only read-only listing commands, no connection/property/config exports.
  capture domain-nodes "$cli" isp ListNodes -dn "$DN"
  capture domain-services "$cli" isp ListServices -dn "$DN"
else status domain-cli 'SKIP: optional authorized non-root domain CLI mode'; fi

if ((SQL)); then
  [[ -x "$OH/bin/sqlplus" && -d "$OH" ]] || die "Invalid Oracle home"
  [[ $(stat -c %u -- "$OH/bin/sqlplus") == "$EUID" ]] || die "Run SQL as actual Oracle binary owner"
  # No DB password, DDL/DML, user hashes, queries against application tables.
  # Oracle may audit login/query activity. DBA must approve the local session.
  rc=0
  (
    cd "$WORK"
    unset TWO_TASK LOCAL SQLPATH
    export ORACLE_HOME="$OH" ORACLE_SID="$SID" PATH="$OH/bin:/usr/bin:/bin"
    timeout 90 "$OH/bin/sqlplus" -L -S '/ as sysdba' <<'SQLQUERY'
whenever oserror exit failure
whenever sqlerror continue
set pagesize 1000 linesize 220 trimspool on feedback on
prompt === Oracle version ===
select banner_full from v$version;
prompt === Instance and database ===
select instance_name, host_name, version, status, database_status from v$instance;
select name, db_unique_name, database_role, open_mode, log_mode, cdb from v$database;
prompt === Containers and services ===
select con_id, name, open_mode from v$pdbs;
select name, network_name, con_id from v$services order by name;
prompt === RU SQL patches (current container) ===
select patch_id, action, status, action_time, description from dba_registry_sqlpatch order by action_time;
prompt === DB parameters ===
select name, value from v$parameter where name in ('compatible','processes','sessions','open_cursors','db_block_size','db_recovery_file_dest_size','sga_target','pga_aggregate_target','undo_retention','cluster_database');
prompt === Character sets ===
select parameter, value from nls_database_parameters where parameter in ('NLS_CHARACTERSET','NLS_NCHAR_CHARACTERSET');
prompt === Tablespace sizes (current container) ===
select tablespace_name, round(sum(bytes)/1024/1024) allocated_mb from dba_data_files group by tablespace_name order by tablespace_name;
select tablespace_name, round(sum(bytes)/1024/1024) free_mb from dba_free_space group by tablespace_name order by tablespace_name;
prompt === Recent RMAN backup status (last 14 days) ===
select input_type, status, start_time, end_time from v$rman_backup_job_details where start_time >= sysdate-14 order by start_time desc;
exit
SQLQUERY
  ) > "$D/oracle-metadata.txt" 2>/dev/null || rc=$?
  if grep -Eq '(ORA-|SP2-|TNS-)' "$D/oracle-metadata.txt"; then status oracle-sql "exit=$rc; review SQL errors and missing PDB information"; else status oracle-sql "exit=$rc; DBA review required"; fi
else status oracle-sql 'SKIP: optional DBA-owned local SQL mode'; fi

cat > "$D/REVIEW.txt" <<'REVIEW'
PRIVATE infrastructure evidence. Review and redact before approved transfer.
This is inventory, not an upgrade readiness certificate. Paths and network
addresses can be sensitive. No credentials, proprietary archives or raw log
files are intentionally copied. Restricted files, mounts, nonstandard roots,
locked keystores and logical Informatica configuration may not be captured.
Check status.tsv for missing commands, failed scans and optional SQL.
Confirm installed product versions in Admin/UIs; filenames are not proof.
Complete docs/upgrade-discovery.md manual inventory plus DBA PDB-level checks.
REVIEW
archive "$REPORT" "$REPORT"
