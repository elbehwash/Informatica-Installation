# 02 — Oracle Database 21c EE on Oracle Linux 8.10 (ZIP / GUI OUI)

**Database host:** inf-orc-ax.pue.local — 192.168.100.32. This is a fresh PUE test implementation, not an upgrade of an existing Oracle database. Use `ORCL` (CDB, SID `orcl`), `INFAPDB` (PDB), Oracle Managed Files (OMF), and TCPS before connecting Informatica. Axon uses its own certified PostgreSQL database. See [planning gates](00-planning.md), [TLS](11-tls.md) and [vendor references](references.md).

| Item | Selected PUE configuration |
|---|---|
| Operating system | Oracle Linux 8.10 x86_64, RHCK 4.18 candidate, actual errata/PAM required |
| Database | Oracle Database 21c EE, official Linux x86-64 database-home ZIP image, current entitled RU preferred |
| Oracle base / ZIP home | /u01/app/oracle / /u01/app/oracle/product/21.0.0/dbhome_1 |
| CDB / SID / PDB | ORCL / orcl / INFAPDB |
| Storage | /u01/app/oracle/oradata (dedicated data mount), /u01/app/oracle/fast_recovery_area (FRA), independent backup destination |
| Charset | AL32UTF8 / AL16UTF16 |
| Listener | TCP 127.0.0.1:1521 for local registration only; TCPS inf-orc-ax.pue.local:2484 for remote application clients |
| Example DB memory | 6144 MiB ASMM; review combined Axon/PostgreSQL and OS capacity |
| Installer media | LINUX.X64_213000_db_home.zip |
| Oracle inventory | /u01/app/oraInventory |
| Oracle installation owner | oracle:oinstall; dba and approved role groups |

**Support limitation:** the public ZIP image is base 21.3, not a current security RU. Publicly downloadable media does not grant patch entitlement or establish Informatica certification. Check the 10.5.6 and 10.5.11 PAM rows for Oracle 21c including repo types, PDB, client and RU, and the exact OL8.10/kernel builds. Oracle 21c is an innovation release; Premier Support ends July 2027 (October 2026 policy), with no Extended Support. If only the public base ZIP image is available, proceed solely in an approved isolated functional sandbox with synthetic data and restricted access; for any supported/non-isolated use, obtain a vendor-entitled current approved 21c RU and Oracle/Informatica sign-off. Do not download unofficial patches. Do not use a 19c patch, `CV_ASSUME_DISTID` or any ignore-prerequisite option.

## 1. Fresh host prerequisites (root)

Confirm OS reprovisioning and existing Cloudera disposition were approved. There is no supported in-place OL9-to-OL8 downgrade procedure in this runbook. Never reuse old 19c binaries/inventory or overwrite an active DB. Check DNS resolves the real non-loopback IPv4 address (not ::1 or 127.0.0.1).

```bash
cat /etc/oracle-release
cat /etc/os-release
uname -m; uname -r
hostname -f
ip -br addr
getent ahostsv4 inf-orc-ax.pue.local
getent hosts inf-orc-ax.pue.local
free -h
/usr/sbin/swapon --show
df -hT; lsblk
ss -lntp
rpm -q oracle-database-preinstall-19c oracle-database-ee-19c oracle-database-ee-21c
ls -ld /u01/app/oracle /opt/oracle /etc/oraInst.loc 2>/dev/null
dnf repolist --enabled
```

Stop if OS is not the approved 8.10 x86_64 build/kernel, FQDN/IP is wrong (must resolve to 192.168.100.32), either server RPM or legacy database software/data exists, ports conflict, or insufficient storage or RAM. Oracle documents OL8.2+ with kernel thresholds in the linked installation guide; RHCK is the candidate to align with the EDC PAM evidence. For RAM above 16 GiB Oracle's usual installation checklist calls for 16 GB swap (account for reserved HugePages as documented). Provision swap and persistent mounts during build. Do not assume the earlier OL9 allocation survived.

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

After verifying activation, if persistence is desired, back up /etc/fstab and append exactly one reviewed entry `/swapfile-informatica none swap defaults 0 0` (if it does not already exist). Validate `findmnt --verify`. Do not blindly copy global sysctl settings or change unrelated services. The official prerequisite RPM is reviewed below.

## 2. Install prerequisites and prepare the Oracle account (root)

