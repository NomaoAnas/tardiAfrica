#!/usr/bin/env bash
# Build utilisé par Vercel (lancé depuis la racine du dépôt).
#  1. photos libres (Pexels)       -> website/public/photos
#  2. site + application web Astro -> website/dist        (/ et /app)
#  3. application mobile Flutter   -> website/dist/mobile (mode démo)
#
# L'application web parle à l'API de server/ si PUBLIC_API_URL est défini
# dans les variables d'environnement Vercel, sinon elle tourne en démo.
set -euo pipefail

ROOT="$(pwd)"
FLUTTER_VERSION="3.50.3"
FLUTTER_DIR="${FLUTTER_DIR:-${HOME}/flutter-${FLUTTER_VERSION}}"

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

echo "==> Flutter ${FLUTTER_VERSION}"
if [ ! -x "$FLUTTER_DIR/bin/flutter" ]; then
  mkdir -p "$FLUTTER_DIR"
  curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
    | tar -xJ -C "$FLUTTER_DIR" --strip-components=1
fi
export PATH="$FLUTTER_DIR/bin:$PATH"
git config --global --add safe.directory '*' || true
flutter config --no-analytics >/dev/null 2>&1 || true
flutter --version

echo "==> Application mobile (démo web)"
cd "$ROOT"
flutter pub get
flutter build web --release --dart-define=DEMO_MODE=true --base-href /mobile/
rm -rf "$ROOT/website/dist/mobile"
cp -R "$ROOT/build/web" "$ROOT/website/dist/mobile"
# Le mode démo du mobile parle au faux serveur du site (window.TardiDemo).
# Le script doit être chargé avant flutter_bootstrap.js.
sed -i 's#</head>#  <script src="/mobile-demo.js"></script>\n</head>#' "$ROOT/website/dist/mobile/index.html"
grep -q 'mobile-demo.js' "$ROOT/website/dist/mobile/index.html"

echo "==> Terminé"
