# 02 — Oracle Database 19c on Oracle Linux 9.9

Install on **cdp-tr-14.pue.local**. Oracle supports OL9 with specific minimum releases/kernels; 19.19 is the initial supported RU for UEK7/RHCK, and current Oracle guidance recommends 19.32 or later. For UEK8 on OL9.6+, 19.32 and kernel >= 6.12.0-1.23.3.2.el9uek.x86_64 are required. Select an approved *database* RU, not a GI RU. Check Oracle release notes, MOS certification and Informatica repository/client PAM before proceeding. Do not install unpatched 19.3 on OL9.

**Co-location gate:** Oracle and Axon run on the same designated host. Verify actual RAM/storage and reserve Axon/PostgreSQL resources before setting DBCA memory, FRA or data quotas. Do not run Oracle preinstallation RPM on application-only hosts.

## 1. Root OS setup

```bash
cat /etc/oracle-release; uname -r; uname -m
hostname -f; getent hosts "$(hostname -f)"
free -h; swapon --show; df -hT
dnf install -y oracle-database-preinstall-19c unzip chrony nmap-ncat
id oracle
su - oracle -c 'ulimit -a'
sysctl fs.aio-max-nr fs.file-max kernel.sem
```

The preinstallation RPM creates the Oracle account/groups, dependencies, limits and kernel settings. Review its configuration, actual kernel, RAM/swap and /tmp requirements; do not overwrite blindly. Check Oracle installation checklist and current errata. Keep firewall/SELinux enabled and document any required exceptions.

## 2. Filesystems

Provision/mount /u01 (home), /u02 (data), /u03 (FRA), /u04 (backup staging), /software (media) before these commands. Do not run formatting commands on existing disks.

```bash
for p in /u01 /u02 /u03 /u04 /software; do findmnt -T "$p"; done
install -d -m 0750 -o oracle -g oinstall /u01/app/oracle/product/19c/dbhome_1
install -d -m 0775 -o oracle -g oinstall /u01/app/oraInventory
install -d -m 0750 -o oracle -g oinstall /u02/oradata /u03/fra /u04/backup
install -d -m 0750 -o oracle -g oinstall /software/oracle/patches
```

Ensure /u01/app/oracle and parent directories permit the oracle user to write to ORACLE_BASE. If manually created, adjust only the new Oracle directories' ownership. Copy trusted E-delivery/Oracle download media owned/readable by oracle: LINUX.X64_193000_db_home.zip, current OPatch (MOS patch 6880880 for 19c), selected DBRU plus required one-offs. Do not commit.

## 3. Oracle environment and image extraction (oracle user)

```bash
su - oracle
cat >> ~/.bash_profile <<'PROFILE'
export ORACLE_BASE=/u01/app/oracle
export ORACLE_HOME=$ORACLE_BASE/product/19c/dbhome_1
export ORACLE_SID=INFACDB
export ORACLE_UNQNAME=INFACDB
export TNS_ADMIN=$ORACLE_HOME/network/admin
export PATH=$ORACLE_HOME/bin:$ORACLE_HOME/OPatch:$PATH
umask 027
PROFILE
source ~/.bash_profile
cd "$ORACLE_HOME"
# The home must be empty.
unzip -q /software/oracle/LINUX.X64_193000_db_home.zip
mv OPatch /software/oracle/OPatch-original-19c
unzip -q /software/oracle/p6880880_190000_Linux-x86-64.zip -d "$ORACLE_HOME"
opatch version
# Replace the actual filename with the approved DBRU archive.
unzip /software/oracle/APPROVED_DBRU.zip -d /software/oracle/patches
```

Read RU and one-off README for minimum OPatch, conflicts and exact paths. Use Oracle's current *single-instance database* instructions; CV_ASSUME_DISTID must only be set when explicitly required for the chosen image/RU. Do not use it to override unsupported versions. Some client procedures require OL7; do not assume this is the server procedure.

## 4. Software-only install

Set variables to the real extracted DBRU path and licensed edition. If required include the exact comma-separated `-applyOneOffs` paths per the README. This is a silent Oracle OUI example; inspect the shipped response file. Do not force prerequisites.

```bash
export RU_DIR=/software/oracle/patches/APPROVED_DBRU_ID
export DB_EDITION=EE  # use SE2 only if appropriate and licensed
test -d "$RU_DIR" || exit 1
cd "$ORACLE_HOME"
./runInstaller -silent -waitforcompletion -applyRU "$RU_DIR" \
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
```

Check OUI summary and inventory logs. Run the exact requested scripts as root:

```bash
/u01/app/oraInventory/orainstRoot.sh
/u01/app/oracle/product/19c/dbhome_1/root.sh
```

As oracle:

```bash
sqlplus -v
opatch lspatches
opatch lsinventory
```

## 5. Create listener and database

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
