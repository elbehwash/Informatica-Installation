# 02 — Oracle Database 19c on Oracle Linux 9.9

Install on **cdp-tr-14.pue.local**. Oracle supports OL9 with specific minimum releases/kernels; 19.19 is the initial supported RU for UEK7/RHCK, and current Oracle guidance recommends 19.32 or later. For UEK8 on OL9.6+, 19.32 and kernel >= 6.12.0-1.23.3.2.el9uek.x86_64 are required. Select an approved *database* RU, not a GI RU. Check Oracle release notes, MOS certification and Informatica repository/client PAM before proceeding. Do not install unpatched 19.3 on OL9.

**Co-location gate:** Oracle and Axon run on the same designated host. Verify actual RAM/storage and reserve Axon/PostgreSQL resources before setting DBCA memory, FRA or data quotas. Do not run Oracle preinstallation RPM on application-only hosts.

## 1. Root OS setup

```bash
cat /etc/oracle-release; uname -r; uname -m
hostname -f; getent hosts "$(hostname -f)"
free -h; swapon --show; df -hT
dnf --assumeno install oracle-database-preinstall-19c unzip chrony nmap-ncat
# After explicit approval of package/system changes, repeat without --assumeno.
id oracle
su - oracle -c 'ulimit -a'
sysctl fs.aio-max-nr fs.file-max kernel.sem
```

The preinstallation RPM creates the Oracle account/groups, dependencies, limits and kernel settings. Review its configuration, actual kernel, RAM/swap and /tmp requirements; do not overwrite blindly. Check Oracle installation checklist and current errata. Keep firewall/SELinux enabled and document any required exceptions.

## 2. Filesystems

Provision/mount /u01 (home), /u02 (data), /u03 (FRA), /u04 (backup staging), /software (media) before these commands. Do not run formatting commands on existing disks.

```bash
for p in /u01 /u02 /u03 /u04 /software; do findmnt -T "$p"; done
# Explicitly create the Oracle base itself with its correct owner first.
install -d -m 0750 -o oracle -g oinstall /u01/app/oracle
install -d -m 0750 -o oracle -g oinstall /u01/app/oracle/product
install -d -m 0750 -o oracle -g oinstall /u01/app/oracle/product/19c
install -d -m 0750 -o oracle -g oinstall /u01/app/oracle/product/19c/dbhome_1
install -d -m 0775 -o oracle -g oinstall /u01/app/oraInventory
install -d -m 0750 -o oracle -g oinstall /u02/oradata /u03/fra /u04/backup
install -d -m 0750 -o oracle -g oinstall /software/oracle/patches
```

**Check as root:** `namei -l /u01/app/oracle/product/19c/dbhome_1`. If the fresh dedicated Oracle base already exists and is root-owned, confirm it is not a symlink or unrelated installation, then use `chown oracle:oinstall /u01/app/oracle` and `chmod 0750 /u01/app/oracle`. Confirm `su - oracle -c 'test -w /u01/app/oracle && echo ORACLE_BASE_WRITABLE'`. A writable child home does not guarantee a writable base. Never fix a failed mktemp by running OPatch as root. Do not use recursive chmod/chown or mode 777. Use verified Oracle media with a trusted owner, readable by oracle but not world-writable. Copy trusted E-delivery/Oracle download media owned/readable by oracle: LINUX.X64_193000_db_home.zip, current OPatch (MOS patch 6880880 for 19c), selected DBRU plus required one-offs. Do not commit.

## 3. Oracle environment and image extraction (oracle user)

Download the database image, compatible OPatch archive (MOS patch 6880880, release 19.0.0.0.0, Linux x86-64), selected database RU, and required one-offs via authorized Oracle download channels. The exact OPatch ZIP filename and downloaded directory can vary. Do not assume that patch 6880880 is already on the server: the base database image includes an older OPatch, not the latest patch ZIP.

