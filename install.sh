#!/bin/bash
# Compila e instala o dock-gesture para abrir no login. Usage: ./install.sh [modo]
# Modos: dtap1 (padrão), edge2, tap3, swipe4up.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
ID="com.vleineker.dock-gesture"
PLIST="$HOME/Library/LaunchAgents/$ID.plist"
MODE="${1:-dtap1}"

"$ROOT/build.sh"

launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null || true
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$ID</string>
  <key>ProgramArguments</key>
  <array>
    <string>$ROOT/build/dock-gesture</string>
    <string>$MODE</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardOutPath</key><string>/tmp/dock-gesture.log</string>
  <key>StandardErrorPath</key><string>/tmp/dock-gesture.log</string>
</dict>
</plist>
PLIST
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Instalado no login (modo $MODE). Libere build/dock-gesture em Acessibilidade."
