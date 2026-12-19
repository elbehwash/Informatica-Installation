# 00 — Architecture and support gates

## Target design (proposed lab baseline)

| Host FQDN | Role | vCPU | RAM | Storage |
|---|---|---:|---:|---:|
| infa-db01.example.local | Oracle Database 19c | 8 | 32 GB | 1 TB including recovery and backup staging |
| infa-pc01.example.local | PowerCenter domain | 8 | 32 GB | 300 GB |
| infa-edc01.example.local | EDC domain/catalog (single-node lab only if certified) | 16 | 128 GB | 1 TB |
| infa-b2b01.example.local | B2B Data Exchange | 8 | 32 GB | 300 GB |
| infa-client01.example.local | Windows developer/admin client | 4 | 16 GB | 100 GB |

Separate PowerCenter and EDC domains minimize upgrade coupling; B2B connects to PowerCenter services. EDC multi-node production topology needs dedicated catalog/cluster nodes and vendor sizing. Oracle is single-instance filesystem storage; default is one PDB INFAPDB with independent schema owners, not a database shared schema. Three PDBs are an optional isolation choice only after checking entitlement and certification. No HA assumed; size from observed jobs, concurrency, scanners and retention. Oracle database server can be on OL9 independently of the application hosts; if application PAM excludes OL9 use a certified application OS with the certified remote database.

## Network plan

| Flow | Port / rule |
|---|---|
| All hosts → DNS, NTP | TCP/UDP 53; UDP 123 as appropriate |
| PC, EDC, B2B → DB | TCP 1521 (lab), or approved Oracle TCPS listener |
| PC/EDC admin → domain gateway | TCP 6005 proposed, distinct host |
| Admin browser → domain | HTTPS 8443 proposed; HTTP 6008 only if needed in isolated lab |
| PC/EDC node-to-node | Actual configured service allocation ranges |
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
| Product lifecycle | Confirm support contract/extended support and available security fixes |
| Oracle licensing | Confirm EE or SE2; PDB count, features, backup and HA entitlements |

Download PAMs via [Informatica Network](https://network.informatica.com/community/informatica-network/product-availability-matrices). Save the dated documents and support case privately, not here. An authorized lab exception does not permit bypassing installer validation. Record approver/date before proceeding.

## Media checklist

- Oracle 19c Linux x86_64 19.3 image, approved RU and OPatch from Oracle Support, required one-offs from patch README.
- Oracle client where OCI is required; correct bitness/RU (native PC server and Windows client may differ).
- Informatica 10.5.6 full Linux and Windows media, EDC deployment media/bundles, valid product licenses.
- Certified B2B Server, Server Plug-in, Client Plug-in, Data Transformation, optional Dashboard/Reports/MFT media.
- 10.5.11 hotfix archives for server and clients, matching catalog infrastructure packages and scanner agents.
- Enterprise certificates and CA chain, keys and passwords in an approved vault.

Verify SHA-256 against vendor-published values when supplied; otherwise record a trusted internal acquisition checksum. Never download Oracle RU or Informatica media from unofficial mirrors.