Oracle's [single-instance OL9 installation notes](https://docs.oracle.com/en/database/oracle/oracle-database/19/rnrdm/installing-oracle-database-19c-oracle-linux-9-and-red-hat-enterprise-linux-9.html) document 19.32 DBRU 39472050, one-offs 39932578, 39544247 and 39388682, and OPatch 12.2.0.1.52 or later. Confirm the actual RU, PAM, prerequisites, patch READMEs, support entitlement and checksums before running the installer; if selecting another RU use its own instructions.

### 3a. Define environment and locate media

As root switch users using **only** this command:

```bash
su - oracle
```

Wait for the oracle prompt. Run the next block as **oracle** to persist the variables across login sessions. Do not paste the entire root and oracle sequence together.

```bash
cat > "$HOME/.pue-oracle-env" <<'PROFILE'
export ORACLE_BASE=/u01/app/oracle
export ORACLE_HOME=$ORACLE_BASE/product/19c/dbhome_1
export ORACLE_SID=INFACDB
export ORACLE_UNQNAME=INFACDB
export TNS_ADMIN=$ORACLE_HOME/network/admin
export MEDIA_DIR=/software/oracle
export PATH=$ORACLE_HOME/bin:$ORACLE_HOME/OPatch:$PATH
umask 027
PROFILE
chmod 600 "$HOME/.pue-oracle-env"
grep -qxF '. "$HOME/.pue-oracle-env"' "$HOME/.bash_profile" 2>/dev/null || \
  printf '\n. "$HOME/.pue-oracle-env"\n' >> "$HOME/.bash_profile"
source "$HOME/.pue-oracle-env"
id -un
printf 'ORACLE_BASE=%s\nORACLE_HOME=%s\nMEDIA_DIR=%s\n' "$ORACLE_BASE" "$ORACLE_HOME" "$MEDIA_DIR"
test -w "$ORACLE_BASE" && echo ORACLE_BASE_WRITABLE

find /software/oracle -maxdepth 4 -type f \
  \( -name LINUX.X64_193000_db_home.zip -o -iname 'p6880880*.zip' \) -ls
```

If the staging location differs, edit MEDIA_DIR in the private profile. Exported shell variables are lost on logout and are not inherited across root/oracle login shells; source the profile when opening a new session. Do not run the software installer or OPatch as root.

Set the variables below to the **actual readable files** printed by find (examples only):

```bash
export MEDIA_DIR=/software/oracle
# If using the alternative /software/oracle/pue19c staging directory, set MEDIA_DIR accordingly.
export DB_IMAGE="$MEDIA_DIR/LINUX.X64_193000_db_home.zip"
export OPATCH_ZIP="$MEDIA_DIR/p6880880_190000_Linux-x86-64.zip"

ls -lh "$DB_IMAGE" "$OPATCH_ZIP"
sha256sum "$DB_IMAGE" "$OPATCH_ZIP"
unzip -tq "$DB_IMAGE"
unzip -tq "$OPATCH_ZIP"
```

Compare hashes to Oracle's approved download records. ZIP integrity does not establish OPatch version. Historical patch 6880880 ZIPs often have the same filename as current releases; inspect the README and `unzip -p "$OPATCH_ZIP" OPatch/version.txt` if present. Obtain a compatible current version (at least 12.2.0.1.52 for the documented 19.32 path) before replacing it. If `unzip` reports cannot find or open, do NOT move/delete OPatch or run the installer. Locate the correct absolute filename, or obtain patch 6880880 from [My Oracle Support](https://support.oracle.com/) and arrange a readable service-owned copy. If files are in root's home, transfer them to the approved staging directory as root with restrictive permissions and oracle ownership; do not weaken root directory permissions. No literal trailing backslash is needed on a single-line unzip command.

### 3b. Extract the base image only once

If the Oracle home is already extracted and `runInstaller` exists, skip the extraction. Never overwrite an existing or partially installed home.

```bash
(
  set -e
  test -r "$DB_IMAGE"
  test -d "$ORACLE_HOME"
  test -z "$(ls -A "$ORACLE_HOME")" || { echo "Home is not empty; inspect instead of re-extracting"; exit 1; }
  unzip -q "$DB_IMAGE" -d "$ORACLE_HOME"
  test -x "$ORACLE_HOME/runInstaller"
)
```

