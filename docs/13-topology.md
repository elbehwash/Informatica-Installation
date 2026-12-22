# 13 — PUE four-host shared-domain implementation

| Host | IPv4 | Role / home |
|---|---|---|
| inf-pc-edc-01.pue.local | 192.168.100.30 | Node_PC01 original gateway; PC; /opt/informatica/powercenter |
| inf-pc-edc-02.pue.local | 192.168.100.31 | Node_PC02 worker; PCIS backup; /opt/informatica/powercenter |
| inf-pc-edc-03.pue.local | Confirm assigned IPv4 | Node_EDC01 additional gateway; EDC and proposed single-host managed cluster; /opt/informatica/edc |
| inf-orc-ax.pue.local | 192.168.100.32 | Oracle 21c / INFAPDB; proposed Axon with its own supported PostgreSQL |

All three Informatica nodes participate in Domain_PC. EDC was installed only on node 03 and its worker role was converted to a gateway. The previous separate Domain_EDC design is superseded; retain legacy database objects until audited. Gateway role does not establish equivalent service failover or cluster resilience. No customer infrastructure details belong here.

~~~mermaid
flowchart LR
  A[Node_PC01 original gateway] --- D[Domain_PC]
  B[Node_PC02 worker] --- D
  C[Node_EDC01 EDC gateway] --- D
  D --> O[Oracle INFAPDB separate owners]
  C --> M[MRS_EDC / DIS_EDC]
  C --> I[ICS_EDC managed cluster]
  I --> S[CS_EDC catalog]
  S --> X[External metadata sources / CDP]
  S -. HTTPS integration .-> G[Axon proposed]
~~~

## Sequence

1. Inventory four hosts; verify OL8.10, RHCK candidate and exact PAM, DNS A/PTR, certificates/ports, capacity and security.
2. DB host: Oracle 21c ZIP/OUI, CDB ORCL (SID orcl), PDB INFAPDB, separate owners and TCPS. Actual 21.3 SE2 observed; planned RU/edition support still gate.
3. PC01: secure Domain_PC and PCRS_PC / PCIS_PC / WSH if licensed.
4. PC02: [join worker](14-join-powercenter-node.md), native Oracle client, PCIS codepage and failover validation.
5. PC03: [EDC runbook](05-edc.md), join same domain, approved gateway role, feature registration if missing, MRS/DIS/profile, optional CMS, TLS ICS and Catalog/DAA, scanner validation.
6. Axon host: install supported Axon/PostgreSQL and HTTPS, integrate EDC only after catalog healthy. B2B on PC01 remains optional/unconfirmed.
7. All hosts: acceptance, backups/restore, then coordinated 10.5.6 → 10.5.11 hotfix of the shared domain.

## Host and port checks

~~~bash
hostname -f
cat /etc/os-release
uname -r
lscpu; free -h; df -hT; lsblk
ss -lntp
systemctl --type=service --state=running
bash scripts/preflight.sh
for h in inf-pc-edc-01.pue.local inf-pc-edc-02.pue.local \
         inf-pc-edc-03.pue.local inf-orc-ax.pue.local; do getent ahostsv4 "$h"; done
~~~

Do not rename or downgrade active Cloudera hosts; use approved new lab guests or approved decommission/rebuild. Confirm PC03 IP rather than inventing it. Verify reverse DNS, ports and CA identity.

| Host | Endpoint | Port (proposed unless observed) |
|---|---|---|
| PC01 | Secure gateway / Administrator HTTPS | 6005 / 8443; confirm |
| PC02 | Worker / service manager / internal ports | 6005; 6006–6009 and allocation 6014–6114 were installer candidates |
| PC03 | Additional secure gateway / Administrator HTTPS | Actual configured ports, TBD |
| PC03 | ICS / Catalog HTTPS | 9076 / 9086 planning examples; confirm actual values |
| PC03 | Cluster infrastructure and SSH | Actual 10.5.6 managed service bindings; see EDC runbook |
| DB/Axon | Oracle TCPS / Axon HTTPS | 2484 / 9443 target; verify |
| PC01 | WSH / candidate B2B | Actual HTTPS ports / 18443 proposed |

Open only approved sources/ports, keep internal/control endpoints restricted; don't use HTTP or plaintext DB transport for acceptance. The lab does not prove customer HA/throughput. Validate real memory, disk, swap, cluster topology support and production-independent capacity prior to deployment.
