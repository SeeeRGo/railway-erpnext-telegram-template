ARG ERPNEXT_VERSION=v16.30.0
FROM frappe/erpnext:${ERPNEXT_VERSION}

USER root

RUN apt-get update \
    && apt-get install --no-install-recommends -y gosu supervisor redis-tools \
    && rm -rf /var/lib/apt/lists/*

RUN sed -i '1i user frappe;' /etc/nginx/nginx.conf

COPY --chown=frappe:frappe railway_erpnext /home/frappe/frappe-bench/apps/railway_erpnext
COPY railway_erpnext.pth /home/frappe/frappe-bench/env/lib/python3.14/site-packages/railway_erpnext.pth

COPY --chmod=755 railway-entrypoint.sh /usr/local/bin/railway-entrypoint
COPY supervisord.conf /etc/supervisor/conf.d/erpnext.conf

USER root

CMD ["/usr/local/bin/railway-entrypoint"]
