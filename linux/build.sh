#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LINUX_DIR="$ROOT_DIR/linux"
DIST_DIR="$ROOT_DIR/dist"

for cmd in zip python3 sha256sum; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "Error: required tool '$cmd' not found" >&2; exit 1; }
done

VERSION="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["KPlugin"]["Version"])' "$LINUX_DIR/metadata.json")"
PKG_NAME="obs-recording-panel-v${VERSION}.plasmoid"
OUT_PATH="$DIST_DIR/$PKG_NAME"

if [[ "${1:-}" != "--skip-tests" ]] && command -v node >/dev/null 2>&1; then
  node "$LINUX_DIR/tests/check.js"
fi

rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

STAGE_DIR="$(mktemp -d)"
trap 'rm -rf "$STAGE_DIR"' EXIT

cp -r "$LINUX_DIR/metadata.json" "$LINUX_DIR/contents" "$STAGE_DIR/"
cp "$ROOT_DIR/LICENSE" "$ROOT_DIR/README.md" "$STAGE_DIR/"

# Pack deterministically from staging dir so the archive root contains metadata.json
(
  cd "$STAGE_DIR"
  find . -type f | sort | zip -q -X -@ "$OUT_PATH"
)

(
  cd "$DIST_DIR"
  sha256sum "$PKG_NAME" > SHA256SUMS.txt
)

echo "Built: $OUT_PATH"
cat "$DIST_DIR/SHA256SUMS.txt"

if [[ "${1:-}" == "--install" ]]; then
  kpackagetool6 --type Plasma/Applet --install "$OUT_PATH"
elif [[ "${1:-}" == "--upgrade" ]]; then
  kpackagetool6 --type Plasma/Applet --upgrade "$OUT_PATH"
fi
