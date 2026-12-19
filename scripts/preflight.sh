#!/usr/bin/env bash
# Read-only host inventory. Does not establish Informatica certification.
set -u
section() { printf '\n=== %s ===\n' "$1"; }
run() { "$@" 2>&1 || printf '[Check failed or unavailable: %s]\n' "$*"; }
section OS
run cat /etc/os-release
run uname -a
if [[ -r /etc/os-release ]]; then
  ( . /etc/os-release; [[ "${ID:-}" == ol && "${VERSION_ID:-}" == 8.10 ]] || printf '[HOLD: expected Oracle Linux 8.10]\n' )
fi
[[ "$(uname -m)" == x86_64 ]] || printf '[HOLD: expected x86_64]\n'
case "$(uname -r)" in *el8uek*) printf '[Review kernel: UEK needs explicit product PAM approval; RHCK candidate for this branch]\n';; *el8*) :;; *) printf '[HOLD: non-EL8 kernel]\n';; esac
section HOST
run hostname -f
fqdn=$(hostname -f 2>/dev/null || true)
[[ -z "$fqdn" ]] || run getent ahostsv4 "$fqdn"
section RESOURCES
run lscpu
run free -h
if command -v swapon >/dev/null; then run swapon --show; else run /usr/sbin/swapon --show; fi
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
  run rpm -q glibc libaio libnsl openssl-libs
  if [[ "$fqdn" == cdp-tr-14.pue.local ]]; then
    run rpm -q oracle-database-preinstall-21c oracle-database-ee-21c
    run rpm -q oracle-database-preinstall-19c oracle-database-ee-19c
    printf '[Any legacy 19c packages on the rebuilt DB host require review; do not remove automatically.]\n'
  fi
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
