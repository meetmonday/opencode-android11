#!/usr/bin/env bash
# Rebuilds a patched OpenCode Mobile tree from upstream + patches/.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=${WORK_DIR:-"$ROOT/.work"}
UPSTREAM=${UPSTREAM_REPO:-https://github.com/anomalyco/opencode-mobile.git}
COMMIT=$(tr -d '[:space:]' < "$ROOT/UPSTREAM_COMMIT")
TREE="$WORK/opencode-mobile"

if ! compgen -G "$ROOT/patches/*.patch" > /dev/null; then
  echo "No patches in $ROOT/patches" >&2
  exit 1
fi

rm -rf "$TREE"
mkdir -p "$WORK"
echo "Cloning $UPSTREAM at $COMMIT"
git clone --filter=blob:none --no-checkout "$UPSTREAM" "$TREE"
git -C "$TREE" checkout "$COMMIT"

git -C "$TREE" config user.name "OpenCode Android 11 port"
git -C "$TREE" config user.email "port@opencode.local"
echo "Applying patches"
git -C "$TREE" am --3way "$ROOT"/patches/*.patch

echo "Patched tree: $TREE"
echo "Build: cd $TREE/android && ./gradlew :app:assembleDebug"
