# 07 — Security, startup, monitoring and backup

## 1. Security hardening

- Run Oracle (oracle) and Informatica (informatica) under separate non-root service accounts. Protect installation homes, SQL credentials, document stores and domain encryption key directory with minimum permissions. Do not store secrets in Git, terminal history, process args or shared logs.
- Require domain TLS and Administrator HTTPS with organization-trusted certificates, correct SANs and certificate chain. Configure secure B2B/EDC endpoints, WSH, database (TCPS with verified identity) and clients according to product-specific guide. Test without curl -k or trust-all.
- Restrict network source CIDRs to app/admin/partner endpoints; don't publish Oracle DB, internal EDC services or domain gateway publicly. Maintain actual port inventory; keep SELinux and firewalld enabled.
- Configure LDAP/AD group mapping and TLS where required, separate admin/operator/developer/reader/partner accounts, restrict test data and audit access, change default credentials, lock unused accounts. Kerberos requires a design and the documented domain creation/conversion procedure, not ad hoc switching.
- Back up truststores and encryption keys securely, test renewal and expiry. Configure server/log time synchronization, patch workflow, and review vendor security advisories.

## 2. Automatic startup

### Oracle
Single-instance standalone example; no Oracle Restart/Grid. After DBCA, inspect /etc/oratab and back it up. For the intended standalone dbstart/dbshut service, change only the existing orcl entry's final startup flag to Y (expected `orcl:/u01/app/oracle/product/21.0.0/dbhome_1:Y`). Do not append a duplicate entry. The 21c ZIP/OUI home is read-only in configuration-path terms: source the Oracle profile from the database runbook, record actual `orabasehome`, and set the unit TNS_ADMIN to the actual directory. Review supplied systemd example and actual mount dependencies. Ensure a PDB saved state, proper listener, no duplicate vendor service or Grid wrapper and test the unit's return codes. As root:
```bash
install -m 0644 config/oracle-database.service.example /etc/systemd/system/oracle-database.service
systemctl daemon-reload
systemctl enable oracle-database.service
```

During approved test window, stop Oracle using normal shutdown before testing startup; check listener, database open and INFAPDB saved state. Do not use custom wrapper if Oracle Restart/Grid manages DB. Oneshot status is not proof of database health.

### Informatica
Prefer supported vendor service-registration method. For each lab host, review `config/informatica-domain.service.example`, replace INFA_HOME path (unit is for PC; EDC node uses its own software home/unit on PC03, joined to Domain_PC), verify user, environment, mounted paths and dependencies. Enable only after confirming vendor scripts' return codes, startup wait, and graceful shutdown. Never use both vendor wrapper and custom service for same domain. B2B DX startup/stop commands vary by release; use bundled documented scripts, create wrapper only after testing. Start Oracle TCPS and Axon PostgreSQL → shared Domain_PC gateways/nodes → PC repo/IS/WSH and EDC MRS/DIS → ICS managed infrastructure → Catalog → Axon → B2B; stop intake/workloads first then reverse dependency order. For EDC, follow managed cluster shutdown order; do not kill catalog processes or delete persistent directories.

## 3. Monitoring

Monitor Oracle listener/instance, PDB mode, sessions, wait events, tablespaces, FRA, archived logs, backups, alert log and patch status. Monitor PC gateway, node, repository/IS/WSH status; workflow success, latency, queue, failures, process/disk utilization. Monitor EDC cluster, catalog search, scan status/queue, catalog/data/index capacity, B2B server, event queue, retry/dead letters, document storage, WSH errors, partner throughput and certificates.

```bash
df -hT; df -i; free -h
ss -lnt
journalctl --since '1 hour ago' -p warning
```

Use supported Admin logs/CLI/API; alert on sustained resource use and failed jobs. Do not expose monitoring to public.

## 4. Oracle backup

Ensure ARCHIVELOG enabled, an approved RPO/RTO, backup separate from data/FRA and sufficient disk capacity. The example backup path is staging; require a tested independent protected destination. Do not place unbounded backups on a shared root filesystem. As oracle:
```bash
mkdir -p /u01/app/oracle/backup/logs
rman target /
```

```text
CONFIGURE RETENTION POLICY TO RECOVERY WINDOW OF 7 DAYS;
CONFIGURE CONTROLFILE AUTOBACKUP ON;
CONFIGURE CONTROLFILE AUTOBACKUP FORMAT FOR DEVICE TYPE DISK TO '/u01/app/oracle/backup/%F';
CONFIGURE CHANNEL DEVICE TYPE DISK FORMAT '/u01/app/oracle/backup/%d_%T_%U.bkp';
SHOW ALL;
```

Review `scripts/oracle-backup.sh`, deploy under /home/oracle/scripts (do not copy proprietary media), execute as oracle, review log and schedule via approved scheduler. Plan archive deletion separately according to restore/data guard/retention constraints; script does not delete backups or archivelogs. Monitor FRA and transfer backups to encrypted independent storage, including wallet and controlfile/SPFILE as applicable. Verify backup using RMAN restore validate and use a separate isolated recovery server for documented actual restore drills. Never test restore against live repositories.

## 5. Informatica backup register

| Component | Backup before upgrade / regularly |
|---|---|
| PC domain | supported domain configuration backup (infacmd isp BackupDomain after checking help and version), db backup, encryption key, node/site config, licenses/truststores |
| PC repo | supported Repository Service backup/export, Oracle consistent backup, workflow and mapping exports |
| PC runtime | parameter files, lookup cache if required, shared files, scripts, custom transformations and connectors |
| EDC | exact version supported catalog backup/restore mechanism, MRS/domain/profiling DB, catalog config/resources/scanner agents, cluster config and backup artifact |
| B2B | DX repository/ODS Oracle, document store and partner config/certs, DT/plug-ins, config, schedules and unprocessed events |
| Axon | Supported PostgreSQL backup, files, config, encryption material, EDC integration settings; test restore |
| Host | OS config, mount configuration, install media and trusted checksums, application binary backup as permitted |

Use application-consistent coordinated recovery point (quiesce jobs/scans/partners, finish in-flight events or record replay plan). Retain independently of host snapshots. Verify all backups readable, encryption keys recoverable, and perform isolated recovery before change approval.

TLS certificate rotation: follow [TLS implementation](11-tls.md); validate identities after renewal and after every hotfix. Never disable verification to restore service.

## Shared-domain EDC operations

Treat PC and EDC nodes as one domain for restart, backup and change control. Capture consistent Oracle recovery point including MRS, profile and DAA owners, supported catalog/ICS backup and restore procedure, feature registration/plug-in inventory, cluster configuration and certificate/key backups. Keep backups off-host, encrypted and restore-tested. Do not manually copy live catalog backend files or change them directly. See [EDC runbook](05-edc.md) and [upgrade](09-upgrade.md).
