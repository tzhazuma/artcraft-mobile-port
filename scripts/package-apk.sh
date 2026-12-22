#!/bin/bash
# Package an already-built (or existing jniLibs) ArtCraft Android crate into a release APK
# and copy it to dist/<Display>-<versionName>-android-arm64.apk.
#
# Usage: scripts/package-apk.sh <app>

set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/android-env.sh"

APP="${1:?usage: package-apk.sh <app>   e.g. filmcraft}"
REPO="$ARTCRAFT_REPO"
PKG="$APP-android"
GRADLE_DIR="$REPO/$APP/apps/$PKG/android"

case "$APP" in
  filmcraft) DISPLAY_NAME=FilmCraft ;;
  lightcraft) DISPLAY_NAME=LightCraft ;;
  photocraft) DISPLAY_NAME=PhotoCraft ;;
  effectcraft) DISPLAY_NAME=EffectCraft ;;
  printcraft) DISPLAY_NAME=PrintCraft ;;
  *) echo "unknown app: $APP" >&2; exit 2 ;;
esac

[ -f "$GRADLE_DIR/build.gradle" ] || { echo "FAIL: no Gradle project at $GRADLE_DIR (run prepare-upstream.sh first)"; exit 2; }
[ -f "$GRADLE_DIR/../jniLibs/arm64-v8a/libmain.so" ] || {
  echo "FAIL: missing jniLibs/arm64-v8a/libmain.so — run scripts/build-app.sh $APP first"
  exit 2
}

find_gradle() {
  if [ -x "$REPO/tools/gradle-9.3.1/bin/gradle" ]; then
    echo "$REPO/tools/gradle-9.3.1/bin/gradle"; return 0
  fi
  local g
  for g in "$HOME"/.gradle/wrapper/dists/gradle-9.3.1-bin/*/gradle-9.3.1/bin/gradle; do
    if [ -x "$g" ]; then echo "$g"; return 0; fi
  done
  return 1
}

if ! GRADLE_BIN="$(find_gradle)"; then
  echo "== Gradle 9.3.1 not found; downloading into $REPO/tools/gradle-9.3.1"
  mkdir -p "$REPO/tools"
  ZIP="$REPO/tools/gradle-9.3.1-bin.zip"
  curl -fL --retry 3 -o "$ZIP" https://services.gradle.org/distributions/gradle-9.3.1-bin.zip \
    || curl -fL --noproxy '*' --retry 3 -o "$ZIP" https://services.gradle.org/distributions/gradle-9.3.1-bin.zip
  unzip -q -o "$ZIP" -d "$REPO/tools"
  rm -f "$ZIP"
  GRADLE_BIN="$(find_gradle)"
fi
echo "== gradle: $GRADLE_BIN"

( cd "$GRADLE_DIR" && "$REPO/scripts/build-lock.sh" "$GRADLE_BIN" assembleRelease \
    --no-daemon -Dhttp.nonProxyHosts='*' -Dhttps.nonProxyHosts='*' )

APK="$GRADLE_DIR/app/build/outputs/apk/release/app-release.apk"
[ -f "$APK" ] || { echo "FAIL: Gradle succeeded but $APK missing"; exit 1; }

VER="$(awk -F'"' '/versionName/{print $2; exit}' "$GRADLE_DIR/app/build.gradle")"
mkdir -p "$REPO/dist"
DEST="$REPO/dist/$DISPLAY_NAME-$VER-android-arm64.apk"
cp -f "$APK" "$DEST"

LEAK="$(unzip -p "$DEST" lib/arm64-v8a/libmain.so | strings | grep -c '/Users/' || true)"
echo "-- published $DEST ($(artcraft_file_size "$DEST") B, versionName $VER, /Users/ strings in libmain.so: $LEAK)"
if [ "$LEAK" -ne 0 ]; then
  echo "FAIL: builder paths leaked into libmain.so; rebuild via scripts/build-app.sh" >&2
  exit 1
fi
