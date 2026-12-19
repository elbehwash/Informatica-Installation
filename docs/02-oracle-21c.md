# 02 — Oracle Database 21c EE on Oracle Linux 8.10 (RPM)

**Database host:** cdp-tr-14.pue.local. This is a fresh PUE test implementation, not an upgrade of an existing Oracle database. Use `INFACDB` (CDB), `INFAPDB` (PDB), Oracle Managed Files (OMF), and TCPS before connecting Informatica. Axon uses its own certified PostgreSQL database. See [planning gates](00-planning.md), [TLS](11-tls.md) and [vendor references](references.md).

| Item | Selected PUE configuration |
|---|---|
| Operating system | Oracle Linux 8.10 x86_64, RHCK 4.18 candidate, actual errata/PAM required |
| Database | Oracle Database 21c EE, public OL8 RPM, current entitled RU preferred |
| Oracle base / expected RPM home | /opt/oracle / /opt/oracle/product/21c/dbhome_1 |
| CDB / PDB | INFACDB / INFAPDB |
| Storage | /opt/oracle/oradata (dedicated data mount), /opt/oracle/fast_recovery_area (FRA), independent backup destination |
| Charset | AL32UTF8 / AL16UTF16 |
| Listener | TCP 127.0.0.1:1521 for local registration only; TCPS cdp-tr-14.pue.local:2484 for remote application clients |
| Example DB memory | 6144 MiB ASMM; review combined Axon/PostgreSQL and OS capacity |
| Installer media | oracle-database-ee-21c-1.0-1.ol8.x86_64.rpm |

**Support limitation:** the public RPM is base 21.3, not a current security RU. Publicly downloadable media does not grant patch entitlement or establish Informatica certification. Check the 10.5.6 and 10.5.11 PAM rows for Oracle 21c including repo types, PDB, client and RU, and the exact OL8.10/kernel builds. Oracle 21c is an innovation release; Premier Support ends July 2027 (October 2026 policy), with no Extended Support. If only the public base RPM is available, proceed solely in an approved isolated functional sandbox with synthetic data and restricted access; for any supported/non-isolated use, obtain a vendor-entitled current approved 21c RU and Oracle/Informatica sign-off. Do not download unofficial patches. Do not use a 19c patch, `CV_ASSUME_DISTID` or any ignore-prerequisite option.

## 1. Fresh host prerequisites (root)

Confirm OS reprovisioning and existing Cloudera disposition were approved. There is no supported in-place OL9-to-OL8 downgrade procedure in this runbook. Never reuse old 19c binaries/inventory or overwrite an active DB. Check DNS resolves the real non-loopback IPv4 address (not ::1 or 127.0.0.1).

```bash
cat /etc/oracle-release
cat /etc/os-release
uname -m; uname -r
hostname -f
ip -br addr
getent ahostsv4 cdp-tr-14.pue.local
getent hosts cdp-tr-14.pue.local
free -h
/usr/sbin/swapon --show
df -hT; lsblk
ss -lntp
rpm -q oracle-database-preinstall-19c oracle-database-ee-19c
dnf repolist --enabled
```

Stop if OS is not the approved 8.10 x86_64 build/kernel, FQDN is wrong, legacy database software or data exists, ports conflict, or insufficient storage or RAM. Oracle documents OL8.2+ with kernel thresholds in the linked installation guide; RHCK is the candidate to align with the EDC PAM evidence. For RAM above 16 GiB Oracle's usual installation checklist calls for 16 GB swap (account for reserved HugePages as documented). Provision swap and persistent mounts during build. Do not assume the earlier OL9 allocation survived.

If approved dedicated lab host has insufficient swap and enough space on a supported local filesystem, the following is an optional 16 GiB swapfile example. Run only as root; do not overwrite an existing file or modify swap on a live cluster without approval. For XFS or other filesystems first verify swapfile support for the actual filesystem/kernel; if any step fails, stop and inspect.

```bash
(
  set -euo pipefail
  umask 077
  test ! -e /swapfile-informatica
  dd if=/dev/zero of=/swapfile-informatica bs=1M count=16384 conv=excl status=progress
  chmod 600 /swapfile-informatica
  mkswap /swapfile-informatica
  swapon /swapfile-informatica
  /usr/sbin/swapon --show
  free -h
)
```

