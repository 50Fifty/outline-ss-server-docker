#!/usr/bin/env sh
set -eu

force=0
if [ "${1:-}" = "-f" ]; then
  force=1
  shift
fi

output="${1:-config.yaml}"

if [ -e "${output}" ] && [ "${force}" -ne 1 ]; then
  echo "Refusing to overwrite ${output}. Re-run with -f to replace it." >&2
  exit 1
fi

if [ -e "${output}" ]; then
  rm -f "${output}"
fi

random_hex() {
  bytes="$1"
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -hex "${bytes}"
  elif command -v od >/dev/null 2>&1; then
    od -An -N "${bytes}" -tx1 /dev/urandom | tr -d ' \n'
  else
    echo "openssl or od is required to generate random values" >&2
    exit 1
  fi
}

secret="$(random_hex 32)"
tcp_path="/tcp-$(random_hex 16)"
udp_path="/udp-$(random_hex 16)"

umask 022
cat > "${output}" <<YAML
web:
  servers:
    - id: outline-ws
      listen:
        - "0.0.0.0:8080"

services:
  - listeners:
      - type: websocket-stream
        web_server: outline-ws
        path: ${tcp_path}
      - type: websocket-packet
        web_server: outline-ws
        path: ${udp_path}
    keys:
      - id: 1
        cipher: chacha20-ietf-poly1305
        secret: "${secret}"
YAML
chmod 0644 "${output}"

echo "Wrote ${output}"
echo "TCP path: ${tcp_path}"
echo "UDP path: ${udp_path}"
echo "The generated Shadowsocks secret is stored only in ${output}."
