# Existing environment discovery — before any upgrade

**Source:** `informatica_1056_server_linux-x64.tar` / intended 10.5.6. **Target:** `informatica_10511_server_linux-x64.tar` / intended 10.5.11. The archive name does not prove the installed build. Confirm all installed product versions, hotfix levels and target package contents. Treat roles, OS and database versions in the original installation guide as proposed, not observed.

## 1. Collect from every host using one script

Use a restricted administrative workstation or local staging folder outside the application and repository filesystem. Requires Bash 4+, GNU coreutils/findutils/tar/gzip/timeout as normally present on Oracle Linux. Optional commands that are unavailable are recorded in status.tsv. Nothing is installed; no services are stopped or restarted, no data or configuration is changed, and no application/DB backups are initiated. Temporary reports and a private output archive are created. Scans are bounded and avoid common data directories; use an approved low-load period. The script does not perform automatic sudo or configure SSH.

Clone/check out branch `upgrade-10.5.6-to-10.5.11` on an authorized machine with GitHub access. Copy only the script to the servers using the customer's authorized file-transfer channel; do not grant Internet access to production just to clone GitHub.

### Option A — One command across the existing fleet

Requires a pre-existing authorized SSH login to each host, verified host keys in known_hosts, and access to the SSH port. The script uses noninteractive SSH, does not change host keys or passwords, and runs sequentially. Edit a **local copy** of config/hosts.csv if the actual inventory differs. It uses only the first (FQDN) column.

```bash
mkdir -m 700 ~/upgrade-discovery
bash scripts/collect-upgrade-info.sh \
  --fleet config/hosts.csv --ssh-user YOUR_APPROVED_SSH_USER \
  --out-dir ~/upgrade-discovery
```

One fleet tar.gz contains one archive per reachable host and `fleet-status.tsv`. Exit 1 means at least one host failed; the successful reports are still packaged. For failed or incomplete hosts, use local mode. SSH mode does not collect privileged SQL or logical Informatica domain information. Never enable broad sudo or weaken SSH host checking for the collector.

### Option B — Run on each server locally

As a permitted OS user; root gives better OS/file visibility but must be approved. Run once on every host, including both Axon hosts, all EDC/DE/B2B hosts and the DB host.

```bash
mkdir -m 700 ~/upgrade-discovery
bash collect-upgrade-info.sh --out-dir ~/upgrade-discovery
# If installed outside standard directories, pass actual paths:
bash collect-upgrade-info.sh --scan-root /actual/informatica/home \
  --media-dir /actual/software/staging --out-dir ~/upgrade-discovery
```

Default roots include /opt, /app, /apps, /u01, /u02, /usr/local, /data/informatica, /data/axon, /software/informatica and common home/config paths. Scan depth is seven and each scan is limited to 30 seconds; mounted filesystems are not crossed. Add actual mounted roots individually. File permissions can limit results. Exact source/target archive names are detected with size/mtime; add `--hash-media` only if approved for sequential multi-GB reads. Compare SHA-256 with vendor or trusted download record.

### Optional — Logical domain inventory

On an existing Informatica gateway, as the authorized Informatica non-root software account with a working authenticated infacmd session (e.g. approved Kerberos or vendor-supported authentication environment), verify the installed 10.5.6 CLI help for ListNodes and ListServices. Supply real names and home; repeat for each distinct live domain, not every node. No password on command line, in files or in Git. Do not run under root.

```bash
bash collect-upgrade-info.sh --domain-home /actual/informatica/home \
  --domain-name ACTUAL_DOMAIN --out-dir ~/upgrade-discovery
```

Read `domain-nodes.txt` and `domain-services.txt`, and the status file. If authentication or command availability fails, capture the same information manually in Administrator. List commands do not export repositories, configuration properties or credentials. The CLI may record routine authentication/access logs. Perform only with operator approval.

### Optional — Oracle repository metadata (DBA only)

Run separately on the actual Oracle DB host as the Oracle software owner with approved local OS SYSDBA access. Determine ORACLE_HOME and local ORACLE_SID from the running database/DBA before running. Do not enter DB credentials. Queries are SELECT-only but Oracle may audit them. Do not use on other database hosts without authorization.

```bash
bash collect-upgrade-info.sh --oracle-sql \
  --oracle-home "$ORACLE_HOME" --oracle-sid "$ORACLE_SID" \
  --out-dir ~/upgrade-discovery
```

