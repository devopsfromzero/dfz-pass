#!/usr/bin/env bash
#
# DFZ Pass offline installer. Everything it needs is in this directory; nothing is downloaded.
#
#   ./install.sh --no-registry   run from the images in this bundle
#   ./install.sh                 push the images to YOUR registry first (config.env), then run from there
#
# Run it again from a newer bundle to upgrade. It remembers how the first install was made, makes a backup
# before it upgrades, and leaves your data and your own .env lines alone.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

APP_REPO=ghcr.io/devopsfromzero/dfz-pass
BLOCK_START='# >>> written by install.sh, do not edit >>>'
BLOCK_END='# <<< written by install.sh <<<'

step () { printf '\n==> %s\n' "$*"; }
info () { printf '    %s\n' "$*"; }
warn () { printf '[warn] %s\n' "$*" >&2; }
die  () { printf '[error] %s\n' "$*" >&2; exit 1; }

usage () {
  sed -n '3,9p' "$0" | sed 's/^# \{0,1\}//'
  cat <<'TXT'

Options:
  --status         Show the installed version and this bundle's version; change nothing.
  --no-registry    Use the images in this bundle directly.
  --load-only      Load the images into Docker and stop.
  --no-backup      Upgrade without making a backup first. Not recommended.
  --config FILE    Read the registry settings from FILE (default: config.env).
  -h, --help       Show this help.

REGISTRY, REGISTRY_USERNAME and REGISTRY_PASSWORD can also be environment variables; they win over the file.
TXT
}

FORCE_LOCAL=false LOAD_ONLY=false STATUS=false BACKUP=true CONFIG=config.env
while [ $# -gt 0 ]; do
  case "$1" in
    --no-registry) FORCE_LOCAL=true ;;
    --load-only)   LOAD_ONLY=true ;;
    --status)      STATUS=true ;;
    --no-backup)   BACKUP=false ;;
    --config)      shift; [ $# -gt 0 ] || die "--config needs a file."; CONFIG="$1"; [ -f "$CONFIG" ] || die "$CONFIG not found." ;;
    -h|--help)     usage; exit 0 ;;
    *)             die "Unknown option: $1 (try --help)" ;;
  esac
  shift
done

# Reads KEY from a KEY=VALUE file as literal text. Never sourced: a registry password may hold $, # or
# spaces, and the file may have been edited on Windows (CR at the line end).
value_of () {
  [ -f "$2" ] || return 0
  local v
  v="$(sed -n "s/^[[:space:]]*$1=//p" "$2" | tail -n 1 | tr -d '\r')"
  case "$v" in \"*\") v="${v#\"}"; v="${v%\"}" ;; \'*\') v="${v#\'}"; v="${v%\'}" ;; esac
  printf '%s' "$v"
}

# ── this host and this bundle ────────────────────────────────────────────────
command -v docker >/dev/null 2>&1 || die "docker is not installed or not on PATH."
docker info >/dev/null 2>&1 || die "Cannot reach the Docker daemon. Is it running, and may this user use it?"
docker compose version >/dev/null 2>&1 || die "Docker Compose v2 ('docker compose') is not available."
for f in VERSION docker-compose.yml images/images.tar images/manifest.txt; do
  [ -f "$f" ] || die "$f is missing: the bundle is incomplete. Extract it again."
done
BUNDLE_VERSION="$(value_of VERSION VERSION)"
BUNDLE_ARCH="$(value_of ARCH VERSION)"
case "$(uname -m)" in
  x86_64|amd64) HOST_ARCH=amd64 ;;
  aarch64|arm64) HOST_ARCH=arm64 ;;
  *) HOST_ARCH="$(uname -m)" ;;
esac
[ "$HOST_ARCH" = "$BUNDLE_ARCH" ] || die "This bundle is for $BUNDLE_ARCH, this host is $HOST_ARCH. Use the $HOST_ARCH bundle."

compose () { docker compose "$@"; }
container_of () { compose --profile checks ps -a -q "$1" 2>/dev/null | head -n 1; }

APP_CONTAINER="$(container_of app)"
INSTALLED=""
RUNNING=false
if [ -n "$APP_CONTAINER" ]; then
  ref="$(docker inspect --format '{{.Config.Image}}' "$APP_CONTAINER")"
  INSTALLED="${ref##*:}"
  [ "$(docker inspect --format '{{.State.Running}}' "$APP_CONTAINER")" != true ] || RUNNING=true
fi
OLD_MODE="$(value_of DFZ_PASS_INSTALL_MODE .env)"

step "DFZ Pass $BUNDLE_VERSION ($BUNDLE_ARCH)"
info "installed: ${INSTALLED:-nothing yet}${OLD_MODE:+ (mode: $OLD_MODE)}"
info "this bundle: $BUNDLE_VERSION"
[ "$STATUS" = false ] || exit 0

