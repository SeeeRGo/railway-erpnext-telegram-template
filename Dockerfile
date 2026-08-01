ARG ERPNEXT_VERSION=v16.30.0
FROM frappe/erpnext:${ERPNEXT_VERSION}

USER root

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends -y \
      gosu mariadb-client mariadb-server redis-server redis-tools supervisor \
    && rm -rf /var/lib/apt/lists/* /var/lib/mysql

RUN sed -i '1i user frappe;' /etc/nginx/nginx.conf

COPY --chown=frappe:frappe erpnext/railway_erpnext /home/frappe/frappe-bench/apps/railway_erpnext
COPY erpnext/railway_erpnext.pth /home/frappe/frappe-bench/env/lib/python3.14/site-packages/railway_erpnext.pth
COPY --chmod=755 erpnext/railway-entrypoint.sh /usr/local/bin/railway-entrypoint
COPY demo/railway.cnf /etc/mysql/mariadb.conf.d/99-railway-demo.cnf
COPY --chmod=755 demo/entrypoint.sh /usr/local/bin/railway-demo-entrypoint
COPY --chmod=755 demo/bootstrap.sh /usr/local/bin/railway-demo-bootstrap
COPY demo/supervisord.conf /etc/supervisor/conf.d/railway-demo.conf

USER root

CMD ["/usr/local/bin/railway-demo-entrypoint"]
