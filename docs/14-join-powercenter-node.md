# 14 — Join a second PowerCenter node to Domain_PC (TLS)

This runbook adds Node_PC02 as a **worker** to the existing Domain_PC gateway. It does not create a new domain, domain schema, encryption key or repository. Joining a worker is not gateway high availability. A second gateway, service failover, grid or optional resilience configuration requires the appropriate license, PAM, shared storage design and separately tested recovery procedure.

## 1. PUE worksheet

| Parameter | Existing gateway | Joining worker |
|---|---|---|
| Node | Node_PC01 | Node_PC02 |
| FQDN | inf-pc-edc-01.pue.local | inf-pc-edc-02.pue.local |
| IPv4 | 192.168.100.30 | 192.168.100.31 |
| Domain | Domain_PC | Join Domain_PC |
| Platform | 10.5.6 | Identical 10.5.6 media/build/hotfix level |
| OS | Oracle Linux 8.10 | Oracle Linux 8.10 |
| PC installation home | /opt/informatica/powercenter | /opt/informatica/powercenter (empty for fresh install) |
| Domain node port | 6005 (observed) | 6005 (observed proposed) |
| TLS | Enabled | Join secure domain (TLS enabled) |
| DB | Oracle 21c INFAPDB, INFA_PC_DOMAIN | Existing domain; no new schema |
| PC repository | PCRS_PC / INFA_PC_REPO | Existing service (do not reinitialize) |

During the actual lab join attempt the console validated the domain and listed Node_PC01 only, then failed defineworkernode with FrameworkUtils_0007. The node registration and status on completion have not been verified. Record them privately rather than treating this attempt as a successful join.

The second host was originally allocated to EDC and is now also a candidate PC worker. Keep Domain_EDC distinct unless the architecture is explicitly revised. If EDC or other software is already present, do not proceed until PC/EDC co-location, certified topology, capacity and port plan are approved. Use separate installation/runtime directories and service ranges: the same TCP port can be reused on different IP hosts, not by two processes binding the same address on one host. Do not remove or interrupt EDC to free a port.

## 2. Prerequisites

- Gate: first gateway healthy and accessible by authorized domain administrator. Snapshot/config backup and approved maintenance/launch plan; verify matching 10.5.6 full installer media, license, supported OS/kernel and prerequisites on Node_PC02.
- Perform [Linux preflight](01-linux.md) and [native Oracle connectivity](15-oracle-native-client.md) on both hosts. Required for any node assigned PCRS_PC or Oracle workflow execution.
- Check DNS, time, local listeners, actual available RAM/disk and firewall permits. Reserve only approved ports between the two nodes and approved management/client sources.
- Use the same secure domain identity/trust material required by the 10.5.6 guide, with all applicable names in SAN. If custom PC domain stores or certificates predate Node_PC02 and do not meet the join requirements, coordinate a supported certificate update on the existing domain before joining. Preserve certificate, key, truststore and passwords; use the documented exact names. Do not use a new self-signed/default TLS identity, disable secure communication, or change TLS trust to bypass a failure. The domain encryption key (siteKey) is a separate file from TLS identity keys. See [TLS runbook](11-tls.md).
- Use the actual non-root Informatica service/installer account (examples assume informatica). If the existing installation was run as root, review remediation with vendor guidance; do not change ownership on the live gateway recursively.

On both hosts:

~~~bash
hostname -f
getent ahostsv4 inf-pc-edc-01.pue.local
getent ahostsv4 inf-pc-edc-02.pue.local
getent ahostsv4 inf-orc-ax.pue.local
timedatectl status
free -h
df -hT
ss -lntp
ps -eo pid,user,comm | grep -Ei 'java|infasvc|pmrepagent'
~~~

On Node_PC02, check existing gateway reachability and absence of local port collisions:

