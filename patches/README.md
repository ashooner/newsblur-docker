# Patches

Applied to the upstream source with `git apply` at build time.

- **0001**: The article text fetcher loads any URL it is given. Upstream calls it through the
  public proxy; this calls the node container directly so the proxy does not have to expose it.
- **0002**: Without a working OpenAI key, adding a feed fails with a server error, because
  the related feeds lookup needs an embedding. This skips embeddings when there is no key or the
  request fails, and leaves feeds without one out of similarity searches.
- **0003**: Upstream's Docker settings set `AUTO_PREMIUM_ARCHIVE_NEW_USERS`, but nothing reads it, and
  the MCP server refuses accounts below that tier. This applies the setting at signup, without the
  trial's expiry date.
