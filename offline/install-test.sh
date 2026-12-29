#!/usr/bin/env bash
# Tests what install.sh decides, with a stand-in for `docker`: no daemon, no images, no network.
#   bash offline/install-test.sh
set -uo pipefail
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
APP=ghcr.io/devopsfromzero/dfz-pass
mkdir -p "$T/bin"

# The stand-in records every call and answers from the variables a case sets.
cat > "$T/bin/docker" <<'STUB'
#!/usr/bin/env bash
echo "$*" >> "$CALLS"
case "$*" in
  "compose --profile checks ps -a -q app") [ -z "${S_TAG:-}" ] && [ ! -f "$CALLS.up" ] || echo cid ;;
  "compose --profile checks ps -a -q checker") [ -z "${S_CHECKER:-}" ] || echo chk ;;
  *"{{.Config.Image}}"*) echo "x/dfz-pass:$S_TAG" ;;
  *"{{.State.Running}}"*) echo "${S_RUNNING:-true}" ;;
  "inspect --format {{.Image}}"*) if [ -f "$CALLS.up" ]; then echo "${S_AFTER:-new}"; else echo "${S_ID:-old}"; fi ;;
  "image inspect --format {{.Id}}"*) echo new ;;
  "compose exec"*"node -e"*) [ -z "${S_PROXY_DEAD:-}" ] ;;
  "compose exec"*backup*) [ "${S_BACKUP:-ok}" = ok ] || { echo '{"code":"backup.no_recovery_key"}'; exit 1; } ;;
  "compose config") echo "name: dfz-pass" ;;
  "volume ls"*) [ -z "${S_VOLUME:-}" ] || echo dfz-pass_data ;;
  "compose"*" up "*) touch "$CALLS.up" ;;
  "login"*) cat > "$CALLS.password" ;;
  "push"*) [ -z "${S_PUSH_FAILS:-}" ] || { echo denied; exit 1; } ;;
  "compose port"*) echo 0.0.0.0:3000 ;;
esac
STUB
cat > "$T/bin/uname" <<'STUB'
#!/usr/bin/env bash
echo "${S_ARCH:-x86_64}"
STUB
chmod +x "$T/bin/docker" "$T/bin/uname"

n=0 failed=0
new () {      # a fresh bundle directory, version v1.1.0
  D="$T/case$((n+1))"; mkdir -p "$D/images"
  cp "$SRC/offline/install.sh" "$D/"; : > "$D/docker-compose.yml"; : > "$D/images/images.tar"
  printf '%s:v1.1.0\n%s-proxy:v1.1.0\n' "$APP" "$APP" > "$D/images/manifest.txt"
  printf 'VERSION=v1.1.0\nARCH=amd64\n' > "$D/VERSION"
}
run () {      # run [VAR=value ...] -- [install.sh arguments]
  local vars=(); while [ "$1" != -- ]; do vars+=("$1"); shift; done; shift
  OUT="$(env -u REGISTRY CALLS="$D/calls" PATH="$T/bin:$PATH" ${vars[@]+"${vars[@]}"} bash "$D/install.sh" "$@" 2>&1)"; RC=$?
}
check () {    # check <name> <command...>
  local name="$1"; shift; n=$((n+1))
  if "$@"; then echo "ok    $name"; else failed=$((failed+1)); echo "FAIL  $name (exit $RC)"; printf '%s\n' "$OUT" | sed 's/^/        /'; fi
}
ok () { [ "$RC" = 0 ]; }
refused () { [ "$RC" != 0 ] && ! started; }
started () { [ -f "$D/calls.up" ]; }
said () { grep -qF -- "$1" <<< "$OUT"; }
called () { grep -qF -- "$1" "$D/calls"; }

new; run --
check "first install without a choice is refused" refused
check "  and both ways are named" said "--no-registry"
new; run -- --no-registry
check "first install, local" ok
check "  started" started
check "  never pulls" called "--pull never"
check "  no backup of an empty installation" bash -c "! grep -q backup.mjs '$D/calls'"
rm "$D/calls.up"; run S_TAG=v1.0.0 --
check "upgrade without flags stays local" ok
check "  backup first" called "backup.mjs --bundle /backups"
check "  nothing pushed" bash -c "! grep -q ^push '$D/calls'"

