#!/bin/sh
set -eu
: "${UUID:?UUID env var required}"
: "${FEED_TOKEN:?FEED_TOKEN env var required}"
PORT="${PORT:-8080}"
export PORT
# Render configs from templates (secrets only from environment)
sed -e "s/__UUID__/${UUID}/g" /etc/app/core.yaml > /tmp/core.yaml
sed -e "s/__FEED_TOKEN__/${FEED_TOKEN}/g" -e "s/__PORT__/${PORT}/g" /etc/app/edge.conf > /tmp/edge.conf
mkdir -p /tmp/lists /etc/app/feed
for f in /etc/app/seeds/*.yaml; do
  b=$(basename "$f")
  [ -f "/tmp/lists/$b" ] || cp "$f" "/tmp/lists/$b"
done
# Generate subscription feed if public hostname is known (Render sets RENDER_EXTERNAL_HOSTNAME)
HOST="${PUBLIC_HOST:-${RENDER_EXTERNAL_HOSTNAME:-}}"
if [ -n "$HOST" ]; then
  : > /tmp/feed.txt
  for cc in $(cat /etc/app/seeds/countries.txt); do
    upper=$(printf '%s' "$cc" | tr 'a-z' 'A-Z')
    lower=$(printf '%s' "$cc" | tr 'A-Z' 'a-z')
    printf 'vless://%s@%s:443?encryption=none&security=tls&sni=%s&fp=chrome&type=ws&host=%s&path=%%2Fch%%2F%s#%s-Home\n' \
      "$UUID" "$HOST" "$HOST" "$HOST" "$lower" "$upper" >> /tmp/feed.txt
  done
  base64 /tmp/feed.txt | tr -d '\n' > /etc/app/feed/list.txt
else
  : > /etc/app/feed/list.txt
fi
GOMEMLIMIT=280MiB /usr/local/bin/core -d /tmp -f /tmp/core.yaml &
GOMEMLIMIT=48MiB /usr/local/bin/refresh &
exec env GOMEMLIMIT=64MiB /usr/local/bin/edge run --config /tmp/edge.conf --adapter caddyfile
