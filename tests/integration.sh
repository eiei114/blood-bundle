#!/usr/bin/env bash
# End-to-end checks for blood-bundle using real Blood example apps.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

BLOOD_BIN="${BLOOD:-blood}"
if ! command -v "$BLOOD_BIN" >/dev/null 2>&1 && [ ! -x "$BLOOD_BIN" ]; then
  echo "integration: Blood compiler not found: $BLOOD_BIN" >&2
  exit 1
fi
if [ ! -x "$BLOOD_BIN" ]; then
  BLOOD_BIN="$(command -v "$BLOOD_BIN")"
fi

TMP="$(mktemp -d "${TMPDIR:-/tmp}/blood-bundle-it.XXXXXX")"
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

echo "== blood-bundle integration ($(uname -s) $(uname -m)) =="
"$BLOOD_BIN" pkg fetch >/dev/null
"$BLOOD_BIN" build --release blood_bundle.main -o "$TMP/blood-bundle" >/dev/null
BIN="$TMP/blood-bundle"
export BLOOD="$BLOOD_BIN"

"$BIN" version
"$BIN" doctor --json >"$TMP/doctor.json"
grep -q '"os":"' "$TMP/doctor.json"

# 1. Bundle the hello example for the host and run it from inside the bundle.
HOST_OUT="$TMP/host"
if [ "$(uname -s)" = "Darwin" ]; then
  "$BIN" build --config examples/hello/bundle.toml --out "$HOST_OUT" --format app,zip --sign adhoc >/dev/null
  "$BIN" verify "$HOST_OUT/Hello.app" >/dev/null
  "$BIN" verify "$HOST_OUT/Hello-0.1.0-macos-arm64.zip" >/dev/null
  OUT="$("$HOST_OUT/Hello.app/Contents/MacOS/hello")"
  echo "$OUT" | grep -q "hello from the bundle"
  if [ "${BB_SKIP_DMG:-0}" != "1" ]; then
    "$BIN" build --config examples/hello/bundle.toml --out "$HOST_OUT" --format dmg --sign adhoc >/dev/null
    "$BIN" verify "$HOST_OUT/Hello-0.1.0-macos-arm64.dmg" >/dev/null
  fi
else
  "$BIN" build --config examples/hello/bundle.toml --out "$HOST_OUT" --format dir,tar,deb >/dev/null
  "$BIN" verify "$HOST_OUT/Hello-0.1.0-linux-x64.AppDir" >/dev/null
  "$BIN" verify "$HOST_OUT/Hello-0.1.0-linux-x64.tar.gz" >/dev/null
  "$BIN" verify "$HOST_OUT/hello_0.1.0_amd64.deb" >/dev/null
  OUT="$("$HOST_OUT/Hello-0.1.0-linux-x64.AppDir/AppRun")"
  echo "$OUT" | grep -q "hello from the bundle"
fi

# 2. Build a real Blood binary once, then exercise the other target layouts.
(cd examples/hello && "$BLOOD_BIN" build --release hello.main -o "$TMP/hello-bin" >/dev/null)

LINUX_OUT="$TMP/linux"
"$BIN" build --config examples/hello/bundle.toml --target linux-x64 --binary "$TMP/hello-bin" --out "$LINUX_OUT" --format dir,tar,deb >/dev/null
"$BIN" verify "$LINUX_OUT/Hello-0.1.0-linux-x64.AppDir" >/dev/null
"$BIN" verify "$LINUX_OUT/Hello-0.1.0-linux-x64.tar.gz" >/dev/null
"$BIN" verify "$LINUX_OUT/hello_0.1.0_amd64.deb" >/dev/null
grep -q "Exec=hello" "$LINUX_OUT/Hello-0.1.0-linux-x64.AppDir/com.example.hello.desktop"
grep -q "HERE=" "$LINUX_OUT/Hello-0.1.0-linux-x64.AppDir/AppRun"
if command -v appimagetool >/dev/null 2>&1; then
  "$BIN" build --config examples/hello/bundle.toml --target linux-x64 --binary "$TMP/hello-bin" --out "$LINUX_OUT" --format appimage >/dev/null
  "$BIN" verify "$LINUX_OUT/Hello-0.1.0-linux-x64.AppImage" >/dev/null
fi

WIN_OUT="$TMP/windows"
"$BIN" build --config examples/hello/bundle.toml --target windows-x64 --binary "$TMP/hello-bin" --out "$WIN_OUT" --format dir,zip,iss >/dev/null
"$BIN" verify "$WIN_OUT/Hello-0.1.0-windows-x64" >/dev/null
"$BIN" verify "$WIN_OUT/Hello-0.1.0-windows-x64.zip" >/dev/null
grep -q "\[Setup\]" "$WIN_OUT/Hello-0.1.0-windows-x64.iss"
test -f "$WIN_OUT/Hello-0.1.0-windows-x64/app.ico"

# 3. init creates a config from package.blood.
INIT_DIR="$TMP/init-demo"
mkdir -p "$INIT_DIR"
cp examples/hello/package.blood "$INIT_DIR/package.blood"
"$BIN" init "$INIT_DIR" >/dev/null
test -f "$INIT_DIR/bundle.toml"
grep -q 'id = "com.example.hello"' "$INIT_DIR/bundle.toml"
"$BIN" config --json "$INIT_DIR/bundle.toml" >/dev/null

echo "integration: ok"
