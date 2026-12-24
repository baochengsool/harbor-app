# Harbor service container (Render / generic amd64 PaaS, >=512MB RAM).
# Binaries are downloaded/built at image build time; no secrets in this repo.
FROM golang:1.23-alpine AS refresh-build
WORKDIR /src
COPY refresh/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags='-s -w' -o /refresh .

FROM alpine:3.20
RUN apk add --no-cache ca-certificates curl \
 && curl -fsSL -o /tmp/core.gz https://github.com/MetaCubeX/mihomo/releases/download/v1.19.33/mihomo-linux-amd64-v1.19.33.gz \
 && gzip -d /tmp/core.gz && mv /tmp/core /usr/local/bin/core \
 && curl -fsSL -o /tmp/edge.tar.gz https://github.com/caddyserver/caddy/releases/download/v2.11.9/caddy_2.11.9_linux_amd64.tar.gz \
 && tar -xzf /tmp/edge.tar.gz -C /tmp caddy && mv /tmp/caddy /usr/local/bin/edge \
 && rm -f /tmp/edge.tar.gz && apk del curl
COPY --from=refresh-build /refresh /usr/local/bin/refresh
COPY rootfs/ /
RUN chmod +x /usr/local/bin/start.sh /usr/local/bin/core /usr/local/bin/edge /usr/local/bin/refresh
# Render injects PORT; the edge listens on $PORT (default 8080).
EXPOSE 8080
CMD ["/bin/sh", "/usr/local/bin/start.sh"]
