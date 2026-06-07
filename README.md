# outline-ss-server-multiarch

Docker packaging for the standalone Outline `outline-ss-server` binary from the
Outline Foundation tunnel-server releases.

This is not the regular Outline Manager or Shadowbox server. It does not include
the Manager API, key management UI, metrics server, or Shadowbox state. It
packages only the standalone WebSocket-capable `outline-ss-server` binary and
runs it with a mounted YAML config.

## What this image provides

- Multi-architecture images for `linux/amd64`, `linux/arm64`, `linux/arm/v7`,
  and `linux/arm/v6`.
- Default upstream version `latest`, resolved from the upstream release page at
  build time.
- Configurable upstream version via Docker build arg `OUTLINE_SS_VERSION`.
- Runtime command:

  ```sh
  /usr/local/bin/outline-ss-server -config=/config/config.yaml
  ```

The image does not include secrets. Mount your own `config.yaml` at runtime.

## Requirements and limits

- Outline Client v1.15.0 or newer is required for Shadowsocks-over-WebSockets.
- You still need TLS termination in front of this container, such as Caddy,
  nginx, Cloudflare Tunnel, or a similar HTTPS/WebSocket-capable proxy.
- Existing Outline Manager keys are not reused. This standalone config uses the
  secrets you put in `config.yaml`.
- The compose file binds to `127.0.0.1:8080` by default so a local TLS proxy or
  tunnel can safely expose it.

## Quick start

Generate a local config and start the server:

```sh
./scripts/generate-config.sh
docker compose up -d --build
```

The container listens on `127.0.0.1:8080` on the host. Put Caddy, nginx,
Cloudflare Tunnel, or another TLS terminator in front of that address.

To pin a specific upstream release instead of building the latest:

```sh
OUTLINE_SS_VERSION=vX.Y.Z docker compose build
```

## Raspberry Pi Ubuntu 64-bit quick start

On Raspberry Pi OS or Ubuntu Server 64-bit for Raspberry Pi:

```sh
sudo apt update
sudo apt install -y ca-certificates curl git
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker "$USER"
newgrp docker

git clone https://github.com/YOUR_GITHUB_USER/outline-ss-server-multiarch.git
cd outline-ss-server-multiarch
./scripts/generate-config.sh
docker compose up -d --build
```

Check logs:

```sh
docker compose logs -f outline-ss-server
```

## Configuration

`config.example.yaml` shows a server-side WebSocket config with:

- A WebSocket stream listener for TCP.
- A WebSocket packet listener for UDP.
- The `chacha20-ietf-poly1305` cipher.
- Placeholder secret and private TCP/UDP paths.
- Listening on `0.0.0.0:8080` inside the container.

Create your local config with:

```sh
./scripts/generate-config.sh
```

That writes `config.yaml`, which is ignored by git and mounted read-only by
Docker Compose. The generated file is readable by the non-root container user;
keep it out of source control because it contains your server secret.

## Publishing

The GitHub Actions workflow publishes multi-architecture images to GHCR with:

- `latest`
- The packaged upstream version tag, such as `vX.Y.Z`

Manual runs support an `outline_version` input. The workflow uses Docker Buildx
and builds these platforms:

```text
linux/amd64,linux/arm64,linux/arm/v7,linux/arm/v6
```

The published image name is:

```text
ghcr.io/<owner>/outline-ss-server-multiarch
```

The workflow also runs daily at `09:00 Singapore Time` (`01:00 UTC`) and
resolves the latest stable upstream tunnel-server release before publishing.
Manual dispatch accepts either `latest` or an explicit release tag such as
`vX.Y.Z`.

## Upstream references

- Releases: https://github.com/OutlineFoundation/tunnel-server/releases
- WebSocket setup: https://developer.getoutline.org/vpn/advanced/websockets/
