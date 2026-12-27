#!/bin/sh
# Home Assistant's settings become SixConnect's environment.
set -eu
options=/data/options.json
option() { jq -r "$1 // empty" "$options"; }

SIXCONNECT_NODE_NAME=$(option .node_name)
SIXCONNECT_PASSWORD=$(option .password)
[ -n "$SIXCONNECT_PASSWORD" ] || { echo "Set a password on the Configuration tab." >&2; exit 2; }
SIXCONNECT_ALLOWED_ORIGINS=$(option '[.addresses[]? | "https://" + if test(":[0-9]+$") then . else . + ":8100" end] | join(",")')
export SIXCONNECT_NODE_NAME SIXCONNECT_PASSWORD SIXCONNECT_WEBUI=true SIXCONNECT_API_BIND=0.0.0.0 HOME=/data
[ -z "$SIXCONNECT_ALLOWED_ORIGINS" ] || export SIXCONNECT_ALLOWED_ORIGINS

chown sixconnect:sixconnect /data
find /data -xdev -mindepth 1 ! -path "$options" ! -user sixconnect -exec chown -h sixconnect:sixconnect {} +
cd /app
exec setpriv --reuid=sixconnect --regid=sixconnect --init-groups dotnet SixConnect.Headless.dll
