#!/bin/bash
# Remove o dock-gesture do login, o pacote de ~/Applications e devolve o
# ocultamento da Dock.
set -euo pipefail

ID="com.vleineker.dock-gesture"
launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$ID.plist"
rm -rf "$HOME/Applications/dock-gesture.app"
echo "dock-gesture removido. Tire a entrada dele de Acessibilidade se quiser."
