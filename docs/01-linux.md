# 01 — Oracle Linux 9.9 preparation

Run on each Linux application host as root; DB-specific RPM setup is in [Oracle installation](02-oracle-19c.md).

## 1. Verify baseline

```bash
cat /etc/oracle-release
cat /etc/os-release
uname -m
uname -r
grubby --default-kernel
lscpu; free -h; swapon --show; lsblk; df -hT
dnf repolist --enabled
hostname -f; getent hosts "$(hostname -f)"
getenforce; systemctl status firewalld
```

Do not change kernel, disable SELinux, or downgrade packages to force installation. Approve OS update/reboot policy before running DNF; OL9 minor-release updates may change 9.9 to a later minor version. Confirm PAM for application nodes first.

## 2. Install application dependencies

Candidate baseline from the Linux family; reconcile with the exact 10.5.6/10.5.11 product requirements and EDC cluster preflight. List installed or available RPMs before installing. Use only approved OL repositories.

```bash
dnf install -y glibc glibc-devel libgcc libstdc++ libaio libnsl libnsl2 \
  libxcrypt-compat ncurses-libs zlib openssl openssl-libs \
  libX11 libXext libXi libXtst libXrender unixODBC numactl ksh perl \
  tar gzip unzip zip which procps-ng net-tools bind-utils nmap-ncat \
  chrony lsof sysstat
ldconfig -p | grep -E 'libssl|libcrypto|libnsl|libaio|libcrypt|libncurses'
```

If the vendor specifically requires a compatibility library, install the appropriate Oracle-signed RPM from an approved repo. Never link libssl.so.1.1 to libssl.so.3, copy glibc from older hosts, or alter system-wide LD_LIBRARY_PATH. Use the vendor-provided JDK and matching client bits.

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
nc -vz -w 3 infa-db01.example.local 1521
```

Do not enable a new firewall or reload remote-access rules until SSH access is protected. Keep SELinux enforcing and inspect AVC denials with the security team. Set only vendor-prescribed EDC kernel/cgroup and cluster settings (do not globally weaken them as a workaround).

**Exit:** PAM approved for actual app OS; DNS, time, storage, prerequisites, and DB connectivity pass. Run each product pre-installation check after extracting its media.
