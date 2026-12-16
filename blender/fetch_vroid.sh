#!/usr/bin/env bash
# Descarga las bases anime CC0 de VRoid (muestras de las versiones alfa de VRoid Studio, publicadas por
# pixiv en dominio público). Fuente: https://opengameart.org/content/vroid-studio-cc0-models
# No se suben al repositorio (pesan ~17 MB cada una); los personajes generados (GLB) sí.
set -euo pipefail
cd "$(dirname "$0")/src"
for f in base_male base_female hairsample_male hairsample_female avatarsample_d_0 avatarsample_f; do
  [ -f "$f.zip" ] || curl -sSL --retry 3 -o "$f.zip" "https://opengameart.org/sites/default/files/$f.zip"
  unzip -oq "$f.zip"
done
sha256sum -c ../vroid.sha256
