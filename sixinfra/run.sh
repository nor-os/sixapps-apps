#!/bin/bash
# Home Assistant's settings become the server's environment.
set -euo pipefail
option() { jq -r "$1 // empty" /data/options.json; }
SIXINFRA_HOST=$(option .hostname); SIXSHARE_PASSWORD=$(option .password)
[[ $SIXINFRA_HOST && $SIXSHARE_PASSWORD ]] || { echo "Set the host name and the password on the Configuration tab." >&2; exit 2; }
SIXINFRA_CONSOLE_ADDRESSES=$(option '[.console_addresses[]?] | join(",")')
export SIXINFRA_HOST SIXSHARE_PASSWORD SIXINFRA_CONSOLE_ADDRESSES=${SIXINFRA_CONSOLE_ADDRESSES:-homeassistant.local}
cert=$(option .certfile) key=$(option .keyfile)
[[ ! $cert ]] || export SIXINFRA_CERT_FILE=/ssl/$cert
[[ ! $key ]] || export SIXINFRA_KEY_FILE=/ssl/$key
exec /usr/local/bin/sixinfra-start
