# Two-stage: Hugo builds the site, nginx serves it. Same shape as the
# gentoo-setup deployment.
#
# The builder is Debian, not Alpine: the gohugoio release binaries are linked
# against glibc + libstdc++, so `hugo_extended_*_linux-amd64` cannot run in an
# Alpine image even with gcompat (it fails on C++ symbol relocation).

FROM debian:trixie-slim AS builder
ARG HUGO_VERSION=0.163.3
RUN apt-get update -qq \
 && apt-get install -y -qq --no-install-recommends ca-certificates curl git golang \
 && rm -rf /var/lib/apt/lists/* \
 && curl -fsSL "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_extended_${HUGO_VERSION}_linux-amd64.tar.gz" \
      | tar -xz -C /usr/local/bin hugo

WORKDIR /src
# Module manifests first: this layer only rebuilds when dependencies change.
# Hugo resolves modules by shelling out to `go mod download`, which fetches
# from the VCS directly — hence golang *and* git in the builder.
COPY go.mod go.sum ./
RUN hugo mod get

COPY . .
RUN hugo --gc --minify --destination /site

FROM nginx:1.29-alpine
COPY --from=builder /site /usr/share/nginx/html
EXPOSE 80