The SQL report captures actual DB version, instance, CDB and PDB/service names, current-container RU history, limits, character set, tablespace allocation/free and recent RMAN job status. Any ORA/SP2/TNS errors are flagged. It does not switch containers or infer target grants. Have DBA separately review all repository PDBs, exact RU/one-off patches (approved OPatch inventory), schema/tablespace sizes/quota, DB connections, Oracle TCPS/wallet configuration, archivelog and restore evidence. RMAN status is not a restore test.

## 2. What the artifacts contain

| Artifact | Contents |
|---|---|
| manifest/status | host, UTC, scope and missing/failed commands |
| OS/CPU/memory/swap/packages | actual platform, kernel, software packages, resource baseline |
| filesystems/inodes/mounts/limits | mount and disk/inode capacity, limits and key kernel parameters |
| network/listeners/firewall/time/SELinux | existing network and security baseline |
| processes/product-executables/product-services | executable paths, OS user, service state; no process arguments |
| paths/discovered-versions | installation markers, config/keystore file metadata, numeric version hints only |
| certificates | public certificate subject, issuer, validity, SAN and SHA-256 fingerprint when readable; no private-key contents |
| media | exact archive name, size and date, optional hash |
| domain-nodes/services | opt-in authenticated list results |
| oracle-metadata/oratab | local Oracle metadata and optional DBA SQL report |

Archives have restrictive permissions. Never commit them to either GitHub repo, including the private customer repo. Reports contain customer hostnames, IP addresses, filesystem names and access metadata, so inspect and redact before transfer through customer-approved channels. Do not share passwords, encryption keys, wallets, license keys, tokens, raw configuration, logs, application data or proprietary media. Archive output can be reviewed with `tar -tzf FILE.tar.gz` and extracted only into a private review directory.

## 3. Manual discovery (mandatory before execution)

Complete with application administrators, infrastructure team and DBA. Attach only approved redacted screenshots/exports; avoid collecting secrets.

| Item | Record per actual environment |
|---|---|
| Domain(s) | exact name, gateway/worker/compute role, Admin URL, nodes, versions/builds/hotfixes, security mode, HA/failover configuration |
| PowerCenter | repository and integration services, grids, node assignments, WSH, code page, repository version/mode, schedules/workflows, critical jobs, baseline duration and counts |
| EDC | Catalog/ICS/MRS/DIS and dependent services, actual cluster components/membership, HA, storage/catalog/index paths, backups, scanner agents/versions/configured resources, lineage/asset counts, last scan/profiling and search |
| B2B/DX/DT | DX and DT releases/builds, nodes and PC plug-in versions, WSH, database/ODS and document store, partner endpoints/transports, queues and in-flight/replay strategy |
| Axon | release/build, app roles/failover, PostgreSQL version/DB and storage, EDC integration and synchronization, backup/restore |
| Oracle | all repository/PDB/service aliases (sanitized), RU/one-offs, client/JDBC variants, schemas and tablespaces/quota, character set, privileges, backup/restore evidence, network encryption mode |
| TLS | domain communication, Admin, clients, EDC/cluster, Oracle TCPS, Axon, B2B/WSH and agents; cert SAN/expiry, trust chain, actual TLS endpoints, keystore/wallet paths, CA and vault references only; no private keys |
| External dependencies | LDAP/Kerberos/SSO, DNS, NTP, mail, proxy, load balancer/VIP, ports and connection types, drivers, plug-ins, custom code, license entitlement and supported versions |
| Operations | service ownership, start/stop order, outage window, staged media/checksums, disk requirements, backup set and restore verification, RTO/RPO, go/no-go owner, monitoring and escalation |
| Support | source/target PAM extracts (authorized), OS/kernel/Oracle RU, Windows clients, EDC infrastructure, DX/DT and Axon interoperability; vendor case for any uncertain combination |

Do not assume a service name or software home from the original greenfield documents. Generate an actual topology/endpoint register and upgrade execution sheet from this inventory. All incomplete items are blockers until resolved or specifically waived in the approved change.

## 4. Exit criteria

- Every actual host accounted for and failed/partial sections reviewed; local privileged/application queries completed where approved.
- Installed releases and certified source/target path documented, including independent B2B/Axon versions.
- Required connectivity/security and backups established; current TLS baseline verified; PUE rehearsal ready.
- Approved inventory and sign-off captured before scheduling the upgrade. No automatic upgrade operation is included in the collector.