~~~bash
nc -vz -w 5 inf-pc-edc-01.pue.local 6005
ss -lntp | grep -E ':(6005|6006|6007|6008|6009|60[1-9][0-9]|610[0-9]|611[0-4])([[:space:]]|$)'
~~~

Interpret listening sockets and compare the complete selected port range; a TCP reachability test does not validate the secure domain handshake. The joining installer detected the following candidate allocations on Node_PC02:

| Function (installer log) | Candidate |
|---|---:|
| Node port | 6005 |
| Service Manager | 6006 |
| Administrator internal port | 6007 |
| Service Manager shutdown | 6008 |
| Administrator shutdown | 6009 |
| Application service min/max | 6014–6114 |

These are candidate values from one run, not blanket firewall rules. Use the installer-confirmed actual ports, keep shutdown ports local/restricted per vendor, and assign a separate Admin HTTPS port where applicable. A worker does not automatically host the Administrator UI.

## 3. Copy the original domain encryption key securely

All nodes in the same domain require the encryption key originally generated for that domain. Use the real configured path on Node_PC01, not a key from Domain_EDC, a TLS key, or a newly generated file. Default location:

~~~text
/opt/informatica/powercenter/isp/config/keys/siteKey
~~~

In Informatica Administrator or the secure installation records, confirm active key location if custom; use the exact filename/case. Run as the authorized installer/service account on Node_PC01:

~~~bash
PC_HOME=/opt/informatica/powercenter
KEY_SOURCE="$PC_HOME/isp/config/keys/siteKey"
stat -c '%U:%G %a %s %n' "$KEY_SOURCE"
test -s "$KEY_SOURCE" && test -r "$KEY_SOURCE" && echo "Original key readable"
~~~

Informatica's 10.5.6 Security Guide documents its protected key directory as mode 330 and files as mode 770. The directory may not be listable by its owner, while the known file can still be read. Do not use recursive chmod/chown or make this directory public. If access fails, stop and confirm the installation owner/group and vendor-supported recovery. Keep the gateway key unchanged.

Prepare a staging directory on Node_PC02 as the actual installer account:

~~~bash
umask 077
JOIN_STAGE=$(mktemp -d "$HOME/domain-join.XXXXXX")
printf 'Protected staging path: %s\n' "$JOIN_STAGE"
~~~

Using the approved SSH/SFTP or vault transfer method, copy only the verified source siteKey to the staging path on Node_PC02. Example from Node_PC01 as authorized informatica account, substitute the exact path printed above (confirm SSH host key, do not bypass host verification):

~~~bash
scp "$KEY_SOURCE" informatica@inf-pc-edc-02.pue.local:/home/informatica/domain-join.ABC123/siteKey
~~~

On Node_PC02, still the installer account:

~~~bash
chmod 600 "$JOIN_STAGE/siteKey"
stat -c '%U:%G %a %s %n' "$JOIN_STAGE/siteKey"
namei -l "$JOIN_STAGE/siteKey"
test -s "$JOIN_STAGE/siteKey" && test -r "$JOIN_STAGE/siteKey" && echo "Key readable by installer"
sha256sum "$JOIN_STAGE/siteKey"
~~~

Compare the checksum privately with sha256sum of KEY_SOURCE on the gateway; never commit or paste either the key or its fingerprint into the public repo. A checksum matching the original proves a faithful copy, not that the source is necessarily the active key. If an administrator initially staged the file under /root/siteKey, a non-root installer cannot traverse /root. Have root copy the verified file with install -o ACTUAL_INSTALL_USER -g ACTUAL_INSTALL_GROUP -m 0600 into the protected user-owned stage; do not relax /root permissions.

Separately transfer the required PC domain JKS/PEM identity and trust files under the approved secure directories from [TLS](11-tls.md), preserving actual owner/access. Confirm certificate hostname, expiry, chain and private-key consistency. Never transfer unrelated keys. Enter passwords only at supported prompts.

## 4. Run the second node installer

