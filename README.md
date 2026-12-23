# newsblur-docker

Self-contained container images for self-hosting [NewsBlur](https://github.com/samuelclay/NewsBlur),
built for the `newsblur` app in [tipi4-appstore](https://github.com/ashooner/tipi4-appstore).
This is unofficial packaging, not affiliated with NewsBlur.

Upstream's images contain only dependencies and expect a git checkout to be mounted.
These include the code and the compiled assets.

| Image | Contents |
| --- | --- |
| `ghcr.io/ashooner/newsblur-web` | Django app. Command `web` (default) or `worker` (Celery with beat) |
| `ghcr.io/ashooner/newsblur-node` | Live updates, favicons and article text |
| `ghcr.io/ashooner/newsblur-mcp` | MCP server, served under `/mcp/` |
| `ghcr.io/ashooner/newsblur-proxy` | nginx entry point with the static files |

Containers must be reachable under the names NewsBlur hardcodes: `newsblur_web`,
`newsblur_node`, `newsblur_mcp`, `newsblur_imageproxy`, `newsblur_db_postgres`,
`newsblur_db_mongo` (port 29019), `newsblur_db_redis` (port 6579) and
`newsblur_db_elasticsearch`. The app's `docker-compose.json` is the reference setup.

## Web and worker environment

| Variable | Required | |
| --- | --- | --- |
| `NEWSBLUR_URL` | yes | Public URL, e.g. `https://news.example.com` |
| `SECRET_KEY` | yes | Django secret |
| `POSTGRES_PASSWORD` | yes | |
| `IMAGES_SECRET_KEY` | yes | Signs proxied image URLs; same value as imageproxy's `IMAGEPROXY_SIGNATUREKEY` |
| `MCP_OAUTH_CLIENT_SECRET` | yes | Same value on the MCP container |
| `DAYS_OF_UNREAD` | | Defaults to 30 |
| `OPENAI_API_KEY`, `ANTHROPIC_API_KEY` | | Enable the AI features |

## Updating NewsBlur

1. Set `NEWSBLUR_REF` and `VERSION` in `versions.env`. Published versions are never
   overwritten; bump the last number for packaging-only changes.
2. Build and test locally: `set -a; . ./versions.env; docker buildx bake --load`
3. Push to `main`. GitHub Actions builds amd64 and arm64 and publishes to GHCR.
