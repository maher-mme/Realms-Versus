@echo off
rem 📣 Double-clic : affiche les signalements des joueurs (voir lire_signalements.py)
cd /d "%~dp0..\.."
python outils\admin\lire_signalements.py %*
echo.
pause
