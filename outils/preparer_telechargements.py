# 📦 Prépare les téléchargements Windows après l'export (à lancer avant publier_site.py) :
#    - docs/telechargements/RealmsVersus-Windows.zip : tout le dossier exporté (première installation)
#    - docs/telechargements/RealmsVersus-pck.zip     : le fichier du jeu seul, pour la mise à jour
#      automatique quand l'exe installé est le même que celui du site (deux fois plus léger)
#    - docs/telechargements/RealmsVersus.pck         : le même, sans zip (jeux 1.44 et plus récents)
#    - docs/version.json : adresses, tailles et empreinte SHA-256 de l'exe (l'appli compare la sienne)
#    L'exe reste verrouillé quelques secondes par OneDrive après l'export : on réessaie jusqu'à 60 s.
import hashlib, io, json, os, shutil, sys, time, zipfile

EXPORT = os.path.join("..", "export_realms_versus")
DOSSIER = os.path.join("docs", "telechargements")
# 📦 Depuis la 1.43, les téléchargements sont des fichiers de la Release GitHub de chaque version
# (2 Gio par fichier, au lieu de 100 Mio dans gh-pages) : publier_site.py les y envoie
RELEASES = "https://github.com/maher-mme/Realms-Versus/releases/download/v"


def zipper(cible, fichiers):
    for essai in range(30):
        try:
            # 📦 compression maximale : GitHub refuse tout fichier de plus de 100 Mio (zip Windows à 105 Mo le 19 déc.)
            with zipfile.ZipFile(cible, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
                for f in fichiers:
                    z.write(os.path.join(EXPORT, f), f)
            return
        except PermissionError:
            time.sleep(2)  # 🔒 (OneDrive tient encore le fichier)
    raise SystemExit("fichier verrouillé : " + cible)


fichiers = sorted(f for f in os.listdir(EXPORT) if not f.endswith(".truncated"))
exe = [f for f in fichiers if f.endswith(".exe")]
if not exe or "RealmsVersus.pck" not in fichiers:
    raise SystemExit("export Windows introuvable dans " + EXPORT)
os.makedirs(DOSSIER, exist_ok=True)
complet = os.path.join(DOSSIER, "RealmsVersus-Windows.zip")
leger = os.path.join(DOSSIER, "RealmsVersus-pck.zip")
zipper(complet, fichiers)
zipper(leger, ["RealmsVersus.pck"])
# ⚡ Le fichier du jeu tel quel (1.44) : les jeux récents le prennent sans zip, plus rien à décompresser.
#    Le zip pck reste pour les jeux de la 1.43 et d'avant.
brut = os.path.join(DOSSIER, "RealmsVersus.pck")
for essai in range(30):
    try:
        shutil.copyfile(os.path.join(EXPORT, "RealmsVersus.pck"), brut)
        break
    except PermissionError:
        time.sleep(2)
else:
    raise SystemExit("fichier verrouillé : " + brut)


def empreinte(fichier):
    sha = hashlib.sha256()
    with open(fichier, "rb") as f:
        for bloc in iter(lambda: f.read(1 << 20), b""):
            sha.update(bloc)
    return sha.hexdigest()


sha_exe = empreinte(os.path.join(EXPORT, exe[0]))
chemin = os.path.join("docs", "version.json")
d = json.load(io.open(chemin, encoding="utf8"))
depot = RELEASES + str(d["version"]) + "/"
d["windows"] = depot + "RealmsVersus-Windows.zip"
d["pck"] = depot + "RealmsVersus-pck.zip"
d["pck_brut"] = depot + "RealmsVersus.pck"
d["android"] = depot + "RealmsVersus.apk"
d["exe_sha256"] = sha_exe
d["sha256_windows"] = empreinte(complet)  # 🔎 un téléchargement repris en plusieurs fois se vérifie avant d'être installé
d["sha256_pck"] = empreinte(leger)
d["taille_windows"] = os.path.getsize(complet)
d["taille_pck"] = os.path.getsize(leger)
d["sha256_pck_brut"] = empreinte(brut)
d["taille_pck_brut"] = os.path.getsize(brut)
# 📱 L'apk aussi : l'appli Android le télécharge elle-même et le vérifie avant d'ouvrir l'installation
apk = os.path.join(DOSSIER, "RealmsVersus.apk")
if not os.path.exists(apk):
    raise SystemExit("apk introuvable : bash outils/exporter_android.sh d'abord")
d["taille_android"] = os.path.getsize(apk)
d["sha256_android"] = empreinte(apk)
with io.open(chemin, "w", encoding="utf8", newline="\n") as f:
    json.dump(d, f, indent=2, ensure_ascii=False)
    f.write("\n")
print("zip complet %d Mo, zip pck %d Mo, exe %s…" % (d["taille_windows"] >> 20, d["taille_pck"] >> 20, sha_exe[:12]))
