#!/bin/sh
set -eu

: "${SECRET_KEY:?must be set}"
: "${IMAGES_SECRET_KEY:?must be set}"
: "${MCP_OAUTH_CLIENT_SECRET:?must be set}"
: "${POSTGRES_PASSWORD:?must be set}"
: "${NEWSBLUR_URL:?must be set}"

case "${1:-web}" in
web)
    python manage.py check_db
    python manage.py migrate --no-input
    python /opt/newsblur/bootstrap.py
    exec gunicorn -c /opt/newsblur/gunicorn.conf.py newsblur_web.wsgi:application
    ;;
worker)
    python manage.py check_db
    until python manage.py migrate --check >/dev/null 2>&1; do
        echo " ---> Waiting for the web container to finish migrations"
        sleep 5
    done
    exec celery worker -A newsblur_web -B --loglevel=INFO \
        --schedule=/srv/newsblur/logs/celerybeat-schedule --pidfile=
    ;;
*)
    exec "$@"
    ;;
esac
