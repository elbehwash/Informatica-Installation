# 05 — Enterprise Data Catalog 10.5.6 in the existing secure Domain_PC

## 1. Current PUE configuration and status (22 December 2026)

| Component | Configuration | Evidence/status |
|---|---|---|
| Domain | Domain_PC, existing PowerCenter domain; INFA_PC_DOMAIN in INFAPDB | Existing |
| Original gateway | Node_PC01, inf-pc-edc-01.pue.local, /opt/informatica/powercenter | Existing |
| PC worker | Node_PC02, inf-pc-edc-02.pue.local, /opt/informatica/powercenter | Joined; PCIS backup codepage warning observed |
| EDC node | Node_EDC01, inf-pc-edc-03.pue.local, /opt/informatica/edc | Joined; operator converted worker to additional gateway |
| Oracle | inf-orc-ax.pue.local (192.168.100.32), ORCL/orcl CDB, INFAPDB PDB, SE2 21.3 observed | TCP diagnostic connectivity reported; TCPS acceptance still required |
| MRS_EDC | Node_EDC01; INFA_EDC_MRS / EDC_MRS_TS | Operator reported working after plug-in recovery |
| DIS_EDC | Node_EDC01; MRS_EDC; INFA_EDC_PROFILE / EDC_PROFILE_TS | Operator reported working after profiling/repository troubleshooting |
| CMS_EDC | Proposed if reference-data functions require it | Not confirmed |
| ICS_EDC | Node_EDC01; managed catalog infrastructure | Created; unavailable: missing keystore.jks |
| CS_EDC | Node_EDC01; associated ICS_EDC, MRS_EDC, DIS_EDC | Creation wizard observed; availability not confirmed |
| Data Asset Analytics (DAA) | INFA_EDC_DAA / EDC_DAA_TS | Tablespace created; user creation failed with ORA-01741; recheck before retry |

Do NOT build a second Domain_EDC or recreate existing services. A legacy INFA_EDC_DOMAIN schema/tablespace may exist from earlier instructions; retain it until DBA confirms it is unused. Node 03's assigned IPv4, actual listener ports, service accounts, RU/kernel and exact PAM evidence must be captured privately. Do not guess them. The following is a lab implementation/runbook, not a certified production design.

## 2. Prerequisites and media

- Verify Oracle Linux 8.10 x86-64, certified kernel and exact EDC/PC 10.5.6 and 10.5.11 PAM; confirm Oracle edition/RU, license (including EDC and DAA), cluster topology, scanner and Cloudera compatibility.
- Run scripts/preflight.sh on all nodes. Resolve PC03 FQDN to its assigned non-loopback address and verify reverse lookup, clock, disk, memory, CPU and current ports. Capacity planning example for dedicated PC03: 16 vCPU, 64–96 GiB RAM, 500 GB storage, 16 GiB swap; not a vendor minimum. Budget application and managed infrastructure storage independently. Do not co-locate with active CDP roles.
- Stage authorized 10.5.6 EDC server, cluster packages and scanner binaries; confirm checksums. If installer reports missing ScannerBinaries.zip, obtain the matching release from licensed Informatica downloads, place it exactly where prompted, not inside an unrelated archive or extracted subdirectory.

~~~bash
cd /software/informatica/10.5.6/edc/source
ls -lh ScannerBinaries.zip
unzip -tq ScannerBinaries.zip
sha256sum ScannerBinaries.zip
~~~

Compare with trusted acquisition checksum and retry the installer check. Use licensed matching media, not an unofficial mirror or unverified link. For an existing installation inspect first rather than unpacking over the live home.

## 3. Install and join the existing domain

On inf-pc-edc-03, use the certified EDC installer for 10.5.6, choose install EDC binaries and join an existing domain when offered. Use separate /opt/informatica/edc home, node name Node_EDC01, existing Domain_PC gateway inf-pc-edc-01.pue.local:6005 (verify actual port), existing domain administrator and site encryption key transferred through an approved secure channel, and matching CA-signed domain certificate/truststore configuration from [11 — TLS](11-tls.md). Never generate a different siteKey when joining and never commit the key. Use the existing domain DB configuration, NOT a second independent domain or new domain owner. Review installer service options, local ports and exact release-specific steps. Do not reinstall if Node_EDC01 is already registered.