# `docker compose down` removes the containers but keeps the data: that is an upgrade too, with nothing running to
# make a backup from.
PROJECT="$(compose config 2>/dev/null | sed -n 's/^name: //p' | tr -d '\r')"
if [ -z "$APP_CONTAINER" ] && [ "$BACKUP" = true ] && [ "$LOAD_ONLY" = false ] &&
   [ -n "$(docker volume ls -q --filter "label=com.docker.compose.project=$PROJECT" --filter label=com.docker.compose.volume=data)" ]; then
  die "There is data from an earlier installation (volume ${PROJECT}_data) but no application container, so no backup
    can be made before starting this version. Nothing was changed. Start the earlier version and run this again,
    or use --no-backup if you already have a backup or the data does not matter."
fi

# An older application cannot read a newer database. (--load-only is how going back starts, so it may.)
if [ "$LOAD_ONLY" = false ] && [ -n "$INSTALLED" ] && [ "$INSTALLED" != "$BUNDLE_VERSION" ] &&
   [ "$(printf '%s\n%s\n' "$INSTALLED" "$BUNDLE_VERSION" | sort -V | tail -n 1)" = "$INSTALLED" ]; then
  die "Version $INSTALLED is installed and this bundle is older ($BUNDLE_VERSION). Nothing was changed.
    To go back, see 'Going back to the previous version' in README.md."
fi

# ── mode ─────────────────────────────────────────────────────────────────────
REGISTRY="${REGISTRY:-$(value_of REGISTRY "$CONFIG")}"
REGISTRY="${REGISTRY%/}"
if [ "$LOAD_ONLY" = true ]; then
  MODE=load
elif [ "$FORCE_LOCAL" = true ]; then
  MODE=local
elif [ -n "$REGISTRY" ]; then
  MODE=registry
elif [ "$OLD_MODE" = local ]; then
  MODE=local
elif [ "$OLD_MODE" = registry ]; then
  MODE=registry
  REGISTRY="$(value_of DFZ_PASS_INSTALL_REGISTRY .env)"
else
  die "Choose how to install:
    ./install.sh --no-registry      run from the images in this bundle
    cp config.env.example config.env, set REGISTRY, then ./install.sh      use your own registry"
fi
case "$MODE" in
  local)    info "mode: images from this bundle, no registry" ;;
  registry) info "mode: registry $REGISTRY" ;;
esac
case "$REGISTRY" in *://*) die "REGISTRY must not start with http:// or https:// (got $REGISTRY)." ;; esac

# ── images ───────────────────────────────────────────────────────────────────
step "Loading the images"
docker load --input images/images.tar
while read -r img; do
  docker image inspect "$img" >/dev/null 2>&1 || die "$img was not in images.tar: the bundle is damaged. Extract it again."
done < images/manifest.txt
if [ "$MODE" = load ]; then
  step "Done: the images are loaded, nothing was started."
  exit 0
fi

# ghcr.io/devopsfromzero/dfz-pass:v1 -> REGISTRY/dfz-pass:v1, and the proxy likewise
target_for () { printf '%s/%s' "$REGISTRY" "${1##*/}"; }

if [ "$MODE" = registry ]; then
  step "Pushing the images to $REGISTRY"
  user="${REGISTRY_USERNAME:-$(value_of REGISTRY_USERNAME "$CONFIG")}"
  password="${REGISTRY_PASSWORD:-$(value_of REGISTRY_PASSWORD "$CONFIG")}"
  if [ -n "$user" ]; then
    [ -n "$password" ] || die "REGISTRY_USERNAME is set but REGISTRY_PASSWORD is empty."
    # On stdin, never as an argument: arguments are visible to every user in `ps`.
    printf '%s' "$password" | docker login "${REGISTRY%%/*}" --username "$user" --password-stdin >/dev/null ||
      die "docker login failed for ${REGISTRY%%/*}. Nothing was started. See 'If something goes wrong' in README.md."
  else
    info "No REGISTRY_USERNAME: using this host's existing docker login, if any."
  fi
  while read -r img; do
    info "$(target_for "$img")"
    docker tag "$img" "$(target_for "$img")"
    out="$(docker push "$(target_for "$img")" 2>&1)" ||
      die "The registry refused $(target_for "$img"):
    $(printf '%s\n' "$out" | grep -v '^[[:space:]]*<' | tail -n 2)
    Nothing was started. Check the address, that '${REGISTRY#*/}' exists there, and that the account may write to it."
  done < images/manifest.txt
fi

APP_IMAGE_REF="$(grep "^$APP_REPO:" images/manifest.txt)"
PROXY_IMAGE_REF="$(grep "^$APP_REPO-proxy:" images/manifest.txt)"
WANT_ID="$(docker image inspect --format '{{.Id}}' "$APP_IMAGE_REF")"

