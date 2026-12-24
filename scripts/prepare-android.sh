#!/usr/bin/env bash
set -euo pipefail

# Install Capacitor tooling only for Android packaging without polluting the web repo lockfile
if [ ! -d node_modules/@capacitor/cli ] || [ ! -d node_modules/@capacitor/android ]; then
  npm install --legacy-peer-deps --no-save --no-audit --no-fund @capacitor/core@^7 @capacitor/cli@^7 @capacitor/android@^7
fi

if [ ! -d dist ]; then
  npm run build
fi

if [ ! -d android ]; then
  npx cap add android
fi

npx cap sync android

# Configure landscape orientation lock and dark background in AndroidManifest.xml
MANIFEST="android/app/src/main/AndroidManifest.xml"
if [ -f "$MANIFEST" ]; then
  python3 - "$MANIFEST" <<'PY'
import sys, re
path = sys.argv[1]
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()
if 'android:screenOrientation=' not in text:
    text = re.sub(
        r'(<activity[^>]*android:name="\.MainActivity")',
        r'\1\n            android:screenOrientation="sensorLandscape"',
        text,
        count=1,
    )
with open(path, 'w', encoding='utf-8') as f:
    f.write(text)
PY
fi

# Restrict native ABI packaging to ARM64 (arm64-v8a) for compact, optimized APK builds
GRADLE_APP="android/app/build.gradle"
if [ -f "$GRADLE_APP" ]; then
  python3 - "$GRADLE_APP" <<'PY'
import sys, re
path = sys.argv[1]
with open(path, 'r', encoding='utf-8') as f:
    text = f.read()
if 'abiFilters' not in text:
    text = re.sub(
        r'(defaultConfig\s*\{)',
        r'\1\n        ndk {\n            abiFilters "arm64-v8a"\n        }',
        text,
        count=1,
    )
with open(path, 'w', encoding='utf-8') as f:
    f.write(text)
PY
fi

echo "Android ARM64 project prepared in ./android"
