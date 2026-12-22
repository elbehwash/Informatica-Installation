# 04 — PowerCenter 10.5.6

> Confirm [media verification](upgrade-media.md) and the relevant licensed components of the archive before installation; additional EDC packages may be required.

## 1. Preconditions

Pass planning/OS/DB gates. Complete [native Oracle connectivity on both PC nodes](15-oracle-native-client.md), including the secure TNS alias and effective service environment, before enabling the repository service. Ensure the Oracle repository accounts are empty and accessible, licensed media is full installer (not a hotfix), correct OS and driver, and required ports are reserved. Keep application services non-root.

## 2. Stage and launch

As informatica on PC:
```bash
umask 027
mkdir -p /software/informatica/10.5.6/pc
# Extract actual full release archive using its documented format.
tar -tf /software/informatica/10.5.6/informatica_1056_server_linux-x64.tar | head
tar -xf /software/informatica/10.5.6/informatica_1056_server_linux-x64.tar -C /software/informatica/10.5.6/pc
cd /software/informatica/10.5.6/pc
find . -name install.sh -type f
export IATEMPDIR=/data/informatica/temp
# cd to directory containing the Informatica installer, then:
./install.sh
```

Run i10Pi or the supplied pre-installation check, choosing Linux install/check and domain DB; fix all failures. Launch again, choose new installation in console mode. Actual menus vary by media; use descriptive selection rather than guessed numeric values. Select PowerCenter and any licensed dependencies; do not upgrade/join existing domain for first node.

## 3. Installer worksheet

| Prompt / decision | Example |
|---|---|
| Install directory | /opt/informatica/powercenter (empty) |
| License | Authorized PowerCenter key from vault-controlled location |
| Domain | Create Domain_PC |
| Node | Node_PC01, gateway node |
| Host | inf-pc-edc-01.pue.local (192.168.100.30) |
| Domain port | 6005 if available |
| Administrator HTTPS | 8443 if available |
| Auth | Native initial service/domain account; LDAP/Kerberos per approved authentication design (TLS mandatory regardless) |
| Secure domain | Required: custom CA-signed domain JKS/PEM, HTTPS and TCPS |
| Domain DB type | Oracle |
| DB host / port / service | inf-orc-ax.pue.local / 2484 / INFAPDB (TCPS) |
| Domain schema | INFA_PC_DOMAIN |
| Encryption key directory | Protected persistent location accessible per domain design |
| Service port range | Record actual available range |

Test secure TCPS DB connection, select secure communication and custom CA-signed keystore, set administrator password through installer, retain domain key and securely back it up. If offered to create application services during install, enter separate PC repository owner and service names as below, else create later. Record summary and log paths. Do not continue with failed installer state.

## 4. Start and validate

As informatica:
```bash
export INFA_HOME=/opt/informatica/powercenter
test -x "$INFA_HOME/tomcat/bin/infaservice.sh"
# Only if it is not already running:
"$INFA_HOME/tomcat/bin/infaservice.sh" startup
ss -lnt
ps -ef | grep -E 'infaservice|java|pmserver' | grep -v grep
```

Open Administrator at the URL shown by the installation summary. Example https://inf-pc-edc-01.pue.local:8443. Verify trusted TLS (curl with the enterprise CA), log in as the domain admin, verify domain/node alive, and install/assign the license if not created. Record node and domain logs.

## 5. Create PowerCenter Repository Service

In Administrator: select Domain_PC → Services and Nodes → Actions/New → PowerCenter Repository Service (if not created by installer).

- Name PCRS_PC; license and Node_PC01.
- Database type Oracle; **native connection string** INFAPDB (secure TNS alias with TCPS, not JDBC and not CDB SID), login INFA_PC_REPO and vault password. Domain DB uses a separate JDBC connection and INFA_PC_DOMAIN. Verify SQL*Plus as actual service owner on all eligible nodes, including network protocol TCPS.
- If the service exists but enable fails with DOM_10079, do not delete/recreate it. Open Logs → Services → PCRS_PC and follow [native client recovery](15-oracle-native-client.md), including ORA-12154 and actual start error. After connectivity recovery, refresh service environment in an approved restart and enable the existing service.
- Choose correct Unicode-capable repository code page compatible with the DB, integration service and clients; do not blindly use 7-bit ASCII.
- For fresh empty repo use Create New Repository Contents if prompted. Set operating mode Normal after initialization (Exclusive only for documented maintenance like plug-in registration).
- Enable service and verify available. If contents already exist, stop and review; do not delete or recreate.

## 6. Create Integration Service

Administrator → New → PowerCenter Integration Service.
- Name PCIS_PC; select node/license and PCRS_PC, repository authentication and service account as required.
- Select compatible data movement/code page mode per workload.
- Configure service process directories and environment (Oracle client/TNS if required). Set PMRootDir to /data/informatica/shared or approved domain-managed shared path, with corresponding cache, source, target, reject and workflow/session log directories.
- Enable and inspect service log.

## 7. Web Services Hub for B2B

Administrator → New → Web Services Hub; name WSH_PC, node/license, allocated TLS port and configuration per B2B interoperability guide. Associate the required repository/Integration Service and supported authentication. Start and validate service URL from B2B host; don't expose publicly.

## 8. Windows client

Install exact 10.5.6 PowerCenter client on certified Windows. Run vendor setup, install Repository Manager, Designer, Workflow Manager, Workflow Monitor; add Oracle native client if required. Add gateway host/port and Domain_PC through client domain configuration; import trusted certificates as documented. Connect to PCRS_PC, create folder TEST_PC, use least-privilege test developer, import a test flat-file source/target and create a Source → Expression → Target mapping. Create session/workflow, run, inspect workflow/session log and output count/checksum.

## 9. Add Node_PC02 to Domain_PC

Follow the complete [TLS worker-node join runbook](14-join-powercenter-node.md) after the first gateway is healthy. It documents the observed installer worksheet, port reservations, secure original siteKey transfer, FrameworkUtils_0007 remediation, CLI/Administrator validation and approved service placement. The second host also has planned EDC; check co-location, distinct ports, capacity and PAM. Joining a worker does not provide gateway HA. Configure failover/grid only if licensed; validate shared storage and node recovery. Do not introduce mixed versions except within documented hotfix workflow.

**Exit:** normal repository, Integration Service, WSH, Windows client and deterministic test workflow all healthy. Save test evidence and configuration without secrets.

## TLS gate

Complete [TLS implementation](11-tls.md) before first application installer. Choose secure domain and Administrator HTTPS, use custom JKS/PEM certificates and secure database connection (where applicable). All peer integrations must validate the CA and identity. Do not proceed if the selected build cannot use TCPS or peer TLS.

## Shared EDC domain

Node_PC02 is joined as worker and Node_EDC01 on inf-pc-edc-03.pue.local joins the same Domain_PC as an additional gateway. EDC uses its own installed home and MRS/DIS/profile, not a second domain. See [EDC installation and recovery](05-edc.md). Validate the PCIS_PC codepage on Node_PC02 under Processes (select compatible UTF-8/Unicode codepage used by primary, save and test failover) before claiming backup-node readiness.
