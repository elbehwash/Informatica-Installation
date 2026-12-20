# 05 — Enterprise Data Catalog 10.5.6

EDC 10.5.x includes managed catalog infrastructure. Do not deploy generic Hadoop/Solr/MongoDB/Nomad packages or substitute their versions. The exact topology, preflight commands, component ports, SSH/sudo policy and OS/cgroup settings must be taken from the 10.5.6 EDC media/guide and EDC PAM. This runbook uses a separate EDC domain. Node_PC02 is also being added on the same assigned host: before EDC setup review [worker join](14-join-powercenter-node.md), supported co-location and capacity, and reserve separate nonoverlapping service port ranges; if not supported, obtain another approved host. The assigned single EDC host is conditional on supported single-node topology and capacity; if the release requires more nodes, obtain additional machines.

> Confirm [media verification](upgrade-media.md) and the relevant licensed components of the archive before installation; additional EDC packages may be required.

## 1. Prepare and stage

As root on the EDC host, after OS prereqs and checked mount points:
```bash
install -d -m 0750 -o informatica -g informatica /data/informatica/edc/{catalog,staging,logs,backup,temp}
```

Collect the official EDC 10.5.6 installer, licenses and bundled cluster packages; include advanced scanner/agent or MetaDex media only if licensed/required. Verify node DNS and bidirectional name resolution, SSH connectivity, time sync, capacity, service ranges, temp execution, kernel limits, cgroup and network prerequisites against the exact release. Do not allow broad passwordless sudo or disable SELinux as a generic fix; request documented scoped permissions/security approval.

As informatica:
```bash
mkdir -p /software/informatica/10.5.6/edc
tar -xf /software/informatica/10.5.6/informatica_1056_server_linux-x64.tar -C /software/informatica/10.5.6/edc
cd /software/informatica/10.5.6/edc
find . -name install.sh -type f
export IATEMPDIR=/data/informatica/edc/temp
# Run from installer directory.
./install.sh
```

Select prerequisite check and then fresh install of licensed EDC/platform components. Use the actual media prompts; run product-specific cluster prerequisite checks provided with that release.

| Parameter | Value |
|---|---|
| Host | inf-pc-edc-02.pue.local (192.168.100.31) |
| Install home | /opt/informatica/edc |
| Domain/gateway node | Domain_EDC / Node_EDC01 |
| Domain config user | INFA_EDC_DOMAIN |
| DB secure TCPS port | 2484 (mandatory; trusted CA and hostname checks) |
| DB host/service | inf-orc-ax.pue.local / INFAPDB |
| Gateway / admin ports | TBD distinct from PowerCenter worker; 6005 conflicts if allocated to Node_PC02; 8443 only if free |
| Catalog paths | /data/informatica/edc/catalog, separate backup/staging |
| Domain security | mandatory custom CA-signed domain TLS, Admin HTTPS and Oracle TCPS; protected encryption key |
| License | EDC entitlements and scanner options |

If multi-node, install/join additional nodes and prepare gateway and worker hosts using release-specific supported architecture, install identical binaries where required, configure permitted SSH and mount access, and validate network ports before creating services.

## 2. Start the domain

```bash
export INFA_HOME=/opt/informatica/edc
# If installer has not started service:
"$INFA_HOME/tomcat/bin/infaservice.sh" startup
ss -lnt
```

Access Admin URL from summary. Confirm gateway/node and license. Use EDC administrator account, no shared PC domain credentials.

## 3. Create required services

In Administrator, Services and Nodes → New, use exact 10.5.6 service wizard fields.

1. **Model Repository Service (MRS_EDC):** Oracle INFA_EDC_MRS owner, INFAPDB service, validated grants, compatible code page. Create repository contents only when empty. Enable; check status.
2. **Data Integration Service (DIS_EDC):** connect to MRS_EDC if profiling/scan capabilities require it, configure execution and cache locations, required relational connections and access. Enable and verify. For profiling, use a separate INFA_EDC_PROFILE schema; create warehouse contents with supported Administrator/Developer procedure and verify DIS permissions.
3. **Informatica Cluster Service (ICS_EDC):** create on prepared node, fill gateway/worker addresses, package and data paths, service port and SSL/security properties from exact guide. Validate and start; inspect provisioning logs. The managed cluster provisions its dependency services (for example scheduler, document/index/config stores) itself. Do not manually mix package builds. If service fails to create cluster, collect diagnostics before retrying; don't wipe persistent storage.
4. **Catalog Service (CS_EDC):** New Catalog Service, choose appropriate node/license, link ICS_EDC and required MRS/DIS connections, select supported catalog data and backup locations, resource/application parameters, TLS and authentication. In multi-node deployments use appropriate separation per guide. Enable and wait until all managed services are healthy. Record catalog UI and Catalog Administrator URLs from service properties.

Actual required order of MRS/DIS vs cluster creation and detailed field names depend on the EDC deployment pattern and release wizard. Use the 10.5.6 EDC Application Service Guide as authoritative; do not enable unrelated services. For catalog service backup and restore, use the EDC utilities for that exact build, not filesystem copies of live Mongo/Solr data.

## 4. Configure resources and validate

- Access Catalog Administrator with an authorized catalog admin account, create a connection to an Oracle test schema with least-privilege metadata read access.
- Configure Oracle resource (hostname, port, service, schema filters, resource credentials and TLS). Run scan and confirm expected schema/table/column counts.
- Create a PowerCenter resource using supported connector deployment and authentication, select Domain_PC/PCRS_PC, restrict to TEST_PC folder and scan. Validate workflow, mappings, fields, source-to-target lineage.
- If profiling enabled, configure MRS/DIS profiling warehouse, data-source permissions, run small sample/profile, validate results and storage.
- For Cloudera Hive, Impala, Kerberos etc., review scanner-specific PAM, client/driver/keytab requirements and test with least privilege. Do not assume all platform versions are certified.
- Verify scheduled scans, UI search, asset detail, lineage, access roles and catalog backup. Record scanner/agent versions for future hotfix.

**Exit:** licensed catalog and cluster services stay healthy, Oracle and PowerCenter scans complete, lineage displayed, backup validated. Without exact EDC PAM and media-specific infrastructure instructions, production readiness is not confirmed.

## TLS gate

Complete [TLS implementation](11-tls.md) before first application installer. Choose secure domain and Administrator HTTPS, use custom JKS/PEM certificates and secure database connection (where applicable). All peer integrations must validate the CA and identity. Do not proceed if the selected build cannot use TCPS or peer TLS.
