FROM registry.sixapps.tech/sixconnect:1.1.16
COPY --from=ghcr.io/jqlang/jq:1.8.1 /jq /usr/local/bin/jq
COPY run.sh /usr/local/bin/ha-run
# run.sh gives /data to the user sixconnect and then runs as that user.
USER root
ENTRYPOINT ["/bin/sh", "/usr/local/bin/ha-run"]
