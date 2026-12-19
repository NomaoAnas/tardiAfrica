#!/usr/bin/env bash
# Build utilisé par Vercel (lancé depuis la racine du dépôt).
#  1. photos libres (Pexels)       -> website/public/photos
#  2. site + application web Astro -> website/dist  (/ et /app)
#
# L'application web parle à l'API de server/ si PUBLIC_API_URL est défini
# dans les variables d'environnement Vercel, sinon elle tourne en démo.
set -euo pipefail

ROOT="$(pwd)"

echo "==> Photos (Pexels, licence libre)"
PHOTOS="$ROOT/website/public/photos"
mkdir -p "$PHOTOS"
while read -r name id; do
  for w in 800 1600; do
    out="$PHOTOS/${name}-${w}.jpg"
    [ -s "$out" ] && continue
    curl -fsSL --retry 3 -o "$out" \
      "https://images.pexels.com/photos/${id}/pexels-photo-${id}.jpeg?auto=compress&cs=tinysrgb&w=${w}"
  done
done <<'LIST'
lagos 36602313
valise 7365303
wax 8655018
dakar 18189731
marrakech 35216129
paris 30008385
tunis 38203210
LIST

echo "==> Site et application web"
cd "$ROOT/website"
npm ci --no-audit --no-fund
npm run build

echo "==> Terminé"
