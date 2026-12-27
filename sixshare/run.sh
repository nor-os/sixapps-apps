#!/bin/bash
# SixShare with its page behind a TLS proxy: SixShare itself speaks plain HTTP. When one ends, both end.
set -euo pipefail
options=/data/options.json
option() { jq -r "$1 // empty" "$options"; }

origins=$(option '[.addresses[]? | "https://" + if test(":[0-9]+$") then . else . + ":8445" end] | join(",")')
SITES=$(option '[.addresses[]? | sub(":[0-9]+$"; "") | "https://" + . + ":8443"] | unique | join(", ")')
SITE_NAME=$(option '.addresses[0]? | sub(":[0-9]+$"; "")')
[[ $SITES ]] || { SITES=https://localhost:8443; SITE_NAME=localhost; }
export SITES SITE_NAME HOME=/data SIXSHARE_DEPLOYMENT=full SIXSHARE_SERVED_BEHIND_TLS=true
[[ ! $origins ]] || export SIXSHARE_ALLOWED_ORIGINS=$origins
host=$(option .public_hostname); [[ ! $host ]] || export SIXSHARE_PUBLIC_HOSTNAME=$host

mkdir -p /data/identities /data/sixshare /data/.config
chown sixshare:sixshare /data
find /data -xdev -mindepth 1 ! -path "$options" ! -user sixshare -exec chown -h sixshare:sixshare {} +
# The one folder in Home Assistant's share that SixShare may write to.
[[ ! -d /share || -e /share/sixshare ]] || install -d -o sixshare -g sixshare -m 0775 /share/sixshare

run=(setpriv --reuid=sixshare --regid=sixshare --init-groups --no-new-privs)
cd /app
"${run[@]}" ./SixShare.Server & pids=($!)
# Caddy's own capability cannot be raised here and is not needed: the port is above 1024.
XDG_DATA_HOME=/data XDG_CONFIG_HOME=/tmp "${run[@]}" caddy run --config /etc/caddy/Caddyfile --adapter caddyfile & pids+=($!)
ending=
trap 'ending=1; kill -TERM "${pids[@]}" 2>/dev/null || true' TERM INT
code=0; wait -n "${pids[@]}" || code=$?
if [[ $ending ]]; then code=0; else [[ $code != 0 ]] || code=1; fi
kill -TERM "${pids[@]}" 2>/dev/null || true
wait "${pids[@]}" 2>/dev/null || true
exit "$code"
