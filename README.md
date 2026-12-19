# Informatica-Installation — PUE test environment

End-to-end deployment and upgrade runbooks for Informatica PowerCenter, Enterprise Data Catalog (EDC), B2B Data Exchange and Axon Data Governance with Oracle Database 19c for the supported platform repositories on Oracle Linux 9.9.

**Baseline:** Informatica 10.5.6 (`informatica_1056_server_linux-x64.tar`). **Target:** 10.5.11 (`informatica_10511_server_linux-x64.tar`). See [media and staging](docs/upgrade-media.md). B2B Data Exchange and Data Transformation must use the separately certified release/plug-in combinations for each stage.

> Production hold: Oracle Database's Linux support is not Informatica application certification. Obtain the exact version-specific PAMs and confirm Oracle Linux 9.9, kernel, Oracle 19c RU, PDB/service-name support, B2B interoperability and support entitlement before production deployment. The scripts are preparation/validation helpers, not unattended commercial installers. No proprietary media or credentials are included.

## Assigned environment

PUE test — pue.local. Three assigned servers; no customer infrastructure details belong in this public repo.

**TLS is mandatory from initial installation**, including domain communication, Oracle TCPS, Administrator, EDC, Axon, B2B/WSH where used and all external integrations. No default shared keys, HTTP-only endpoints, unverified certificates, or plaintext DB fallback.

| Role | Primary assigned FQDN |
|---|---|
| PowerCenter / Data Engineering | cdp-tr-12.pue.local |
| EDC | cdp-tr-13.pue.local |
| Oracle 19c | cdp-tr-14.pue.local |
| Axon | cdp-tr-14.pue.local |
| B2B | cdp-tr-12.pue.local (proposed co-location; pending confirmation and PAM/capacity) |

See [inventory](config/hosts.csv) and [TLS endpoint register](config/tls-endpoints.csv) for all nodes and [TLS implementation](docs/11-tls.md) **before** application installation.

## Upgrade rehearsal branch

Install 10.5.6 first with mandatory TLS, validate and capture discovery baseline, then rehearse the hotfix to 10.5.11. The customer environment is separately documented; this three-host lab cannot prove customer HA/cluster scale on its own. Use the [same read-only collector](docs/upgrade-discovery.md) before and after the hotfix. The original `main` remains unchanged.

## Installation order

| Step | Runbook | Machine |
|---|---|---|
| 0 | [Architecture and compatibility gates](docs/00-planning.md) | Architect / all |
| 0a | [Three-host implementation constraints](docs/13-topology.md) | All |
| 0b | [TLS and certificate preparation](docs/11-tls.md) | PKI / all |
| 1 | [Oracle Linux prerequisites](docs/01-linux.md) | All |
| 2 | [Oracle Database 19c installation](docs/02-oracle-19c.md) | Database |
| 3 | [Repository schemas and Oracle clients](docs/03-repositories.md) | Database / clients |
| 4 | [PowerCenter 10.5.6](docs/04-powercenter.md) | PC / Windows |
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

The hostnames in the inventory are assigned to this environment; IP ranges, proposed service ports and additional VIPs require confirmation. Run only the commands for the relevant host and user. Read each stage's stop/go criteria. Do not copy actual passwords, license keys, keystores, data, customer topology or proprietary installers into this public repository.

## Status

Runbooks researched and statically checked; not executed on a licensed Oracle/Informatica environment. A successful lab installation is not proof of vendor certification.
