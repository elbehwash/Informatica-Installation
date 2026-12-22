# 09 — Upgrade from 10.5.6 to 10.5.11

PowerCenter and EDC 10.5.x direct hotfix path to 10.5.11 is documented; B2B release interoperability/plug-ins must be validated separately. Use the approved 10.5.11 hotfix instructions for exact release-specific actions and prerequisites rather than a fresh reinstall. This branch rehearses the application hotfix on a stable OL8.10 x86-64 / approved kernel and Oracle 21c exact RU. Complete OS/DB rebuild and baseline validation first; do not combine this rehearsal with an OS or Oracle major-version/RU change. The GStats production database strategy is independent. Do not assume all product components use 10.5.11 numbering.

See [exact media](upgrade-media.md) and [discovery](upgrade-discovery.md). Baseline and target must both retain TLS (no plaintext fallback); run the collector before and after the rehearsal.

## 1. Planning and readiness

1. Compare source and target PAMs for actual OS/kernel, DB RU/PDB/clients, Windows, scanners, DT, B2B, Axon/EDC interoperability and optional connectors. Confirm support.
2. Acquire authorized hotfix packages for all server nodes and clients, EDC packages/agents plus certified DX upgrades and plug-ins. Record checksums.
3. Read upgrade prechecks, changes, known issues, JVM/OpenSSL and connector behavior; ensure free disk for backup/temp and catalog backup.
4. Verify all applicable V01–V31 at baseline; record performance, config, schedules, workflow and scan results, catalog counts and B2B event IDs. Inventory certificates, encryption keys, environment variables and custom extensions.
5. Rehearse in non-prod with same supported topology, take time measurements and agree rollback cutoff, RPO/RTO and maintenance window. Verify EDC backup/restore with vendor procedure; required catalog backup is validated by installer. Back up shared domain, PC, MRS, profile, optional DAA and B2B DB and repositories.

## 2. Quiesce and capture recovery point

- Disable external B2B intake, drain or record in-flight transactions; pause B2B schedules.
- Stop EDC scheduled scans and profiling; wait for running jobs to complete.
- Pause PC schedules and allow workflows to finish or handle approved abort/retry. Obtain operator acknowledgment.
- Pause Axon EDC synchronization and onboarding; capture Axon PostgreSQL/application backup. Take supported application-level exports/backups while required services are running. Stop DX, EDC and PC according to vendor dependencies, including cluster-managed services as required.
- Run coordinated Oracle RMAN backup plus archivelogs, domain and application home/config backups, EDC catalog-specific backups, B2B document store and encryption/keystore backups. Capture consistent VM snapshots only once state is quiesced, and record Oracle recovery point. Verify readable off-host copy.
- Go/no-go sign-off: no productive jobs, backups proven, rollback instructions agreed.

## 3. Shared-domain hotfix — PC binaries

Domain_PC is shared by PC01, PC02 and EDC03. Treat steps 3–4 as one orchestrated upgrade, not independent domains. First confirm target hotfix order for mixed PC-only and EDC-capable homes, master/other gateway and worker roles, plus catalog infrastructure. Follow the release instructions if EDC gateway must be upgraded before either PC home; do not blindly execute the headings in numeric order. Keep all workloads quiesced until every applicable binary home and repository reaches the required build. Baseline ICS/CS must be healthy and backed up; current keystore blocker is a no-go.

As informatica, stage approved media separately:
```bash
mkdir -p /software/informatica/10.5.11/pc
tar -xf /software/informatica/10.5.11/informatica_10511_server_linux-x64.tar -C /software/informatica/10.5.11/pc
cd /software/informatica/10.5.11/pc
find . -name install.sh -type f
# From actual hotfix installer directory:
./install.sh
```

