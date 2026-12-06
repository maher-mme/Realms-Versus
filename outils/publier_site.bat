@echo off
rem Publie docs/ sur la branche gh-pages et garde le resultat dans outils\publier_site_resultat.txt
cd /d "%~dp0.."
python -I outils\publier_site.py > outils\publier_site_resultat.txt 2>&1
echo (code de sortie %ERRORLEVEL%) >> outils\publier_site_resultat.txt
type outils\publier_site_resultat.txt
pause
