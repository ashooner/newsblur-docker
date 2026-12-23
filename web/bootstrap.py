"""Runs on every web start: first-run fixtures, then settings kept in the database."""

import os
from urllib.parse import urlparse

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "newsblur_web.settings")

import django

django.setup()

from django.conf import settings
from django.contrib.auth.hashers import check_password, make_password
from django.contrib.sites.models import Site
from django.core.management import call_command
from oauth2_provider.models import get_application_model

from apps.rss_feeds.models import Feed

if not Feed.objects.exists():
    call_command("loaddata", "config/fixtures/bootstrap.json")

# Upstream stores these once, in a migration. Re-apply them so that changing the
# domain or the secret works after the first start.
domain = urlparse(settings.NEWSBLUR_URL).netloc
Site.objects.update_or_create(pk=settings.SITE_ID, defaults={"domain": domain, "name": domain})

apps = get_application_model().objects.filter(client_id="newsblur-mcp-server")
app = apps.get()
# .update() bypasses the model field, which would hash an already hashed secret.
apps.update(redirect_uris=f"{settings.NEWSBLUR_URL}/mcp/auth/callback")
if not check_password(settings.MCP_OAUTH_CLIENT_SECRET, app.client_secret):
    apps.update(client_secret=make_password(settings.MCP_OAUTH_CLIENT_SECRET))
print(f" ---> NewsBlur is configured for {settings.NEWSBLUR_URL}")
