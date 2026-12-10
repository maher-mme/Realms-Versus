#!/bin/bash
# 🧪 Test du jeu en ligne : l'hôte (sans fenêtre) puis l'invité (avec fenêtre, pour la capture),
# tous les deux sur cette machine ; affiche les deux rapports. Depuis le dossier du projet :
#   bash outils/tests/reseau.sh
cd "$(dirname "$0")/../.." || exit 1
G="/c/Users/Essaf/OneDrive/Bureau/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
SORTIE="${SORTIE:-$TEMP}"
ROLE=hote timeout 150 "$G" --headless --path . --script res://outils/tests/verif_reseau.gd > "$SORTIE/reseau_hote.txt" 2>&1 &
sleep 5
ROLE=invite timeout 150 "$G" --path . --audio-driver Dummy --resolution 1280x720 --script res://outils/tests/verif_reseau.gd > "$SORTIE/reseau_invite.txt" 2>&1
wait
echo "=== hôte ==="
grep -a "OK \|RATE\|rate(s)\|SCRIPT ERROR\|ERROR" "$SORTIE/reseau_hote.txt" | grep -v "RID\|leaked\|ObjectDB\|resources still"
echo "=== invité ==="
grep -a "OK \|RATE\|rate(s)\|SCRIPT ERROR\|ERROR" "$SORTIE/reseau_invite.txt" | grep -v "RID\|leaked\|ObjectDB\|resources still"
