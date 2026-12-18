#!/usr/bin/env bash
# Build utilisé par Vercel (lancé depuis la racine du dépôt).
#  1. le site vitrine Astro      -> website/dist
#  2. la démo Flutter web        -> website/dist/app  (mode démo, données fictives)
set -euo pipefail

ROOT="$(pwd)"
FLUTTER_VERSION="3.50.3"
FLUTTER_DIR="${FLUTTER_DIR:-${HOME}/flutter-${FLUTTER_VERSION}}"

echo "==> Site vitrine"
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

echo "==> Démo web de l'application"
cd "$ROOT"
flutter pub get
flutter build web --release --dart-define=DEMO_MODE=true --base-href /app/
rm -rf "$ROOT/website/dist/app"
cp -R "$ROOT/build/web" "$ROOT/website/dist/app"

echo "==> Terminé"
