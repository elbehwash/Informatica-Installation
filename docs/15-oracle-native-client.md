# 15 — Oracle native client on both PowerCenter nodes

## Scope and observed PUE troubleshooting

On 20–21 December 2026, the PUE 10.5.6 repository service PCRS_PC was created but did not enable (DOM_10079). The Oracle client directory was missing on Node_PC01. Oracle Instant Client SQL*Plus 21.24 was subsequently observed on Node_PC02, but ORA-12154 occurred even with the numeric-IP Easy Connect string. After the isolated Oracle Net configuration and connection checks described below, the lab operator reported that connectivity was working. The exact successful command, negotiated transport, final client configuration, and PCRS_PC enable/content status have not been captured; verify them on both nodes. This is a functional lab observation, not a PAM certification.

| Item | PUE value |
|---|---|
| PC gateway / worker candidate | inf-pc-edc-01.pue.local (192.168.100.30) / inf-pc-edc-02.pue.local (192.168.100.31) |
| OS / platform | Oracle Linux 8.10 x86-64; Informatica 10.5.6, later 10.5.11 |
| DB host | inf-orc-ax.pue.local / 192.168.100.32 |
| Oracle server | 21c; SQL*Plus reported 21.3 SE2 (verify licensed edition/RU and PAM) |
| DB service | infapdb (PDB INFAPDB; confirm actual registered service) |
| PC repository schema | INFA_PC_REPO, distinct from INFA_PC_DOMAIN |
| PC Repository Service | PCRS_PC |
| Native connection identifier | INFAPDB (TNS alias, NOT a JDBC URL) |
| Observed client | Instant Client 21.24 x86-64 |
| Required final transport | TCPS 2484 with trusted wallet and server identity verification |

A functioning domain database JDBC connection does not establish that native OCI connectivity is available. The Repository Service uses native database connectivity. Install the appropriate client on every eligible PC application service node, including the worker. Oracle Database Server software is not needed there. Confirm the client/DB/edition/RU and OS combination for both platform versions before accepting the lab baseline. Use an approved 64-bit full client instead if required by the PAM.

## 1. Inspect existing clients

On both PC hosts, as root or the actual application service owner:

~~~bash
rpm -qa | grep -Ei 'oracle-instantclient|oracle-database'
command -v sqlplus
ldconfig -p | grep libclntsh
find /usr/lib/oracle /opt/oracle /u01/app/oracle -name 'libclntsh.so*' 2>/dev/null
ps -eo pid,user,comm | grep -Ei 'java|infasvc|pmrepagent'
~~~

Do not mix client majors in one dynamic library search path. If another client is already used by an active service, review dependencies rather than removing it.

## 2. Install Oracle Instant Client on both nodes

Use official signed packages only. The following is the 21c OL8 example matching the observed test client family; confirm the PAM and approved RU before executing. Obtain the correct release package from configured Oracle repositories; do not disable signature verification.

~~~bash
dnf install -y libaio libnsl
dnf install -y oracle-instantclient-release-el8
dnf repolist all | grep -i instantclient
dnf --disablerepo='ol8_oracle_instantclient*' \
    --enablerepo=ol8_oracle_instantclient21 \
    list --showduplicates oracle-instantclient-basic oracle-instantclient-sqlplus
# Preview; check that both are approved matching 21.x packages for x86_64.
dnf --disablerepo='ol8_oracle_instantclient*' \
    --enablerepo=ol8_oracle_instantclient21 \
    --assumeno install oracle-instantclient-basic oracle-instantclient-sqlplus
# After approval:
dnf --disablerepo='ol8_oracle_instantclient*' \
    --enablerepo=ol8_oracle_instantclient21 \
    install oracle-instantclient-basic oracle-instantclient-sqlplus
rpm -q oracle-instantclient-basic oracle-instantclient-sqlplus
find /usr/lib/oracle/21/client64 -name 'libclntsh.so*'
/usr/lib/oracle/21/client64/bin/sqlplus -v
ldd /usr/lib/oracle/21/client64/bin/sqlplus | grep -E 'oracle|clntsh|not found'
~~~

