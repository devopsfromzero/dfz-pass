#!/usr/bin/env bash
# For maintainers: compares this repository's stack with the one the image is developed and tested with.
#   scripts/compare-stack.sh <directory with the other docker-compose.yml and docker/caddy/>
# Comments do not count. The only allowed difference is where the application image comes from.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
other="${1:?usage: $0 <directory>}"
resolved () {
  # Variables stay unresolved, so a changed default shows as well.
  (cd "$1" && docker compose --env-file /dev/null -f docker-compose.yml --profile '*' config --no-interpolate --no-path-resolution --format json) |
    jq -S 'del(.services[].build) | (.services.app, .services.checker).image |= sub(":-[^}]*"; ":-APPLICATION")'
}
code () { sed -E 's/^[[:space:]]+//; /^#($|[^!])/d; /^$/d' "$1"; }
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
resolved "$other" > "$tmp/theirs"; resolved . > "$tmp/ours"
grep -q APPLICATION "$tmp/ours" || { echo "nothing was compared" >&2; exit 2; }
rc=0
diff -u --label theirs --label ours "$tmp/theirs" "$tmp/ours" || rc=1
for f in $( (cd "$other/docker/caddy" && ls; cd "$OLDPWD/docker/caddy" 2>/dev/null && ls) | sort -u); do
  if [ ! -f "$other/docker/caddy/$f" ] || [ ! -f "docker/caddy/$f" ]; then echo "only on one side: docker/caddy/$f"; rc=1; continue; fi
  code "$other/docker/caddy/$f" > "$tmp/a"; code "docker/caddy/$f" > "$tmp/b"
  diff -u --label "theirs/$f" --label "ours/$f" "$tmp/a" "$tmp/b" || rc=1
done
[ "$rc" = 0 ] && echo "Same stack."
exit "$rc"
