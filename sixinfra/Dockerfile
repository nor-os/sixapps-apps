FROM registry.sixapps.tech/sixinfra:1.0.92
COPY --from=ghcr.io/jqlang/jq:1.8.1 /jq /usr/local/bin/jq
COPY run.sh /usr/local/bin/ha-run
ENTRYPOINT ["/bin/bash", "/usr/local/bin/ha-run"]
