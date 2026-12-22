#!/bin/bash
# Fetch the pinned upstream ArtCraft sources and apply the port's upstream-tree patches.
# Idempotent: safe to re-run before every build.
#
# Usage: scripts/prepare-upstream.sh [filmcraft lightcraft photocraft effectcraft printcraft]
#
# Env overrides (optional):
#   ARTCRAFT_REPO               outer repo root (default: parent of scripts/)
#   ARTCRAFT_WORKSPACE          where the 5 upstream clones live (default: $ARTCRAFT_REPO)
#   ARTCRAFT_UPSTREAM_BASE_URL  default https://github.com/storytold (used for clone/fetch)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${ARTCRAFT_REPO:-$(cd "$SCRIPT_DIR/.." && pwd)}"
WORKSPACE="${ARTCRAFT_WORKSPACE:-$REPO}"
BASE_URL="${ARTCRAFT_UPSTREAM_BASE_URL:-https://github.com/storytold}"

ALL_APPS="filmcraft lightcraft photocraft effectcraft printcraft"
APPS="${*:-$ALL_APPS}"

pinned_commit() {
  case "$1" in
    filmcraft)  echo da691ce78ab120149e14e89d9be75a0a8a2db9b2 ;;
    lightcraft) echo 23f54803e617ef4aa45b6fec23fc467ef4c2449d ;;
    photocraft) echo 1c3db2e5c35a4f8c544011e57c8026ccb9741926 ;;
    effectcraft) echo eb5108786b90bf994a6abe4e6c0b2614c6aeaa29 ;;
    printcraft) echo c894928e6fdfd3861795e43b1446c6cfc23cc9ab ;;
    *) echo "unknown app: $1" >&2; return 2 ;;
  esac
}

apply_patch_once() {
  local clone="$1" patch="$2"
  if git -C "$clone" apply --check --reverse "$patch" >/dev/null 2>&1; then
    echo "   already applied: $(basename "$patch")"
  elif git -C "$clone" apply --check "$patch"; then
    git -C "$clone" apply "$patch"
    echo "   applied: $(basename "$patch")"
  else
    echo "FAIL: $(basename "$patch") neither clean-apply nor already-applied on $clone" >&2
    exit 1
  fi
}

for app in $APPS; do
  sha="$(pinned_commit "$app")" || exit 2
  clone="$WORKSPACE/$app"
  echo "== $app -> $sha"

  if [ ! -d "$clone/.git" ]; then
    echo "   cloning https://github.com/storytold/$app (pinned fetch)"
    mkdir -p "$clone"
    git -C "$clone" init -q
    git -C "$clone" remote add origin "$BASE_URL/$app.git"
    git -C "$clone" fetch --depth 1 origin "$sha"
    git -C "$clone" checkout -q --detach FETCH_HEAD
  fi

  head_sha="$(git -C "$clone" rev-parse HEAD 2>/dev/null || true)"
  if [ "$head_sha" != "$sha" ]; then
    if [ "${ARTCRAFT_ALLOW_CHECKOUT:-0}" = "1" ] && [ -z "$(git -C "$clone" status --porcelain --untracked-files=no)" ]; then
      git -C "$clone" fetch --depth 1 "$BASE_URL/$app.git" "$sha" 2>/dev/null \
        || git -C "$clone" fetch --depth 1 origin "$sha"
      git -C "$clone" checkout -q --detach FETCH_HEAD
      head_sha="$(git -C "$clone" rev-parse HEAD)"
    else
      echo "FAIL: $clone HEAD is $head_sha, expected pinned $sha." >&2
      echo "      Move that clone aside and re-run, or set ARTCRAFT_ALLOW_CHECKOUT=1 on a clean clone." >&2
      exit 1
    fi
  fi

  case "$app" in
    filmcraft)
      cp "$REPO/patches/platform-mediacodec/Cargo.toml" "$clone/crates/platform/Cargo.toml"
      cp "$REPO/patches/platform-mediacodec/src/lib.rs" "$clone/crates/platform/src/lib.rs"
      cp "$REPO/patches/platform-mediacodec/src/mediacodec.rs" "$clone/crates/platform/src/mediacodec.rs"
      echo "   platform MediaCodec files installed"
      ;;
    printcraft)
      apply_patch_once "$clone" "$REPO/patches/printcraft-android/upstream/ui-egui.patch"
      apply_patch_once "$clone" "$REPO/patches/printcraft-android/upstream/ocr.patch"
      cp "$REPO/patches/printcraft-android/upstream/crates/ui-egui/src/fd.rs" "$clone/crates/ui-egui/src/fd.rs"
      ;;
  esac

  mkdir -p "$clone/apps/$app-android"
  rsync -a --exclude jniLibs "$REPO/patches/$app-android/" "$clone/apps/$app-android/"
  [ -f "$clone/apps/$app-android/Cargo.toml" ] || { echo "FAIL: mirror failed for $app" >&2; exit 1; }
  jcount="$(find "$clone/apps/$app-android/android/app/src/main/java" -name '*.java' 2>/dev/null | wc -l | tr -d ' ')"
  [ "$jcount" -ge 2 ] || { echo "FAIL: Java bridge files missing for $app (got $jcount)" >&2; exit 1; }
  echo "   mirrored apps/$app-android ($jcount Java bridge files)"
done
