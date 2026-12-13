#!/bin/bash
# 📱 Construit l'apk Android signé avec la clé de Realms Versus (mot de passe lu dans un fichier
# hors du projet, jamais écrit dans export_presets.cfg). Depuis le dossier du projet :
#   bash outils/exporter_android.sh
cd "$(dirname "$0")/.." || exit 1
G="/c/Users/Essaf/OneDrive/Bureau/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
CLES="C:/Users/Essaf/AppData/Local/CuberraPublication/android"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$CLES/realms-versus-release.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="realmsversus"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="$(cat "$CLES/realms-versus-mot-de-passe.txt")"
mkdir -p docs/telechargements
# 📦 Export hors de OneDrive : la synchronisation verrouillait l'apk pendant que apksigner
# le renommait (« utilisé par un autre processus ») et l'apk publié n'était pas signé
TMP="C:/Users/Essaf/AppData/Local/CuberraPublication/export_tmp"
mkdir -p "$TMP"
"$G" --headless --path . --export-release "Android" "$TMP/RealmsVersus.apk"
code=$?
# 🌍 Une bibliothèque absente du projet part VIDE dans l'apk sans faire échouer l'export :
# jusqu'à la 1.34, le jeu en ligne ne pouvait pas marcher sur Android à cause de ça
if [ $code -eq 0 ] && unzip -l "$TMP/RealmsVersus.apk" | grep -qE "^ +0 .*\.so$"; then
	echo "❌ bibliothèque vide dans l'apk : voir addons/webrtc_native/lib"
	code=3
fi
if [ $code -eq 0 ] && unzip -l "$TMP/RealmsVersus.apk" | grep -q "META-INF/"; then
	cp -f "$TMP/RealmsVersus.apk" docs/telechargements/RealmsVersus.apk
	ls -la docs/telechargements/RealmsVersus.apk
else
	echo "❌ apk non signé ou export raté (code $code) : rien copié"
	[ $code -eq 0 ] && code=2
fi
exit $code
