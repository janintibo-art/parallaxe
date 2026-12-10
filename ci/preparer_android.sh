#!/usr/bin/env bash
# Prépare la compilation Gradle : SDK Android, réglages de l'éditeur, modèle de build.
set -euo pipefail
VT="${GODOT_VERSION:-4.3}.${GODOT_REL:-stable}"
SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-/usr/local/lib/android/sdk}}"
SDKM="$SDK/cmdline-tools/latest/bin/sdkmanager"
yes | "$SDKM" --licenses > /dev/null || true
"$SDKM" --install "platform-tools" "build-tools;34.0.0" "platforms;android-34" "cmake;3.10.2.4988404" "ndk;23.2.8568313" > /dev/null

mkdir -p "$HOME/.config/godot"
for f in editor_settings-4.tres "editor_settings-${GODOT_VERSION:-4.3}.tres"; do
  cat > "$HOME/.config/godot/$f" <<RES
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$SDK"
export/android/java_sdk_path = "$JAVA_HOME"
RES
done

rm -rf android
mkdir -p android/build
unzip -q -o "$HOME/.local/share/godot/export_templates/$VT/android_source.zip" -d android/build
printf '%s' "$VT" > android/.build_version
touch android/build/.gdignore
chmod +x android/build/gradlew
ls android android/build
