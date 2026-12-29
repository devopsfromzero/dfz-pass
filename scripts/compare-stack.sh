#!/usr/bin/env bash
# For maintainers: compares this repository's stack with the one the image is developed and tested with.
#   scripts/compare-stack.sh <directory with the other docker-compose.yml>
# Comments do not count. The only allowed difference is where the images come from.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
other="${1:?usage: $0 <directory>}"
resolved () {
  # Variables stay unresolved, so a changed default shows as well.
  (cd "$1" && docker compose --env-file /dev/null -f docker-compose.yml --profile '*' config --no-interpolate --no-path-resolution --format json) |
    jq -S 'del(.services[].build) | .services[].image |= sub(":-[^}]*"; ":-IMAGE")'
}
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
resolved "$other" > "$tmp/theirs"; resolved . > "$tmp/ours"
grep -q IMAGE "$tmp/ours" || { echo "nothing was compared" >&2; exit 2; }
rc=0
diff -u --label theirs --label ours "$tmp/theirs" "$tmp/ours" || rc=1
[ "$rc" = 0 ] && echo "Same stack."
exit "$rc"
