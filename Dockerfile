
# Build official Telegram MTProxy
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

# Runtime
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    libssl3 \
    zlib1g \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /app /data

COPY --from=builder /build/objs/bin/mtproto-proxy /app/mtproto-proxy
COPY start.sh /app/start.sh

RUN chmod +x /app/start.sh /app/mtproto-proxy

ENV PORT=443
ENV WORKERS=1

EXPOSE 443/tcp

CMD ["/app/start.sh"]
