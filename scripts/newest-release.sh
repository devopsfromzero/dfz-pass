#!/usr/bin/env bash
# Prints the newest released version (vX.Y.Z) of a public image on ghcr.io.
#   scripts/newest-release.sh [owner/image]
set -euo pipefail
image="${1:-devopsfromzero/dfz-pass}"
headers="$(mktemp)"
trap 'rm -f "$headers"' EXIT
token="$(curl -fsS "https://ghcr.io/token?scope=repository:$image:pull&service=ghcr.io" | jq -r .token)"
url="https://ghcr.io/v2/$image/tags/list?n=1000"
tags=""
# ghcr.io answers in pages (100 tags at most, whatever n says) and puts the next one in a Link header. Reading
# only the first page silently misses the newest release once there are more tags than that.
for _ in $(seq 1 50); do
  tags+="$(curl -fsS -D "$headers" -H "Authorization: Bearer $token" "$url" | jq -r '.tags[]?')"$'\n'
  next="$(tr -d '\r' < "$headers" | sed -nE 's/^[Ll]ink: *<([^>]+)>.*rel="next".*/\1/p' | head -n 1)"
  [ -n "$next" ] || break
  url="https://ghcr.io$next"
done
# Only plain releases: not latest, sha-..., or pre-releases. sort -V puts v0.10.0 after v0.9.0.
newest="$(printf '%s\n' "$tags" | tr -d '\r' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1 || true)"
[ -n "$newest" ] || { echo "No released version of $image found" >&2; exit 1; }
echo "$newest"
