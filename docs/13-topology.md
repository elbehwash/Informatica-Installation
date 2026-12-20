# 13 — PUE three-host implementation sequence

The test replicates the application and TLS configuration pattern of the future production implementation, not its node count or throughput. No customer machine details are included in this public repository. New lab identities: inf-pc-edc-01.pue.local = 192.168.100.30 (PowerCenter), inf-pc-edc-02.pue.local = 192.168.100.31 (candidate PC worker Node_PC02 plus planned EDC), inf-orc-ax.pue.local = 192.168.100.32 (Oracle/Axon). Verify DNS/host mappings; the prior CDP identities are not reused.

| Order | Host | Implementation |
|---:|---|---|
| 1 | inf-pc-edc-01.pue.local, inf-pc-edc-02.pue.local, inf-orc-ax.pue.local | Inventory; verify no current CDP/service conflict; DNS, NTP, OS and required RPMs, PKI and security |
| 2 | inf-orc-ax.pue.local | Oracle 21c ZIP/OUI, licensed edition/RU (planned EE; observed lab SE2 21.3), ORCL (SID orcl) + INFAPDB, TCPS, schema owners and RMAN |
| 3 | inf-pc-edc-01.pue.local | PowerCenter 10.5.6 domain (Domain_PC), Node_PC01, PCRS_PC, PCIS_PC, WSH_PC; TLS and Windows client |
| 3a | inf-pc-edc-02.pue.local | [Join Node_PC02 as a secure worker to Domain_PC](14-join-powercenter-node.md); validate native Oracle on both hosts before service placement; membership confirmation pending |
| 4 | inf-pc-edc-02.pue.local | Separate EDC 10.5.6 domain (Domain_EDC), Node_EDC01, ICS/CS/MRS/DIS per deployment; supported cluster topology; TLS |
| 5 | inf-orc-ax.pue.local | Install Axon with own supported PostgreSQL, separate user and storage. Configure HTTPS and EDC integration |
| 6 | inf-pc-edc-01.pue.local (proposal, unconfirmed) | Optional B2B and certified DT/plug-ins after PC test, only after co-location approved |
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
for h in inf-pc-edc-01.pue.local inf-pc-edc-02.pue.local inf-orc-ax.pue.local; do getent ahostsv4 "$h"; done
```

Do not rename a live Cloudera host, change kernel, remove existing CDP software, or use conflicting services outside an approved rebuild/decommission. Set the assigned identities only on the newly provisioned lab machines. The planned OS is OL8.10 x86-64; RHCK candidate is preferred for EDC. Do not in-place downgrade the existing OL9.9 machines. If these hosts are still part of an active Cloudera cluster, provision separate guests or obtain formal planned co-location approval. Inventory existing listeners before reserving service ranges and confirm CA-signed certificates for existing FQDNs.

## Port assignment (proposal)

| Host | Endpoint | Port |
|---|---|---:|
| inf-pc-edc-01.pue.local | PowerCenter secure gateway | 6005 |
| inf-pc-edc-01.pue.local | PowerCenter Admin HTTPS | 8443 |
| inf-pc-edc-01.pue.local | Web Services Hub / optional B2B HTTPS | Installer-approved distinct ports; proposed B2B 18443 |
| inf-pc-edc-02.pue.local | PowerCenter worker secure node | 6005 (installer candidate) |
| inf-pc-edc-02.pue.local | PowerCenter worker service manager/shutdown/admin internal candidates | 6006–6009; confirm actual bindings, keep shutdown local/restricted |
| inf-pc-edc-02.pue.local | PowerCenter worker application range | 6014–6114 candidate |
| inf-pc-edc-02.pue.local | EDC secure gateway | TBD (6005 conflicts if PC uses it) |
| inf-pc-edc-02.pue.local | EDC Admin HTTPS | TBD; 8443 only if free |
| inf-pc-edc-02.pue.local | EDC Catalog HTTPS | actual installer service port; distinct internal cluster range |
| inf-orc-ax.pue.local | Oracle TCPS | 2484 |
| inf-orc-ax.pue.local | Axon HTTPS | 9443 |
| inf-orc-ax.pue.local | Axon PostgreSQL & other services | Installer-selected secure/local ports; never public |

Before EDC installation, reserve nonoverlapping local ports and ranges, service homes and separate domain certificates. If co-location cannot be certified or sized, place EDC on another approved host. Do not open all listed ports globally. Set explicit allowed client source networks; record actual confirmed service ports and run TLS validation.

## Lab capacity gate

Validate the newly provisioned OL8.10 hosts; pre-rebuild resource observations may be stale. Validate Oracle requirements plus Axon/PostgreSQL headroom simultaneously; DBCA memory example (6 GiB) is not automatically safe on inf-orc-ax. EDC single-node deployment is conditional on 10.5.6 and 10.5.11 support and RAM/disk. If certified cluster infrastructure cannot fit, allocate additional lab hosts. Do not collapse separate PC and EDC domains just to fit. Test only synthetic metadata and sample data. B2B remains optional/pending assignment.
