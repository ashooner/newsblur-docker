"""Upstream's gunicorn config, without its development and log file settings."""

from config.gunicorn_conf import *  # noqa: F401,F403

reload = False
pidfile = None
accesslog = None
errorlog = "-"
