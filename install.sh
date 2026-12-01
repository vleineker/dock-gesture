#!/bin/bash
# Compila e instala o dock-gesture para abrir no login. Usage: ./install.sh
# Os gestos se escolhem no ícone da barra de menus, em "Ajustes de Gestos…".
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
ID="com.vleineker.dock-gesture"
PLIST="$HOME/Library/LaunchAgents/$ID.plist"
INSTALL_APP="$HOME/Applications/dock-gesture.app"

"$ROOT/build.sh"

launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null || true
# O bootout termina em segundo plano; espera o agente antigo sair de vez.
for _ in $(seq 50); do
  launchctl print "gui/$(id -u)/$ID" >/dev/null 2>&1 || break
  sleep 0.1
done

# Copia o pacote para fora do clone: apagar ou mover a pasta do repo depois
# não pode quebrar o app instalado. O ditto preserva a assinatura.
mkdir -p "$HOME/Applications"
rm -rf "$INSTALL_APP"
ditto "$ROOT/build/dock-gesture.app" "$INSTALL_APP"

mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$ID</string>
  <key>ProgramArguments</key>
  <array>
    <string>$INSTALL_APP/Contents/MacOS/dock-gesture</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
  <key>StandardOutPath</key><string>/tmp/dock-gesture.log</string>
  <key>StandardErrorPath</key><string>/tmp/dock-gesture.log</string>
</dict>
</plist>
PLIST
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Instalado no login. Se for a primeira vez, libere $INSTALL_APP em Acessibilidade."
