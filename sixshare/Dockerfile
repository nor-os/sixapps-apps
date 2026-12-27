FROM registry.sixapps.tech/sixshare:1.0.5
COPY --from=ghcr.io/jqlang/jq:1.8.1 /jq /usr/local/bin/jq
COPY --from=caddy:2-alpine /usr/bin/caddy /usr/local/bin/caddy
COPY Caddyfile /etc/caddy/Caddyfile
COPY run.sh /usr/local/bin/ha-run
# run.sh gives /data to the user sixshare and then runs as that user.
USER root
ENTRYPOINT ["/bin/bash", "/usr/local/bin/ha-run"]
