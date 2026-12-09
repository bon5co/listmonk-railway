# listmonk/listmonk publishes only exact vX.Y.Z tags plus latest (no :v6 line tag), so the
# major line lives here: ARG LISTMONK_TAG names the line, and the scheduled build passes
# the newest stable v6.x.y (see .github/workflows/publish.yml), then pushes :6.
# Local build: docker build --build-arg LISTMONK_TAG=v6.2.0 .
# upstream: knadh/listmonk
ARG LISTMONK_TAG=v6
FROM listmonk/listmonk:${LISTMONK_TAG}
ARG LISTMONK_TAG
LABEL org.opencontainers.image.base.name="listmonk/listmonk:${LISTMONK_TAG}"

# postgresql-client: seed the super admin password and the settings rows that
#   listmonk keeps in the database rather than in its config file.
# nginx: listmonk ships no login throttle of any kind, so the rate limit has to
#   live in front of it.
# gettext: envsubst, for templating the generated nginx config.
USER root
RUN apk add --no-cache postgresql-client nginx gettext

# listmonk itself only ever listens on loopback; nginx owns the public port.
ENV LISTMONK_app__address="127.0.0.1:9000"

# Connection defaults for the Railway template's Postgres service (official postgres image, default
# role and database). Baked here and not published as template variables: a literal template
# variable reaches the deployer as a blank required field, and the entrypoint's own fallback
# (role and database `listmonk`) names a role that image never creates.
ENV LISTMONK_db__port="5432" \
    LISTMONK_db__user="postgres" \
    LISTMONK_db__database="postgres" \
    LISTMONK_db__ssl_mode="disable" \
    LISTMONK_ADMIN_USER="admin"

COPY nginx.conf.template /etc/nginx/nginx.conf.template
COPY proxy_common.conf /etc/nginx/proxy_common.conf
COPY --chmod=755 railway-entrypoint.sh /usr/local/bin/railway-entrypoint.sh

ENTRYPOINT ["/usr/local/bin/railway-entrypoint.sh"]