Check node status in Administrator > Manage > Services and Nodes; node must be running and associated with Domain_PC. Use the same domain build on all nodes. Verify the runtime OS account rather than assuming root-owned install files define it. Do not recursively change permissions/ownership or run services as root merely to fix a permission issue. Follow [node join](14-join-powercenter-node.md) for encryption-key troubleshooting. Back up domain configuration/keys and verify gateway failover configuration before changing roles.

### EDC gateway and domain feature registration recovery

Observed errors:

- PEV_10011 / PEV_10010: eic configuration persistence plug-ins (metadata version 10.5.0) and ldm plug-ins (10.4.0) exist locally but not in domain.
- INFASETUP_10085: cannot register a plug-in on a worker node (on PC03).
- INFASETUP_10087: eicconfig.xml missing on PC01's PowerCenter-only home.

On PC03, inspect the actual EDC installation:

~~~bash
export INFA_HOME=/opt/informatica/edc
hostname -f
find "$INFA_HOME/plugins/conf" -maxdepth 1 -type f \
  \( -name eicconfig.xml -o -name ldmconfig.xml \)
find "$INFA_HOME/plugins/dynamic" -maxdepth 1 -type f -name '*models-persist*.jar'
find "$INFA_HOME/services/ISPPlugins" -maxdepth 1 -type f \
  \( -name '*ldm*isp*plugin*.jar' -o -name '*ihs*isp*plugin*.jar' \)
"$INFA_HOME/isp/bin/infasetup.sh" help ValidateAndRegisterFeature
~~~

The operator converted Node_EDC01 to a gateway using Administrator > select node > Actions > configure/edit node role (exact menu depends on build). For a fresh repair, verify eligibility in the Administrator Guide; approve maintenance, existing DB connection/secure settings, log directory access on gateways and HA implications. Preserve Node_PC01 and domain credentials. Restart/validate as directed by the role change wizard. A gateway role alone does not prove HA or that the Administrator console uses an EDC-capable installation.

The documented historical feature-registration recovery uses these commands from the EDC-capable **gateway home** as the installation/service owner. The 10.5.6 CLI help confirmed the flags; the historical 10.4.0 release note is not proof of a supported 10.5.6 repair. Obtain the specific 10.5.6 support procedure, take consistent domain/MRS backup, quiesce and stop services/domain as instructed by support before executing, and run only for missing features. Do not repeat registration on an already healthy domain.

~~~bash
export INFA_HOME=/opt/informatica/edc
test -r "$INFA_HOME/plugins/conf/eicconfig.xml" &&
test -r "$INFA_HOME/plugins/conf/ldmconfig.xml" &&
"$INFA_HOME/isp/bin/infasetup.sh" ValidateAndRegisterFeature \
  -ff "$INFA_HOME/plugins/conf/eicconfig.xml" -up false &&
"$INFA_HOME/isp/bin/infasetup.sh" ValidateAndRegisterFeature \
  -ff "$INFA_HOME/plugins/conf/ldmconfig.xml" -up false
~~~

Stop on error; capture complete log. Restart per approved vendor procedure, verify registered features and MRS startup. Do not copy JARs/XMLs into the PowerCenter-only home, alter domain tables directly, rename JAR version strings or use upgrade=true to bypass a validation failure. Feature metadata versions need not match the full 10.5.6 build string in JAR filenames.

### Catalog Service / Informatica Cluster Service missing from Actions > New

1. Verify EDC product license and appropriate permissions; confirm Node_EDC01 is a running gateway and the Administrator console serving the session uses an EDC-capable home. A URL to another gateway can redirect to the master; record the actual master and UI location.
2. On the EDC node, from the correct home, inspect the ICS/LDM ISP plug-in JARs above; check console infaplugins and service command availability (read-only help):

