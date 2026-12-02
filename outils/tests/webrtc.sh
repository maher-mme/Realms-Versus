#!/bin/bash
# 🧪 Test du jeu en ligne « par Internet » (WebRTC) : l'hôte (sans fenêtre) puis l'invité (avec
# fenêtre, pour la capture), tous les deux sur cette machine ; les deux textes passent par des
# fichiers du scratchpad. Depuis le dossier du projet :
#   bash outils/tests/webrtc.sh
cd "$(dirname "$0")/../.." || exit 1
G="/c/Users/Essaf/OneDrive/Bureau/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
SORTIE="${SORTIE:-$TEMP}"
ROLE=hote timeout 200 "$G" --headless --path . --script res://outils/tests/verif_webrtc.gd > "$SORTIE/webrtc_hote.txt" 2>&1 &
sleep 4
ROLE=invite timeout 200 "$G" --path . --resolution 1280x720 --script res://outils/tests/verif_webrtc.gd > "$SORTIE/webrtc_invite.txt" 2>&1
wait
echo "=== hôte ==="
grep -a "OK \|RATE\|rate(s)\|SCRIPT ERROR\|\[hote\]" "$SORTIE/webrtc_hote.txt" | grep -v "RID\|leaked\|ObjectDB\|resources still"
echo "=== invité ==="
grep -a "OK \|RATE\|rate(s)\|SCRIPT ERROR\|\[invite\]" "$SORTIE/webrtc_invite.txt" | grep -v "RID\|leaked\|ObjectDB\|resources still"
