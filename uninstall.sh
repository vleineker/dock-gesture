#!/bin/bash
# Remove o dock-gesture do login e devolve o ocultamento da Dock.
set -euo pipefail

ID="com.vleineker.dock-gesture"
launchctl bootout "gui/$(id -u)/$ID" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/$ID.plist"
echo "dock-gesture removido. Tire a entrada dele de Acessibilidade se quiser."
