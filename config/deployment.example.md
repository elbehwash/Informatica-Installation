# Deployment worksheet (copy locally; do not commit completed sensitive copy)

| Property | Example |
|---|---|
| Environment | PUE testing (pue.local) |
| OS / kernel | Oracle Linux 8.10 x86-64 / RHCK 4.18 series candidate; verify actual build/PAM |
| DB version | 21c EE; OL8 RPM, 21.3 base; approved RU pending |
| DB data / FRA / backup staging | /opt/oracle/oradata; /opt/oracle/fast_recovery_area; /opt/oracle/backup (approved separate mounts or capacity budget) |
| DB memory / swap | 6 GiB initial DBCA target example; 16 GiB swap if RAM >16 GiB (HugePages adjustment); validate headroom |
| DB host / service | cdp-tr-14.pue.local / INFAPDB |
| DB TCPS / certificate identity | 2484 proposed; verify SAN/DN with TLS guide |
| DB CDB/SID | INFACDB |
| Oracle Home | /opt/oracle/product/21c/dbhome_1 (verify actual RPM path) |
| TNS_ADMIN (21c read-only home) | actual `orabasehome` output + /network/admin |
| Oracle RU / kernel / PAM approval | TBD after verification |
| PC host / node / domain | cdp-tr-12.pue.local / Node_PC01 / Domain_PC |
| PC home | /opt/informatica/powercenter |
| PC domain / repo owners | INFA_PC_DOMAIN / INFA_PC_REPO |
| PC services | PCRS_PC, PCIS_PC, WSH_PC |
| EDC host / node / domain | cdp-tr-13.pue.local / Node_EDC01 / Domain_EDC |
| EDC home | /opt/informatica/edc |
| EDC domain / MRS / profile | INFA_EDC_DOMAIN / INFA_EDC_MRS / INFA_EDC_PROFILE |
| EDC services | ICS_EDC, CS_EDC, MRS_EDC, DIS_EDC |
| B2B host / home | cdp-tr-12.pue.local (candidate only; not confirmed) / /opt/informatica/b2b |
| B2B release and plug-ins | TBD for baseline and target |
| B2B repo / optional ODS | INFA_B2B_REPO / INFA_B2B_ODS |
| Media staging | /software/informatica/{10.5.6,10.5.11} |
| Runtime data | /data/informatica |
| Axon host | cdp-tr-14.pue.local |
| Axon home and DB | /opt/informatica/axon; supported PostgreSQL (not Oracle); port 9443 HTTPS proposed |
| Domain security | Mandatory CA-signed TLS, custom domain JKS/PEM, Admin HTTPS, TCPS, verified HTTPS peer trust |
| Gateway / admin HTTPS | 6005 / 8443 (proposed) |
| B2B / EDC / WSH endpoints | Record installer-generated URL and ports |
| Backup and recovery | RPO/RTO, backup site, retention, restore test, owners TBD |

Record actual filesystem mounts, service port ranges, source CIDRs, credentials vault references, certificates, license entitlement, PAM rows, patch IDs, sizing and test results outside the public repository.