After verifying activation, if persistence is desired, back up /etc/fstab and append exactly one reviewed entry `/swapfile-informatica none swap defaults 0 0` (if it does not already exist). Validate `findmnt --verify`. No global sysctl or service changes beyond the approved prerequisite RPM.

## 2. Download and validate media (root)

Get the exact Linux x86-64 OL8 Enterprise Edition RPM from [Oracle's 21c downloads](https://www.oracle.com/database/technologies/oracle21c-linux-downloads.html). Do not reuse any 19c RPM, zip, OPatch, or RU. Stage in /software/oracle with controlled permissions, verify EE licensing and use the Oracle-published checksum and signature. The public OL8 RPM checksum below is for this exact filename only.

```bash
RPM=/software/oracle/oracle-database-ee-21c-1.0-1.ol8.x86_64.rpm
ls -lh "$RPM"
printf '%s  %s\n' '2d849d4416040b1e8e774086069ff9a2671b2c5e467ff34c4aaf730cfeb65884' "$RPM" | sha256sum --check
rpm -qip "$RPM"
rpm -qp --requires "$RPM"
rpm -Kv "$RPM"
```

If authentic RPM signature/key cannot be validated (including NOKEY), obtain and verify the appropriate Oracle signing key from the approved Oracle distribution channel and repeat. Do not disable GPG checks. If the checksum or signature is invalid, stop. Oracle's [RPM install procedure](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/running-rpm-packages-to-install-oracle-database.html) covers OL8.

## 3. Install software only (root)

The preinstallation RPM configures dependencies, user/groups, limits and kernel settings. Capture the preinstallation baseline and review the proposed transaction before installing. Keep repository signature verification enabled.

```bash
mkdir -p /root/informatica-preinstall-baseline
chmod 700 /root/informatica-preinstall-baseline
rpm -qa | sort > /root/informatica-preinstall-baseline/packages-before.txt
sysctl -a > /root/informatica-preinstall-baseline/sysctl-before.txt 2>/dev/null
cp -a /etc/security/limits.d /etc/sysctl.d /root/informatica-preinstall-baseline/
dnf --assumeno install oracle-database-preinstall-21c
```

After review, install the signed prerequisite package and preview the database RPM. Then perform the actual database software installation.

```bash
dnf install oracle-database-preinstall-21c
dnf --assumeno --setopt=localpkg_gpgcheck=1 install "$RPM"
dnf --setopt=localpkg_gpgcheck=1 install "$RPM"
rpm -q oracle-database-preinstall-21c oracle-database-ee-21c
rpm -ql oracle-database-ee-21c | grep '/bin/sqlplus$'
id oracle
cat /etc/oraInst.loc
```

Expected SQL*Plus path: /opt/oracle/product/21c/dbhome_1/bin/sqlplus. Verify actual paths from installed package; if different adjust every example/profile/unit consistently. RPM performs software install/inventory and root scripts; it does **not** create a running database. Do not rerun runInstaller/root.sh, or run `/etc/init.d/oracledb_ORCLCDB-21c configure` (that creates sample/default names rather than INFACDB/INFAPDB).

Mount and capacity-check approved data, FRA and separate backup volumes; paths below are examples. On a root/shared disk, explicitly review total schema AUTOEXTEND ceilings, FRA, backups, other services and free space; see [schema sizing](03-repositories.md). Use independent backup storage, not unbounded files under root.

```bash
install -d -o oracle -g oinstall -m 0750 /opt/oracle/oradata /opt/oracle/fast_recovery_area /opt/oracle/backup
install -d -o oracle -g oinstall -m 0700 /opt/oracle/security
findmnt -T /opt/oracle/oradata
findmnt -T /opt/oracle/fast_recovery_area
findmnt -T /opt/oracle/backup
df -hT /opt/oracle/oradata /opt/oracle/fast_recovery_area /opt/oracle/backup
```

## 4. Oracle user environment and patch check

Log in as `oracle` (su - oracle). From a readable checkout of this branch, inspect and copy `config/oracle21c.env.example` to a fresh private profile. Do not overwrite an existing profile; reconcile old entries first.

```bash
test ! -e "$HOME/.pue-oracle-env" && install -m 600 config/oracle21c.env.example "$HOME/.pue-oracle-env"
# On a fresh account only, after checking for obsolete 19c exports:
grep -qxF 'source "$HOME/.pue-oracle-env"' "$HOME/.bash_profile" ||
  printf '\nsource "$HOME/.pue-oracle-env"\n' >> "$HOME/.bash_profile"
source "$HOME/.pue-oracle-env"
printf 'ORACLE_HOME=%s\nORACLE_BASE_HOME=%s\nORACLE_BASE_CONFIG=%s\nTNS_ADMIN=%s\n' \
  "$ORACLE_HOME" "$ORACLE_BASE_HOME" "$ORACLE_BASE_CONFIG" "$TNS_ADMIN"
sqlplus -v
opatch version
opatch lspatches
opatch lsinventory
ulimit -a
/usr/sbin/swapon --show
```

Oracle 21c uses a read-only Oracle home layout; mutable network configuration is under the actual `orabasehome` output's network/admin, not an assumed legacy home. Verify ORACLE_SID=INFACDB on each login. Do not run DBCA with stale JDK or 19c environment variables.

If entitled, install the approved current 21c RU and matching OPatch per its official README before DB creation (or follow its mandated order); verify inventory, later verify SQL patch registry, and record versions. Do not invent patch IDs or hardcode a prerequisite OPatch version from 19c. If only public base media is available, document the isolated lab exception before proceeding.

## 5. Local listener and database prerequisites (oracle)

Ensure no existing running instance, oratab entry for this DB, existing datafiles/SPFILE/passwordfile or configured listener. Inspect rather than overwrite if anything exists; confirm the actual Oracle base configuration directory.

```bash
grep -vE '^#|^[[:space:]]*$' /etc/oratab
ps -ef | grep '[o]ra_pmon_'
ls -la "$ORACLE_BASE_CONFIG/dbs" "$TNS_ADMIN" /opt/oracle/oradata
ss -lnt | grep -E ':(1521|2484)\b'
dbca -help
dbca -silent -executePrereqs -databaseConfigType SINGLE
```

Stop on a failed mandatory prerequisite (review /opt/oracle/cfgtoollogs/dbca). Do not proceed by skipping checks. Do not install Grid/RAC to satisfy a misdetected context. For this fresh single-instance lab, create the local-only listener configuration only if listener.ora is absent:

```bash
(
  set -euo pipefail
  umask 027
  mkdir -p "$TNS_ADMIN"
  set -o noclobber
  cat > "$TNS_ADMIN/listener.ora" <<'LISTENER_CONFIG'
LISTENER =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = 127.0.0.1)(PORT = 1521))
  )
ADR_BASE_LISTENER = /opt/oracle
LISTENER_CONFIG
  lsnrctl start LISTENER
  lsnrctl status LISTENER
  ss -lnt | grep ':1521'
)
```

Confirm 1521 bound only to loopback. No remote plaintext Oracle connection is permitted.

## 6. Create CDB and PDB with DBCA (oracle)

See [21c DBCA silent-mode parameters](https://docs.oracle.com/en/database/oracle/oracle-database/21/multi/dbca-command.html). Check the installed `dbca -createDatabase -help` first. Use a private response file so passwords are not shell history or process arguments. Only run on a clean standalone host with approved memory and disk sizing; the 6144 MiB illustration reserves some RAM for Axon, PostgreSQL and OS but is not a guaranteed cap.

```bash
umask 077
DBCA_RSP=$(mktemp "$HOME/.dbca-INFACDB.XXXXXX.rsp")
install -m 600 "$ORACLE_HOME/assistants/dbca/dbca.rsp" "$DBCA_RSP"
printf 'Private DBCA response file: %s\n' "$DBCA_RSP"
vi -n "$DBCA_RSP"
```

Edit the installed template's `sysPassword=`, `systemPassword=` and `pdbAdminPassword=` fields with distinct approved vault-generated secrets. Confirm other template fields do not conflict with the CLI parameters below. Do not share/copy the response file or put it into the repo. Confirm database files do not already exist and DBCA prereq exit was successful.

```bash
dbca -silent -createDatabase \
  -responseFile "$DBCA_RSP" \
  -templateName General_Purpose.dbc \
  -databaseConfigType SINGLE \
  -gdbName INFACDB -sid INFACDB \
  -createAsContainerDatabase true -numberOfPDBs 1 -pdbName INFAPDB \
  -useLocalUndoForPDBs true \
  -characterSet AL32UTF8 -nationalCharacterSet AL16UTF16 \
  -databaseType MULTIPURPOSE -storageType FS \
  -datafileDestination /opt/oracle/oradata \
  -recoveryAreaDestination /opt/oracle/fast_recovery_area -recoveryAreaSize 20480 \
  -useOMF true -memoryMgmtType AUTO_SGA -totalMemory 6144 \
  -redoLogFileSize 200 -emConfiguration NONE -sampleSchema false \
  -enableArchive false -listeners LISTENER
```

If the command fails, read DBCA logs and inspect partial creation; do not blindly retry or run repository DDL. After recording success/failure evidence, remove the temporary secret file using your approved secret disposal procedure (the vault remains the source of truth). Check file permissions and sanitize logs before sharing. Do not create repositories yet.

## 7. Local validation and PDB persistence

```bash
lsnrctl status LISTENER
lsnrctl services LISTENER
sqlplus -L / as sysdba
```

```sql
SELECT name, open_mode, cdb, log_mode FROM v$database;
SELECT instance_name, status, database_status, version_full FROM v$instance;
SHOW PDBS
SHOW PARAMETER db_create_file_dest
-- If INFAPDB is mounted (not already open):
-- ALTER PLUGGABLE DATABASE INFAPDB OPEN;
ALTER PLUGGABLE DATABASE INFAPDB SAVE STATE;
ALTER SYSTEM SET LOCAL_LISTENER='(ADDRESS=(PROTOCOL=TCP)(HOST=127.0.0.1)(PORT=1521))' SCOPE=BOTH;
ALTER SYSTEM REGISTER;
ALTER SESSION SET CONTAINER=INFAPDB;
SHOW PARAMETER db_create_file_dest
SELECT parameter,value FROM nls_database_parameters
 WHERE parameter IN ('NLS_CHARACTERSET','NLS_NCHAR_CHARACTERSET');
SELECT patch_id,action,status,description FROM dba_registry_sqlpatch ORDER BY action_time;
EXIT
```

The OMF destination must be valid and writable, not NULL; if missing, set it explicitly in the correct container only after reviewing actual data mount, vendor documentation and permissions. Verify registry and binary patch inventory agree with the RU README in CDB and PDB; run/datapatch only per the applicable RU instructions. From checkout:

```bash
sqlplus -L / as sysdba @sql/check-oracle-ready.sql
```

Expected: Oracle 21c instance OPEN, CDB INFACDB READ WRITE, INFAPDB READ WRITE, OMF configured, expected character sets and successful structural check. An idle instance, ORA-01034, blank OMF, missing listener/service or wrong DB release is a stop condition.

## 8. Enable recoverability and TCPS before repository creation

Review FRA sizing and independent backups. In an approved maintenance window, after confirming no other users and valid SPFILE/control files, enable ARCHIVELOG if it is not already enabled. As oracle, connected to the CDB root:

```sql
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;
SHOW PDBS
-- If mounted: ALTER PLUGGABLE DATABASE INFAPDB OPEN;
ALTER PLUGGABLE DATABASE INFAPDB SAVE STATE;
ARCHIVE LOG LIST;
EXIT
```

Use [operations](07-operations.md) to configure RMAN, take a tested backup and verify recovery. Use [mandatory TLS](11-tls.md) with the Oracle 21c wallet and sample config files, approved CA cert for cdp-tr-14.pue.local plus exact PDB service; expose only TCPS 2484 to authorized PC/EDC/B2B origins. Maintain local TCP for registration only. Verify service registration, positive and negative TLS tests and actual SQL session protocol. Never connect Informatica over plaintext.

Re-run `sqlplus -L / as sysdba @sql/check-oracle-ready.sql`, then run only the approved owner-creation scripts in [03 — repositories](03-repositories.md). Take initial backups; verify startup using the reviewed 21c example [service unit](../config/oracle-database.service.example) and real TNS_ADMIN, not default sample CDB service. Test restart and PDB saved-state in an approved window. Keep Oracle RU and OL8.10 kernel stable during the later Informatica hotfix.

**Exit criteria:** approved certification or documented isolated lab exception, fresh OL8.10 and Oracle 21c inventory/patch evidence, local and remote TCPS checks, PDB service and NLS/OMF checks, adequate storage/RAM and verified independent backup. Only then proceed to platform installation.
