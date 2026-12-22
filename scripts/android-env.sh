#!/bin/bash
# Shared environment for ArtCraft Android build scripts. Source this file; do not execute it.
# Respects pre-set ANDROID_HOME / ANDROID_SDK_ROOT / ANDROID_NDK_HOME / JAVA_HOME.

_ENV_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARTCRAFT_REPO="${ARTCRAFT_REPO:-$(cd "$_ENV_DIR/.." && pwd)}"

export ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$ANDROID_HOME}"

if [ -z "${ANDROID_NDK_HOME:-}" ] || [ ! -d "${ANDROID_NDK_HOME:-}" ]; then
  if [ -d "$ANDROID_HOME/ndk/28.2.13676358" ]; then
    ANDROID_NDK_HOME="$ANDROID_HOME/ndk/28.2.13676358"
  else
    ANDROID_NDK_HOME="$(ls -d "$ANDROID_HOME"/ndk/* 2>/dev/null | sort -V | tail -1 || true)"
  fi
fi
export ANDROID_NDK_HOME

if [ -z "${JAVA_HOME:-}" ] || [ ! -x "${JAVA_HOME:-}/bin/javac" ]; then
  JAVA_HOME=""
  for _c in /opt/homebrew/opt/openjdk@21 /usr/local/opt/openjdk@21; do
    if [ -x "$_c/bin/javac" ]; then JAVA_HOME="$_c"; break; fi
  done
  if [ -z "$JAVA_HOME" ] && [ -x /usr/libexec/java_home ]; then
    JAVA_HOME="$(/usr/libexec/java_home -V 2>&1 | awk '/ 21\./{print $NF; exit}')"
  fi
fi
export JAVA_HOME

export PATH="$HOME/.cargo/bin${JAVA_HOME:+:$JAVA_HOME/bin}:$ANDROID_HOME/platform-tools:$ANDROID_HOME/build-tools/36.0.0:$PATH"

artcraft_file_size() {
  stat -f%z "$1" 2>/dev/null || stat -c%s "$1"
}
