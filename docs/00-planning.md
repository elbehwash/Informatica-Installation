# 00 — Architecture and support gates

## Assigned PUE test machines

| FQDN | IPv4 | Role | Capacity |
|---|---|---|---|
| inf-pc-edc-01.pue.local | 192.168.100.30 | PowerCenter domain; candidate B2B co-location | Verify actual CPU/RAM/disk |
| inf-pc-edc-02.pue.local | 192.168.100.31 | Candidate PowerCenter worker Node_PC02 plus EDC domain/catalog; co-location conditional | Verify actual CPU/RAM/disk/cluster requirements |
| inf-orc-ax.pue.local | 192.168.100.32 | Oracle Database 21c and Axon (separate service users/homes/data) | Verify combined memory/storage capacity |

Target OS is Oracle Linux **8.10 x86-64** on all three test hosts. Prefer the Red Hat Compatible Kernel (RHCK, kernel 4.18 series) to align with the published earlier EDC OL8 RHCK-only announcement; exact current PAM still required. Check actual kernel and release after approved fresh provisioning. Use the assigned new hostnames and IPv4 addresses on clean lab hosts; never clone duplicate hostnames/IPs or rename a live Cloudera host. Verify DNS A/PTR records and local hostname resolution. Prior OL9.9 machines served Cloudera: use new guests or approved decommission, backup/restore points and reinstall; never downgrade an active host in place. Do NOT automatically reset the hostname or install on an existing CDP/production node without verifying impact and approved capacity. The three server IPs are supplied; no administrator/Windows client IP or confirmed B2B server assignment was supplied; B2B co-location on the PowerCenter host is a proposal, not a decision. Do not install B2B until approved. Prefer separate PowerCenter and EDC domains, single Oracle PDB with independent owners, standalone Axon test using its supported PostgreSQL. No gateway HA in the lab by default. Node_PC01 on host 01 is the PC gateway; host 02 is the candidate PC worker Node_PC02 in Domain_PC plus the planned separate Domain_EDC. Confirm completed worker membership, PAM/capacity and distinct ports before co-location. Combined PC/EDC or HA deployments require separate design approval. See [worker join](14-join-powercenter-node.md). Read [three-host constraints](13-topology.md).

## Network plan

| Flow | Port / rule |
|---|---|
| All hosts → DNS, NTP | TCP/UDP 53; UDP 123 as appropriate |
| PC, EDC, B2B → DB | TCP 2484 (TCPS), or approved Oracle TCPS listener |
| PC/EDC admin → domain gateway | TCP 6005 PC gateway; EDC gateway distinct available port if co-located |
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
| Oracle 21c on OL8.10 | Oracle documents OL8.2+ with RHCK >= 4.18.0-193.19.1.el8_2 or UEK6 >= 5.4.17-2011.1.2.el8uek. RHCK selected as candidate for all hosts; do not assume UEK7/other kernel certification; verify actual RU and kernel. |
| Oracle 21c RU + service-name/PDB for each repo | Informatica 10.5.x public planner reports 21c for platform, PC repository, MRS and EDC deployment (including earlier OL8.5 RHCK-only EDC support); exact 10.5.6 and 10.5.11 PAM rows for all repositories, clients, EDC infrastructure/scanners and B2B still pending. 21c requires multitenant; use PDB service not SID. |
| PC/EDC 10.5.6 → 10.5.11 | Direct hotfix path documented in target release; follow exact product and hotfix readme |
| Axon | Exact 7.3.x release, OS, PostgreSQL configuration and compatibility with both EDC hotfixes pending |
| Product lifecycle | Oracle 21c innovation release: Premier Support to July 2027, no Extended Support (October 2026 lifetime support chart). Confirm Oracle and Informatica entitlements/security fixes; separate 21c lab from GStats production database strategy. |
| Oracle licensing | EE image/ZIP selected; verify authorized use, PDB allowance, feature/backup entitlements. Public download does not grant unlimited use or access to security RUs. |

Download PAMs via [Informatica Network](https://network.informatica.com/community/informatica-network/product-availability-matrices). Save the dated documents and support case privately, not here. An authorized lab exception does not permit bypassing installer validation. Record approver/date before proceeding.

## Media checklist

- Oracle Database 21c EE x86-64 database-home ZIP `LINUX.X64_213000_db_home.zip`, Oracle-signed OL8 `oracle-database-preinstall-21c` from approved yum channel, approved 21c RU and compatible OPatch if entitled. Base public ZIP image is 21.3; confirm actual installed version and apply entitled current RU per README before non-isolated use. Do not use old 19c patch IDs.
- Oracle client where OCI is required; correct bitness/RU (native PC server and Windows client may differ).
- Informatica 10.5.6 full Linux and Windows media, EDC deployment media/bundles, valid product licenses.
- Certified B2B Server, Server Plug-in, Client Plug-in, Data Transformation, optional Dashboard/Reports/MFT media.
- 10.5.11 hotfix archives for server and clients, matching catalog infrastructure packages and scanner agents.
- Axon licensed full release/agent media, certified PostgreSQL and dependencies; exact version pending.
- Enterprise certificates and CA chain, keys and passwords in an approved vault.

Verify SHA-256 against vendor-published values when supplied; otherwise record a trusted internal acquisition checksum. Never download Oracle RU or Informatica media from unofficial mirrors.
