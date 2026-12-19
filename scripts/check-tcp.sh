#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 2 || ! "$2" =~ ^[0-9]{1,5}$ ]] || (( 10#$2 < 1 || 10#$2 > 65535 )); then
  printf 'Usage: %s HOST PORT\n' "$0" >&2; exit 2
fi
if [[ ! "$1" =~ ^[A-Za-z0-9_.:-]+$ || "$1" == -* ]]; then
  echo 'Invalid host' >&2; exit 2
fi
if ! command -v nc >/dev/null; then
  echo 'Install approved nmap-ncat package first.' >&2; exit 2
fi
nc -vz -w 5 "$1" "$2"
