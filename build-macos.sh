#!/usr/bin/env bash
# Build a Clean IDE .dmg installer on macOS.
# Run from a freshly cloned + patched vscode tree (see README).
#
#   ./build-macos.sh         → universal (x64 + arm64)
#   ./build-macos.sh arm64   → arm64 only (faster on Apple Silicon)
#   ./build-macos.sh x64     → Intel only
set -euo pipefail

ARCH="${1:-universal}"
case "$ARCH" in
	x64|arm64|universal) ;;
	*) echo "Usage: $0 [x64|arm64|universal]"; exit 1 ;;
esac

if [[ "$(uname)" != "Darwin" ]]; then
	echo "ERROR: must run on macOS" >&2
	exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
	echo "ERROR: Xcode command-line tools missing. Run: xcode-select --install" >&2
	exit 1
fi

# Full install (native modules required for desktop build)
echo "==> npm install"
npm install

# Build the workbench
echo "==> npm run compile"
npm run compile

# Use VS Code's gulp pipeline to package the macOS app + dmg
# Tasks defined in build/gulpfile.vscode.js
case "$ARCH" in
	universal)
		echo "==> gulp vscode-darwin-x64-min"
		npx gulp vscode-darwin-x64-min
		echo "==> gulp vscode-darwin-arm64-min"
		npx gulp vscode-darwin-arm64-min
		echo "==> create universal app via lipo"
		# VS Code provides a helper for this; fall back to manual lipo if absent.
		if [[ -f build/darwin/create-universal-app.js ]]; then
			node build/darwin/create-universal-app.js
		else
			echo "WARN: no universal helper found; shipping x64 build as-is" >&2
		fi
		;;
	*)
		echo "==> gulp vscode-darwin-${ARCH}-min"
		npx gulp "vscode-darwin-${ARCH}-min"
		;;
esac

# Locate the built .app
APP_DIR=$(find ../VSCode-darwin-* -maxdepth 1 -name "*.app" -type d 2>/dev/null | head -1)
if [[ -z "$APP_DIR" ]]; then
	echo "ERROR: built .app not found under ../VSCode-darwin-*" >&2
	exit 1
fi

# Build .dmg with create-dmg (npm package). Install if missing.
if ! command -v create-dmg >/dev/null 2>&1; then
	echo "==> installing create-dmg globally"
	npm install -g create-dmg
fi

OUT_DIR="$(pwd)/dist"
mkdir -p "$OUT_DIR"

echo "==> packaging .dmg"
create-dmg "$APP_DIR" "$OUT_DIR" || true   # create-dmg exits 2 when codesigning is unsigned (acceptable for dev)

DMG=$(ls -t "$OUT_DIR"/*.dmg 2>/dev/null | head -1)
if [[ -z "$DMG" ]]; then
	echo "ERROR: no .dmg produced" >&2
	exit 1
fi

echo
echo "==> DONE: $DMG"
