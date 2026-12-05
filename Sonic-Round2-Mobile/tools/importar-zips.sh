#!/usr/bin/env bash
# Uso: bash tools/importar-zips.sh /ruta/donde/estan/sonic-part-1..8.zip
# Mete en content/ solo lo que sirve para Android (sin .exe, .dll ni plugins de VLC de Windows).
set -e
ZIPDIR="${1:-$HOME/storage/downloads}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$ROOT/.tmp_import"
rm -rf "$TMP"; mkdir -p "$TMP" "$ROOT/content/assets" "$ROOT/content/mods/Sonic"

for i in 4 5 6 7 8; do
  f="$ZIPDIR/sonic-part-$i.zip"
  [ -f "$f" ] || { echo "FALTA: $f"; exit 1; }
  echo ">> descomprimiendo parte $i"
  unzip -q -o "$f" -d "$TMP"
done

cp -r "$TMP/sonic-part-4/assets/." "$ROOT/content/assets/"
rm -rf "$ROOT/content/assets/ndlls"          # solo Windows (.ndll)
for i in 5 6 7 8; do
  cp -r "$TMP/sonic-part-$i/." "$ROOT/content/mods/Sonic/"
done
rm -rf "$TMP"
echo "Listo. content/assets y content/mods/Sonic creados."
du -sh "$ROOT/content"