~~~bash
cd /opt/informatica/edc/isp/bin
./infacmd.sh ics -help
./infacmd.sh ldm -help
~~~

3. Verify feature registration, console/plugin loading logs and exact build. If primary gateway still has only PC binaries, use the vendor-supported add-EDC-binaries-to-existing-domain installation procedure with same exact release and backup/maintenance plan; confirm requirements on any gateway that can serve Administrator after failover. Do not run an installer over the existing PC home without confirming the supported media/option. No evidence that the operator installed EDC binaries on PC01/02; do not mark that step completed. The Catalog wizard subsequently appeared in the lab.

## 4. Oracle repositories and connection objects

Use [03 — repositories](03-repositories.md), [SQL scripts](../sql/README.md), [11 — TLS](11-tls.md). Confirm listener advertised service: on Oracle host run lsnrctl services and query v$services for INFAPDB. The actual short name infapdb was observed; use infapdb.pue.local only if advertised. Oracle TCPS 2484 is a proposed target port, not an observed working listener. The lab's TCP 1521 connection was a diagnostic step and is not TLS acceptance.

| Owner | Use | Tablespace |
|---|---|---|
| INFA_PC_DOMAIN | Existing shared domain | PC_DOMAIN_TS |
| INFA_EDC_MRS | Model repository | EDC_MRS_TS |
| INFA_EDC_PROFILE | Profiling warehouse | EDC_PROFILE_TS |
| INFA_EDC_DAA | Optional catalog asset analytics | EDC_DAA_TS |
| Dedicated CMS owner | Only if required by selected reference-data configuration; approve schema/grants first | Separate tablespace |

Verify existing users and quota first using sql/validate-repositories.sql. Do not rerun fresh DDL against existing tablespaces/users. For Oracle JDBC fields using Informatica's bundled DataDirect driver, secure URL pattern (verify exact driver properties; separate Secure JDBC Parameters field when provided):

~~~text
jdbc:informatica:oracle://inf-orc-ax.pue.local:2484;ServiceName=infapdb
EncryptionMethod=SSL;ValidateServerCertificate=true;HostNameInCertificate=inf-orc-ax.pue.local
~~~

Configure approved TrustStore and TrustStorePassword securely in vendor-documented fields/format. Test the connection from the actual EDC process/gateway. Preserve installer-added JDBC options unless the documented procedure calls for a change. Native/OCI fields use the configured TCPS TNS alias, not the JDBC URL. Never use SYS/SYSTEM or the shared domain owner for MRS/DAA.

## 5. Administrator UI — MRS, DIS, profiling and scheduler

In Manage > Services and Nodes, create or reuse a folder named EDC (the operator moved services into EDC / PowerCenter folders). Select Actions > New:

1. **Model Repository Service** MRS_EDC, node Node_EDC01, EDC-entitled license, Oracle, INFA_EDC_MRS, TCPS JDBC configuration, UTF-8 as required. For an empty owner create repository contents through the wizard or Actions > Repository Contents > Create as appropriate. Do not recreate existing content. Enable; verify service available and log clean.
2. **Data Integration Service** DIS_EDC on Node_EDC01, associate MRS_EDC and authorized domain user (administrator used in lab; prefer a dedicated service identity with required rights). Enable. Edit profiling warehouse properties under DIS_EDC > Properties; select the Oracle connection (proposed name CONN_EDC_PROFILE) created in Manage > Connections using INFA_EDC_PROFILE. Confirm connection test and save.
3. For fresh profiling schema, select DIS_EDC > Actions > Profiling Warehouse Database Contents > Create. If grayed, check service state, MRS availability, connection, permissions and upgrade warnings, then follow exact 10.5.6 instructions. Do not use Delete as routine recovery.
4. **Content Management Service** (CMS_EDC) if required by chosen catalog/profiling/reference-data deployment. Select appropriate DIS/MRS and reference-data connection per exact edition/guide; create only required separate schema and grants, validate service. Not yet confirmed in lab.
5. Scheduler_Service: if SCH_10050 / CORE_0002 mrsName cannot be empty, set the Model Repository Service and authorized credentials in scheduler properties, save and recycle it after MRS is available. Validate scheduling only with a harmless test job.