new; printf 'APP_PORT=3100\n# mine\n' > "$D/.env"; printf 'REGISTRY=reg.test:5000/ns/\r\nREGISTRY_USERNAME=robot$x\r\nREGISTRY_PASSWORD=a$b #c\r\n' > "$D/config.env"; run --
check "first install, registry" ok
check "  application pushed" called "push reg.test:5000/ns/dfz-pass:v1.1.0"
check "  proxy pushed" called "push reg.test:5000/ns/dfz-pass-proxy:v1.1.0"
check "  password on stdin, taken literally" [ "$(cat "$D/calls.password")" = 'a$b #c' ]
check "  password not in any argument" bash -c "! grep -qF 'a\$b' '$D/calls'"
check "  password not in .env" bash -c "! grep -qF 'a\$b' '$D/.env'"
check "  own .env lines kept" bash -c "head -n 2 '$D/.env' | cmp -s - <(printf 'APP_PORT=3100\n# mine\n')"
rm "$D/config.env" "$D/calls.up"; printf 'VERSION=v1.2.0\nARCH=amd64\n' > "$D/VERSION"; printf '%s:v1.2.0\n%s-proxy:v1.2.0\n' "$APP" "$APP" > "$D/images/manifest.txt"
run S_TAG=v1.1.0 --
check "upgrade without config.env keeps the registry" ok
check "  new proxy version in .env" grep -qx "PROXY_IMAGE=reg.test:5000/ns/dfz-pass-proxy:v1.2.0" "$D/.env"
check "  new version in .env" grep -qx "APP_IMAGE=reg.test:5000/ns/dfz-pass:v1.2.0" "$D/.env"
check "  exactly one block" [ "$(grep -c '^APP_IMAGE=' "$D/.env")" = 1 ]

new; run S_TAG=v1.0.0 S_BACKUP=no -- --no-registry
check "failed backup stops the upgrade" refused
check "  and says what to do" said "backup password"
new; run S_TAG=v1.0.0 S_BACKUP=no -- --no-registry --no-backup
check "--no-backup upgrades, with a warning" said "No backup is made"
check "  started" started
new; run S_TAG=v1.0.0 S_RUNNING=false -- --no-registry
check "stopped application: no silent upgrade without a backup" refused
new; run S_VOLUME=1 -- --no-registry
check "data without a container: no silent upgrade either" refused
new; run S_VOLUME=1 -- --no-registry --no-backup
check "  --no-backup goes on" ok
new; run S_TAG=v1.1.0 S_ID=new S_BACKUP=no -- --no-registry
check "running it again on the same version needs no backup" ok
new; run S_TAG=v1.10.0 -- --no-registry
check "older bundle is refused (v1.10.0 > v1.1.0)" refused
new; run S_TAG=v1.10.0 -- --load-only
check "  but its images can be loaded, to go back" ok
new; run S_TAG=v1.0.0 S_CHECKER=1 -- --no-registry
check "the checker is upgraded with it when it is in use" called "compose --profile checks up"
new; run S_AFTER=old S_TAG=v1.0.0 -- --no-registry
check "running from another image is reported as a failure" [ "$RC" != 0 ]
new; run S_PROXY_DEAD=1 -- --no-registry
check "a proxy that does not answer is reported as a failure" [ "$RC" != 0 ]
check "  and named" said "HTTPS proxy does not answer"
new; run S_ARCH=aarch64 -- --no-registry
check "wrong architecture is refused" refused
new; run S_PUSH_FAILS=1 REGISTRY=reg.test/ns --
check "refused push starts nothing" refused
new; printf 'APP_IMAGE=other:1\n' > "$D/.env"; run -- --no-registry
check "own APP_IMAGE in .env is refused, not overwritten" refused
check "  .env untouched" [ "$(cat "$D/.env")" = "APP_IMAGE=other:1" ]
new; run -- --load-only
check "--load-only loads" called "load --input"
check "  and starts nothing" bash -c "[ ! -f '$D/calls.up' ]"
new; run S_TAG=v1.0.0 -- --status
check "--status changes nothing" bash -c "! grep -qE '^(load|push)| up ' '$D/calls'"

echo; echo "$((n-failed))/$n passed"
[ "$failed" = 0 ]
