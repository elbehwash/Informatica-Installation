#!/usr/bin/env bash
# Read-only host inventory. Does not establish Informatica certification.
set -u
section() { printf '\n=== %s ===\n' "$1"; }
run() { "$@" 2>&1 || printf '[Check failed or unavailable: %s]\n' "$*"; }
section OS
run cat /etc/os-release
run uname -a
section HOST
run hostname -f
fqdn=$(hostname -f 2>/dev/null || true)
[[ -z "$fqdn" ]] || run getent hosts "$fqdn"
section RESOURCES
run lscpu
run free -h
run swapon --show
run df -hT
run df -i
run lsblk
section Security
run getenforce
run systemctl is-active firewalld
section Time
run chronyc tracking
section Packages
if command -v rpm >/dev/null; then
  run rpm -q glibc libaio libnsl libnsl2 libxcrypt-compat openssl-libs oracle-database-preinstall-19c
fi
section Libraries
if command -v ldconfig >/dev/null; then
  ldconfig -p | grep -E 'libssl|libcrypto|libnsl|libaio|libcrypt|libncurses' || true
fi
section Limits
ulimit -a
section Listeners
run ss -lnt
printf '\nReview results against exact PAM and installer checks.\n'
