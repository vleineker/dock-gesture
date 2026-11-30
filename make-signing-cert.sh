#!/bin/bash
# Cria um certificado de assinatura local nas Chaves de login, uma vez só.
# Com ele, a permissão de Acessibilidade não cai a cada ./build.sh.
set -euo pipefail

CERT="dock-gesture local signing"
if security find-identity -p codesigning | grep -q "$CERT"; then
  echo "Certificado \"$CERT\" já existe."; exit 0
fi

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
PASS="$(openssl rand -hex 12)"
openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/CN=$CERT" \
  -keyout "$TMP/key.pem" -out "$TMP/cert.pem" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning" \
  -addext "basicConstraints=critical,CA:false" 2>/dev/null
openssl pkcs12 -export -legacy -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
  -out "$TMP/id.p12" -passout "pass:$PASS" 2>/dev/null \
  || openssl pkcs12 -export -inkey "$TMP/key.pem" -in "$TMP/cert.pem" \
    -out "$TMP/id.p12" -passout "pass:$PASS"
security import "$TMP/id.p12" -k "$HOME/Library/Keychains/login.keychain-db" \
  -P "$PASS" -T /usr/bin/codesign
echo "Certificado \"$CERT\" criado."