### ORA-01031 during profiling warehouse creation

Observed RepoWHUtil_0010 / Oracle JDBC ORA-01031. On Oracle as SYSDBA in INFAPDB:

~~~sql
ALTER SESSION SET CONTAINER=INFAPDB;
SELECT privilege FROM dba_sys_privs WHERE grantee='INFA_EDC_PROFILE' ORDER BY privilege;
SELECT tablespace_name,max_bytes FROM dba_ts_quotas WHERE username='INFA_EDC_PROFILE';
~~~

Compare missing grants with exact profiling documentation. The 10.5 installation guide lists CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE PROCEDURE and CREATE ANY INDEX for Oracle profiling. CREATE ANY INDEX is broad within the PDB; grant only if the exact release requires it and DBA/security agrees. Existing direct CREATE SEQUENCE/SYNONYM grants may be present. Example targeted changes after checking current grants:

~~~sql
GRANT CREATE PROCEDURE TO INFA_EDC_PROFILE;
-- Only after documented requirement and DBA approval:
-- GRANT CREATE ANY INDEX TO INFA_EDC_PROFILE;
~~~

Do not grant DBA or UNLIMITED TABLESPACE. Verify quota in EDC_PROFILE_TS, retry create (inspect partial content first), enable and verify. Operator reported successful recovery; exact additional grant is not independently recorded.

### MRS plug-in and DIS upgrade flags

After registration, the lab showed MRS available but "plugin version is older than product version"; DIS available but associated repository and coreServiceModule, wsServiceModule, profilingWarehouse, mappingServiceModule, restServiceModule, sqlServiceModule require upgrade. Back up existing MRS/profile/domain and disable dependent jobs. Use Administrator's supported repository plug-in/content upgrade action for the actual warning, then DIS upgrade and existing profiling contents upgrade where indicated. Follow the exact 10.5.6 operation/order (MRS first, DIS afterward). An upgrade prompt on this lab is not a request to upgrade the entire domain to 10.5.11 yet. The MRS UpgradeContents CLI is for repository contents upgrade; don't assume it performs a plug-in-only action. Never delete MRS/profiling content to clear warnings. Verify flags disappear and services stay available. Operator reported working; collect evidence.

## 6. Managed infrastructure (ICS)

Follow the 10.5.6 EDC managed cluster deployment guide; this is not an existing Cloudera cluster installation. Use ICS to deploy the vendor-bundled infrastructure; don't manually install Nomad/Solr/MongoDB/PostgreSQL/ZooKeeper or point internal stores at CDP. CDP is an external metadata source. A single PC03 cluster node is the lab proposal only; approve supported topology and capacity (the 10.5 family documents 1/3/6-node layouts). For multi-node cluster prepare all members.

- Confirm runtime and cluster deployment account per installer; use a dedicated non-root cluster account (example edccluster, not verified) and approved SSH keys/known_hosts. Verify passwordless SSH where required between actual service owner, cluster gateway, gateway itself and all agents. Do not disable StrictHostKeyChecking. Use sudo permissions only as required by documented installer operations, individually approved by security; broad mkdir/chown/chmod/systemctl/rm/cp/mv/sysctl/sshd or shell capabilities can amount to root access. Do not use unrestricted NOPASSWD:ALL.
- Validate required OS packages, limits (check release documentation; nofile/nproc 65536 are planning values), free memory/storage, time, DNS and ports under actual account. Keep SELinux/firewall enabled with approved targeted policies. Reserve persistent data, log/backup and deployment directories; if /opt/informatica/ics is approved, create it for the actual cluster owner without overwriting an existing directory or changing application home permissions.
- Administrator > Manage > Services and Nodes > EDC folder > Actions > New > Informatica Cluster Service. Name ICS_EDC; select EDC-capable Node_EDC01, entitlement, managed cluster deployment/members, approved SSH/deployment identity and directory, cluster environment options and security properties. Confirm actual fields against 10.5.6 documentation.
- Configure TLS before enabling; record configured HTTPS/agent ports and trust. Planning defaults often seen in the 10.5 family: ICS HTTP/HTTPS 9075/9076, Catalog HTTP/HTTPS 9085/9086. Only open actual required secure ports to approved source CIDRs. Internal planning ports include Nomad 4646–4648, ZooKeeper 2181/2888/3888, Solr 8983, MongoDB 27017–27019, PostgreSQL 5432, SSH 22; use actual version-specific encrypted/restricted bindings and traffic matrix, not this list as a blanket firewall rule.

