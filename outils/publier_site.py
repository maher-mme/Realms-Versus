# 🌐 Publie le dossier docs/ (site, jeu web, exe zippé, apk) sur la branche gh-pages, en UN SEUL
# commit qui remplace le précédent : l'historique du dépôt ne grossit plus de 170 Mo à chaque
# version (le dossier .git pesait 3,3 Go au 6 déc. 2026, ce qui remplissait OneDrive).
# GitHub Pages doit servir la branche gh-pages (dossier racine) : Settings → Pages → Branch.
# Usage, depuis le dossier du jeu, après les exports :  python outils/publier_site.py
# Les gros fichiers (docs/jeu/, docs/telechargements/) restent sur le disque mais ne sont plus
# suivis par la branche main (voir .gitignore).
import io, os, subprocess, sys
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
for f in ["docs/index.html", "docs/jeu/index.html", "docs/jeu/index.pck", "docs/telechargements/RealmsVersus-Windows.zip", "docs/telechargements/RealmsVersus-pck.zip", "docs/telechargements/RealmsVersus.apk"]:
    if not os.path.exists(f):
        raise SystemExit("il manque " + f + " : refais les exports avant de publier")

# 📦 Un index temporaire avec tout docs/ (fichiers ignorés compris), dont on écrit l'arbre
env_index = os.path.abspath(".git/index_gh_pages")
if os.path.exists(env_index):
    os.remove(env_index)
env = dict(os.environ, GIT_INDEX_FILE=env_index)
subprocess.run(["git", "add", "-f", "docs"], check=True, env=env)
arbre = subprocess.run(["git", "write-tree", "--prefix=docs/"], capture_output=True, text=True, check=True, env=env).stdout.strip()
os.remove(env_index)
# 📝 Un commit sans parent (la branche ne garde jamais que ce commit)
commit = git("commit-tree", arbre, entree="Site Realms Versus, version %s\n" % version)
git("push", "--force", "origin", commit + ":refs/heads/gh-pages")
# 🧹 Le commit n'est référencé par rien en local : le nettoyage l'efface tout de suite
# (sinon chaque publication laisserait 170 Mo de fichiers morts dans .git)
subprocess.run(["git", "gc", "--prune=now", "--quiet"])
print("site publié sur gh-pages (version %s, arbre %s) ✅" % (version, arbre[:10]))
print("GitHub Pages met une à deux minutes à le servir.")
