# 00 — Architecture and support gates

## Assigned PUE test machines

| FQDN | Role | Capacity |
|---|---|---|
| cdp-tr-12.pue.local | PowerCenter domain; candidate B2B co-location | Verify actual CPU/RAM/disk |
| cdp-tr-13.pue.local | EDC domain/catalog candidate, standalone lab | Verify actual CPU/RAM/disk/cluster requirements |
| cdp-tr-14.pue.local | Oracle Database 19c and Axon (separate service users/homes/data) | Verify combined memory/storage capacity |

Existing hostnames must be preserved. Do NOT automatically reset the hostname or install on an existing CDP/production node without verifying impact and approved capacity. No client FQDN, IPs, or B2B server assignment were supplied; B2B co-location on the PowerCenter host is a proposal, not a decision. Do not install B2B until approved. Prefer separate PowerCenter and EDC domains, single Oracle PDB with independent owners, standalone Axon test using its supported PostgreSQL. No HA in the lab. Read [three-host constraints](13-topology.md).

## Network plan

| Flow | Port / rule |
|---|---|
| All hosts → DNS, NTP | TCP/UDP 53; UDP 123 as appropriate |
| PC, EDC, B2B → DB | TCP 2484 (TCPS), or approved Oracle TCPS listener |
| PC/EDC admin → domain gateway | TCP 6005 proposed, distinct host |
| Admin browser → domain | HTTPS 8443 proposed; no plaintext application listener exposed |
| PC/EDC node-to-node | Actual configured service allocation ranges |
| Browser → Axon | HTTPS 9443 proposed (actual installer port) |
| Axon ↔ EDC | Actual certified HTTPS catalog/API port and Axon HTTPS endpoint |
| B2B → PC gateway, Web Services Hub | Configured gateway and WSH TLS ports |
| EDC cluster members | Release-specific internal service ports and SSH provisioning |
| EDC → metadata sources | Resource-specific endpoint, e.g. Hive/Oracle |
| Partners → B2B | Approved HTTPS/SFTP endpoints if licensed |

These are planning values, not universal firewall defaults. Capture installed ports and open only necessary source CIDRs. Record DNS, certificate SANs, firewall rules, NFS mount options and time synchronization.

## Mandatory certification register

| Item | Evidence / state |
|---|---|
| PC 10.5.6, PC 10.5.11 | PAM not retrieved; exact app OS, kernel, repository DB/client, Windows client pending |
| EDC 10.5.6, EDC 10.5.11 | PAM not retrieved; catalog infrastructure OS, scanner versions, DB, resources pending |
| B2B Server + PC plug-in + DT | Release and interoperability matrix pending for both stages; do not assume 10.5.6/10.5.11 exists for B2B |
| Oracle 19c on OL9 | Oracle documents 19.19+ for supported UEK7/RHCK; UEK8 begins with 19.32 and specified minimum kernel; Oracle currently recommends 19.32+ |
| Oracle RU + service-name/PDB for each repo | Informatica PAM/Support confirmation pending |
| PC/EDC 10.5.6 → 10.5.11 | Direct hotfix path documented in target release; follow exact product and hotfix readme |
| Axon | Exact 7.3.x release, OS, PostgreSQL configuration and compatibility with both EDC hotfixes pending |
| Product lifecycle | Confirm support contract/extended support and available security fixes |
| Oracle licensing | Confirm EE or SE2; PDB count, features, backup and HA entitlements |

Download PAMs via [Informatica Network](https://network.informatica.com/community/informatica-network/product-availability-matrices). Save the dated documents and support case privately, not here. An authorized lab exception does not permit bypassing installer validation. Record approver/date before proceeding.

## Media checklist

- Oracle 19c Linux x86_64 19.3 image, approved RU and OPatch from Oracle Support, required one-offs from patch README.
- Oracle client where OCI is required; correct bitness/RU (native PC server and Windows client may differ).
- Informatica 10.5.6 full Linux and Windows media, EDC deployment media/bundles, valid product licenses.
- Certified B2B Server, Server Plug-in, Client Plug-in, Data Transformation, optional Dashboard/Reports/MFT media.
- 10.5.11 hotfix archives for server and clients, matching catalog infrastructure packages and scanner agents.
- Axon licensed full release/agent media, certified PostgreSQL and dependencies; exact version pending.
- Enterprise certificates and CA chain, keys and passwords in an approved vault.

Verify SHA-256 against vendor-published values when supplied; otherwise record a trusted internal acquisition checksum. Never download Oracle RU or Informatica media from unofficial mirrors.