Choose Apply HotFix, select existing /opt/informatica/powercenter home, verify detected 10.5.6, run prechecks, review summary and apply. Discover the actual Domain_PC node list, including Node_PC02 and Node_EDC01, and confirm both PC nodes have the approved native Oracle client/TCPS baseline. Follow exact gateway / additional node order from 10.5.11 guide for every registered node; do not leave mixed version domain servicing workloads. Reapply required post-hotfix changes, complete any documented service/repository upgrades (no repository recreation), check logs and service version. Preserve installer rollback directories (including BACK_FROM_HF when generated). Verify PC repo/IS/WSH and run test workflow only after all required domain node homes and associated repositories are compatible, without reopening intake.

## 4. Shared-domain hotfix — EDC binaries and contents

Use the licensed EDC 10.5.11 hotfix path from 10.5.6 and follow target EDC upgrade guide for catalog backup, cluster and services order. Stage media separately, run version-specific installer → Apply HotFix → existing /opt/informatica/edc; verify catalog backup preflight and all nodes. Coordinate with step 3, run each required installer against its actual home exactly once as directed, and do not create or upgrade a second Domain_EDC. Check that all failover gateways expose required service plug-ins and that registration persists. Upgrade MRS, associated DIS/profile, CMS (if used), managed infrastructure/Catalog and DAA as directed by exact 10.5.11 dependency instructions. Apply any required bundled catalog infrastructure upgrade/migration and post-hotfix steps; preserve rollback artifacts and encryption material. Validate ICS_EDC, CS_EDC, MRS/DIS as selected, scanner and advanced-scanner agents. Re-run known Oracle and PC scans; compare lineage/asset counts, verify job status and search.

## 5. B2B and clients

During combined window keep B2B offline until approved target PC-DX interoperability is effective. Follow exact DX, server/client plug-in and Data Transformation upgrade/install order from target interoperability documentation; if the existing B2B release supports both PC builds, required plug-in changes still need confirmation. Back up DX repository/ODS, documents and configurations. Apply approved DX upgrade/migrations, register matching plug-in where required, verify repository mode Normal, WSH endpoints and security groups. Upgrade Windows PC Client to 10.5.11 matching server; upgrade B2B Client Plug-in/DT and EDC agents to certified combinations. Validate repository connectivity and test partner event.

## 6. Regression, go-live and stabilization

Repeat all validation checks, compare baseline counts and baseline performance, check service/SQL logs, TLS, backup and restart. Confirm no unprocessed B2B events and authorized replay plan. Get sign-off before reopening partner endpoints, PC scheduler and EDC scans. Monitor queues, workflow failure, repository and catalog capacity and latency for an agreed stabilization period; suggested 5 business days, not mandatory.

## 7. Rollback

Trigger if mandatory tests fail, catalog/repository corruption, critical defects or rollback decision time reached. Suspend intake and workflows; capture diagnostics. Choose vendor-supported hotfix rollback only if target instructions support that exact combination and repository/catalog changes are reversible. Do not remove BACK_FROM_HF. EDC rollback requires valid catalog backup; follow version-specific restore instruction. If rollback cannot safely reverse metadata changes, restore consistent pre-change Oracle recovery point, platform binaries/configuration, domain keys, catalog backup plus B2B files and repository, and compatible 10.5.6 clients/plug-ins together. Do not restore app VM alone against upgraded repository. Restore only to approved destination with DBA and change approval; if post-upgrade transactions occurred reconcile with business owner. Bring up DB → shared Domain_PC gateways/nodes → PC services and MRS/DIS → ICS/Catalog → Axon → B2B, repeat validation, resume only upon sign-off.

## Upgrade evidence

Record time, owner, node, before/after version, installer log, service state, validation results, incident/decision, rollback deadline, final disposition. Never commit logs with customer data.

## Axon interoperability

Axon has its own version and upgrade path, independent of platform 10.5.6 → 10.5.11. Obtain the exact compatibility matrix for both EDC versions; if necessary coordinate Axon upgrade in the same outage using its separately confirmed supported sequence. Revalidate HTTPS, EDC synchronization, scanner, glossary and onboarding; do not assume direct Axon upgrade or Oracle instead of PostgreSQL.
