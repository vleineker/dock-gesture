#!/bin/bash
# Monta build/dock-gesture.app e reinicia o app se ele estiver instalado.
# Usage: ./build.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/build/dock-gesture.app"
ID="com.vleineker.dock-gesture"
CERT="dock-gesture local signing"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
swiftc -O -import-objc-header "$ROOT/Sources/shim.h" "$ROOT"/Sources/*.swift \
  -o "$APP/Contents/MacOS/dock-gesture"

# A permissão de Acessibilidade fica presa à assinatura. Com o certificado
# local (./make-signing-cert.sh) ela sobrevive a cada build; sem ele, a
# assinatura ad-hoc muda a cada build e a permissão precisa ser liberada de novo.
if security find-identity -p codesigning | grep -q "$CERT"; then
  codesign --force -s "$CERT" "$APP"
else
  codesign --force -s - "$APP"
fi

launchctl kickstart -k "gui/$(id -u)/$ID" 2>/dev/null || true
echo "Built: $APP"
