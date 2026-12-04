#!/bin/bash
# 📱 Construit l'apk Android signé avec la clé de Realms Versus (mot de passe lu dans un fichier
# hors du projet, jamais écrit dans export_presets.cfg). Depuis le dossier du projet :
#   bash outils/exporter_android.sh
cd "$(dirname "$0")/.." || exit 1
G="/c/Users/Essaf/OneDrive/Bureau/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
CLES="C:/Users/Essaf/AppData/Local/CuberraPublication/android"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$CLES/realms-versus-release.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="realmsversus"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$CLES/realms-versus-mot-de-passe.txt")"
mkdir -p docs/telechargements
"$G" --headless --path . --export-release "Android" docs/telechargements/RealmsVersus.apk
code=$?
ls -la docs/telechargements/RealmsVersus.apk 2>/dev/null
exit $code
