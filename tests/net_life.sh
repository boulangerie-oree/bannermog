#!/bin/bash
# Salon, refus, départ, revanche (voir net_life.gd). Environ 20 s.
cd "$(dirname "$0")/.."
G=${GODOT:-$HOME/godot/godot}
for r in host reste part ancien tard; do timeout 45 "$G" --headless -- --net-life=$r > /tmp/net-life-$r.log 2>&1 & done
wait
grep -hE -A2 "^ok|^ECHEC|SCRIPT ERROR|ERROR:.*(rpc|RPC|peer)" /tmp/net-life-*.log | grep -vE "^--|Pages in use|^   at|^ *GDSc"