### Current blocker — ICSServiceCommon_40003: keystore FileNotFoundException

ICS_EDC reports validation of /opt/informatica/ics/keystore.jks failed. This is a path/access or missing-material error before any cluster health conclusion. On the actual ICS process node, inspect without changing configuration:

~~~bash
hostname -f
export INFA_HOME=/opt/informatica/edc
ls -ld /opt/informatica/ics
ls -l /opt/informatica/ics/keystore.jks
namei -l /opt/informatica/ics/keystore.jks
find "$INFA_HOME" /opt/informatica/ics -type f \
  \( -iname '*.jks' -o -iname '*.p12' -o -iname '*.pem' -o -name 'generate_csr.sh' -o -name 'generate_certs.sh' \) \
  -print 2>/dev/null
find "$INFA_HOME" -type f -name keytool -print
~~~

Confirm in ICS_EDC Properties / Processes the configured keystore/truststore paths and types, HTTPS port, assigned node and process OS user. Verify read/traverse permission as that actual user, e.g. sudo -u ACTUAL_SERVICE_USER test -r /approved/path/keystore.jks (substitute real identity/path). Using the matching bundled Java keytool, run keytool -list -v -keystore /approved/path/keystore.jks interactively (password prompted; never log it). Verify appropriate PrivateKeyEntry, certificate chain, validity/SAN for intended endpoint, trust anchors and file ownership.

