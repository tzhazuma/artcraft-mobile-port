#!/bin/bash
# Build one ArtCraft Android port's Rust library. Usage: build-app.sh <app>
#   build-app.sh lightcraft   -> apps/lightcraft-android/jniLibs/arm64-v8a/libmain.so
# Run scripts/package-apk.sh <app> afterwards to produce dist/*.apk.

set -uo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/android-env.sh"

APP="${1:?usage: build-app.sh <app>   e.g. lightcraft}"
REPO="$ARTCRAFT_REPO"
CLONE="$REPO/$APP"
PKG="$APP-android"

"$REPO/scripts/prepare-upstream.sh" "$APP" || exit 2

export PATH="$HOME/.cargo/bin:$JAVA_HOME/bin:$PATH"
export RUSTFLAGS="--remap-path-prefix=$HOME=/build --remap-path-prefix=$CLONE=/src"

# Profile choice: apps whose [profile.release] sets debug use their own [profile.dist]
# (e.g. lightcraft release .so would be ~234 MB vs ~36 MB with dist).
PROFILE_FLAG="--release"
RELEASE_BLOCK="$(awk '/^\[profile\.release\]/{f=1;next} f&&/^\[/{f=0} f' "$CLONE/Cargo.toml")"
if printf '%s' "$RELEASE_BLOCK" | grep -qE '^[[:space:]]*debug[[:space:]]*=' \
   && grep -q '^\[profile\.dist\]' "$CLONE/Cargo.toml"; then
  PROFILE_FLAG="--profile dist"
fi
echo "== profile: $PROFILE_FLAG"

LOG="/tmp/build-$APP.log"
echo "== building $PKG (log: $LOG)"

set -e
INNER="$(mktemp -t "artcraft-inner-$$")"
[ -n "$INNER" ] && [ -f "$INNER" ] || { echo "FAIL: could not create temp build script"; exit 2; }
{
  echo '#!/bin/bash'
  echo 'set -euo pipefail'
  printf 'cd %q\n' "$CLONE"
  printf 'export ANDROID_HOME=%q ANDROID_SDK_ROOT=%q ANDROID_NDK_HOME=%q\n' "$ANDROID_HOME" "$ANDROID_HOME" "$ANDROID_NDK_HOME"
  printf 'export JAVA_HOME=%q\n' "$JAVA_HOME"
  printf 'export PATH=%q\n' "$PATH"
  printf 'export RUSTFLAGS=%q\n' "$RUSTFLAGS"
  echo 'echo "[inner] cargo: $(command -v cargo)"'
  echo 'echo "[inner] RUSTFLAGS: $RUSTFLAGS"'
  # `--platform 31` (not cargo-ndk's short `-p`) matches minSdk 31; AAudio needs API 26+.
  printf 'exec cargo +stable ndk -t arm64-v8a --platform 31 -o %q build %s -p %q\n' "apps/$PKG/jniLibs" "$PROFILE_FLAG" "$PKG"
} > "$INNER"
chmod +x "$INNER"

set +e
"$REPO/scripts/build-lock.sh" "$INNER" > "$LOG" 2>&1
rc=$?
rm -f "$INNER"

echo "== cargo exit code: $rc"
if [ "$rc" -ne 0 ]; then
  echo "== errors =="
  grep -E '^error' -A6 "$LOG" | head -40
fi
echo "== artifact =="
SO="$CLONE/apps/$PKG/jniLibs/arm64-v8a/libmain.so"
if [ -f "$SO" ]; then ls -la "$SO"; else echo "(no libmain.so produced)"; fi
exit $rc
