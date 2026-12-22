# 08 — Installation and regression acceptance

Use this checklist at 10.5.6 baseline and repeat at 10.5.11. Attach actual evidence in private change record. All items are pending until executed.

| ID | Test | Expected result |
|---|---|---|
| V01 | OS/kernel/PAM | Actual OL8.10 x86-64 and exact kernel (RHCK candidate), 21c RU/PDB/client/driver must be approved for both builds and each product |
| V02 | DNS, NTP, disks, limits | All four FQDNs resolve; .30/.31/.32 match inventory, PC03 actual assigned IPv4 recorded and matches local interfaces, time synchronized, headroom |
| V03 | Oracle ZIP/OUI inventory, OPatch and SQL registry | Intended 21c RU, SUCCESS for applied SQL patches in root/PDB; base-only lab recorded as exception, not certified go-live |
| V04 | Oracle service and users | Listener reachable, INFAPDB READ WRITE, each owner valid |
| V05 | DB DDL smoke test | Create/insert/read/drop test object as each owner |
| V06 | Domain services | Node_PC01 gateway healthy; Node_PC02 worker and Node_EDC01 additional gateway healthy in Domain_PC; no repeated fatal errors |
| V07 | PC repository and IS | Enabled, normal mode, correct code pages; no repository reinitialization or startup errors |
| V24 | Oracle native client on PC nodes | Approved OCI version/bitness, service-user SQL*Plus with INFAPDB TNS alias and TCPS session verified on both eligible nodes |
| V25 | Worker join | Unique Node_PC02 worker in Domain_PC, original siteKey readable by service owner, secure communication, matching build and nonoverlapping local ports; no secrets in evidence |
| V26 | Shared PC/EDC topology | Certified placement and capacity; PC03 dedicated EDC home, all nodes in Domain_PC, gateway failover/console capabilities validated |
| V27 | EDC feature / UI | EIC/LDM registrations consistent, Catalog/ICS menu present on eligible gateway, no PEV_10010/10011 |
| V28 | MRS / DIS / profiling | MRS_EDC and DIS_EDC available, no repository/plugin upgrade flags, profile creation/test successful |
| V29 | ICS TLS and cluster | Actual keystore/truststore readable by service identity, valid CA/SAN, no ICSServiceCommon_40003; all required managed services healthy |
| V30 | Catalog and DAA | CS_EDC available, catalog HTTPS/UI and search valid; if selected DAA owner/grants and HTTPS dashboard verified |
| V31 | EDC sources and backup | Small Oracle/PC/CDP scan as licensed, assets/lineage and catalog recovery proven; no plaintext DB fallback |
| V08 | WSH and Windows clients | Actually accessible and correct build |
| V09 | PC workflow | Known source row count, deterministic target row count/checksum and no unexpected rejects |
| V10 | EDC cluster and Catalog Service | Managed services healthy, UI search works |
| V11 | Oracle scan | Expected metadata objects and field names |
| V12 | PowerCenter scan | Known mapping and source/target lineage correct |
| V13 | Profiling if licensed | Test profile and statistics appear |
| V14 | DX interoperability | Actual approved server, DT and plug-in versions |
| V15 | DX valid and invalid test | Correlated event/workflow, expected result, rejects quarantined, replay safe |
| V16 | TLS/auth | Trusted chain, expected role access, no unwanted public access |
| V17 | Restart | Ordered clean reboot/stop/start and applications recover |
| V18 | Backup | RMAN and app backups validated; isolated restore tested |
| V19 | Performance | Baseline workload latency, throughput and scan duration recorded |
| V20 | Upgrade rollback drill | Restored aligned baseline; smoke tests pass |
| V22 | Axon | HTTPS and PostgreSQL healthy, governance test, EDC discovery and approved onboarding |
| V23 | TLS enforcement | TCPS authenticated, certificate SAN/chain valid, negative tests reject untrusted/expired peer and plaintext access |
| V21 | Operations handover | Monitoring, alert routing, support entitlement and runbook signed |

On Linux `bash scripts/preflight.sh` captures diagnostics. `bash scripts/check-tcp.sh HOST PORT` performs a non-invasive connection test. On Oracle server first `sqlplus -L / as sysdba @sql/check-oracle-ready.sql`, then `sqlplus / as sysdba @sql/validate-repositories.sql` reports DB schema status. Do not conflate port listening with application health.

## Evidence template

| Field | Value |
|---|---|
| Test ID / stage | |
| Tester / timestamp / change | |
| Exact version and environment | |
| Expected vs actual | |
| Status (pass/fail/blocked) | |
| Sanitized evidence path | |
| Defect / owner / retest | |

Production go-live requires all mandatory items passed or explicit customer risk approval with no unsupported vendor configuration.
