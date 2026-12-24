#!/bin/zsh
# Fabrique l'APK a offrir : ECHECS.apk, a cote de ce fichier.
source ~/.zprofile 2>/dev/null
source ~/.zshrc 2>/dev/null
RACINE="${0:A:h}"
cd "$RACINE/app" || exit 1
{
  command -v flutter >/dev/null || { echo "ERREUR : flutter introuvable"; exit 1; }
  ./outils/installer_stockfish.sh || { echo "ERREUR : Stockfish non installe"; exit 1; }
  # Le calibrage actuel de l'echiquier devient le calibrage de depart de l'appli.
  cat ../atelier_config/profil.json > assets/profil_defaut.json
  flutter pub get && flutter build apk --release --target-platform android-arm64 \
    && cp build/app/outputs/flutter-apk/app-release.apk "$RACINE/ECHECS.apk" \
    && ls -lh "$RACINE/ECHECS.apk" && echo "APK PRET"
} 2>&1 | tee ../atelier_config/preparation_apk.log
echo
read "?Appuie sur Entree pour fermer."
