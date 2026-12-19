# 01 — Oracle Linux 8.10 preparation

Run on each Linux application host as root; DB-specific ZIP/OUI setup is in [Oracle installation](02-oracle-21c.md).

## 0. Reprovision safely

Use clean, approved OL8.10 x86-64 hosts or dedicated guests. Before reusing any active CDP worker, have the Cloudera owner drain/decommission the role safely, retain backups and approve the rebuild. Do not attempt a DNF major-version downgrade from OL9. Do not restore old 19c binaries or overwrite Oracle inventory. Install RHCK as the planned kernel during provisioning (confirm both application PAMs first; the earlier EDC OL8 announcement was RHCK-only). Do not select UEK merely because it is the default.

## 1. Verify host identity and baseline

| Host | IPv4 |
|---|---|
| inf-pc-edc-01.pue.local | 192.168.100.30 |
| inf-pc-edc-02.pue.local | 192.168.100.31 |
| inf-orc-ax.pue.local | 192.168.100.32 |

During fresh provisioning, set the corresponding FQDN using hostnamectl (only on the correct new host). Network team configures the assigned address, prefix, gateway and DNS via the actual interface/NetworkManager; prefix, gateway and DNS servers have not been confirmed. Do not assume they match an earlier CDP host. Prefer matching A/PTR DNS records; if a local fallback is approved, review and merge [the hosts-file example](../config/hosts.example) into /etc/hosts, preserving localhost lines and removing only conflicting obsolete lab aliases. Do not map the machine FQDN to loopback. On every host run the preflight and verify each peer resolves to the assigned non-loopback IPv4 address.

```bash
cat /etc/oracle-release
cat /etc/os-release
uname -m
uname -r
grubby --default-kernel
lscpu; free -h; swapon --show; lsblk; df -hT
dnf repolist --enabled
hostname -f; ip -br addr; getent ahostsv4 "$(hostname -f)"
getent ahostsv4 inf-pc-edc-01.pue.local
getent ahostsv4 inf-pc-edc-02.pue.local
getent ahostsv4 inf-orc-ax.pue.local
ip route
getent hosts "$(hostname -f)"
getenforce; systemctl status firewalld
```

Do not change kernel, disable SELinux, or downgrade packages to force installation. Approve OS update/reboot policy before running DNF; Confirm VERSION_ID=8.10, x86_64 and RHCK 4.18.0 series with approved current errata. Do not use old packages to force a minor version; verify the actual kernel build against each PAM. Confirm PAM for application nodes first. If previously shared, check CDP services and YARN resource reservation before any package, sysctl, limits or firewall modification.

## 2. Install application dependencies

Candidate OL8 baseline for application nodes (not the Oracle Database prerequisite list); reconcile with the exact 10.5.6/10.5.11 product requirements and EDC cluster preflight. List installed or available RPMs before installing. Use only approved OL repositories.

Preview the same transaction with `dnf --assumeno install ...` and approve it; keep BaseOS/AppStream and any required approved OL8 channels enabled. Do not add EL7/EL9 repositories. Install only available, required signed packages.

```bash
dnf install -y glibc glibc-devel libgcc libstdc++ libaio libnsl libnsl2 \
  ncurses-libs zlib openssl openssl-libs \
  libX11 libXext libXi libXtst libXrender unixODBC numactl ksh perl \
  tar gzip unzip zip which procps-ng net-tools bind-utils nmap-ncat \
  chrony lsof sysstat
ldconfig -p | grep -E 'libssl|libcrypto|libnsl|libaio|libcrypt|libncurses'
```

If the vendor specifically requires a compatibility library, install the appropriate Oracle-signed RPM from an approved repo. Never symlink incompatible OpenSSL libraries, copy glibc from older hosts, or alter system-wide LD_LIBRARY_PATH. Use the vendor-provided JDK and matching client bits.

## 3. Account and storage

Provision real mounted volumes first. Commands assume a clean dedicated host.

```bash
getent group informatica || groupadd informatica
id informatica >/dev/null 2>&1 || useradd -m -g informatica -s /bin/bash informatica
install -d -o informatica -g informatica -m 0750 /opt/informatica /data/informatica /software/informatica
install -d -o informatica -g informatica -m 0750 /data/informatica/{shared,logs,cache,backup,temp,staging}
install -d -o informatica -g informatica -m 0750 /software/informatica/{10.5.6,10.5.11}
findmnt -T /data/informatica
findmnt -T /software/informatica
```

For grid/HA or NFS choose consistent UID/GID, ownership, and certified mount configuration. Leave the final product installation directory empty; select it during installation. Ensure sufficient executable temporary storage (IATEMPDIR if supported), inode headroom and space for hotfix backup.

```bash
cat > /etc/security/limits.d/99-informatica.conf <<'LIMITS'
informatica soft nofile 65536
informatica hard nofile 65536
informatica soft nproc 65536
informatica hard nproc 65536
LIMITS
su - informatica -c 'ulimit -a'
systemctl enable --now chronyd
chronyc tracking
```

Limits are starting recommendations; EDC may require higher values and service-level limits. Configure limits for any service wrapper separately.

## 4. Network and security

Configure DNS for each FQDN and reverse DNS, NTP and trusted enterprise CA. Use scoped firewall rules; example on a PC host (substitute the administrator subnet, active zone and approved HTTPS port):

```bash
firewall-cmd --get-active-zones
firewall-cmd --zone=public --permanent --add-rich-rule='rule family="ipv4" source address="192.0.2.0/24" port port="8443" protocol="tcp" accept'
firewall-cmd --reload
firewall-cmd --zone=public --list-all
nc -vz -w 3 inf-orc-ax.pue.local 2484
```

Do not enable a new firewall or reload remote-access rules until SSH access is protected. Keep SELinux enforcing and inspect AVC denials with the security team. Set only vendor-prescribed EDC kernel/cgroup and cluster settings (do not globally weaken them as a workaround).

**Exit:** PAM approved for actual app OS; DNS, time, storage, prerequisites, and DB connectivity pass. Run each product pre-installation check after extracting its media.
