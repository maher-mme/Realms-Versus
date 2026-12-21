# 📣 Lit les messages « Signaler un problème » envoyés par les joueurs, sans ouvrir Godot :
#    python outils/admin/lire_signalements.py            (les 50 derniers, du plus récent au plus ancien)
#    python outils/admin/lire_signalements.py --effacer  (les affiche puis les supprime de la base)
# Même lecture que lire_signalements.gd. La clé secrète de la base est lue dans FICHIER_SECRET
# (hors du projet : elle ne doit jamais aller sur GitHub) et n'est jamais affichée.
import io, json, sys, datetime, urllib.request, urllib.parse, urllib.error
sys.stdout.reconfigure(encoding="utf8")

FICHIER_SECRET = "C:/Users/Essaf/AppData/Local/CuberraPublication/firebase-secret-realms-versus.txt"
URL_FIREBASE = "https://realms-versus-default-rtdb.europe-west1.firebasedatabase.app"
COMBIEN = 50

try:
    secret = io.open(FICHIER_SECRET, encoding="utf8").read().strip()
except OSError:
    print("📣 Pas de clé : colle le secret de la base Firebase dans " + FICHIER_SECRET)
    print("   (console Firebase → Paramètres du projet → Comptes de service → Secrets de base de données)")
    sys.exit(1)
if not secret:
    print("📣 Le fichier %s est vide" % FICHIER_SECRET)
    sys.exit(1)


def requete(chemin, methode="GET"):
    url = URL_FIREBASE + chemin + ".json?" + urllib.parse.urlencode({"auth": secret})
    with urllib.request.urlopen(urllib.request.Request(url, method=methode), timeout=20) as r:
        return json.loads(r.read().decode("utf8") or "null")


try:
    d = requete("/signalements")
except urllib.error.HTTPError as e:
    print("📣 Lecture ratée (code %d) : %s" % (e.code, e.read().decode("utf8", "replace")[:200]))
    sys.exit(1)
except urllib.error.URLError as e:
    print("📣 Lecture ratée (réseau) : %s" % e.reason)
    sys.exit(1)
if not d:
    print("📣 Aucun problème signalé pour l'instant.")
    sys.exit(0)

# 📣 Du plus récent au plus ancien
ids = sorted(d, key=lambda k: -float(d[k].get("date", 0)))[:COMBIEN]
print("📣 %d problème(s) signalé(s) (les %d derniers au plus) :" % (len(ids), COMBIEN))
for k in ids:
    m = d[k]
    date = datetime.datetime.fromtimestamp(float(m.get("date", 0)) / 1000)
    print("—————————————————————————————")
    print("🕒 %s  ·  version %s  ·  %s  ·  joueur %s" % (date.strftime("%d/%m/%Y %H:%M"), m.get("version", "?"), m.get("plateforme", "?"), m.get("code") or "anonyme"))
    print(str(m.get("texte", "")))
print("—————————————————————————————")

if "--effacer" in sys.argv:
    for k in ids:
        requete("/signalements/" + k, "DELETE")
    print("🧹 %d message(s) effacé(s)" % len(ids))
