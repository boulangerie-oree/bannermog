#!/bin/bash
# Campagne partagée (voir net_map.gd). Environ 20 s. Utilise un dossier personnel temporaire pour ne pas toucher la sauvegarde.
cd "$(dirname "$0")/.."
G=${GODOT:-$HOME/godot/godot}
for r in host ami; do XDG_DATA_HOME=$(mktemp -d) timeout 45 "$G" --headless -- --net-map=$r > /tmp/net-map-$r.log 2>&1 & done
wait
grep -hE -A2 "^ok|^ECHEC|SCRIPT ERROR|ERROR:.*(rpc|RPC|peer)" /tmp/net-map-*.log | grep -vE "^--|Pages in use|^   at|^ *GDSc"
