#!/bin/bash
# Monta build/dock-gesture.app. Não toca no agente instalado em
# ~/Applications: isso é trabalho do ./install.sh. Usage: ./build.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/build/dock-gesture.app"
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

echo "Built: $APP"
