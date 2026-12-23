# syntax=docker/dockerfile:1.7
# Self-contained NewsBlur images. Upstream's images hold only dependencies and
# expect a git checkout to be mounted; these bake the code and assets in.

# Upstream's dependency image (Python packages compiled into /venv).
ARG UPSTREAM_PYTHON=newsblur/newsblur_python3:latest@sha256:b22bf209749d9ee7274a58a26de54a7b6dc6dcbe8d54e396d6b2aaef28a0fbe5

# ---- source -----------------------------------------------------------------
FROM --platform=$BUILDPLATFORM alpine/git:2.49.1 AS source
ARG NEWSBLUR_REF
WORKDIR /src
RUN set -eu; \
    test -n "$NEWSBLUR_REF"; \
    git init -q .; \
    git remote add origin https://github.com/samuelclay/NewsBlur.git; \
    git sparse-checkout set --no-cone '/*' '!/ansible/' '!/archive/' '!/blog/' \
        '!/clients/' '!/fastlane/' '!/skills/' '!/TestFlight/' '!/.*/'; \
    git fetch -q --depth 1 --filter=blob:none origin "$NEWSBLUR_REF"; \
    git checkout -q FETCH_HEAD
# Fails the build if upstream changes the patched code. See patches/README.md.
COPY patches/ /patches/
RUN git apply --verbose /patches/*.patch && rm -rf .git

# ---- web + worker -----------------------------------------------------------
FROM ${UPSTREAM_PYTHON} AS upstream-python

FROM --platform=$BUILDPLATFORM node:22-trixie-slim AS terser
RUN npm install -g terser@5

FROM --platform=$BUILDPLATFORM ${UPSTREAM_PYTHON} AS assets
COPY --from=terser /usr/local/bin/node /usr/local/bin/node
COPY --from=terser /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/terser/bin/terser /usr/local/bin/terser \
    && uv pip install lightningcss==0.3.1
COPY --from=source /src /srv/newsblur
COPY web/local_settings.py /srv/newsblur/newsblur_web/local_settings.py
RUN set -eu; \
    DOCKERBUILD=True python manage.py collectstatic --no-input --clear -v 0 -l; \
    for f in static/css/common.css static/js/common.js; do \
        test "$(stat -Lc %s $f)" -gt 1000 || { echo "$f was not built"; exit 1; }; \
    done

FROM python:3.9-slim-trixie AS web
RUN apt-get update \
    && apt-get install -y --no-install-recommends libpq5 tini \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --uid 1000 --create-home newsblur
COPY --from=upstream-python /venv /venv
# /venv was compiled in another image: fail here if a system library is missing.
# Libraries bundled inside a wheel are found through their parent, so skip those.
RUN set -eu; missing=$(find /venv -name '*.so*' -exec ldd {} + 2>/dev/null \
        | awk '/not found/ {print $1}' | sort -u \
        | while read -r lib; do [ -n "$(find /venv -name "$lib")" ] || echo "$lib"; done); \
    test -z "$missing" || { echo "missing: $missing"; exit 1; }
COPY --from=source /src /srv/newsblur
COPY --from=assets /srv/newsblur/static /srv/newsblur/static
COPY web/local_settings.py /srv/newsblur/newsblur_web/local_settings.py
COPY web/gunicorn.conf.py web/bootstrap.py /opt/newsblur/
COPY --chmod=755 web/entrypoint.sh /usr/local/bin/newsblur-entrypoint
WORKDIR /srv/newsblur
ENV PATH=/venv/bin:$PATH VIRTUAL_ENV=/venv PYTHONPATH=/srv/newsblur \
    PYTHONUNBUFFERED=1 DOCKERBUILD=True
RUN mkdir -p logs .prom_cache && chown -R newsblur:newsblur logs .prom_cache
USER newsblur
EXPOSE 8000
ENTRYPOINT ["tini", "--", "newsblur-entrypoint"]
CMD ["web"]

# ---- node -------------------------------------------------------------------
FROM node:22-trixie AS node-deps
WORKDIR /srv
COPY --from=source /src/node/package.json /src/node/package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund

FROM node:22-trixie-slim AS node
WORKDIR /srv
COPY --from=node-deps /srv/node_modules ./node_modules
COPY --from=source /src/node/ ./
# "docker" selects the newsblur_db_* hostnames in the node code.
ENV NODE_ENV=docker MONGODB_PORT=29019
RUN mkdir -p originals && chown node:node originals
USER node
EXPOSE 8008
CMD ["node", "newsblur.js"]

# ---- mcp --------------------------------------------------------------------
FROM python:3.12-slim-trixie AS mcp
RUN pip install --no-cache-dir uv==0.9.18 && useradd --uid 1000 --create-home newsblur
WORKDIR /srv/newsblur_mcp
ENV UV_PROJECT_ENVIRONMENT=/usr/local PYTHONUNBUFFERED=1
COPY --from=source /src/newsblur_mcp/ ./
RUN uv sync --frozen --no-dev --no-cache
USER newsblur
EXPOSE 8099
CMD ["python", "-m", "newsblur_mcp"]

# ---- proxy ------------------------------------------------------------------
FROM nginx:1.28-alpine AS proxy
COPY proxy/nginx.conf /etc/nginx/nginx.conf
COPY --from=source /src/media /srv/newsblur/media
COPY --from=assets /srv/newsblur/static /srv/newsblur/static
COPY --from=source /src/templates/502.html /srv/newsblur/templates/502.html
EXPOSE 80
