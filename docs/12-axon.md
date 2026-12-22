# 12 — Axon Data Governance installation and EDC integration

**Axon is a separate product with separate 7.x release numbering.** Candidate Axon 7.3.x, exact supported release must be confirmed against the 10.5.6 and 10.5.11 EDC PAM and OS. Axon uses a supported PostgreSQL repository (installer-managed/local or certified external arrangement), not an Oracle schema. Oracle is retained for Informatica domains, PC/MRS, and supported B2B repositories.

Primary Axon host: **inf-orc-ax.pue.local (192.168.100.32)**. Oracle 21c shares this machine. Use a different user, directories, filesystem capacity and resource allocation for Axon and its PostgreSQL services.

## 1. Preinstallation gates

Get Axon full installer, license, exact prerequisite/system requirements, supported PostgreSQL deployment, any required Elasticsearch/Logstash and Agent packages for that build. Do not choose arbitrary package versions or install missing dependencies from unofficial mirrors. Validate OS/kernel, free space, memory/CPU and ports; Axon support on OL8.10 and selected kernel is not yet confirmed; use only its exact certified build and PostgreSQL, not Oracle 21c. If required, use a separately certified application host/VM. Confirm TLS prerequisites and prepare key/cert chain in [TLS implementation](11-tls.md).

As root on assigned Axon host (fresh system only, verify existing users):
```bash
getent group axonsvc || groupadd axonsvc
id axonadmin >/dev/null 2>&1 || useradd -m -g axonsvc -s /bin/bash axonadmin
install -d -o axonadmin -g axonsvc -m 0750 /opt/informatica/axon /data/axon /software/axon
install -d -o axonadmin -g axonsvc -m 0750 /data/axon/{postgres,backup,temp,logs}
findmnt -T /data/axon
ss -lnt
```

Use approved install owner with required vendor-scoped root/sudo operations. Axon documentation prohibits certain built-in account names; axonadmin is a proposed non-root owner. Review reserved names and prerequisites. Do not use Oracle's operating account. Reserve local PG/broker/search ports distinct from Oracle. Confirm documented permissions and firewall policy, no broad sudo or global security weakening.

## 2. Run new installation

As axonadmin, extract approved installer to an isolated staging directory, with media names adjusted to actual release:

```bash
mkdir -p /software/axon/staging
tar -xf /software/axon/AXON_APPROVED_MEDIA.tar -C /software/axon/staging
cd /software/axon/staging
find . -name install.sh -type f
# cd to exact installer directory; execute the documented command:
./install.sh
```

Choose Install Axon, console mode, fresh deployment. Run system prerequisite check, resolve errors. Select Agent only if licensed and needed (e.g. IDQ integration), not as a generic requirement. Use actual wizard fields, which depend on exact version.

| Setting | Approved/candidate value |
|---|---|
| Axon host | inf-orc-ax.pue.local |
| Axon administrator OS user | axonadmin |
| Installation directory | /opt/informatica/axon (empty) |
| PostgreSQL data | /data/axon/postgres or installer-approved external PG path |
| Repository | Supported PostgreSQL only; local installer-managed candidate |
| License file | Securely staged licensed release media |
| Encryption key | Protected unique key per Axon documented requirements |
| Authentication | HTTPS, trusted certificate (.crt or .pem) with matching key |
| Web port | 9443 proposed, record installer summary |
| External proxy/VIP | Only if approved; DNS SAN, HTTPS re-encryption, real URL |
| Internal microservice ports | Check installer allocation and firewall; keep nonpublic |
| EDC/server URL | https://inf-pc-edc-03.pue.local and actual EDC catalog API HTTPS port (not Admin port) |

Choose HTTPS, not HTTP. Fill certificate paths, protected secret prompts and license parameters. If installer requests PostgreSQL root/admin/remote credentials, use supported deployment model with certified encryption settings, never Oracle credentials. Review summary. Start services using documented bundled startup/stop scripts and service management after successful install; do not run multiple instances on same host. Validate with `ss -lnt`, installer logs, process/service checks and trusted HTTPS.

```bash
bash scripts/check-tls.sh inf-orc-ax.pue.local 9443 /secure/trust/ca-chain.pem
curl --cacert /secure/trust/ca-chain.pem -IL https://inf-orc-ax.pue.local:9443/
```

Use URL shown in installer. Sign in with authorized initial superadmin, immediately rotate initial credentials per guide; record vault reference, configure role groups and SSO/LDAP where supported. Check Admin Panel services healthy; verify PostgreSQL, broker, search and disk utilization. Do not publish default credential.

## 3. Axon–EDC integration over TLS

1. Complete EDC baseline setup and metadata scan. Confirm exact Axon and EDC versions are compatible.
2. Establish trusted CA material in both apps' documented runtime truststores; verify HTTPS EDC Catalog/API endpoint from Axon host and Axon HTTPS from EDC host using check-tls.sh and applicable service client.
3. Create a licensed EDC Axon resource/scanner (e.g. AXON_GOV), using Axon URL, authorized account, HTTPS validation and appropriate resource settings. Use names consistent with Axon settings.
4. Log into Axon as Super Admin → Admin Panel → Customize & Configure → System Settings → Enterprise Data Catalog. Edit host `https://inf-pc-edc-03.pue.local` (or approved catalog VIP in production), actual catalog API port, service username/vault password, security namespace, AXON_GOV resource name. Save and test connection.
5. Follow exact release steps to synchronize/cache-refresh/restart where required; schedule for no active users. Do not blindly restart a production instance. Start with manual onboarding and confidence review, only enable automation after governance owner accepts tested results.
6. Create sample Axon system/glossary and onboard one EDC technical asset; validate dataset/attribute association, lineage and access permissions. Record actual catalog/API ports. Integrate IDQ only when separately scoped.

## 4. Backup, recovery and future upgrade

Axon PostgreSQL backups are separate from RMAN. For supported local deployment, confirm and use version-provided backup script (e.g. `sh /opt/informatica/axon/scripts/axon_db_backup.sh /data/axon/backup` if that is the actual path). For external PostgreSQL use exact supported backup/restore workflow. Back up Axon config, uploaded documents, encryption key, certificate/private key, integration settings, supported runtime assets and PostgreSQL consistent checkpoint. Retain encrypted off-host, test isolated restore before production. Do not manually replicate two independent Axon writable instances. Axon version upgrade is not tied to platform hotfix numbering; apply exact vendor upgrade sequence if EDC 10.5.11 compatibility requires it.

**Exit:** HTTPS with verified trust; Axon services and PostgreSQL healthy; EDC connectivity and controlled onboarding pass; TLS negative tests and recovery validated.
