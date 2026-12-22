# 03 — Oracle repository schemas and application clients

## 1. Schema isolation

Oracle 21c requires the multitenant architecture. This lab creates CDB ORCL (SID orcl) and a single PDB INFAPDB with separate users/tablespaces:

| Owner | Tablespace | Initial / max | Use |
|---|---|---|---|
| INFA_PC_DOMAIN | PC_DOMAIN_TS | 2 / 20 GB | Shared Domain_PC configuration (PC + EDC) |
| INFA_PC_REPO | PC_REPO_TS | 5 / 100 GB | PC repository |
| INFA_EDC_MRS | EDC_MRS_TS | 5 / 100 GB | EDC Model Repository |
| INFA_EDC_PROFILE | EDC_PROFILE_TS | 10 / 200 GB | Profiling warehouse |
| INFA_EDC_DAA | EDC_DAA_TS | 2 / 20 GB | Optional Catalog Data Asset Analytics |
| INFA_B2B_REPO | B2B_REPO_TS | 5 / 100 GB | B2B repository |
| INFA_B2B_ODS | B2B_ODS_TS | 10 / 200 GB | Optional reporting ODS |

All new repository tablespaces use explicit Oracle BIGFILE syntax with OMF, so a single datafile can have the configured maximum. At 8 KiB blocks, a traditional SMALLFILE datafile is limited to just under 32 GiB; 100/200 GiB would cause ORA-03206. Existing valid smallfile tablespaces under their limit need not be converted. See [Oracle CREATE TABLESPACE](https://docs.oracle.com/en/database/oracle/oracle-database/21/sqlrf/CREATE-TABLESPACE.html). These caps are examples, not storage reservations. Confirm actual edition (the installed Oracle home can be SE2 rather than planned EE) and exact Informatica PAM separately for each product and release.

Add separate schemas for DIS cache, workflows or CMS only when enabled and documented. EDC catalog stores managed by Informatica Cluster Service are not arbitrary Oracle schemas. Set sizing/quotas based on workload. The three core schemas start at 12 GiB and have combined AUTOEXTEND ceilings of 220 GiB; profiling, DAA, B2B repository and ODS add illustrative ceilings of 520 GiB. The legacy separate EDC domain owner and tablespace, if already present, are not required; preserve them and budget their existing capacity. On a small/shared PUE disk, do not blindly use these illustrative maximums: budget data, system/temp/undo/redo, FRA, backup, OS and all other services, and reduce MAXSIZE/QUOTA in a local reviewed copy before execution if needed. No new files without approved capacity. Do not use SYS/SYSTEM/DBA as Informatica owners. No public synonyms.

## 2. Create owners

DB admin must review the actual 10.5.6 and 10.5.11 setup guides. The provided SQL creates tablespaces, users and conservative direct grants; it does not replace release-specific privileges, character semantics, temp space and database parameter requirements. Run only approved schemas. Password prompts are masked, not stored in repository; choose unique vault-generated passwords that comply with vendor and Oracle rules (for script substitution, use ASCII letters and digits only; long random strings). Do not spool or record password prompts.

From repo checkout on DB server, logged in as oracle:

```bash
# Mandatory read-only DB/PDB/OMF checkpoint (must complete successfully):
sqlplus -L / as sysdba @sql/check-oracle-ready.sql
# Continue only if this exits successfully AND the remaining gates are approved.
# Then create only approved owners:
sqlplus -L / as sysdba @sql/create-repositories.sql
# optional separate scripts, only if features are selected and B2B placement approved:
sqlplus / as sysdba @sql/create-b2b-repo.sql
sqlplus / as sysdba @sql/create-profile.sql
# Only after checking DAA owner absent and existing tablespace state:
sqlplus -L / as sysdba @sql/create-edc-daa.sql
sqlplus / as sysdba @sql/create-b2b-ods.sql
sqlplus / as sysdba @sql/validate-repositories.sql
```

The scripts require INFAPDB, Oracle Managed Files and the correct SYSDBA connection. Fresh-only except the guarded DAA tablespace reuse; if a step fails, inspect partial DDL and resume manually rather than re-running blindly. Verify PDB open, NLS_CHARACTERSET AL32UTF8, NLS_NCHAR_CHARACTERSET AL16UTF16, TEMP and free space. Direct grants are preferable over roles for objects with stored code. Actual guide may require additional specific grants; reconcile with vendor rather than granting DBA. PowerCenter repository guidance lists session, table, view, sequence and synonym privileges. Domain and MRS requirements can differ. B2B requires object DDL including types, triggers and stored procedures.

### Recovery from ORA-03206 on PC_REPO_TS

If the original core SQL created the PC domain tablespace/user and grants, but failed at PC_REPO_TS, Oracle's earlier successful DDL remains committed. Do not rerun the whole file or drop the PC domain. From the updated branch, first inspect the existing users and tablespaces within INFAPDB:

```sql
ALTER SESSION SET CONTAINER=INFAPDB;
SHOW PARAMETER db_block_size
SHOW PARAMETER db_create_file_dest
SELECT username, account_status, default_tablespace FROM dba_users
 WHERE username IN ('INFA_PC_DOMAIN','INFA_PC_REPO','INFA_EDC_DOMAIN','INFA_EDC_MRS');
SELECT tablespace_name, bigfile, status FROM dba_tablespaces
 WHERE tablespace_name IN ('PC_DOMAIN_TS','PC_REPO_TS','EDC_DOMAIN_TS','EDC_MRS_TS');
```

After checking mount capacity and readiness, only if the PC domain block completed and the two remaining core users/tablespaces are absent:

```bash
sqlplus -L / as sysdba @sql/resume-after-pc-domain.sql
sqlplus -L / as sysdba @sql/validate-repositories.sql
```

The recovery script checks the exact state, including grants/quota, then executes only the last two core schema blocks. If anything differs, stop and review manually rather than dropping anything. A BIGFILE tablespace with a 100 GiB maximum starts at the specified initial 5 GiB; it does not allocate 100 GiB immediately. Budget aggregate maximums before creating or extending any file.

### EDC-specific Oracle grants and DAA recovery

For profile creation ORA-01031, check direct CREATE PROCEDURE and the documented CREATE ANY INDEX requirement (broad PDB privilege, DBA approval only). The optional DAA user uses CONNECT, RESOURCE, CREATE VIEW and CREATE MATERIALIZED VIEW with dedicated quota. DAA tablespace already created in the lab; the empty ACCEPT input failed user creation. Run the guarded DAA script through @file and type password at prompt, not as pasted commands. See [EDC runbook](05-edc.md) and [SQL notes](../sql/README.md).

## 3. Connectivity

Validate the registered service is INFAPDB (fully qualified if appropriate). Each user connects to the PDB, not the root SID.

```text
Host: inf-orc-ax.pue.local
Port: 2484 (TCPS)
Service: INFAPDB
Informatica bundled secure JDBC (check exact release/driver):
jdbc:Informatica:oracle://inf-orc-ax.pue.local:2484;ServiceName=INFAPDB;EncryptionMethod=SSL;HostNameInCertificate=inf-orc-ax.pue.local;ValidateServerCertificate=true
```

Use the secure database/custom JDBC option when required to enforce TCPS; never fall back to default TCP. Do not manually switch JDBC drivers. B2B older installers may label the field SID; do not enter a PDB as SID. Verify the selected B2B release supports PDB/service-name/custom JDBC URL and correct driver syntax, or stop and choose a certified database architecture. Use validated TCPS in both environments. Supply the secure DB truststore separately when requested; Oracle Thin drivers require their own TCPS descriptor/driver settings; do not paste an Informatica URL into an Oracle Thin field.

## 4. Native Oracle client

**Required on both eligible PowerCenter nodes.** Follow [15 — Oracle Instant Client and ORA-12154 / DOM_10079 recovery](15-oracle-native-client.md) for the OL8.10 yum installation, effective TNS_ADMIN, native SQL*Plus tests, TLS-only steady state, temporary diagnostic isolation and PCRS_PC recovery. Native repository connection identifier is the secure TNS alias INFAPDB, not the domain JDBC URL. The operator reported native connectivity recovery on 21 December 2026; final TCPS and service status are still validation gates.

Where OCI/PowerCenter connections require an Oracle client, select the PAM-certified client release/RU and matching architecture for both 10.5.6 and 10.5.11 with the 21c server. A working 21c server does not automatically certify a 21c client or bundled JDBC driver. Use Oracle's [21c Linux client documentation](https://docs.oracle.com/en/database/oracle/oracle-database/21/lacli/) or approved Instant Client if certified. Windows PowerCenter clients must have compatible Oracle client bitness for native connections.

Example (authorized Instant Client RPMs staged locally, if allowed):
```bash
# Substitute the exact, matching PAM-approved Basic and SQL*Plus RPM filenames from the Oracle download site.
# Example for approved 21c client RPMs, after checking signatures/versions:
ls -lh ./oracle-instantclient*-basic-*.rpm ./oracle-instantclient*-sqlplus-*.rpm
# Set these to the exact files listed/approved above, then verify each signature.
BASIC_RPM=/approved/staging/EXACT_BASIC_RPM_FILENAME
SQLPLUS_RPM=/approved/staging/EXACT_SQLPLUS_RPM_FILENAME
rpm -Kv "$BASIC_RPM" "$SQLPLUS_RPM"
# Stop on invalid/missing signatures; approve the preview before installing.
sudo dnf --assumeno --setopt=localpkg_gpgcheck=1 install "$BASIC_RPM" "$SQLPLUS_RPM"
sudo dnf --setopt=localpkg_gpgcheck=1 install "$BASIC_RPM" "$SQLPLUS_RPM"
sudo install -d -m 0755 /etc/oracle/network/admin
# Review/merge config/tnsnames.ora.example into /etc/oracle/network/admin/tnsnames.ora.
# Back up existing Oracle Net settings; do not overwrite existing aliases or wallet config.
# Configure the client wallet/CA and sqlnet.ora according to the TLS guide first.
# Edit host/service names before using.
export TNS_ADMIN=/etc/oracle/network/admin
sqlplus -v
nc -vz -w 3 inf-orc-ax.pue.local 2484
sqlplus INFA_PC_REPO@INFAPDB
```

Use vendor-required ORACLE_HOME/LD_LIBRARY_PATH for a full client if applicable; don't mix multiple OCI versions. Configure environment for the actual service process, not just interactive login. Reconnect as each required owner, enter password securely and verify:

```sql
SELECT sys_context('USERENV','CON_NAME'), user FROM dual;
CREATE TABLE INFA_INSTALL_TEST (id NUMBER PRIMARY KEY);
INSERT INTO INFA_INSTALL_TEST VALUES (1);
COMMIT;
SELECT * FROM INFA_INSTALL_TEST;
DROP TABLE INFA_INSTALL_TEST PURGE;
```

Run only against unused fresh repository schemas (test name must not already exist). Confirm product-specific database connectivity check before creating repositories.