If the named repository is not listed, stop and use the official [21c OL8 repository](https://yum.oracle.com/repo/OracleLinux/OL8/oracle/instantclient21/x86_64/) or approved offline signed RPMs as described in [03 — repositories](03-repositories.md). Do not silently install a different client major. Instant Client SQL*Plus is enough for native connectivity testing; tnsping may not be present.

## 3. Configure the steady-state secure client

Use a persistent, service-readable TNS_ADMIN shared by the applicable client configuration, e.g. /etc/oracle/network/admin. The RPM's native default is /usr/lib/oracle/21/client64/lib/network/admin; an explicit TNS_ADMIN avoids ambiguity. On both nodes, use the [TLS runbook](11-tls.md) and prepare the trust-only client wallet with verified CA chain. Review and merge [tnsnames.ora.example](../config/tnsnames.ora.example) and [oracle-client-sqlnet.ora.example](../config/oracle-client-sqlnet.ora.example) as tnsnames.ora and sqlnet.ora respectively. Back up existing configurations first; do not overwrite other aliases, wallet paths or TLS settings. The secure INFAPDB alias uses PROTOCOL=TCPS, port 2484, hostname inf-orc-ax.pue.local and the actual CA-issued certificate DN. The server certificate must match the host; do not use the IP address for TLS unless its IP SAN has been explicitly approved. Ensure the application service owner can traverse the directory and read the wallet and configuration; restrict wallet access. Include the following naming parameter in the secure sqlnet.ora, preserving existing settings:

~~~ini
NAMES.DIRECTORY_PATH = (TNSNAMES, EZCONNECT)
~~~

As the same Linux account that runs Informatica (normally informatica, not root), configure its actual startup environment. Example for client 21c:

~~~bash
export INFA_HOME=/opt/informatica/powercenter
export ORACLE_CLIENT=/usr/lib/oracle/21/client64
export TNS_ADMIN=/etc/oracle/network/admin
export PATH=$ORACLE_CLIENT/bin:$INFA_HOME/server/bin:$INFA_HOME/isp/bin:$PATH
export LD_LIBRARY_PATH=$ORACLE_CLIENT/lib:$INFA_HOME/server/bin${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
# Set ORACLE_HOME to the actual client directory IF needed by the
# certified Informatica native-client configuration. SQL*Plus Instant
# Client alone does not require it when TNS_ADMIN is explicit.
# export ORACLE_HOME=$ORACLE_CLIENT
~~~

If a full Oracle client is mandated, use the Informatica guide's full-client ORACLE_HOME, NLS_LANG and library configuration for that client. Set consistent character sets/code pages according to the repository and product guide. Do not source the Oracle DB server home on PC nodes. Avoid duplicate exports and empty elements in library paths. For a systemd-managed service, configure equivalent absolute paths in the actual unit/drop-in or protected EnvironmentFile; login profile alone does not change existing service processes. Do not replace vendor startup scripts or expose secrets in process arguments. Validate connectivity as the service owner before an approved restart of the affected nodes.

~~~bash
sqlplus -L INFA_PC_REPO@INFAPDB
~~~

At the password prompt enter the vault secret. Then:

~~~sql
SELECT USER, SYS_CONTEXT('USERENV','CON_NAME') AS pdb,
       SYS_CONTEXT('USERENV','NETWORK_PROTOCOL') AS protocol FROM dual;
SELECT COUNT(*) FROM user_tables;
~~~

Expect INFA_PC_REPO, INFAPDB, and TCPS (case-insensitive). Verify on both nodes, not merely a root shell. If TCPS fails, stop and remediate the TLS configuration; do not configure the application service for TCP.

## 4. ORA-12154 isolated lab diagnosis (temporary TCP, not deployment configuration)

This reproduces the naming isolation troubleshooting used in PUE. TCP tests against the existing port 1521 were used before the final TCPS configuration. They are **not an approved final architecture**, do not establish encrypted transport and are optional: prefer the TCPS alias/full descriptor if TCPS is already configured. Only run the following TCP variant during an explicitly approved, isolated non-production diagnostic window when an existing listener is already reachable and a disposable test credential can be used. Do not enable a remote plaintext listener, open firewall ports, disable TLS or use production credentials for this test. Where TCP is not permitted, skip these tests and use the secure example configuration. End the exception, remove temporary files and verify plaintext is unreachable when finished.

Open a separate shell as the authorized test account so the temporary environment cannot affect the Informatica service. Verify the Oracle client binary, library resolution and existing naming variables first:

~~~bash
rpm -qa | grep -i instantclient
command -v sqlplus
readlink -f "$(command -v sqlplus)"
ldd "$(command -v sqlplus)" | grep -E 'oracle|clntsh|not found'
printf 'ORACLE_HOME=%s\nTNS_ADMIN=%s\nLD_LIBRARY_PATH=%s\nTWO_TASK=%s\n' \
       "$ORACLE_HOME" "$TNS_ADMIN" "$LD_LIBRARY_PATH" "$TWO_TASK"
getent ahostsv4 inf-orc-ax.pue.local
# Only if explicitly approved and the existing lab TCP listener is reachable:
nc -vz -w 5 192.168.100.32 1521
~~~

For an approved isolated TCP diagnostic, create a private temporary Oracle Net configuration (no production settings overwritten):

~~~bash
umask 077
TEST_TNS=$(mktemp -d /tmp/oracle-net-test.XXXXXX)
cat > "$TEST_TNS/sqlnet.ora" <<'EOF'
NAMES.DIRECTORY_PATH = (TNSNAMES, EZCONNECT)
EOF
cat > "$TEST_TNS/tnsnames.ora" <<'EOF'
INFAPDB =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = 192.168.100.32)(PORT = 1521))
    (CONNECT_DATA = (SERVER = DEDICATED)(SERVICE_NAME = infapdb))
  )
