# Informatica-Installation — PUE test environment

End-to-end deployment and upgrade runbooks for Informatica PowerCenter, Enterprise Data Catalog (EDC), B2B Data Exchange and Axon Data Governance with Oracle Database 21c for the supported platform repositories on Oracle Linux 8.10.

**Baseline:** Informatica 10.5.6 (`informatica_1056_server_linux-x64.tar`). **Target:** 10.5.11 (`informatica_10511_server_linux-x64.tar`). See [media and staging](docs/upgrade-media.md). B2B Data Exchange and Data Transformation must use the separately certified release/plug-in combinations for each stage.

> **PUE-only branch:** Oracle Linux 8.10 (x86-64, RHCK candidate) + Oracle Database 21c (planned EE; the lab SQL*Plus output reported SE2 21.3, so confirm licensing and edition-specific PAM). Use the official Oracle 21c database-home ZIP image and Oracle Universal Installer (OUI), not a database-server RPM. Public Informatica 10.5.x announcements include Oracle 21c for the platform, PC repository, MRS and EDC deployment, but exact 10.5.6/10.5.11 PAM rows, B2B and Axon interoperability, kernel/client/RU and TLS support remain gates. Oracle 21c is an innovation release (Premier Support ends July 2027 per Oracle's October 2026 policy; no Extended Support). The public base ZIP image is 21.3 and lacks current security RUs; it is suitable only for a security-approved isolated functional lab if a current RU is unavailable. Do not treat this branch as a GStats production architecture or downgrade/reimage an active Cloudera node. The scripts are preparation/validation helpers, not unattended commercial installers. No proprietary media or credentials are included.

## Assigned environment

PUE test — pue.local. Four lab servers (three IPs supplied; node 03 IP pending); no customer infrastructure details belong in this public repo.

**TLS is mandatory from initial installation**, including domain communication, Oracle TCPS, Administrator, EDC, Axon, B2B/WSH where used and all external integrations. No default shared keys, HTTP-only endpoints, unverified certificates, or plaintext DB fallback.

| Role | Primary assigned FQDN | IPv4 |
|---|---|---|
| PowerCenter / Data Engineering | inf-pc-edc-01.pue.local | 192.168.100.30 |
| PowerCenter worker (Node_PC02) | inf-pc-edc-02.pue.local | 192.168.100.31 |
| EDC gateway (Node_EDC01) | inf-pc-edc-03.pue.local | Confirm assigned IPv4 |
| Oracle 21c | inf-orc-ax.pue.local | 192.168.100.32 |
| Axon | inf-orc-ax.pue.local | 192.168.100.32 |
| B2B | inf-pc-edc-01.pue.local (proposed co-location; pending confirmation and PAM/capacity) | 192.168.100.30 |

Node_PC01 is the original gateway; Node_PC02 joined as a worker. Node_EDC01 runs EDC in its dedicated home on node 03 and was converted from worker to additional gateway in the existing Domain_PC. Do not install a separate Domain_EDC. Confirm gateway failover capability, exact PAM and capacity. The new names supersede the prior CDP workers; do not rename/reconfigure a live cluster node.

See [inventory](config/hosts.csv), [hosts-file example](config/hosts.example) and [TLS endpoint register](config/tls-endpoints.csv) for all nodes and [TLS implementation](docs/11-tls.md) **before** application installation.

## Upgrade rehearsal branch

Install 10.5.6 first with mandatory TLS, validate and capture discovery baseline, then rehearse the hotfix to 10.5.11. The customer environment is separately documented; this four-host lab cannot prove customer HA/cluster scale on its own. Use the [same read-only collector](docs/upgrade-discovery.md) before and after the hotfix. This branch is based on the prior `upgrade-10.5.6-to-10.5.11` branch (OL9.9 + Oracle 19c) and preserves it and `main` as reference. Keep the same OL8.10 / 21c RU across the 10.5.6 baseline and 10.5.11 hotfix; no Oracle or OS upgrade in the application hotfix window.

## Rebuild checkpoint

The previous OL9.9 hosts were active Cloudera workers. Do not perform an in-place major-version downgrade or destructive reprovisioning; arrange approved cluster decommission/drain and backups, or provision separate OL8.10 guests with approved DNS/identity. Recollect CPU, RAM, disks, network, kernel, swap and listeners after rebuild. Do not reuse the old Oracle 19c home, inventory, binaries or public RPM. No host changes are performed by this repository.

## Installation order

| Step | Runbook | Machine |
|---|---|---|
| 0 | [Architecture and compatibility gates](docs/00-planning.md) | Architect / all |
| 0a | [Shared-domain implementation constraints](docs/13-topology.md) | All |
| 0b | [TLS and certificate preparation](docs/11-tls.md) | PKI / all |
| 1 | [Oracle Linux prerequisites](docs/01-linux.md) | All |
| 2 | [Oracle Database 21c ZIP / GUI installation](docs/02-oracle-21c.md) | Database |
| 3 | [Repository schemas and Oracle clients](docs/03-repositories.md) | Database / clients |
| 3a | [Oracle Instant Client and ORA-12154 / DOM_10079 recovery](docs/15-oracle-native-client.md) | Both PC nodes |
| 4 | [PowerCenter 10.5.6](docs/04-powercenter.md) | PC / Windows |
| 4a | [Join Node_PC02 to the secure Domain_PC](docs/14-join-powercenter-node.md) | PC gateway / worker |
| 5 | [EDC 10.5.6](docs/05-edc.md) | EDC |
| 6 | [Axon installation and EDC integration](docs/12-axon.md) | Axon |
| 6a | [B2B Data Exchange](docs/06-b2b.md) | B2B / PC / Windows |
| 7 | [Security and operations](docs/07-operations.md) | All |
| 8 | [Acceptance testing](docs/08-validation.md) | All |
| 9 | [Upgrade to 10.5.11 / rollback](docs/09-upgrade.md) | All |
| 10 | [Troubleshooting](docs/10-troubleshooting.md) | All |

See [vendor references](docs/references.md), [deployment worksheet](config/deployment.example.md), [scripts](scripts/README.md) and [SQL](sql/README.md).

Run the read-only preflight on each Linux host first:

```bash
bash scripts/preflight.sh
```

The four hostnames are known; three IPv4 addresses are assigned. Confirm node 03's actual address. Subnet prefix/gateway/DNS servers, actual port assignments and any additional VIPs require confirmation. Run only the commands for the relevant host and user. Read each stage's stop/go criteria. Do not copy actual passwords, license keys, keystores, data, customer topology or proprietary installers into this public repository.

## Status (22 December 2026)

The operator reported native Oracle connectivity recovery, Node_PC02 joined, MRS_EDC and DIS_EDC working after feature/repository/profiling recovery. Node_EDC01 is the new EDC gateway. ICS_EDC was created but fails keystore validation; Catalog Service wizard reached DAA configuration, and the DAA tablespace exists but user creation was not verified. See [EDC runbook and current blocker](docs/05-edc.md). Final TCPS, catalog availability/scans, PC backup-node codepage, PAM and full upgrade evidence remain gates. A successful lab installation is not proof of vendor certification.
