#!/usr/bin/env bash
# Rebases the port patches onto a newer upstream ref and regenerates patches/.
# Leaves the tree untouched if the patches don't apply: only a successful rebase
# rewrites UPSTREAM_COMMIT and patches/.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
REF=${1:-${UPSTREAM_REF:-dev}}
UPSTREAM=${UPSTREAM_REPO:-https://github.com/anomalyco/opencode-mobile.git}
WORK=${WORK_DIR:-"$ROOT/.work"}
TREE="$WORK/upstream-rebase"
CURRENT=$(tr -d '[:space:]' < "$ROOT/UPSTREAM_COMMIT")

# Cheap check first: no clone when upstream hasn't moved.
REMOTE=$(git ls-remote "$UPSTREAM" "$REF" | awk 'NR==1{print $1}')
if [ -n "$REMOTE" ] && [ "$REMOTE" = "$CURRENT" ]; then
  echo "Upstream already at $CURRENT"
  exit 0
fi

rm -rf "$TREE"
mkdir -p "$WORK"
echo "Fetching $UPSTREAM $REF"
git clone --filter=blob:none "$UPSTREAM" "$TREE"
git -C "$TREE" checkout --detach "$REF"

NEW=$(git -C "$TREE" rev-parse HEAD)
if [ "$NEW" = "$CURRENT" ]; then
  echo "Upstream already at $NEW"
  exit 0
fi

git -C "$TREE" config user.name "OpenCode Android 11 port"
git -C "$TREE" config user.email "port@opencode.local"
echo "Rebasing port from $CURRENT onto $NEW"
git -C "$TREE" am --3way "$ROOT"/patches/*.patch

NEXT=$(mktemp -d)
git -C "$TREE" format-patch "$NEW"..HEAD --no-signature -o "$NEXT" > /dev/null
rm -f "$ROOT"/patches/*.patch
mv "$NEXT"/*.patch "$ROOT/patches/"
rmdir "$NEXT"
echo "$NEW" > "$ROOT/UPSTREAM_COMMIT"
echo "Upstream refreshed to $NEW"