EOF
(
  unset ORACLE_HOME TWO_TASK LOCAL
  export TNS_ADMIN="$TEST_TNS"
  export LD_LIBRARY_PATH=/usr/lib/oracle/21/client64/lib
  export PATH=/usr/lib/oracle/21/client64/bin:$PATH
  # Replace TEST_USER with the approved disposable lab schema.
  sqlplus -L TEST_USER@INFAPDB
  sqlplus -L 'TEST_USER@192.168.100.32:1521/infapdb'
  sqlplus -L 'TEST_USER@(DESCRIPTION=(ADDRESS=(PROTOCOL=TCP)(HOST=192.168.100.32)(PORT=1521))(CONNECT_DATA=(SERVICE_NAME=infapdb)))'
)
# After testing, remove only the two files created above.
rm -f -- "$TEST_TNS/sqlnet.ora" "$TEST_TNS/tnsnames.ora"
rmdir -- "$TEST_TNS"
unset TEST_TNS
~~~

Enter passwords only at prompts; exit SQL*Plus after each successful test. INFAPDB is the TNS alias; if using INFAPDB.PUE.LOCAL, define that alias too (or use the explicit qualified alias required by NAMES.DEFAULT_DOMAIN). Do not substitute the DNS suffix for the actual database service unless confirmed by the listener. ORA-12154 can be caused by effective TNS_ADMIN, name suffix, malformed file, missing naming methods, or inconsistent client libraries. The full descriptor removes reliance on a named TNS entry. If all methods still report ORA-12154, collect the sanitized effective environment and client library resolution; review active SQLNET naming configuration and Oracle support diagnostics.

On DB host as oracle (use the actual server home and SID, not the client environment):

~~~bash
lsnrctl services
sqlplus -L / as sysdba
~~~

~~~sql
SHOW PDBS
SELECT name, network_name, pdb FROM v$services WHERE UPPER(pdb)='INFAPDB';
SHOW PARAMETER local_listener
-- In the CDB root, if registration is missing and the listener is healthy:
ALTER SYSTEM REGISTER;
~~~

ORA-12514 means listener service registration, ORA-12541 means no listener, ORA-01017 means credentials; they are different from client-side ORA-12154. Check PDB READ WRITE and the registered service. Do not modify listener bindings or database configuration blindly. After diagnosis, restore the persistent TCPS setup in section 3 and verify encrypted sessions as the actual repository owner.

## 5. Recover PCRS_PC after DOM_10079

1. In Administrator, Logs → Services, filter for PCRS_PC and the failed start; record the first native/ORA/REP/CMN or TLS error. DOM_10079 is only the umbrella error. Check eligible node(s) online, license and service process status.
2. On both eligible nodes, verify native libraries, correct owner, TNS_ADMIN and TCPS SQL*Plus as INFA_PC_REPO. Check the repository user's status, quota, tablespace and documented privileges in INFAPDB; no DBA/SYSDBA grants. Do not log passwords.
3. Verify PCRS_PC Database Type Oracle, username INFA_PC_REPO, connection string INFAPDB (native alias, no JDBC), appropriate repository code page, and Node_PC01. Set Node_PC02 as a backup only if joined, licensed and configured. EDC and domain JDBC connections remain separately configured.
4. When necessary, restart affected Informatica nodes using their actual service account and documented service manager, one at a time in an approved maintenance window. Confirm domain/gateway recovery before further restarts. See [PowerCenter](04-powercenter.md) and [joining a worker](14-join-powercenter-node.md).
5. Enable the existing service. Create new repository contents only if the repository schema does not already contain a repository; use the installer/Administrator's documented Exclusive mode when required, then Normal for operation. Do not delete the service or existing content to retry.
6. Confirm status and deterministic test workflow; record TCPS session proof and logs privately. Repeat after the 10.5.11 upgrade.

## References

- [Oracle Instant Client 21c RPM installation](https://docs.oracle.com/en/database/oracle/oracle-database/21/lacli/install-instant-client-using-rpm.html)
- [SQL*Plus Instant Client and TNS_ADMIN](https://docs.oracle.com/en/database/oracle/oracle-database/21/sqpug/SQL-Plus-instant-client.html)
- [ORA-12154, Oracle error help](https://docs.oracle.com/en/error-help/db/ora-12154/)
- [Oracle 21c sqlnet.ora naming parameters](https://docs.oracle.com/en/database/oracle/oracle-database/21/netrf/parameters-for-the-sqlnet-ora.html)
- [Informatica Repository Service creation (10.5.11 reference; verify exact 10.5.6 guide)](https://docs.informatica.com/data-quality-and-governance/informatica-data-quality/10-5-11/installation-for-powercenter-and-data-quality/part-4--after-you-install-the-services/create-and-configure-application-services/create-and-configure-the-powercenter-repository-service/create-the-powercenter-repository-service.html)
