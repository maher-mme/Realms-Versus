#!/bin/bash
# 🧪 Salon Firebase (vraie base) : l'hôte puis l'invité, sans fenêtre, tous les deux sur cette
# machine. Depuis le dossier du projet :
#   bash outils/tests/firebase.sh          (partie privée par code)
#   bash outils/tests/firebase.sh hasard   (partie au hasard)
#   bash outils/tests/firebase.sh bot      (combat contre un bot en attendant)
#   bash outils/tests/firebase.sh faux     (invité seul : codes faux)
cd "$(dirname "$0")/../.." || exit 1
G="/c/Users/Essaf/OneDrive/Bureau/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe"
SORTIE="${SORTIE:-$TEMP}"
MODE="${1:-code}"
if [ "$MODE" != "faux" ]; then
	ROLE=hote MODE=$MODE timeout 260 "$G" --headless --path . --script res://outils/tests/verif_firebase.gd > "$SORTIE/firebase_hote.txt" 2>&1 &
	sleep 3
fi
ROLE=invite MODE=$MODE timeout 260 "$G" --headless --path . --script res://outils/tests/verif_firebase.gd > "$SORTIE/firebase_invite.txt" 2>&1
wait
FILTRE="OK \|RATE\|rate(s)\|SCRIPT ERROR\|\[hote\]\|\[invite\]\|At: "
if [ "$MODE" != "faux" ]; then
	echo "=== hôte ($MODE) ==="
	grep -a "$FILTRE" "$SORTIE/firebase_hote.txt" | grep -v "RID\|leaked\|ObjectDB\|resources still"
fi
echo "=== invité ($MODE) ==="
grep -a "$FILTRE" "$SORTIE/firebase_invite.txt" | grep -v "RID\|leaked\|ObjectDB\|resources still"
