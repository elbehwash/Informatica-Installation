# Deployment worksheet (copy locally; do not commit completed sensitive copy)

| Property | Example |
|---|---|
| Environment | PUE testing (pue.local) |
| OS / kernel | Oracle Linux 8.10 x86-64 / RHCK 4.18 series candidate; verify actual build/PAM |
| DB version | 21c planned EE; observed lab SE2 21.3; LINUX.X64_213000_db_home.zip; GUI OUI; approved edition/RU/PAM pending |
| DB data / FRA / backup staging | /u01/app/oracle/oradata; /u01/app/oracle/fast_recovery_area; /u01/app/oracle/backup (approved separate mounts or capacity budget) |
| DB memory / swap | 6 GiB initial DBCA target example; 16 GiB swap if RAM >16 GiB (HugePages adjustment); validate headroom |
| DB host / service | inf-orc-ax.pue.local (192.168.100.32) / INFAPDB |
| DB TCPS / certificate identity | 2484 proposed; verify SAN/DN with TLS guide |
| DB CDB/SID | ORCL / orcl |
| Oracle Home | /u01/app/oracle/product/21.0.0/dbhome_1 (ZIP extraction directory; verify actual OUI path) |
| TNS_ADMIN (21c read-only home) | actual `orabasehome` output + /network/admin |
| Oracle RU / kernel / PAM approval | TBD after verification |
| PC host / node / domain | inf-pc-edc-01.pue.local (192.168.100.30) / Node_PC01 / Domain_PC |
| PC worker | inf-pc-edc-02.pue.local (192.168.100.31) / Node_PC02 / join Domain_PC (worker); joined; verify failover |
| PC worker ports | 6005, 6006–6009, 6014–6114 observed installer candidates; confirm actual |
| PC client | Instant Client 21.24 observed on worker; PAM-approved version on both nodes; explicit TNS_ADMIN; INFAPDB TCPS alias |
| PC home | /opt/informatica/powercenter |
| PC domain / repo owners | INFA_PC_DOMAIN / INFA_PC_REPO |
| PC services | PCRS_PC, PCIS_PC, WSH_PC |
| EDC host / node / domain | inf-pc-edc-03.pue.local (IPv4 TBD) / Node_EDC01 / Domain_PC |
| EDC role | Additional gateway; separate software home on dedicated EDC host; failover approval pending |
| EDC home | /opt/informatica/edc |
| EDC shared domain / MRS / profile / DAA | INFA_PC_DOMAIN / INFA_EDC_MRS / INFA_EDC_PROFILE / INFA_EDC_DAA |
| EDC services | MRS_EDC, DIS_EDC; ICS_EDC (keystore failure), CS_EDC (wizard observed), optional CMS_EDC / DAA |
| ICS deployment path / certificate path | /opt/informatica/ics candidate; configured /opt/informatica/ics/keystore.jks currently missing or inaccessible; verify approved path, process user and actual TLS ports |
| Catalog HTTPS | 9086 planning example; confirm actual configured port |
| B2B host / home | inf-pc-edc-01.pue.local (candidate only; not confirmed) / /opt/informatica/b2b |
| B2B release and plug-ins | TBD for baseline and target |
| B2B repo / optional ODS | INFA_B2B_REPO / INFA_B2B_ODS |
| Media staging | /software/informatica/{10.5.6,10.5.11} |
| Runtime data | /data/informatica |
| Axon host | inf-orc-ax.pue.local (192.168.100.32) |
| Axon home and DB | /opt/informatica/axon; supported PostgreSQL (not Oracle); port 9443 HTTPS proposed |
| Domain security | Mandatory CA-signed TLS, custom domain JKS/PEM, Admin HTTPS, TCPS, verified HTTPS peer trust |
| Gateway / admin HTTPS | 6005 / 8443 (proposed) |
| B2B / EDC / WSH endpoints | Record installer-generated URL and ports |
| Backup and recovery | RPO/RTO, backup site, retention, restore test, owners TBD |

Record actual filesystem mounts, service port ranges, source CIDRs, credentials vault references, certificates, license entitlement, PAM rows, patch IDs, sizing and test results outside the public repository.
