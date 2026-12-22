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
run ip -br addr
case "$fqdn" in
  inf-pc-edc-01.pue.local) expected_ip=192.168.100.30 ;;
  inf-pc-edc-02.pue.local) expected_ip=192.168.100.31 ;;
  inf-pc-edc-03.pue.local) expected_ip= ;; # IP not yet supplied; verify DNS against local interfaces below
  inf-orc-ax.pue.local) expected_ip=192.168.100.32 ;;
  *) expected_ip=; printf '[HOLD: unexpected host identity: %s]\n' "$fqdn" ;;
esac
if [[ -n "$expected_ip" ]]; then
  ip -4 -o addr show | awk '{split($4,a,"/"); print a[1]}' | grep -Fxq "$expected_ip" ||
    printf '[HOLD: assigned local address %s missing]\n' "$expected_ip"
fi
for mapping in \
  inf-pc-edc-01.pue.local=192.168.100.30 \
  inf-pc-edc-02.pue.local=192.168.100.31 \
  inf-orc-ax.pue.local=192.168.100.32; do
  host=${mapping%%=*}
  addr=${mapping#*=}
  answers=$(getent ahostsv4 "$host" | awk '{print $1}' | sort -u)
  printf '%s expected=%s resolved=%s\n' "$host" "$addr" "$answers"
  [[ "$answers" == "$addr" ]] || printf '[HOLD: nonmatching IPv4 DNS/hosts mapping for %s]\n' "$host"
done
edc_host=inf-pc-edc-03.pue.local
edc_answers=$(getent ahostsv4 "$edc_host" | awk '{print $1}' | sort -u)
printf '%s assigned IPv4 pending; resolved=%s\n' "$edc_host" "$edc_answers"
if [[ -z "$edc_answers" || "$edc_answers" == *$'\n'* || "$edc_answers" == 127.* || "$edc_answers" == 0.0.0.0 ]]; then
  printf '[HOLD: confirm a single non-loopback IPv4 DNS mapping for %s]\n' "$edc_host"
elif [[ "$fqdn" == "$edc_host" ]]; then
  ip -4 -o addr show scope global | awk '{split($4,a,"/"); print a[1]}' | grep -Fxq "$edc_answers" ||
    printf '[HOLD: EDC DNS address %s is not a local global address]\n' "$edc_answers"
fi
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
  if [[ "$fqdn" == inf-orc-ax.pue.local ]]; then
    run rpm -q oracle-database-preinstall-21c
    if rpm -q oracle-database-ee-21c >/dev/null 2>&1; then
      printf '[HOLD: server RPM is installed; selected method is ZIP/OUI. Do not mix installs.]\n'
    fi
    if rpm -q oracle-database-preinstall-19c >/dev/null 2>&1 || rpm -q oracle-database-ee-19c >/dev/null 2>&1; then
      printf '[HOLD: legacy 19c packages require review; do not remove automatically.]\n'
    fi
    run ls -ld /u01/app/oracle /u01/app/oracle/product/21.0.0/dbhome_1
    run ls -l /etc/oraInst.loc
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
