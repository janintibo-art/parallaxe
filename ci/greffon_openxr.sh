#!/usr/bin/env bash
# Récupère le greffon « Godot OpenXR Vendors » (chargeur OpenXR Meta pour Quest)
# dans sa dernière version 3.0.x, compatible Godot 4.3, et l'active.
set -uo pipefail
TAG=$(gh release list -R GodotVR/godot_openxr_vendors --limit 100 --json tagName --jq '.[].tagName' | grep -E '^v?3\.0\.[0-9]+$' | sort -V | tail -n 1)
if [ -z "$TAG" ]; then
  echo "::warning::Greffon OpenXR Vendors 3.0.x introuvable"
  exit 0
fi
echo "Greffon OpenXR Vendors : $TAG"
rm -rf /tmp/vendors && mkdir -p /tmp/vendors/x
if ! gh release download "$TAG" -R GodotVR/godot_openxr_vendors -p "*.zip" -D /tmp/vendors; then
  echo "::warning::Téléchargement du greffon impossible"
  exit 0
fi
for z in /tmp/vendors/*.zip; do
  unzip -q -o "$z" -d /tmp/vendors/x || true
done
SRC=$(find /tmp/vendors/x -type d -name godotopenxrvendors -path '*addons*' | head -n 1)
if [ -z "$SRC" ]; then
  echo "::warning::Dossier addons/godotopenxrvendors absent de l'archive"
  exit 0
fi
mkdir -p addons
rm -rf addons/godotopenxrvendors
cp -r "$SRC" addons/godotopenxrvendors
if [ -f addons/godotopenxrvendors/plugin.cfg ]; then
  printf '\n[editor_plugins]\n\nenabled=PackedStringArray("res://addons/godotopenxrvendors/plugin.cfg")\n' >> project.godot
fi
ls -la addons/godotopenxrvendors
