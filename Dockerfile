FROM --platform=$BUILDPLATFORM alpine:3.22 AS downloader

ARG OUTLINE_SS_VERSION=latest
ARG TARGETOS
ARG TARGETARCH
ARG TARGETVARIANT

RUN apk add --no-cache ca-certificates curl tar

RUN set -eux; \
    if [ "${OUTLINE_SS_VERSION}" = "latest" ]; then \
      latest_url="$(curl -fsSIL -o /dev/null -w '%{url_effective}' https://github.com/OutlineFoundation/tunnel-server/releases/latest)"; \
      latest_url="${latest_url%/}"; \
      OUTLINE_SS_VERSION="${latest_url##*/}"; \
    fi; \
    if ! printf '%s\n' "${OUTLINE_SS_VERSION}" | grep -Eq '^v[0-9]+[.][0-9]+[.][0-9]+([._-][A-Za-z0-9._-]+)?$'; then \
      echo "Invalid OUTLINE_SS_VERSION: ${OUTLINE_SS_VERSION}. Expected latest or a tag like vX.Y.Z." >&2; \
      exit 1; \
    fi; \
    version="${OUTLINE_SS_VERSION#v}"; \
    platform="${TARGETOS}/${TARGETARCH}${TARGETVARIANT}"; \
    case "${platform}" in \
      linux/amd64) asset_arch="x86_64" ;; \
      linux/arm64) asset_arch="arm64" ;; \
      linux/armv7) asset_arch="armv7" ;; \
      linux/armv6) asset_arch="armv6" ;; \
      *) echo "Unsupported target platform: ${platform}" >&2; exit 1 ;; \
    esac; \
    asset="outline-ss-server_${version}_${TARGETOS}_${asset_arch}.tar.gz"; \
    base_url="https://github.com/OutlineFoundation/tunnel-server/releases/download/${OUTLINE_SS_VERSION}"; \
    cd /tmp; \
    curl -fsSLO "${base_url}/${asset}"; \
    curl -fsSLO "${base_url}/checksums.txt"; \
    checksum_line="$(awk -v asset="${asset}" '$2 == asset { print; exit }' checksums.txt)"; \
    test -n "${checksum_line}"; \
    printf '%s\n' "${checksum_line}" | sha256sum -c -; \
    mkdir -p /out; \
    tar -xzf "${asset}" -C /out; \
    binary_path="$(find /out -type f -name outline-ss-server -print -quit)"; \
    test -n "${binary_path}"; \
    install -m 0755 "${binary_path}" /usr/local/bin/outline-ss-server

FROM alpine:3.22

RUN apk add --no-cache ca-certificates \
    && addgroup -S outline \
    && adduser -S -D -H -G outline outline \
    && mkdir -p /config \
    && chown outline:outline /config

COPY --from=downloader /usr/local/bin/outline-ss-server /usr/local/bin/outline-ss-server

USER outline
EXPOSE 8080/tcp

CMD ["/usr/local/bin/outline-ss-server", "-config=/config/config.yaml"]