The requested installation uses the ZIP (image-based) setup, **not** the Oracle database server RPM. On Oracle Linux 8, the supported Oracle Database preinstallation RPM is still appropriate for OS dependencies, accounts, groups, persistent limits and kernel configuration. See [Oracle's OL8 prerequisite procedure](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/installing-oracle-linux-with-public-yum-repository-support.html). Capture the preinstallation baseline and review DNF transactions.

```bash
mkdir -p /root/informatica-preinstall-baseline
chmod 700 /root/informatica-preinstall-baseline
rpm -qa | sort > /root/informatica-preinstall-baseline/packages-before.txt
sysctl -a > /root/informatica-preinstall-baseline/sysctl-before.txt 2>/dev/null
cp -a /etc/security/limits.d /etc/sysctl.d /root/informatica-preinstall-baseline/
dnf --assumeno install oracle-database-preinstall-21c unzip wget net-tools
```

After approving the transaction, install the official signed prerequisite RPM and the staging utilities. Do not install any database-server RPM.

```bash
dnf install oracle-database-preinstall-21c unzip wget net-tools
rpm -q oracle-database-preinstall-21c
id oracle
getent group oinstall dba oper backupdba dgdba kmdba racdba
cat /etc/security/limits.d/oracle-database-preinstall-21c.conf
su - oracle -c 'ulimit -Sa; ulimit -Ha'
```

Verify fresh oracle user and groups created by the preinstall RPM. Do not blindly run useradd or change the primary group to oracle; the software owner uses oinstall and the required OSDBA/administrative groups. Select the appropriate installed groups in OUI; reconcile missing groups against the official guide and chosen role-separation configuration before installation. Use authorized SSH keys or a controlled local console login. If local password login is approved, set a unique vault-stored Unix password interactively as root with `passwd oracle`. Do not grant broad passwordless sudo. Root performs the two OUI root scripts from a separate authorized session.

Expected limits (as the fresh oracle login, not the root shell), subject to actual Oracle installation requirements:

| Resource | Soft | Hard |
|---|---:|---:|
| Open files (nofile) | 1024 | 65536 |
| Processes (nproc) | 16384 | 16384 |
| Stack (KiB) | 10240 | 32768 |

If a limit differs, review the persistent Oracle-specific limits file and applicable PAM/session policy, correct only the oracle-user entries with approval, and start a new login. Shell-only ulimit changes in root do not propagate reliably. Avoid duplicate conflicting limits. Check effective values in the same session used for OUI.

The supplied legacy package list is not the OL8 requirements list; `compat-libcap1` and `compat-libstdc++-33` are not required in Oracle's official OL8 list. Do not add OL7 repositories or force packages. The approved preinstallation RPM installs required Oracle packages, including relevant compatibility libraries. Inspect typical packages:

```bash
rpm -q bc binutils compat-openssl10 elfutils-libelf glibc glibc-devel \
  ksh libaio libXrender libX11 libXau libXi libXtst libgcc libnsl \
  libstdc++ libxcb libibverbs make policycoreutils \
  policycoreutils-python-utils smartmontools sysstat
```

Additional development packages (e.g. elfutils-libelf-devel, fontconfig-devel, libaio-devel, libXrender-devel, libstdc++-devel) are optional unless the exact installation prerequisites require them. Verify availability and need in the approved OL8 repositories; do not install speculative packages or copy third-party shared libraries.

Keep SELinux enforcing and firewalld enabled; troubleshoot any specific AVC/port requirement instead of disabling protections. Verify:

```bash
getenforce
systemctl is-active firewalld
firewall-cmd --get-active-zones
```

For the graphical OUI, use the approved graphical console or authorized SSH X11 forwarding to a trusted workstation running an X server. If needed, install approved signed X11 tools such as xorg-x11-xauth and xorg-x11-utils when available; preview the transaction. GUI desktop support is optional: no requirement to install a full X Window System group, switch the system default target to graphical, open unauthenticated X11 ports, use xhost +, or reboot solely for OUI. For a headless server without an approved display, use the documented silent OUI alternative below.

## 3. Prepare storage and validate the ZIP (root / oracle)

Fresh host only. Verify mounting/capacity of /u01 and separate planned data/FRA/backup volumes; do not format disks or recursively change ownership or permissions on all of /u01. Do not use an old Oracle installation home or merge into a nonempty new one. Verify any existing Oracle inventory and mount ownership before changes. On the new host, as root:

```bash
findmnt -T /u01
install -d -o root -g oinstall -m 0755 /u01/app
install -d -o oracle -g oinstall -m 0755 /u01/app/oracle
install -d -o oracle -g oinstall -m 0775 /u01/app/oraInventory
install -d -o oracle -g oinstall -m 0750 /u01/app/oracle/product/21.0.0/dbhome_1
install -d -o oracle -g oinstall -m 0750 /software/oracle
install -d -o oracle -g oinstall -m 0750 /u01/app/oracle/oradata /u01/app/oracle/fast_recovery_area /u01/app/oracle/backup
install -d -o oracle -g oinstall -m 0700 /u01/app/oracle/security
findmnt -T /u01/app/oracle/oradata
findmnt -T /u01/app/oracle/fast_recovery_area
findmnt -T /u01/app/oracle/backup
df -hT /u01/app/oracle /software/oracle
```

Keep backup storage independent from data and FRA. Check total planned tablespace ceilings and Axon/PostgreSQL capacity in [schema sizing](03-repositories.md). Avoid reusing existing inventory dirs; Oracle home/base parents must not be symlinks. Use /software/oracle as the staging directory instead of a generic relative source directory.

Download the exact `LINUX.X64_213000_db_home.zip` (3,109,225,519 bytes) using [Oracle's official download page](https://www.oracle.com/database/technologies/oracle21c-linux-downloads.html) or authorized Oracle Software Delivery Cloud. Accept Oracle's license through the legitimate download flow, then transfer the ZIP to /software/oracle (e.g. via SCP on the authorized workstation). Do not reuse time-limited authentication query strings or cookies, disable certificate verification, or download from unofficial mirrors. Verify the authentic checksum directly from Oracle's page. As oracle:

```bash
DB_IMAGE=/software/oracle/LINUX.X64_213000_db_home.zip
ls -lh "$DB_IMAGE"
printf '%s  %s\n' 'c05d5c32a72b9bf84ab6babb49aee99cbb403930406aabe3cf2f94f1d35e0916' "$DB_IMAGE" | sha256sum --check
unzip -tq "$DB_IMAGE"
```

Stop if checksum/archive verification fails. Only after both checks pass, extract as oracle into the empty Oracle home (no sudo or root extraction):

```bash
(
  set -euo pipefail
  [ "$(id -un)" = oracle ]
  DB_IMAGE=/software/oracle/LINUX.X64_213000_db_home.zip
  DB_HOME=/u01/app/oracle/product/21.0.0/dbhome_1
  test -r "$DB_IMAGE"
  test -d "$DB_HOME"
  test -z "$(ls -A "$DB_HOME")" || { echo 'STOP: home is not empty'; exit 1; }
  umask 027
  unzip -q "$DB_IMAGE" -d "$DB_HOME"
  test -x "$DB_HOME/runInstaller"
)
```

Do not unzip into an already registered or partially installed home. Verify the real installation path and owner. Where an approved current RU is available, follow the exact Oracle 21c RU's README and matching OPatch instructions before registering the image (or the specified patch sequence). Do not use 19c or unentitled patch media. Base 21.3 without current RU is only the documented isolated functional lab exception.

### 3.1 Graphical Oracle Universal Installer (oracle)

This is the selected installation method. Log in directly as the oracle owner using an approved graphical session (or authorized SSH X11 forwarding to the trusted workstation; verify DISPLAY and X authentication). Do not run the installer as root or use a stale ORACLE_HOME or Java environment. Start from the extracted home:

```bash
id -un
printf 'DISPLAY=%s\n' "$DISPLAY"
# If available, verify X access before running the installer; stop on an error.
if command -v xdpyinfo >/dev/null; then xdpyinfo >/dev/null; fi
unset ORACLE_HOME ORACLE_BASE ORACLE_SID ORACLE_UNQNAME TNS_ADMIN
unset JAVA_HOME CLASSPATH LD_LIBRARY_PATH
cd /u01/app/oracle/product/21.0.0/dbhome_1
./runInstaller
```

If installing an approved RU during image registration, use the README's exact `-applyRU` procedure rather than the unpatched invocation. Oracle's [setup wizard instructions](https://docs.oracle.com/en/database/oracle/oracle-database/21/ladbi/running-oracle-universal-installer-to-install-oracle-database.html) explain the sequence.

Choose the matching screens (wording may vary):

1. **Set Up Software Only** (create ORCL later using DBCA).
2. **Single instance database installation**, not RAC/Grid.
3. **Enterprise Edition** (licensed lab usage).
4. Oracle base: `/u01/app/oracle`. Oracle home is the extracted `/u01/app/oracle/product/21.0.0/dbhome_1`.
5. Inventory location: `/u01/app/oraInventory`; inventory group `oinstall`.
6. Privileged groups: OSDBA `dba`; OSOPER `oper` (optional); OSBACKUPDBA `backupdba`, OSDGDBA `dgdba`, OSKMDBA `kmdba`, OSRACDBA `racdba`, where present and approved. Select documented role mapping for this standalone installation.
7. Do not configure automated root execution or passwordless sudo. Run prerequisite checks; resolve the actual failures (not legacy OS overrides) before proceeding.
8. Review summary; install. When OUI prompts, execute the exact **root scripts** shown in the installer from a separate root session, in order:

```bash
/u01/app/oraInventory/orainstRoot.sh
/u01/app/oracle/product/21.0.0/dbhome_1/root.sh
```

Only run scripts actually generated by this OUI session; if it reports the inventory script is not needed, do not rerun it unnecessarily. Return to OUI, acknowledge successful root scripts and finish. Capture logs privately from the installer/inventory, not credentials. If installation fails, inspect logs rather than re-extract or run the root scripts on an incomplete Oracle home.

### 3.2 Optional headless fallback (instead of graphical OUI)

If no approved GUI is available, from the same clean extracted home use OUI silent software-only registration as oracle. Verify installed installer help and groups first. Do not run this after successful GUI registration. If an entitled RU is required, integrate it per README.

```bash
cd /u01/app/oracle/product/21.0.0/dbhome_1
unset ORACLE_HOME ORACLE_BASE ORACLE_SID ORACLE_UNQNAME TNS_ADMIN
unset JAVA_HOME CLASSPATH LD_LIBRARY_PATH
./runInstaller -silent -waitforcompletion \
  -responseFile "$PWD/install/response/db_install.rsp" \
  oracle.install.option=INSTALL_DB_SWONLY \
  UNIX_GROUP_NAME=oinstall INVENTORY_LOCATION=/u01/app/oraInventory \
  ORACLE_HOME="$PWD" ORACLE_BASE=/u01/app/oracle \
  oracle.install.db.InstallEdition=EE \
  oracle.install.db.OSDBA_GROUP=dba oracle.install.db.OSOPER_GROUP=oper \
  oracle.install.db.OSBACKUPDBA_GROUP=backupdba \
  oracle.install.db.OSDGDBA_GROUP=dgdba oracle.install.db.OSKMDBA_GROUP=kmdba \
  oracle.install.db.OSRACDBA_GROUP=racdba \
  oracle.install.db.rootconfig.executeRootScript=false
```

Only after successful software installation and the installer prompts, run the actual root scripts as root in the indicated order, then verify inventory. Software-only OUI does not create the Oracle database.

## 4. Oracle user environment and patch check

Log in as `oracle` (su - oracle). From a readable checkout of this branch, inspect and copy `config/oracle21c.env.example` to a fresh private profile. Do not overwrite an existing profile; reconcile old entries first. Copy the profile file from the checkout as oracle, not a root-owned repository that is unreadable by oracle.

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

Oracle 21c uses a read-only Oracle home layout; mutable network configuration is under the actual `orabasehome` output's network/admin, not an assumed legacy home. Verify ORACLE_SID=orcl on each login. Do not run DBCA with stale JDK or 19c environment variables.

If entitled, install the approved current 21c RU and matching OPatch per its official README before DB creation (or follow its mandated order); verify inventory, later verify SQL patch registry, and record versions. Do not invent patch IDs or hardcode a prerequisite OPatch version from 19c. If only public base media is available, document the isolated lab exception before proceeding.

## 5. Local listener and database prerequisites (oracle)

Ensure no existing running instance, oratab entry for this DB, existing datafiles/SPFILE/passwordfile or configured listener. Inspect rather than overwrite if anything exists; confirm the actual Oracle base configuration directory.

```bash
grep -vE '^#|^[[:space:]]*$' /etc/oratab
ps -ef | grep '[o]ra_pmon_'
ls -la "$ORACLE_BASE_CONFIG/dbs" "$TNS_ADMIN" /u01/app/oracle/oradata
ss -lnt | grep -E ':(1521|2484)\b'
dbca -help
dbca -silent -executePrereqs -databaseConfigType SINGLE
```

Stop on a failed mandatory prerequisite (review /u01/app/oracle/cfgtoollogs/dbca). Do not proceed by skipping checks. Do not install Grid/RAC to satisfy a misdetected context. For this fresh single-instance lab, create the local-only listener configuration only if listener.ora is absent:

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
ADR_BASE_LISTENER = /u01/app/oracle
LISTENER_CONFIG
  lsnrctl start LISTENER
  lsnrctl status LISTENER
  ss -lnt | grep ':1521'
)
```

Confirm 1521 bound only to loopback. No remote plaintext Oracle connection is permitted.

## 6. Create CDB and PDB with DBCA (oracle)

Run DBCA only after successful software installation, root scripts, local listener and prerequisite checks. You may start `dbca` in the same approved graphical session and choose **Create Database → Advanced Configuration → Single Instance**, General Purpose template, global database name `orcl`, SID `orcl`, one PDB `INFAPDB`, local undo, OMF with filesystem data/FRA paths below, AL32UTF8/AL16UTF16, approved ASMM memory, distinct vault-generated passwords, no sample schemas or EM Express, and the local LISTENER. Verify all options and finish. Do not run the silent creation below if the graphical wizard already created the database. If using the headless/automated database creation path, see [21c DBCA silent-mode parameters](https://docs.oracle.com/en/database/oracle/oracle-database/21/multi/dbca-command.html). Check the installed `dbca -createDatabase -help` first. Use a private response file so passwords are not shell history or process arguments. Only run on a clean standalone host with approved memory and disk sizing; the 6144 MiB illustration reserves some RAM for Axon, PostgreSQL and OS but is not a guaranteed cap.

```bash
umask 077
DBCA_RSP=$(mktemp "$HOME/.dbca-orcl.XXXXXX.rsp")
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
  -gdbName orcl -sid orcl \
  -createAsContainerDatabase true -numberOfPDBs 1 -pdbName INFAPDB \
  -useLocalUndoForPDBs true \
  -characterSet AL32UTF8 -nationalCharacterSet AL16UTF16 \
  -databaseType MULTIPURPOSE -storageType FS \
  -datafileDestination /u01/app/oracle/oradata \
  -recoveryAreaDestination /u01/app/oracle/fast_recovery_area -recoveryAreaSize 20480 \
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

Expected: Oracle 21c instance `orcl` OPEN, CDB ORCL READ WRITE, INFAPDB READ WRITE, OMF configured, expected character sets and successful structural check. An idle instance, ORA-01034, blank OMF, missing listener/service or wrong DB release is a stop condition.

## 8. Administrative access, recoverability and TCPS before repository creation

Use local OS-authenticated SYSDBA as the authorized oracle owner for the installation checks (`sqlplus / as sysdba`). A new common user with blanket SYSDBA in every container is not needed for Informatica. Do not create a shared administrator using a weak or example password. If a named database administrator is required by policy, provision a separate named and audited account, unique vault-generated password and least-required administrative privilege under the DBA/security team's approved procedure. Application owners are normal PDB users created later, not common SYSDBA accounts. Never commit credentials.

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

Use [operations](07-operations.md) to configure RMAN, take a tested backup and verify recovery. Use [mandatory TLS](11-tls.md) with the Oracle 21c wallet and sample config files, approved CA cert for inf-orc-ax.pue.local plus exact PDB service; expose only TCPS 2484 to authorized PC/EDC/B2B origins. Maintain local TCP for registration only. Use this scoped example on the DB host as root after confirming the active zone, source authorization and preserved SSH access (replace ZONE with the verified ingress zone; never use a broad public port rule):

```bash
firewall-cmd --get-active-zones
# Set ZONE to the actual approved ingress zone before executing the next block.
(
  set -euo pipefail
  ZONE=REPLACE_WITH_APPROVED_ZONE
  test "$ZONE" != REPLACE_WITH_APPROVED_ZONE || { echo 'STOP: select approved zone'; exit 1; }
  firewall-cmd --zone="$ZONE" --list-all
  # Review existing source/port policies; apply only in an approved change window.
  for source in 192.168.100.30/32 192.168.100.31/32; do
    firewall-cmd --zone="$ZONE" --permanent --add-rich-rule="rule family=\"ipv4\" source address=\"$source\" port port=\"2484\" protocol=\"tcp\" accept"
  done
  firewall-cmd --reload
  firewall-cmd --zone="$ZONE" --list-rich-rules
)
```

The application servers are the only initial remote DB clients. Add specific additional administrator/client sources only with approval; verify preexisting broad rules do not expose Oracle or 1521. Verify service registration, positive and negative TLS tests and actual SQL session protocol. Never connect Informatica over plaintext.

Re-run `sqlplus -L / as sysdba @sql/check-oracle-ready.sql`, then run only the approved owner-creation scripts in [03 — repositories](03-repositories.md). Take initial backups; verify startup using the reviewed 21c example [service unit](../config/oracle-database.service.example) and real TNS_ADMIN, not default sample CDB service. Test restart and PDB saved-state in an approved window. Keep Oracle RU and OL8.10 kernel stable during the later Informatica hotfix.

**Exit criteria:** approved certification or documented isolated lab exception, fresh OL8.10 and Oracle 21c inventory/patch evidence, local and remote TCPS checks, PDB service and NLS/OMF checks, adequate storage/RAM and verified independent backup. Only then proceed to platform installation.
