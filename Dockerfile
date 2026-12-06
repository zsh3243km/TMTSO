
# ==========================================
# Stage 1: Build official Telegram MTProxy
# ==========================================
FROM debian:bookworm AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    ca-certificates \
    build-essential \
    libssl-dev \
    zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

RUN git clone --depth 1 \
    https://github.com/TelegramMessenger/MTProxy.git .

RUN make -j2

# Verify the binary and its build-time dependencies
RUN test -x /build/objs/bin/mtproto-proxy \
    && ldd /build/objs/bin/mtproto-proxy > /tmp/mtproxy-ldd.txt \
    && cat /tmp/mtproxy-ldd.txt \
    && if grep -q "not found" /tmp/mtproxy-ldd.txt; then exit 1; fi


# ==========================================
# Stage 2: Runtime
# ==========================================
FROM debian:bookworm-slim

ENV MT_PORT=8080
ENV STATS_PORT=8888
ENV WORKERS=1

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    libssl3 \
    zlib1g \
    && update-ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN mkdir -p /data

COPY --from=builder /build/objs/bin/mtproto-proxy /app/mtproto-proxy
COPY start.sh /app/start.sh

# Remove Windows CRLF line endings if present
RUN sed -i 's/\r$//' /app/start.sh \
    && chmod 755 /app/start.sh /app/mtproto-proxy

# Verify runtime shared libraries
RUN ldd /app/mtproto-proxy > /tmp/runtime-ldd.txt \
    && cat /tmp/runtime-ldd.txt \
    && if grep -q "not found" /tmp/runtime-ldd.txt; then exit 1; fi

EXPOSE 8080/tcp

CMD ["/bin/sh", "/app/start.sh"]
