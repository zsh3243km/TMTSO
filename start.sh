
#!/bin/sh
set -eu

echo "=========================================="
echo " Telegram MTProxy - Railway Startup"
echo "=========================================="

MT_PORT="${MT_PORT:-8080}"
STATS_PORT="${STATS_PORT:-8888}"
WORKERS="${WORKERS:-1}"

# Validate required secret
if [ -z "${SECRET:-}" ]; then
    echo "[ERROR] SECRET is missing."
    exit 1
fi

if [ "${#SECRET}" -ne 32 ]; then
    echo "[ERROR] SECRET must contain exactly 32 hexadecimal characters."
    exit 1
fi

case "$SECRET" in
    *[!0123456789abcdefABCDEF]*)
        echo "[ERROR] SECRET contains invalid characters."
        exit 1
        ;;
esac

SECRET="$(printf '%s' "$SECRET" | tr 'A-F' 'a-f')"

# Validate ports and worker count
case "$MT_PORT:$STATS_PORT:$WORKERS" in
    *[!0-9:]*)
        echo "[ERROR] MT_PORT, STATS_PORT and WORKERS must be numeric."
        exit 1
        ;;
esac

if [ "$MT_PORT" -lt 1 ] || [ "$MT_PORT" -gt 65535 ]; then
    echo "[ERROR] Invalid MT_PORT."
    exit 1
fi

if [ "$STATS_PORT" -lt 1 ] || [ "$STATS_PORT" -gt 65535 ]; then
    echo "[ERROR] Invalid STATS_PORT."
    exit 1
fi

if [ "$WORKERS" -lt 1 ]; then
    echo "[ERROR] WORKERS must be at least 1."
    exit 1
fi

mkdir -p /data

echo "[1/4] Downloading Telegram proxy secret..."

if ! curl -fLsS \
    --retry 5 \
    --retry-delay 2 \
    --retry-all-errors \
    https://core.telegram.org/getProxySecret \
    -o /data/proxy-secret; then
    echo "[ERROR] Could not download proxy-secret."
    exit 1
fi

if [ ! -s /data/proxy-secret ]; then
    echo "[ERROR] proxy-secret is empty."
    exit 1
fi

echo "[2/4] Downloading Telegram configuration..."

if ! curl -fLsS \
    --retry 5 \
    --retry-delay 2 \
    --retry-all-errors \
    https://core.telegram.org/getProxyConfig \
    -o /data/proxy-multi.conf; then
    echo "[ERROR] Could not download proxy-multi.conf."
    exit 1
fi

if [ ! -s /data/proxy-multi.conf ]; then
    echo "[ERROR] proxy-multi.conf is empty."
    exit 1
fi

echo "[3/4] Checking MTProxy binary..."

if [ ! -x /app/mtproto-proxy ]; then
    echo "[ERROR] MTProxy binary is missing or not executable."
    exit 1
fi

echo "[4/4] Starting MTProxy..."
echo "[INFO] Client port: $MT_PORT"
echo "[INFO] Statistics port: $STATS_PORT"
echo "[INFO] Workers: $WORKERS"
echo "[INFO] Secret validation: OK"

echo "=========================================="
echo " MTProxy is launching"
echo "=========================================="

exec /app/mtproto-proxy \
    -u nobody \
    -p "$STATS_PORT" \
    -H "$MT_PORT" \
    -S "$SECRET" \
    --aes-pwd /data/proxy-secret \
    /data/proxy-multi.conf \
    -M "$WORKERS"
