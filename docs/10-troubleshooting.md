# 10 — Troubleshooting

| Symptom | Checks / remedy |
|---|---|
| Installer OS unsupported | Check /etc/os-release, uname -r, PAM and exact installer build. Move application to certified OS or get vendor-approved fix. Never fake OS or force prerequisite checks. |
| Native library missing | Inspect vendor dependency list, `ldconfig -p`, `ldd` only for trusted executable; install signed compatible package or supported client. No ABI symlinks. |
| Oracle installer prerequisite | Confirm OL8.10 x86-64, approved RHCK/kernel, `oracle-database-preinstall-21c` and 21c EE database-home ZIP, checksum, OUI inventory/root script logs, swap/limits, real patch inventory and DBCA trace. Never mix 19c/OL9 patches or use CV_ASSUME_DISTID/ignorePreReqs to bypass errors. |
| DBCA NPE / DBT-09101 | Check `/u01/app/oracle/cfgtoollogs/dbca`, `dbca -silent -executePrereqs -databaseConfigType SINGLE`, actual kernel and approved RU. Do not install RAC/Grid merely to satisfy stale context or install EL7 compatibility packages. |
| ORA-01034 / idle instance | Software-only OUI installs binaries, not a DB. Ensure DBCA created ORCL (SID orcl) / INFAPDB, PDB READ WRITE and OMF set; run readiness SQL before creating schemas. |
| 21c network file missing | Use `orabasehome`, `orabaseconfig`, actual TNS_ADMIN; 21c read-only home separates mutable config from binaries. |
| ORA-12154, even with numeric-IP Easy Connect | Check the effective client TNS_ADMIN, TNSNAMES/EZCONNECT naming methods, alias/service distinction, client libraries, syntax/default domain; isolate the configuration and test a full descriptor. See [native client runbook](15-oracle-native-client.md). Final remote DB transport is validated TCPS only. |
| DOM_10079 / PCRS_PC cannot enable | Read service log for first underlying error; verify native Oracle client and TCPS as actual service account on all eligible nodes, node/license/placement and schema access. Do not delete or recreate repository contents. See [recovery](15-oracle-native-client.md). |
| ICMD_10033 / FrameworkUtils_0007 unable to read encryption key during defineworkernode | Existing gateway listnodes success is not proof of key accessibility. Verify active original siteKey, exact file copy and service-owner readability, secure staging outside /root if non-root, installer destination directory and matching TLS material; retry rather than Continue. See [worker join](14-join-powercenter-node.md). |
| ORA-12514 | lsnrctl services, PDB open, actual registered service name and TNS. Use service not CDB SID. |
| ORA-01017 / ORA-28000 | Verify schema in INFAPDB, vault secret/account state/profile and appropriate lockout remediation; never log password. |
| ORA-01031 / ORA-01950 | Review direct documented object privileges and quota; grant only exact needed privileges. |
| ORA-03206 | A 100/200 GiB MAXSIZE on a single 8 KiB smallfile datafile exceeds its approximately 32 GiB limit. Updated SQL uses explicit BIGFILE with OMF. Inspect partial DDL and follow [recovery instructions](03-repositories.md); do not drop existing objects. |
| Repository creation fails | Check empty schema, owner/default/temp tablespaces, Oracle NLS and privileges; do not drop existing content. |
| Domain unavailable | Check process, hostname, port/firewall, DB connection, secure key and certificates, node/domain logs. |
| PC session Oracle errors | Check service process TNS_ADMIN, OCI bitness, ORACLE_HOME and driver certification, source/target connection and session log. |
| EDC cluster fails | Review ICS provisioning logs, approved SSH/permissions, DNS, port, storage, cgroup and kernel requirements; never delete catalog data to retry. |
| EDC resource errors | Verify scanner and source version, credentials/permissions, JDBC/TLS and agent status. |
| B2B WSH error | Confirm WSH and integration services operational, endpoint/TLS, compatible DX plug-in and execution account. |
| B2B event stuck | Correlate event/workflow logs, partner/profile route, document storage and retry policy; avoid duplicate replay. |
| TLS errors | Verify CA chain, SAN hostname, expiry, correct store format and time; do not disable certificate validation. |
| Upgrade precheck fails | Read target logs, PAM, disk space, catalog backup state, media; resolve or roll back per approved plan. |
| FRA full | Monitor v$recovery_file_dest, RMAN policy and archive usage; expand or perform approved retention cleanup. Never delete archive files manually. |

Capture sanitized evidence: exact product build, timestamp, OS/kernel, error code, log excerpt, component, recent change and tested fix. Escalate to Informatica or Oracle with version-specific support evidence.

## EDC 10.5.6 lab issues

| Symptom | Investigation / recovery |
|---|---|
| ScannerBinaries.zip missing | Matching licensed media in exact installer source directory; verify ZIP/checksum |
| PEV_10010 / PEV_10011 | EIC/LDM domain registration absent; inspect EDC node files and gateway registration |
| INFASETUP_10085 / 10087 | Worker cannot register; PC-only home lacks config; use supported EDC-capable gateway repair |
| SCH_10050 / CORE_0002 mrsName | Associate available MRS and authorized credentials with Scheduler |
| RepoWHUtil_0010 / ORA-01031 | Verify profile schema direct grants/quota in INFAPDB; no DBA grant |
| MRS plug-in older, DIS components require upgrade | Backup and supported service/plugin upgrade, MRS before DIS; never delete existing contents |
| ICS/Catalog menu missing | Check license/permissions, actual Admin master/EDC console plug-ins and build |
| ORA-01741 then ORA-01917 at DAA creation | Empty ACCEPT input; use guarded @sql/create-edc-daa.sql if owner absent; reuse valid empty tablespace |
| ICSServiceCommon_40003 / keystore.jks not found | Verify actual service host, path, runtime identity, correct custom ICS certificate and trust; do not disable TLS |

See [complete shared-domain EDC runbook](05-edc.md) for exact commands and stop/go gates. ICS remains blocked; do not mark Catalog healthy without evidence.
