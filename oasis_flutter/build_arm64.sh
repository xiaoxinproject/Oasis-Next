#!/usr/bin/env bash
set -euo pipefail

echo "=== Oasis-Next v2.2.0 (arm64-v8a) Build ==="
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build apk --release --target-platform android-arm64

SRC="build/app/outputs/flutter-apk/app-release.apk"
DST="build/app/outputs/flutter-apk/Oasis-Next_v2.2.0_arm64-v8a-release.apk"
cp "$SRC" "$DST"
ls -lh "$DST"
sha256sum "$DST"
