#!/bin/sh
# Place Stockfish pour Android dans l'appli. Prend l'archive donnée en argument ou
# présente dans Téléchargements, sinon télécharge Stockfish 19 (environ 80 Mo)
# depuis le dépôt officiel sur GitHub et vérifie son empreinte.
set -e
app="$(cd "$(dirname "$0")/.." && pwd)"
cible="$app/android/app/src/main/jniLibs/arm64-v8a/libstockfish.so"
if [ -z "$1" ] && [ -f "$cible" ]; then
  echo "Stockfish déjà en place."
  exit 0
fi
tmp="$(mktemp -d)"
archive="${1:-$(ls -t "$HOME"/Downloads/stockfish*android* 2>/dev/null | head -1)}"
if [ -z "$archive" ]; then
  archive="$tmp/stockfish.tar.gz"
  echo "Téléchargement de Stockfish 19…"
  curl -fL --progress-bar -o "$archive" \
    https://github.com/official-stockfish/Stockfish/releases/download/sf_19/stockfish-android-arm64-universal.tar.gz
  echo "ebb24051aa4a222b4daaf049b882ecf1163d370c128fe02316602643f4d5e426  $archive" | shasum -a 256 -c - >/dev/null || { echo "Empreinte incorrecte : abandon."; exit 1; }
fi
mkdir "$tmp/x"
if [ -d "$archive" ]; then cp -R "$archive"/. "$tmp/x"; else tar -xf "$archive" -C "$tmp/x"; fi
# Le programme est le plus gros fichier dont le nom commence par « stockfish ».
bin="$(find "$tmp/x" -type f -name 'stockfish*' ! -name '*.*' -exec ls -S {} + | head -1)"
if [ -z "$bin" ]; then
  echo "Programme Stockfish introuvable dans $archive"
  exit 1
fi
mkdir -p "$(dirname "$cible")"
cp "$bin" "$cible"
rm -rf "$tmp"
ls -lh "$cible"