Use the official [ICS SSL procedure for 10.5+](https://knowledge.informatica.com/s/article/Enabling-SSL-for-ICS-in-1050-or-later-versions?language=en_US) and matching 10.5.6 installation instructions. If custom domain certificates are used, prepare the required ICS cluster/node/client certificates and trust material using the documented 10.5.6 certificate tools (locate generate_csr.sh/generate_certs.sh; verify their local help and exact vendor procedure first), obtain CA signing, place JKS/PEM in protected approved locations and set service properties to the real paths with correct passwords. Ensure all eligible nodes can access their required material. Domain infa_keystore.jks and Tomcat Default.keystore have different purposes; a convenient existing JKS is not necessarily the ICS keystore. Do not create a blank JKS, rename random certificates, replace working domain siteKey or use vendor shared default keys as accepted lab TLS. Do not switch off TLS to bypass the error.

After configuration, enable/recycle only ICS_EDC during an approved window; monitor log and Cluster status until all infrastructure services are healthy. Validate against the installed release and HTTPS endpoint with scripts/check-tls.sh and an approved CA file. If error persists, inspect the full nested exception and exact path under the process identity. Do not proceed to Catalog creation/enable until ICS is healthy.

## 7. Catalog Service and Data Asset Analytics

Administrator > EDC folder > Actions > New > Catalog Service (name CS_EDC proposed). Select Node_EDC01 / EDC license; select working ICS_EDC and MRS_EDC/DIS_EDC, optional CMS/other associations as required by wizard. Use HTTPS and correct server keystore/truststore/port. Review actual five-step wizard and cluster configuration; do not create duplicate services or change existing associations blindly.

At Step 5 of 5 ("Data Asset Analytics Configuration Properties"), enable DAA only if licensed/desired. Use Oracle, username INFA_EDC_DAA, its own vault password and secure bundled JDBC URL as in section 4. Test Connection before Finish. The user enabled this checkbox; current availability is unverified.

On DB host, first run readiness and validation SQL. EDC_DAA_TS was created successfully, but the CREATE USER failed with ORA-01741 because SQL*Plus ACCEPT read an empty value; subsequent grants failed because INFA_EDC_DAA did not exist. The new [create-edc-daa.sql](../sql/create-edc-daa.sql) supports an absent user and either absent or existing empty online permanent BIGFILE DAA tablespace. Run via @script, not a pasted multiline ACCEPT block:

~~~bash
sqlplus -L / as sysdba @sql/check-oracle-ready.sql
sqlplus -L / as sysdba @sql/validate-repositories.sql
# Only if owner absent and DBA approves capacity/grants:
sqlplus -L / as sysdba @sql/create-edc-daa.sql
sqlplus -L / as sysdba @sql/validate-repositories.sql
~~~

Enter unique vault-generated ASCII alphanumeric password separately at the hidden prompt. If the owner already exists, inspect grants/quota/authentication and reconcile only missing items; do not reset password or recreate owner. DAA documented grants: CONNECT, RESOURCE, CREATE VIEW, CREATE MATERIALIZED VIEW; dedicated quota only. Verify exact 10.5.6/Oracle SE2 support. Test actual JDBC account from wizard, not SYSDBA.

Once ICS healthy and MRS/DIS healthy, finish/enable Catalog Service and inspect logs. Record actual secure URLs from service properties; examples only if HTTPS 9086 is confirmed:

- https://inf-pc-edc-03.pue.local:9086/ldmadmin
- https://inf-pc-edc-03.pue.local:9086/ldmcatalog

No HTTP fallback. Confirm CA identity and trust, catalog UI login, search and DAA dashboard if selected.

## 8. Scan and acceptance

Start in Catalog Administrator with a small Oracle metadata resource (dedicated read-only source account, never a repository owner unless deliberately testing a synthetic schema). Configure approved source service, credentials, secure connectivity; test and run scan. Validate resource status, asset counts, lineage and search. Add PowerCenter resource with appropriate domain/repository credentials and encrypted network access. For Cloudera use certified scanners/agents, service-specific Hive/Impala/HDFS endpoints, Kerberos keytab/trust where required, read-only metadata access and compatible TLS; do not modify Cloudera service configuration to fit EDC. Confirm scanner support for actual CDP version and transport before scanning. Enable profiling only for approved sample data and privacy scope. Test Axon sync only after catalog acceptance.

Record service availability and logs, catalog backup/restore, MRS/profile/DAA owners, TLS verification, scanner resources, certificate expirations, node roles/ports and before/after checks for the 10.5.11 rehearsal. See [08 — validation](08-validation.md) and [09 — hotfix](09-upgrade.md). ICS/CS are not complete until their health and end-to-end scan evidence exist. Keep all credentials, keys, licensed media and real metadata/logs outside public Git.

## References

- [Vendor references and exact-release gates](references.md).
- [10.5.6 Application Service Guide](https://docs.informatica.com/content/dam/source/GUID-8/GUID-8287477A-2512-4F6C-9E49-085AE13EE9BC/47/en/IN_1056_ApplicationServiceGuide_en.pdf).
- [10.5.1 Installation for Enterprise Data Preparation](https://docs.informatica.com/content/dam/source/GUID-7/GUID-70BA3C12-3E77-46E2-A45E-9DF9EDF061A3/5/en/IN_1051_InstallationForEnterpriseDataPreparation_en.pdf), useful adjacent-release guidance for DAA, infrastructure and TLS; verify against 10.5.6.
- [Historical 10.4.0 registration workaround](https://docs.informatica.com/content/dam/source/GUID-B/GUID-B7717433-A952-44DA-8833-25878E76FE40/1/en/IN_1040_ReleaseNotes_en.pdf); exact 10.5.6 approval required.