### 3c. Replace OPatch only after verifying the downloaded archive

If following an older version of this guide, check whether the bundled OPatch has already been moved to `/software/oracle/OPatch-original-19c`. Do not remove that backup and do not re-extract the entire database archive. Missing `$ORACLE_HOME/OPatch` is recoverable if the original was moved and the approved new ZIP is available. Inspect the current home first:

```bash
ls -ld "$ORACLE_HOME" "$ORACLE_HOME/OPatch" /software/oracle/OPatch-original-19c 2>/dev/null
ls -lh "$OPATCH_ZIP"
```

Only for a fresh, not-yet-registered Oracle home. Read the selected OPatch README. The following stages and verifies the new OPatch directory before touching the old one, keeps the original in a unique backup, and stops on any failure. Keep backups until the installation succeeds.

```bash
(
  set -euo pipefail
  [ "$(id -un)" = oracle ] || { echo "STOP: run as oracle, not root" >&2; exit 1; }
  test -x "$ORACLE_HOME/runInstaller"
  test -w "$ORACLE_BASE" || { echo "STOP: Oracle base not writable; see Step 2" >&2; exit 1; }
  test -f "$OPATCH_ZIP" || { echo "STOP: missing OPatch ZIP: $OPATCH_ZIP" >&2; exit 1; }
  test -r "$OPATCH_ZIP"
  unzip -tq "$OPATCH_ZIP"
  OP_STAGE=$(mktemp -d "$ORACLE_BASE/.opatch-stage.XXXXXX")
  unzip -q "$OPATCH_ZIP" -d "$OP_STAGE"
  test -x "$OP_STAGE/OPatch/opatch"
  if [ -e "$ORACLE_HOME/OPatch" ]; then
    OP_BACKUP=$(mktemp -d "$ORACLE_BASE/opatch-backup.XXXXXX")
    mv "$ORACLE_HOME/OPatch" "$OP_BACKUP/OPatch"
    echo "Original OPatch retained at $OP_BACKUP/OPatch"
  fi
  mv "$OP_STAGE/OPatch" "$ORACLE_HOME/OPatch"
  "$ORACLE_HOME/OPatch/opatch" version
)
```

