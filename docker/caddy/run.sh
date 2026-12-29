#!/bin/sh
# Starts Caddy and reloads it whenever a new certificate is uploaded in the application. If Caddy refuses the
# new pair, the certificate in use stays in place.
set -u
TLS=/etc/dfz-pass/tls
CONFIG=/etc/caddy/Caddyfile
# The application writes a temporary certificate before it reports healthy; wait for it all the same.
i=0
while [ ! -s "$TLS/fullchain.pem" ] || [ ! -s "$TLS/privkey.pem" ]; do
  i=$((i + 1))
  if [ "$i" -gt 120 ]; then echo "no certificate in the tls volume" >&2; exit 1; fi
  sleep 1
done
caddy run --config "$CONFIG" --adapter caddyfile &
pid=$!
trap 'kill -TERM "$pid" 2>/dev/null' TERM INT
last=$(cat "$TLS/reload" 2>/dev/null || true)
while kill -0 "$pid" 2>/dev/null; do
  sleep 2
  now=$(cat "$TLS/reload" 2>/dev/null || true)
  if [ "$now" != "$last" ]; then
    last=$now
    if caddy reload --config "$CONFIG" --adapter caddyfile --force >/dev/null 2>&1; then
      echo "certificate reloaded" >&2
    else
      echo "reload refused: the certificate in use is kept" >&2
    fi
  fi
done
wait "$pid"
