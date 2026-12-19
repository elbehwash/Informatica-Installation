# 13 — PUE three-host implementation sequence

The test replicates the application and TLS configuration pattern of the future production implementation, not its node count or throughput. No customer machine details are included in this public repository.

| Order | Host | Implementation |
|---:|---|---|
| 1 | cdp-tr-12.pue.local, cdp-tr-13.pue.local, cdp-tr-14.pue.local | Inventory; verify no current CDP/service conflict; DNS, NTP, OS and required RPMs, PKI and security |
| 2 | cdp-tr-14.pue.local | Oracle 21c licensed edition/RU, INFACDB + INFAPDB, TCPS, schema owners and RMAN |
| 3 | cdp-tr-12.pue.local | PowerCenter 10.5.6 domain (Domain_PC), Node_PC01, PCRS_PC, PCIS_PC, WSH_PC; TLS and Windows client |
| 4 | cdp-tr-13.pue.local | Separate EDC 10.5.6 domain (Domain_EDC), Node_EDC01, ICS/CS/MRS/DIS per deployment; supported cluster topology; TLS |
| 5 | cdp-tr-14.pue.local | Install Axon with own supported PostgreSQL, separate user and storage. Configure HTTPS and EDC integration |
| 6 | cdp-tr-12.pue.local (proposal, unconfirmed) | Optional B2B and certified DT/plug-ins after PC test, only after co-location approved |
| 7 | All three | Validate TLS; workflows; scan and lineage; Axon onboarding; B2B if installed; backup/recovery |
| 8 | All three | Rehearse 10.5.6 → 10.5.11 platform hotfix; approved Axon and DX interoperability changes |

## Host checks (before modifying any server)

Run on each existing host:

```bash
hostname -f
cat /etc/os-release
uname -r
lscpu; free -h; df -hT; lsblk
ss -lntp
systemctl --type=service --state=running
bash scripts/preflight.sh
for h in cdp-tr-12.pue.local cdp-tr-13.pue.local cdp-tr-14.pue.local; do getent hosts "$h"; done
```

Do not rename any host, change kernel, remove existing CDP software, or use conflicting services outside an approved rebuild/decommission. The planned OS is OL8.10 x86-64; RHCK candidate is preferred for EDC. Do not in-place downgrade the existing OL9.9 machines. If these hosts are still part of an active Cloudera cluster, provision separate guests or obtain formal planned co-location approval. Inventory existing listeners before reserving service ranges and confirm CA-signed certificates for existing FQDNs.

## Port assignment (proposal)

| Host | Endpoint | Port |
|---|---|---:|
| cdp-tr-12.pue.local | PowerCenter secure gateway | 6005 |
| cdp-tr-12.pue.local | PowerCenter Admin HTTPS | 8443 |
| cdp-tr-12.pue.local | Web Services Hub / optional B2B HTTPS | Installer-approved distinct ports; proposed B2B 18443 |
| cdp-tr-13.pue.local | EDC secure gateway | 6005 |
| cdp-tr-13.pue.local | EDC Admin HTTPS | 8443 |
| cdp-tr-13.pue.local | EDC Catalog HTTPS | actual installer service port; distinct internal cluster range |
| cdp-tr-14.pue.local | Oracle TCPS | 2484 |
| cdp-tr-14.pue.local | Axon HTTPS | 9443 |
| cdp-tr-14.pue.local | Axon PostgreSQL & other services | Installer-selected secure/local ports; never public |

Do not open all listed ports globally. Set explicit allowed client source networks; record actual confirmed service ports and run TLS validation.

## Lab capacity gate

Validate the newly provisioned OL8.10 hosts; pre-rebuild resource observations may be stale. Validate Oracle requirements plus Axon/PostgreSQL headroom simultaneously; DBCA memory example (6 GiB) is not automatically safe on cdp-tr-14. EDC single-node deployment is conditional on 10.5.6 and 10.5.11 support and RAM/disk. If certified cluster infrastructure cannot fit, allocate additional lab hosts. Do not collapse separate PC and EDC domains just to fit. Test only synthetic metadata and sample data. B2B remains optional/pending assignment.