If installed OPatch is below the selected RU minimum (e.g. 12.2.0.1.17 is too old for 19.32), stop and obtain the required version. If replacement fails, stop and inspect the retained original backup (including the older guide's backup path) and staging directory. Do not delete either or continue the installer. Compare the displayed OPatch version with the selected RU README.

### 3d. Extract the database RU and required one-offs

Obtain the separate DBRU and one-off archives from MOS; they are not contained in the database image or OPatch ZIP. If MEDIA_DIR is empty, paths incorrectly point at /patches; re-source `$HOME/.pue-oracle-env`. Unzip the exact authorized patch archives into `$MEDIA_DIR/patches`, each in a new appropriate staging directory. Record the actual extracted patch paths and read all README files. Do not use a fabricated ZIP filename or substitute GI patches. `CV_ASSUME_DISTID` must only be used if explicitly required by the selected database installation instructions; never use it to bypass unsupported versions or failed prerequisites.

## 4. Software-only install

Stop if the Oracle home is incomplete, OPatch is missing/outdated, the RU/required one-offs are unavailable, OS/PAM compatibility is unconfirmed, or the host has insufficient approved resources. If co-locating with existing services, review capacity and system settings before installing prereqs, and complete any approved RAM/swap and scheduling changes. Do not start a database before adequate memory has been reserved.

For the documented single-instance 19.32 example, set variables to the actual extracted paths, then verify directory existence:

```bash
export RU_DIR="$MEDIA_DIR/patches/39472050"
export ONEOFF_1="$MEDIA_DIR/patches/39932578"
export ONEOFF_2="$MEDIA_DIR/patches/39544247"
export ONEOFF_3="$MEDIA_DIR/patches/39388682"
export DB_EDITION=EE  # use SE2 only if appropriate and licensed
ls -ld "$RU_DIR" "$ONEOFF_1" "$ONEOFF_2" "$ONEOFF_3"
"$ORACLE_HOME/OPatch/opatch" version
```

If the paths differ, replace them with the verified locations. Confirm the prerequisite checks have passed, the OS groups exist, and inspect the shipped response file first. The example is a software-only install for the documented RU and one-offs, not an unpatched base install.

```bash
(
  set -euo pipefail
  [ "$(id -un)" = oracle ] || { echo "STOP: run as oracle" >&2; exit 1; }
  for p in "$RU_DIR" "$ONEOFF_1" "$ONEOFF_2" "$ONEOFF_3"; do
    [ -d "$p" ] || { echo "STOP: missing extracted patch directory: $p" >&2; exit 1; }
  done
  test -x "$ORACLE_HOME/OPatch/opatch"
  VERSION=$("$ORACLE_HOME/OPatch/opatch" version | awk '/OPatch Version:/ {print $3; exit}')
  MINIMUM=12.2.0.1.52
  [ -n "$VERSION" ] && [ "$(printf '%s\n' "$MINIMUM" "$VERSION" | sort -V | head -1)" = "$MINIMUM" ] || {
    echo "STOP: OPatch $VERSION does not meet minimum $MINIMUM" >&2; exit 1;
  }
  cd "$ORACLE_HOME"
  ./runInstaller -silent -waitforcompletion -applyRU "$RU_DIR" \
    -applyOneOffs "$ONEOFF_1,$ONEOFF_2,$ONEOFF_3" \
    -responseFile "$ORACLE_HOME/install/response/db_install.rsp" \
    oracle.install.option=INSTALL_DB_SWONLY \
    UNIX_GROUP_NAME=oinstall INVENTORY_LOCATION=/u01/app/oraInventory \
    ORACLE_HOME="$ORACLE_HOME" ORACLE_BASE="$ORACLE_BASE" \
    oracle.install.db.InstallEdition="$DB_EDITION" \
    oracle.install.db.OSDBA_GROUP=dba oracle.install.db.OSOPER_GROUP=oper \
    oracle.install.db.OSBACKUPDBA_GROUP=backupdba \
    oracle.install.db.OSDGDBA_GROUP=dgdba oracle.install.db.OSKMDBA_GROUP=kmdba \
    oracle.install.db.OSRACDBA_GROUP=racdba \
    oracle.install.db.rootconfig.executeRootScript=false
)
```

**Mandatory checkpoint:** Missing patch directories cause the guard to exit before runInstaller starts; returning to the prompt is not a successful installation. Missing oraInst.loc, central inventory, or unconfigured binary/template paths are symptoms of an extracted but uninstalled home. Do not manually create inventory files, edit root.sh or chmod individual binaries to bypass OUI.

Only after the OUI summary confirms success and instructs you to run root scripts, open a separate **root** shell. Execute the exact paths printed by OUI (examples below); do not execute these as oracle or after a skipped/failed installation:

```bash
/u01/app/oraInventory/orainstRoot.sh
/u01/app/oracle/product/19c/dbhome_1/root.sh
```

As oracle, after software installation and all requested root scripts succeed:

```bash
source "$HOME/.pue-oracle-env"
sqlplus -v
opatch lspatches
opatch lsinventory
```

Confirm expected RU and one-offs. Stop if the inventory is not valid.

## 5. Create listener and database

**Gate:** Only run NETCA/DBCA after successful OUI, root scripts, valid patch inventory, approved resource and storage budget, and swap prerequisites. Never run against an extracted, unregistered Oracle home.

As oracle:

```bash
netca -silent -responsefile "$ORACLE_HOME/assistants/netca/netca.rsp"
lsnrctl status
dbca -help
```

Using DBCA interactive graphical mode on a secure admin session or silent mode with a root/oracle-private response file derived from `$ORACLE_HOME/assistants/dbca/dbca.rsp`. Fill SYS/SYSTEM/PDB admin passwords via supported hidden prompt or private mode-0600 response file **outside Git**. Example flags for Oracle memory allocation; Oracle and Axon share this server, so size both before setting it (password-related input belongs in that response file; use the flags documented by the actual DBCA build):

```bash
umask 077
# Populate /home/oracle/dbca.private.rsp securely from the shipped template first
chmod 600 /home/oracle/dbca.private.rsp
dbca -silent -createDatabase -responseFile /home/oracle/dbca.private.rsp \
  -templateName General_Purpose.dbc -gdbname INFACDB -sid INFACDB \
  -createAsContainerDatabase true -numberOfPDBs 1 -pdbName INFAPDB \
  -useLocalUndoForPDBs true -characterSet AL32UTF8 -nationalCharacterSet AL16UTF16 \
  -databaseType MULTIPURPOSE -storageType FS -datafileDestination /u02/oradata \
  -recoveryAreaDestination /u03/fra -recoveryAreaSize 153600 \
  -totalMemory 16384 -automaticMemoryManagement false \
  -emConfiguration NONE -listeners LISTENER
```

Check DBCA output and purge the private response file under your secrets retention policy. Use a single PDB and separate schemas unless the project requires a different certified/licensed layout.

## 6. Validate DB and configure recovery

```bash
sqlplus / as sysdba
```

```sql
SELECT name, open_mode, cdb FROM v$database;
SELECT instance_name, status, version_full FROM v$instance;
SHOW PDBS;
ALTER PLUGGABLE DATABASE INFAPDB SAVE STATE;
ALTER SYSTEM SET db_create_file_dest='/u02/oradata' SCOPE=BOTH;
ALTER SYSTEM SET open_cursors=4000 SCOPE=BOTH;
-- Initial sizing only; review for actual workload.
ALTER SYSTEM SET processes=1000 SCOPE=SPFILE;
SELECT name, network_name, pdb FROM cdb_services ORDER BY pdb, name;
SELECT action, status, description FROM dba_registry_sqlpatch;
ARCHIVE LOG LIST;
```

For a fresh database during a maintenance window, enable ARCHIVELOG if not already enabled:

```sql
SHUTDOWN IMMEDIATE;
STARTUP MOUNT;
ALTER DATABASE ARCHIVELOG;
ALTER DATABASE OPEN;
ALTER PLUGGABLE DATABASE INFAPDB OPEN;
ALTER PLUGGABLE DATABASE INFAPDB SAVE STATE;
ALTER SYSTEM REGISTER;
```

If already in ARCHIVELOG and restarted for parameter changes, use normal startup instead. DBCA generally performs SQL patch actions; follow RU readme, inspect registry for root and PDB, and if required run `$ORACLE_HOME/OPatch/datapatch -verbose` with required PDBs open. Validate SUCCESS before provisioning repositories.

```bash
lsnrctl services
ss -lnt | grep -E "1521|2484" # 2484 appears after TCPS configuration
```

After configuring and validating TCPS as detailed below, restrict TCP/2484 to approved app CIDRs in active firewall zone (documentation-only example subnet):

```bash
# root
firewall-cmd --get-active-zones
firewall-cmd --zone=public --permanent --add-rich-rule='rule family="ipv4" source address="192.0.2.0/24" port port="2484" protocol="tcp" accept'
firewall-cmd --reload
```

Before installing applications, configure Oracle TCPS with validated JDBC/OCI drivers, trusted certificates and hostname verification. Follow the TLS runbook. TCPS/2484 is mandatory in this environment. Avoid insecure certificate bypasses.

## 7. Enable TCPS before remote application access

Follow [TLS implementation](11-tls.md#oracle-database-tcps). NETCA may initially create a local TCP listener on 1521; keep it local/restricted during database provisioning. Do not open plaintext TCP to any application host. Port 2484 only becomes available after wallet/listener configuration and service registration.

## 8. Startup and backup

See [operations](07-operations.md). Configure the example systemd wrapper only if not using Oracle Restart/Grid. Enable backups and test recovery before beginning application installations. Proceed to [repository setup](03-repositories.md).