On Node_PC02 as the intended service account, use matching 10.5.6 full installer archive (not hotfix), already verified according to [media](upgrade-media.md). If a previous attempt left files or an existing registered node, inspect that attempt's logs; do not unpack/install over a nonempty active home.

~~~bash
umask 027
mkdir -p /software/informatica/10.5.6/pc
# Fresh approved stage only:
tar -tf /software/informatica/10.5.6/informatica_1056_server_linux-x64.tar | head
tar -xf /software/informatica/10.5.6/informatica_1056_server_linux-x64.tar \
  -C /software/informatica/10.5.6/pc
find /software/informatica/10.5.6/pc -type f -name install.sh
# cd to the actual installer directory, run prerequisite checks, then:
./install.sh
~~~

Select new software installation in console mode, **Join existing domain**, **secure domain**, and **worker node**. Menus/step numbers can vary by build; match the prompt text.

| Installer prompt | Answer |
|---|---|
| Installation directory | /opt/informatica/powercenter |
| License | Authorized license if requested; no license key in Git |
| Domain name | Domain_PC |
| Gateway hostname and port | inf-pc-edc-01.pue.local / 6005 |
| Domain user | administrator (enter authorized password at prompt) |
| TLS / certificates | Yes; match the current secure domain and approved custom trust/key material |
| Node type | Worker (not a new gateway unless separately designed/approved) |
| Select the encryption key | Exact protected staging **file**, e.g. /home/informatica/domain-join.ABC123/siteKey |
| Encryption key directory | /opt/informatica/powercenter/isp/config/keys (installer-managed destination **directory**) |
| Node hostname | inf-pc-edc-02.pue.local |
| Node name | Node_PC02 |
| Node port | 6005 if confirmed free |
| Advanced ports | Review the actual detected range; change if required by approved port plan |
| Create Model Repository Service and Data Integration Service | No |
| Create PowerCenter Repository Service and Integration Service | No |

In the observed console, encryption key was step 7 of 16 and join configuration step 8 of 16. Reuse existing domain database and application services; if installer requests repository/TLS connection details, supply original Domain_PC settings and validated TCPS as required, not a new database. Complete the installer only after node creation succeeds.

## 5. Troubleshoot FrameworkUtils_0007 / defineworkernode

Observed sanitized evidence:

~~~text
listnodes -dn Domain_PC -un administrator ...
Exit Code: 0
Node_PC01

defineworkernode -dn Domain_PC -nn Node_PC02
  -na inf-pc-edc-02.pue.local:6005
  -dg inf-pc-edc-01.pue.local:6005
  -sp 6006 -mi 6014 -ma 6114 -sv 6007
  -tls true -kd /opt/informatica/powercenter/isp/config/keys ...
Exit Code: 255
[ICMD_10033] [FrameworkUtils_0007] Unable to read encryption key. [null].
~~~

The first command authenticated and reached the gateway. The subsequent define step could not read an encryption key; it does not prove a database or network fault. Exact cause (missing or unreadable key, incorrect path, incorrect copy) was not established from that log alone. The -kd argument is a directory, not the source file. This is installer evidence, not a command to replay with missing options.

Keep the installer paused. In a new terminal on Node_PC02, as the actual installer/service account (or check the permissions as root and then test as that account):

~~~bash
INFA_HOME=/opt/informatica/powercenter
KEY_DIR="$INFA_HOME/isp/config/keys"
stat -c '%U:%G %a %s %n' "$JOIN_STAGE/siteKey" "$KEY_DIR" "$KEY_DIR/siteKey"
namei -l "$KEY_DIR/siteKey"
test -s "$KEY_DIR/siteKey" && test -r "$KEY_DIR/siteKey" && echo "Destination key readable"
cmp -s "$JOIN_STAGE/siteKey" "$KEY_DIR/siteKey" && echo "Staged and destination keys match"
ps -eo pid,user,comm | grep -Ei 'java|infa|install'
getenforce
~~~

