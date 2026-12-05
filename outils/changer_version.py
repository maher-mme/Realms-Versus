# 🔢 Change le numéro de version partout d'un coup :  python outils/changer_version.py 1.01
#    (en_ligne/reseau.gd, project.godot, export_presets.cfg, docs/index.html, docs/version.json)
import re, sys, pathlib
sys.stdout.reconfigure(encoding="utf8") # (console Windows)

racine = pathlib.Path(__file__).resolve().parent.parent
version = sys.argv[1].strip()
if not re.fullmatch(r"\d+\.\d+", version):
    sys.exit("version attendue : 1.01, 1.2, 2.0…")
majeur, mineur = version.split(".")


def remplacer(chemin, motif, nouveau, nombre=1):
    f = racine / chemin
    texte = f.read_text(encoding="utf8")
    texte, n = re.subn(motif, nouveau, texte)
    if n != nombre:
        sys.exit(f"{chemin} : {n} remplacement(s) au lieu de {nombre} pour {motif}")
    f.write_text(texte, encoding="utf8", newline="\n")
    print(f"✅ {chemin}")


remplacer("en_ligne/reseau.gd", r'const VERSION_JEU := "[^"]+"', f'const VERSION_JEU := "{version}"')
remplacer("project.godot", r'config/version="[^"]*"', f'config/version="{version}"')
remplacer("export_presets.cfg", r'application/file_version="[^"]*"', f'application/file_version="{int(majeur)}.{int(mineur)}.0.0"')
remplacer("export_presets.cfg", r'application/product_version="[^"]*"', f'application/product_version="{version}"')
remplacer("export_presets.cfg", r'version/name="[^"]*"', f'version/name="{version}"')
cfg = (racine / "export_presets.cfg").read_text(encoding="utf8")
code = int(re.search(r"version/code=(\d+)", cfg).group(1)) + 1
remplacer("export_presets.cfg", r"version/code=\d+", f"version/code={code}")
remplacer("docs/index.html", r'version: "[^"]*"', f'version: "{version}"')
remplacer("docs/version.json", r'"version": "[^"]*"', f'"version": "{version}"')
print(f"🔢 version {version} partout (code Android {code})")
