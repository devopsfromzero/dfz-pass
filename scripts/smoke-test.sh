#!/usr/bin/env bash
# Starts the stack as a new user would, under a project name and ports of its own, and checks that both doors
# lead to the setup page. Removes everything again.
#   scripts/smoke-test.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export COMPOSE_PROJECT_NAME=dfz-pass-smoke APP_PORT=127.0.0.1:13000 HTTPS_PORT=127.0.0.1:13443
dc () { docker compose --env-file /dev/null "$@"; }
trap 'dc down -v >/dev/null 2>&1' EXIT
dc up -d --wait --wait-timeout 180 || { dc logs --tail 50; exit 1; }
for url in http://127.0.0.1:13000 https://127.0.0.1:13443; do
  # Compose does not wait for the proxy, hence the retries.
  got="$(curl -fsSkL --retry 15 --retry-delay 1 --retry-all-errors "$url/" -o /dev/null -w '%{http_code} %{url_effective}')"
  echo "$url -> $got"
  [ "$got" = "200 $url/setup" ]
done
echo "OK"
