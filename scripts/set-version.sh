#!/usr/bin/env bash
# Pins a DFZ Pass version in docker-compose.yml and adds it to CHANGELOG.md. Never goes backwards.
#   scripts/set-version.sh v1.2.3
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
new="${1:-}"
grep -qE '^v[0-9]+\.[0-9]+\.[0-9]+$' <<< "$new" || { echo "usage: $0 vX.Y.Z" >&2; exit 1; }
pins="$(grep -oE 'devopsfromzero/dfz-pass:v[0-9]+\.[0-9]+\.[0-9]+' docker-compose.yml | sed 's/.*://' | sort -u)"
[ "$(printf '%s\n' "$pins" | grep -c .)" = 1 ] || { echo "Expected one pinned version, found: ${pins:-none}" >&2; exit 1; }
grep -q '^<!-- new-entries-below -->$' CHANGELOG.md || { echo "CHANGELOG.md has lost its marker line" >&2; exit 1; }
if [ "$pins" = "$new" ]; then echo "Already at $new"; exit 0; fi
[ "$(printf '%s\n%s\n' "$pins" "$new" | sort -V | tail -n 1)" = "$new" ] || { echo "$new is older than the pinned $pins" >&2; exit 1; }
sed -i "s#devopsfromzero/dfz-pass:$pins#devopsfromzero/dfz-pass:$new#" docker-compose.yml
sed -i "s/^<!-- new-entries-below -->\$/&\n\n## $new\n\nReleased $(date -u +%F)./" CHANGELOG.md
echo "$pins -> $new"
