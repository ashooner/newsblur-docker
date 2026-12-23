"""Settings for the container images, read from the environment.

settings.py imports this after docker_local_settings.py, so it only overrides
what differs from upstream's development defaults.
"""

import os


def _env(name, default=""):
    # Runtipi passes optional fields through as empty strings.
    return os.environ.get(name) or default


# The entrypoint refuses to start without the real values; these placeholders
# only let collectstatic run while the image is being built.
SECRET_KEY = _env("SECRET_KEY", "image-build-only")
IMAGES_SECRET_KEY = _env("IMAGES_SECRET_KEY", "image-build-only")
MCP_OAUTH_CLIENT_SECRET = _env("MCP_OAUTH_CLIENT_SECRET", "image-build-only")

DEBUG = False
DEBUG_ASSETS = False
DEBUG_QUERIES = False
DEBUG_QUERIES_SUMMARY_ONLY = False
SENTRY_DSN = ""
ADMINS = ()
MANAGERS = ()
SERVER_NAME = "newsblur"

NEWSBLUR_URL = _env("NEWSBLUR_URL", "https://localhost").rstrip("/")
# None keeps the cookie on whichever host served it.
SESSION_COOKIE_DOMAIN = None
SESSION_COOKIE_SECURE = NEWSBLUR_URL.startswith("https://")
SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")

DATABASES = {
    "default": {
        "ENGINE": "django_prometheus.db.backends.postgresql",
        "NAME": "newsblur",
        "USER": "newsblur",
        "PASSWORD": _env("POSTGRES_PASSWORD", "newsblur"),
        "HOST": "newsblur_db_postgres",
        "PORT": 5432,
    },
}

DAYS_OF_UNREAD = int(_env("DAYS_OF_UNREAD", "30"))

# newsblur.com billing jobs that have nothing to do on a private server.
PREMIUM_PRICING_MIGRATION_ENABLED = False
PREMIUM_PRICING_PAYPAL_CANCEL_ENABLED = False
SOCIAL_WEB_ENABLED = False

# Leave upstream's placeholders alone when unset: the code recognises them.
if _env("OPENAI_API_KEY"):
    OPENAI_API_KEY = _env("OPENAI_API_KEY")
if _env("ANTHROPIC_API_KEY"):
    ANTHROPIC_API_KEY = _env("ANTHROPIC_API_KEY")
