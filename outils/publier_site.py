# 🌐 Publie le dossier docs/ (site, jeu web, exe zippé, apk) sur la branche gh-pages, en UN SEUL
# commit qui remplace le précédent : l'historique du dépôt ne grossit plus de 170 Mo à chaque
# version (le dossier .git pesait 3,3 Go au 6 déc. 2026, ce qui remplissait OneDrive).
# GitHub Pages doit servir la branche gh-pages (dossier racine) : Settings → Pages → Branch.
# Usage, depuis le dossier du jeu, après les exports :  python outils/publier_site.py
# Les gros fichiers (docs/jeu/, docs/telechargements/) restent sur le disque mais ne sont plus
# suivis par la branche main (voir .gitignore).
import io, os, shutil, socket, subprocess, sys, time
sys.stdout.reconfigure(encoding="utf8")
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))


def git(*args, entree=None):
    r = subprocess.run(["git", *args], capture_output=True, text=True, encoding="utf8", input=entree)
    if r.returncode != 0:
        raise SystemExit("git %s : %s" % (" ".join(args), r.stderr.strip()))
    return r.stdout.strip()


version = "?"
if os.path.exists("docs/version.json"):
    import json
    version = str(json.load(io.open("docs/version.json", encoding="utf8")).get("version", "?"))
for f in ["docs/index.html", "docs/jeu/index.html", "docs/jeu/index.pck", "docs/telechargements/RealmsVersus-Windows.zip", "docs/telechargements/RealmsVersus-pck.zip", "docs/telechargements/RealmsVersus.pck", "docs/telechargements/RealmsVersus.apk"]:
    if not os.path.exists(f):
        raise SystemExit("il manque " + f + " : refais les exports avant de publier")

# 📦 Les téléchargements vont dans la Release GitHub « v<version> » (2 Gio par fichier ; gh-pages
# refuse tout fichier de plus de 100 Mio : le zip Windows y a atteint 105 Mo le 19 déc. 2026).
# Il faut GitHub CLI (gh), connecté une fois avec « gh auth login ». Envoyés AVANT le site, pour
# que version.json ne pointe jamais vers un fichier absent.
GH = shutil.which("gh") or "C:/Program Files/GitHub CLI/gh.exe"
TELECHARGEMENTS = ["docs/telechargements/RealmsVersus-Windows.zip", "docs/telechargements/RealmsVersus-pck.zip", "docs/telechargements/RealmsVersus.pck", "docs/telechargements/RealmsVersus.apk"]
DEPOT = "maher-mme/Realms-Versus"


def gh(*args):
    r = subprocess.run([GH, *args, "--repo", DEPOT], capture_output=True, text=True, encoding="utf8")
    return r.returncode, (r.stdout + r.stderr).strip()


etiquette = "v" + version
if gh("release", "view", etiquette)[0] != 0:
    code, sortie = gh("release", "create", etiquette, "--title", "Realms Versus " + version, "--latest",
        "--notes", "Version %s de Realms Versus. Joue en ligne ou télécharge le jeu sur https://maher-mme.github.io/Realms-Versus/" % version)
    if code != 0:
        raise SystemExit("release %s impossible à créer (gh auth login fait ?) : %s" % (etiquette, sortie))
for f in TELECHARGEMENTS:
    for essai in range(1, 9):
        debut = time.time()
        code, sortie = gh("release", "upload", etiquette, f, "--clobber")
        if code == 0:
            print("📦 %s : %d Mo en %d s (release %s)" % (os.path.basename(f), os.path.getsize(f) >> 20, time.time() - debut, etiquette), flush=True)
            break
        print("   coupure (essai %d sur 8) : %s" % (essai, sortie[-160:].replace("\n", " ")), flush=True)
        if essai == 8:
            raise SystemExit("envoi impossible : " + f)
        time.sleep(10 * essai)

# 📦 Un index temporaire avec tout docs/ (fichiers ignorés compris) sauf les téléchargements,
# dont on écrit l'arbre
env_index = os.path.abspath(".git/index_gh_pages")
if os.path.exists(env_index):
    os.remove(env_index)
env = dict(os.environ, GIT_INDEX_FILE=env_index)
subprocess.run(["git", "add", "-f", "docs"], check=True, env=env)
subprocess.run(["git", "rm", "-r", "--cached", "--quiet", "--ignore-unmatch", "docs/telechargements"], check=True, env=env)
arbre = subprocess.run(["git", "write-tree", "--prefix=docs/"], capture_output=True, text=True, check=True, env=env).stdout.strip()
os.remove(env_index)
# 📝 Un commit sans parent (la branche ne garde jamais que ce commit)
commit = git("commit-tree", arbre, entree="Site Realms Versus, version %s\n" % version)


# 📡 Attend (30 min au plus) que GitHub réponde : inutile d'user les essais sans connexion
def attendre_reseau():
    fin = time.time() + 1800
    while time.time() < fin:
        try:
            socket.create_connection(("github.com", 443), timeout=10).close()
            return
        except OSError:
            time.sleep(5)


# 🔁 Une coupure du réseau ne doit pas tout arrêter : on réessaie, de plus en plus tard
def envoyer(*refs):
    for essai in range(1, 9):
        attendre_reseau()
        try:
            return git("-c", "http.postBuffer=524288000", "push", "--force", "origin", *refs)
        except SystemExit as e:
            print("   coupure (essai %d sur 8) : %s" % (essai, str(e)[-160:].replace("\n", " ")), flush=True)
            if essai == 8:
                raise
            time.sleep(5 * essai)


# 📮 240 Mo en un seul bloc ne passaient pas sur une connexion lente (14 déc. 2026, erreur 408).
# Chaque gros fichier part donc seul sur une branche d'attente ; le site (gh-pages) ne change
# qu'au dernier envoi, minuscule puisque GitHub a déjà tout. Relancer le script après une panne
# ne renvoie pas ce qui est déjà arrivé.
ATTENTE = "refs/heads/site-en-attente"
gros = []
for ligne in git("ls-tree", "-r", "-l", arbre).splitlines():
    infos, nom = ligne.split("\t", 1)
    _mode, _genre, sha, taille = infos.split()
    if int(taille) > 5000000:
        gros.append((int(taille), sha, nom))
entrees = ""
for n, (taille, sha, nom) in enumerate(sorted(gros)):
    entrees += "100644 blob %s\t%d\n" % (sha, n)
    morceau = git("commit-tree", git("mktree", entree=entrees), entree="Envoi du site %s en cours\n" % version)
    debut = time.time()
    envoyer(morceau + ":" + ATTENTE)
    print("📮 %s : %d Mo en %d s" % (nom, taille >> 20, time.time() - debut), flush=True)
envoyer(commit + ":refs/heads/gh-pages")
envoyer(":" + ATTENTE)  # 🧹 la branche d'attente ne sert plus
# 🧹 Le commit n'est référencé par rien en local : le nettoyage efface ceux des publications
# précédentes (sinon chacune laisserait 170 Mo de fichiers morts dans .git). Jamais « --prune=now » :
# le 16 déc. 2026, il a effacé un commit qu'une autre session venait d'écrire pendant la publication.
subprocess.run(["git", "gc", "--prune=2.hours.ago", "--quiet"])
print("site publié sur gh-pages (version %s, arbre %s) ✅" % (version, arbre[:10]))
print("GitHub Pages met une à deux minutes à le servir.")