If JOIN_STAGE is not exported in the new shell, set it to the exact private path from section 3 first. The installer-managed directory may intentionally lack list permission. If destination file is absent, use the original valid staged key at the installer prompt so the installer creates it. If it differs, or permissions fail, preserve the failed installation state and review logs/ownership. Do not copy an entire keys directory, replace the gateway key, regenerate siteKey, chmod 777, blindly overwrite existing key or disable SELinux. If SELinux denial is suspected, an authorized administrator may inspect recent AVC audit records and correct the policy/label via supported procedures.

At the installer error, choose OK to retry, Back to the encryption-key screen as necessary, supply the validated accessible source file and installer-managed destination directory, and retry the same node name/ports. Do not select Continue to skip node creation. If a later retry finds Node_PC02 already exists, review domain state and supported recovery before retrying or removing any node. Do not replay defineworkernode blindly or expose passwords in command history.

## 6. Validate registration and readiness

In Administrator → Manage → Services and Nodes, confirm Domain_PC lists Node_PC01 as gateway and Node_PC02 as worker with the expected FQDNs, secure communication and healthy enabled status. Use the actual CLI trust environment for the existing secure domain. On the configured gateway:

~~~bash
cd /opt/informatica/powercenter/isp/bin
./infacmd.sh listnodes -dn Domain_PC -un administrator
~~~

Enter password through the supported prompt/authentication mechanism if requested (check infacmd.sh listnodes help for this build; never place the real password in Git or shared logs). Expected result after successful join: both names present. The list alone is not proof that the worker is running; verify the Administrator status, node/system logs, gateway/worker service communication and the license. Test TCPS native Oracle connectivity from both service owners per [15](15-oracle-native-client.md). Verify trusted Administrator HTTPS on the active gateway; workers do not automatically provide an independent Administrator endpoint.

Start the service on the new worker only if installation has not started it. For manual installation as its service owner:

~~~bash
/opt/informatica/powercenter/tomcat/bin/infaservice.sh startup
~~~

Use the actual existing systemd unit instead where applicable; do not create a duplicate service. Validate worker process and expected port bindings, and record actual ports privately.

## 7. Optional service placement and upgrade readiness

Only after the node is healthy and the license supports the planned roles, modify the existing PCRS_PC / PCIS_PC placement using the supported Administrator workflow. Configure service-specific environment, shared PMRootDir/storage, firewall, ACLs and workload capacity on all eligible nodes. Do not create a duplicate repository or run two independent services against one schema. Worker joining does not establish domain gateway failover. Validate permitted service relocation/HA separately, in a maintenance window, against [acceptance](08-validation.md).

Record joined nodes, versions, effective service environment, secure communication, node list/status and backup/restore procedures. Remove just the temporary staged siteKey file and empty staging directory after the installer has securely persisted it and backup is verified (do not remove the installed key). Transfer or remove temporary private TLS identity files according to the approved secret-handling plan. Retain siteKey securely backed up, not in Git.

Run the [upgrade discovery collector](upgrade-discovery.md) on both hosts before upgrading both Domain_PC nodes through the documented 10.5.6 → 10.5.11 sequence. Do not operate a mixed-version domain outside the documented upgrade process.

## References

- [Informatica 10.5.6 Security Guide](https://docs.informatica.com/content/dam/source/GUID-4/GUID-4B4BADBE-A550-4D38-A746-03239F2C140C/52/en/IN_1056_SecurityGuide_en.pdf), Secure Directory on UNIX, Domain Security.
- [Join a domain — encryption key prompts (10.5.11 reference)](https://docs.informatica.com/data-quality-and-governance/informatica-data-quality/10-5-11/installation-for-powercenter-and-data-quality/part-3--run-the-services-installer/install-informatica-services-in-console-mode/join-a-domain/domain-security---encryption-key.html). Use the actual 10.5.6 console and installation guide when prompt order differs.
