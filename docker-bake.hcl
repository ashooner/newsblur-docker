variable "NEWSBLUR_REF" { default = "" }
variable "VERSION" { default = "dev" }
variable "REGISTRY" { default = "ghcr.io/ashooner" }
// Appended to the tag by CI, which builds each architecture on its own runner.
variable "ARCH_SUFFIX" { default = "" }

group "default" { targets = ["image"] }

target "image" {
  name       = tgt
  matrix     = { tgt = ["web", "node", "mcp", "proxy"] }
  context    = "."
  target     = tgt
  args       = { NEWSBLUR_REF = NEWSBLUR_REF }
  tags       = ["${REGISTRY}/newsblur-${tgt}:${VERSION}${ARCH_SUFFIX}"]
  cache-from = ARCH_SUFFIX != "" ? ["type=gha,scope=${tgt}${ARCH_SUFFIX}"] : []
  cache-to   = ARCH_SUFFIX != "" ? ["type=gha,mode=max,scope=${tgt}${ARCH_SUFFIX}"] : []
  labels = {
    "org.opencontainers.image.source"   = "https://github.com/ashooner/newsblur-docker"
    "org.opencontainers.image.version"  = VERSION
    "org.opencontainers.image.revision" = NEWSBLUR_REF
    "org.opencontainers.image.licenses" = "MIT"
  }
}
