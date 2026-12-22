#!/bin/bash
# Build Rust + package release APKs serially for all (or selected) ArtCraft ports.
# Usage: scripts/rebuild-all.sh [--clean] [app ...]
#   --clean  delete each app's target/ and Gradle app/build/ after its APK is in dist/
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/android-env.sh"
REPO="$ARTCRAFT_REPO"

CLEAN=0
APPS=()
for arg in "$@"; do
  if [ "$arg" = "--clean" ]; then CLEAN=1; else APPS+=("$arg"); fi
done
[ "${#APPS[@]}" -gt 0 ] || APPS=(lightcraft photocraft effectcraft printcraft filmcraft)

rc_all=0
for app in "${APPS[@]}"; do
  echo "==================== $app ===================="
  if "$REPO/scripts/build-app.sh" "$app" && "$REPO/scripts/package-apk.sh" "$app"; then
    if [ "$CLEAN" -eq 1 ]; then
      rm -rf "$REPO/$app/target" "$REPO/$app/apps/$app-android/android/app/build"
      echo "-- cleaned build trees for $app"
    fi
  else
    echo "!! $app failed"
    rc_all=1
  fi
  echo
done

echo "==================== done (rc=$rc_all) ===================="
ls -lh "$REPO"/dist/*.apk 2>/dev/null || true
exit $rc_all
