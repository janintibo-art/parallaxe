#!/usr/bin/env bash
# Installe Godot (éditeur Linux) et, si demandé, les modèles d'export utiles.
# Usage : bash ci/installer_godot.sh [editeur|windows|android]
set -euo pipefail
V="${GODOT_VERSION:-4.3}-${GODOT_REL:-stable}"
VT="${V/-/.}"
BASE1="https://github.com/godotengine/godot-builds/releases/download/$V"
BASE2="https://github.com/godotengine/godot/releases/download/$V"

telecharger() {
  curl -fsSL --retry 3 -o "$2" "$BASE1/$1" || curl -fsSL --retry 3 -o "$2" "$BASE2/$1"
}

telecharger "Godot_v${V}_linux.x86_64.zip" /tmp/godot.zip
rm -rf /tmp/godot && unzip -q -o /tmp/godot.zip -d /tmp/godot
sudo mv "/tmp/godot/Godot_v${V}_linux.x86_64" /usr/local/bin/godot
sudo chmod +x /usr/local/bin/godot
godot --version || true

MODE="${1:-editeur}"
if [ "$MODE" = "editeur" ]; then
  exit 0
fi

DEST="$HOME/.local/share/godot/export_templates/$VT"
mkdir -p "$DEST"
telecharger "Godot_v${V}_export_templates.tpz" /tmp/modeles.tpz
rm -rf /tmp/modeles
if [ "$MODE" = "windows" ]; then
  unzip -q -o /tmp/modeles.tpz "templates/version.txt" "templates/windows_*" -d /tmp/modeles
else
  unzip -q -o /tmp/modeles.tpz "templates/version.txt" "templates/android_*" -d /tmp/modeles
fi
mv /tmp/modeles/templates/* "$DEST/"
rm -f /tmp/modeles.tpz
ls -la "$DEST"
