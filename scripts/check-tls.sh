#!/usr/bin/env bash
# TLS certificate/hostname and chain smoke test; not application authentication.
set -euo pipefail
if [[ $# -ne 3 ]]; then echo "Usage: $0 DNS_HOST PORT CA_PEM" >&2; exit 2; fi
host=$1; port=$2; ca=$3
[[ "$host" =~ ^[A-Za-z0-9][A-Za-z0-9.-]+$ && "$port" =~ ^[0-9]{1,5}$ ]] || { echo 'Invalid endpoint' >&2; exit 2; }
(( 10#$port >= 1 && 10#$port <= 65535 )) || exit 2
[[ -r "$ca" ]] || { echo 'CA file not readable' >&2; exit 2; }
timeout 15 openssl s_client -connect "$host:$port" -servername "$host" \
  -verify_hostname "$host" -verify_return_error -CAfile "$ca" -min_protocol TLSv1.2 \
  -brief </dev/null
echo "TLS negotiation and certificate verification passed for $host:$port"
