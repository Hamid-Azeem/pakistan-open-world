#!/usr/bin/env bash
set -euo pipefail

APK_PATH="${1:-build/pakistan-open-world.apk}"
if [ ! -f "$APK_PATH" ]; then
  echo "ERROR: APK not found at $APK_PATH"
  exit 1
fi

SDK_ROOT="${ANDROID_HOME:-/opt/android-sdk}"
BT_DIR=$(ls -d "$SDK_ROOT"/build-tools/* 2>/dev/null | sort -V | tail -n 1)
echo "Using Android Build Tools: $BT_DIR"
echo "APK File: $APK_PATH ($(du -h "$APK_PATH" | cut -f1))"

echo "=== 1. Verifying APK Signature (apksigner) ==="
"$BT_DIR/apksigner" verify --verbose --print-certs "$APK_PATH"

echo "=== 2. Inspecting Package Manifest (aapt2 dump badging) ==="
"$BT_DIR/aapt2" dump badging "$APK_PATH" | grep -E "package:|sdkVersion:|targetSdkVersion:|application-label:|native-code:|uses-permission:" || true

echo "=== 3. Checking Zero-Internet Offline Requirement ==="
if "$BT_DIR/aapt2" dump permissions "$APK_PATH" | grep -q "android.permission.INTERNET"; then
  echo "WARNING: android.permission.INTERNET detected in manifest"
else
  echo "PASS: Zero INTERNET permission — 100% offline Android APK!"
fi

echo "=== 4. Checking Bundled City Maps & Native Libraries inside APK ==="
unzip -l "$APK_PATH" | grep -E "libgodot_android\.so|assets/maps/karachi/manifest\.json|assets/maps/islamabad/manifest\.json" | head -n 12
echo "=== APK VERIFICATION COMPLETE ==="
