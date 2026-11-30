#!/bin/bash
# Compila build/dock-gesture e reinicia o app se ele estiver instalado.
# Usage: ./build.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
BIN="$ROOT/build/dock-gesture"
ID="com.vleineker.dock-gesture"
CERT="dock-gesture local signing"

mkdir -p "$ROOT/build"
swiftc -O -import-objc-header "$ROOT/Sources/shim.h" "$ROOT/Sources/main.swift" -o "$BIN"

# A permissão de Acessibilidade fica presa à assinatura. Com o certificado
# local (./make-signing-cert.sh) ela sobrevive a cada build; sem ele, a
# assinatura ad-hoc muda a cada build e a permissão precisa ser liberada de novo.
if security find-identity -p codesigning | grep -q "$CERT"; then
  codesign --force -s "$CERT" -i "$ID" "$BIN"
else
  codesign --force -s - -i "$ID" "$BIN"
fi

launchctl kickstart -k "gui/$(id -u)/$ID" 2>/dev/null || true
echo "Built: $BIN"
