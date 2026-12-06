
#!/bin/bash
set -Eeuo pipefail

PORT="${PORT:-443}"
WORKERS="${WORKERS:-1}"

if [[ -z "${SECRET:-}" ]]; then
    echo "[ERROR] SECRET environment variable is required."
    exit 1
fi

if [[ ! "$SECRET" =~ ^[0-9a-fA-F]{32}$ ]]; then
    echo "[ERROR] SECRET must be exactly 32 hexadecimal characters."
    exit 1
fi

echo "[MTProxy] Downloading Telegram proxy secret..."

curl -fLsS --retry 5 --retry-delay 2 \
    https://core.telegram.org/getProxySecret \
    -o /data/proxy-secret

echo "[MTProxy] Downloading Telegram configuration..."

curl -fLsS --retry 5 --retry-delay 2 \
    https://core.telegram.org/getProxyConfig \
    -o /data/proxy-multi.conf

echo "[MTProxy] Starting..."

exec /app/mtproto-proxy \
    -u nobody \
    -p 8888 \
    -H "$PORT" \
    -S "$SECRET" \
    --aes-pwd /data/proxy-secret \
    /data/proxy-multi.conf \
    -M "$WORKERS"
