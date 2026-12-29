#!/usr/bin/env bash
#
# Builds the offline bundle for one architecture. Needs the internet (the target host does not).
#
#   ./offline/build-bundle.sh --arch amd64 [--out dist] [--no-pull]
#
# --no-pull uses the images already on this machine, for trying the bundle out.
# The image list comes from docker-compose.yml, so a bundle always holds exactly what that file pins.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

ARCH="" OUT=dist PULL=true
while [ $# -gt 0 ]; do
  case "$1" in
    --arch) shift; ARCH="${1:-}" ;;
    --out)  shift; OUT="${1:-}" ;;
    --no-pull) PULL=false ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done
case "$ARCH" in amd64|arm64) ;; *) echo "--arch must be amd64 or arm64" >&2; exit 1 ;; esac

# --env-file /dev/null and env -u: the builder's own .env must not change what goes in.
IMAGES="$(env -u APP_IMAGE -u PROXY_IMAGE docker compose --env-file /dev/null --profile checks config --images | tr -d '\r' | sort -u)"
APP="$(printf '%s\n' "$IMAGES" | grep '^ghcr.io/devopsfromzero/dfz-pass:v' || true)"
VERSION="${APP##*:}"
EXPECTED="$(printf '%s\n' "ghcr.io/devopsfromzero/dfz-pass:$VERSION" "ghcr.io/devopsfromzero/dfz-pass-proxy:$VERSION" | sort)"
[ -n "$APP" ] && [ "$(printf '%s\n' "$IMAGES" | sort)" = "$EXPECTED" ] || {
  echo "Expected the application and the proxy image in one version, got:" >&2; printf '%s\n' "$IMAGES" >&2
  echo "A new image also needs a line in offline/install.sh." >&2; exit 1; }
NAME="dfz-pass-offline-$ARCH"      # no version in the name: the download link stays the same
echo "==> $NAME, version $VERSION"

if [ "$PULL" = true ]; then
  for img in $IMAGES; do
    for try in 1 2 3; do
      docker pull --quiet --platform "linux/$ARCH" "$img" && break
      [ "$try" -lt 3 ] || { echo "Cannot pull $img" >&2; exit 1; }
      sleep $((try * 5))
    done
  done
fi
for img in $IMAGES; do
  got="$(docker image inspect --platform "linux/$ARCH" --format '{{.Architecture}}' "$img")"
  [ "$got" = "$ARCH" ] || { echo "$img is $got, not $ARCH" >&2; exit 1; }
done

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
DIR="$STAGE/$NAME"
mkdir -p "$DIR/images" "$OUT"
cp docker-compose.yml .env.example LICENSE TERMS.md "$DIR/"
cp offline/install.sh offline/config.env.example offline/README.md "$DIR/"
chmod +x "$DIR/install.sh"
printf '%s\n' "$IMAGES" > "$DIR/images/manifest.txt"
printf 'VERSION=%s\nARCH=%s\nBUILT=%s\n' "$VERSION" "$ARCH" "$(date -u +%F)" > "$DIR/VERSION"
echo "==> Saving the images"
# shellcheck disable=SC2086
docker save --platform "linux/$ARCH" $IMAGES > "$DIR/images/images.tar"
echo "==> Compressing"
tar -C "$STAGE" -czf - "$NAME" > "$OUT/$NAME.tar.gz"
( cd "$OUT" && sha256sum "$NAME.tar.gz" | sed 's/ \*/  /' > "$NAME.tar.gz.sha256" )
ls -lh "$OUT/$NAME.tar.gz"
