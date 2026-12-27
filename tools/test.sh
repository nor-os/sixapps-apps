#!/usr/bin/env bash
# On a Docker host: installs every app the way Home Assistant and TrueNAS do, without a way to the internet.
# The three images named in the Dockerfiles must be there, published or built locally.
set -euo pipefail
cd "$(dirname "$0")/.."
run=appstest-$$ dir=$(mktemp -d); net=$run
cleanup() {
    for app in sixconnect sixshare sixinfra; do
        docker rm -f -v "$run-$app" >/dev/null 2>&1 || true; docker volume rm "$run-$app" >/dev/null 2>&1 || true
        docker compose -p "$run-nas-$app" -f "$dir/$app.yaml" down -v >/dev/null 2>&1 || true
        docker image rm "$run-$app" >/dev/null 2>&1 || true
    done
    docker volume rm "$run-share" >/dev/null 2>&1 || true
    docker network rm "$net" >/dev/null 2>&1 || true
    docker run --rm --network none -v "$dir:/d" alpine sh -c 'rm -rf /d/*' >/dev/null 2>&1 || true; rm -rf "$dir"
}
trap 'code=$?; cleanup; exit $code' EXIT
ok() { echo "[OK] $*"; }
bad() { echo "[FAIL] $*"; docker logs --tail 40 "$c" 2>&1 | sed -E 's/(TOKEN=).*/\1.../'; exit 1; }
docker network create --internal "$net" >/dev/null
# CONTAINER URL HOST-NAME: the status, from another container, as a browser on the network would see it
status() { local ip; ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$1")
    docker run --rm --network "$4" curlimages/curl:latest -ksS --max-time 10 -o /dev/null -w '%{http_code}' --resolve "$3:$2:$ip" "https://${5:-$3}:$2/" || true; }
wait_page() { local s; for _ in {1..45}; do s=$(status "$@" 2>/dev/null); [[ $s == 200 ]] && return; sleep 1; done; bad "$1: https://${5:-$3}:$2 answered $s"; }

declare -A port=([sixconnect]=8100 [sixshare]=8443 [sixinfra]=8444)
declare -A options=(
    [sixconnect]='{"node_name":"ha","password":"test-Pa55 word$","addresses":["homeassistant.local:8100"]}'
    [sixshare]='{"addresses":["homeassistant.local:8445"]}'
    [sixinfra]='{"hostname":"infra.example.com","password":"test-Pa55 word$","console_addresses":["homeassistant.local"]}')
declare -A flags=([sixconnect]='--cap-add NET_ADMIN --device /dev/net/tun' [sixshare]="-v $run-share:/share" [sixinfra]='')

users() { # the users of the apps' own processes
    docker exec -u root "$1" sh -c 'for p in /proc/[0-9]*; do n=$(cat $p/comm 2>/dev/null) || continue; case $n in dotnet|SixShare*|SixConnect*|caddy|node) awk "/^Uid:/{print \$2}" $p/status;; esac; done' | sort -u; }
extra() { # what the instructions promise
    case $1:$app in
    ha:sixshare) docker exec -u sixshare "$c" sh -c 'touch /share/sixshare/x && ! touch /share/x 2>/dev/null' || bad "share folder"
        ok "Home Assistant sixshare: writes to share/sixshare only" ;;
    ha:sixconnect) docker exec -u sixconnect "$c" sh -c 'getcap /app/SixConnect.VpnHelper | grep -q cap_net_admin && test -c /dev/net/tun' || bad "VPN helper"
        [[ $(docker exec -u root "$c" sh -c 'for p in /proc/[0-9]*; do [ "$(cat $p/comm 2>/dev/null)" = dotnet ] && awk "/^NoNewPrivs|^CapBnd/{print \$2}" $p/status; done') == *0 ]] || bad "the helper cannot get its capabilities"
        docker logs "$c" 2>&1 | grep -i 'vpn' | head -5; ok "Home Assistant sixconnect: the VPN helper may get its capabilities" ;;
    nas:sixconnect) for _ in {1..30}; do docker exec -u root "$c" test -s /data/node/startup-token && break; sleep 1; done
        docker exec -u root "$c" test -s /data/node/startup-token || bad "no startup token"; ok "TrueNAS sixconnect: token where the instructions say" ;;
    nas:sixinfra) docker exec "$c" test -s /data/admin-password || bad "no password"; ok "TrueNAS sixinfra: password where the instructions say" ;;
    esac
    [[ $app != sixshare ]] || { docker logs "$c" 2>&1 | grep -q '^STARTUP_TOKEN=.' || bad "no token in the log"; ok "$1 sixshare: token in the log"; }
}

ha() { # as the Supervisor does: init, /data owned by root with a private options.json
    local app=$1; c=$run-$app
    docker build -q -t "$c" "$app" >/dev/null
    docker run --rm -i --network none -v "$c:/data" alpine sh -c 'cat >/data/options.json; chmod 600 /data/options.json; chown 0:0 /data /data/options.json' <<<"${options[$app]}"
    # shellcheck disable=SC2086
    docker run -d --name "$c" --init --network "$net" -v "$c:/data" ${flags[$app]} "$c" >/dev/null
    wait_page "$c" "${port[$app]}" homeassistant.local "$net"; ok "Home Assistant $app: page under its name"
    local ip; ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$c")
    wait_page "$c" "${port[$app]}" x.test "$net" "$ip"; ok "Home Assistant $app: page under its IP address"
    local users; users=$(users "$c")
    [[ $users ]] && ! grep -qx 0 <<<"$users" || bad "$app: its processes run as: ${users:-none found}"
    [[ $(docker exec -u root "$c" stat -c '%U %a' /data/options.json) == 'root 600' ]] || bad "$app changed options.json"
    ok "Home Assistant $app: not root, options untouched"
    extra ha
    docker restart -t 60 "$c" >/dev/null; wait_page "$c" "${port[$app]}" homeassistant.local "$net"; ok "Home Assistant $app: restarts with its data"
    local s=$SECONDS; docker stop -t 60 "$c" >/dev/null; ((SECONDS-s < 55)) || bad "$app had to be killed"; ok "Home Assistant $app: stops in $((SECONDS-s)) s"
}
nas() { # the file as pasted into TrueNAS, with only the pool's path and the network changed
    local app=$1 f=$dir/$1.yaml p=$run-nas-$1; c=$p-$app-1
    sed "s#/mnt/tank#$dir#; /^    ports:/,/^    [a-z]/{/^      - \"/d; /^    ports:/d}" "truenas/$app.yaml" >"$f"
    printf 'networks:\n  default:\n    internal: true\n' >>"$f"
    docker compose -p "$p" -f "truenas/$app.yaml" config -q
    docker compose -p "$p" -f "$f" up -d --quiet-pull >"$dir/$app.log" 2>&1 || { cat "$dir/$app.log"; bad "$app does not start"; }
    wait_page "$c" "${port[$app]}" nas.local "${p}_default"; ok "TrueNAS $app: page under its name"
    extra nas
    docker compose -p "$p" -f "$f" down >/dev/null 2>&1
    docker compose -p "$p" -f "$f" up -d >/dev/null 2>&1; wait_page "$c" "${port[$app]}" nas.local "${p}_default"; ok "TrueNAS $app: starts again on its dataset"
}
fail=0 pids=()
for app in ${APPS:-sixconnect sixshare sixinfra}; do
    (set -e; ha "$app"; nas "$app") >"$dir/out-$app" 2>&1 & pids+=($!)
done
for p in "${pids[@]}"; do wait "$p" || fail=1; done
cat "$dir"/out-*
exit $fail