# ── backup before an upgrade ─────────────────────────────────────────────────
if [ -n "$APP_CONTAINER" ] && [ "$(docker inspect --format '{{.Image}}' "$APP_CONTAINER")" != "$WANT_ID" ]; then
  step "Upgrading $INSTALLED -> $BUNDLE_VERSION"
  if [ "$BACKUP" = false ]; then
    warn "No backup is made (--no-backup). The upgrade changes the database and cannot be undone without one."
  elif [ "$RUNNING" = false ]; then
    die "The application is stopped, so no backup can be made. Nothing was upgraded.
    Start it (docker start $APP_CONTAINER) and run this again, or use --no-backup if you already have one."
  elif out="$(compose exec -T app node cli/backup.mjs --bundle /backups 2>&1)"; then
    info "Backup made in the 'backups' volume (System settings > Backups lists it)."
    info "Copy it off this server: docker compose cp app:/backups/. ./backups"
  else
    printf '%s\n' "$out" | tail -n 3 >&2
    die "The backup failed, so nothing was upgraded.
    'no_recovery_key' means no backup password is set yet: set one in System settings > Backups, then run
    this again. Or use --no-backup if you already have a backup."
  fi
fi

# ── .env: only our own block is written, every other line stays ──────────────
touch .env
if grep -qF "$BLOCK_START" .env && ! grep -qF "$BLOCK_END" .env; then
  die ".env holds '$BLOCK_START' without its closing line. Remove that part by hand and run this again."
fi
awk -v s="$BLOCK_START" -v e="$BLOCK_END" '$0==s{skip=1} !skip{print} $0==e{skip=0}' .env > .env.new
if grep -qE '^[[:space:]]*(APP_IMAGE|PROXY_IMAGE)=' .env.new; then
  rm -f .env.new
  die "Your .env sets APP_IMAGE or PROXY_IMAGE itself, so the bundle's version would not be used.
    Remove those lines and run this again."
fi
{
  printf '%s\n' "$BLOCK_START"
  printf 'DFZ_PASS_INSTALL_MODE=%s\n' "$MODE"
  if [ "$MODE" = registry ]; then
    printf 'DFZ_PASS_INSTALL_REGISTRY=%s\n' "$REGISTRY"
    printf 'APP_IMAGE=%s\n' "$(target_for "$APP_IMAGE_REF")"
    printf 'PROXY_IMAGE=%s\n' "$(target_for "$PROXY_IMAGE_REF")"
  fi
  printf '%s\n' "$BLOCK_END"
} >> .env.new
cat .env.new > .env      # keeps the file's owner and mode
rm -f .env.new

# ── start ────────────────────────────────────────────────────────────────────
step "Starting"
profile=()
[ -z "$(container_of checker)" ] || profile=(--profile checks)
# --pull never: a missing image is an error here, not a reason to reach for the internet.
compose ${profile[@]+"${profile[@]}"} up -d --no-build --pull never --wait --wait-timeout 300 ||
  die "Not everything started. Look at: docker compose ps    docker compose logs app proxy
    'port is already allocated' means another program uses the port: set APP_PORT or HTTPS_PORT in .env
    (.env.example shows how) and run this again."

running_from () { [ "$(docker inspect --format '{{.Image}}' "$(container_of "$1")")" = "$(docker image inspect --format '{{.Id}}' "$2")" ]; }
running_from app "$APP_IMAGE_REF" && running_from proxy "$PROXY_IMAGE_REF" ||
  die "The containers run, but not from this bundle's images. See: docker compose ps"

# Compose calls a proxy that keeps crashing "started", so ask it. From inside the application's container, because
# this host may have neither curl nor openssl.
compose exec -T app node -e '
  const end = Date.now() + 30000;
  const again = () => (Date.now() < end ? setTimeout(ask, 1000) : process.exit(1));
  const ask = () => require("node:https")
    .get({ host: "proxy", path: "/api/health", rejectUnauthorized: false, timeout: 3000 }, (r) => {
      r.resume();
      if (r.statusCode === 200) process.exit(0);
      again();
    })
    .on("timeout", function () { this.destroy(); })
    .on("error", again);
  ask();' ||
  die "The HTTPS proxy does not answer. The application itself runs. See: docker compose logs proxy"

step "DFZ Pass $BUNDLE_VERSION is running"
address="$(compose port app 3000 | head -n 1)"
case "$address" in
  127.0.0.1:*) info "http://$address (this server only, see .env)" ;;
  *)           info "http://<this server>:${address##*:}" ;;
esac
if [ -z "$INSTALLED" ]; then
  info "Open it now: whoever opens it first creates the administrator account. A ufw firewall does not keep"
  info "others out, Docker's ports bypass it; README.md shows how to start with this server only."
fi
if [ -n "$(value_of REGISTRY_PASSWORD "$CONFIG")" ]; then
  warn "$CONFIG still holds your registry password. Remove it; the installation does not need it any more."
fi
