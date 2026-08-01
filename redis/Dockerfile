FROM redis:7-alpine

COPY --chmod=755 entrypoint.sh /usr/local/bin/railway-redis-entrypoint

ENTRYPOINT ["/usr/local/bin/railway-redis-entrypoint"]

