#!/bin/bash
# Partie en réseau sur cette machine. Usage : tests/net.sh [secondes] [joueurs] [retard ms] [perte 0-1]
cd "$(dirname "$0")/.."
G=${GODOT:-$HOME/godot/godot}; S=${1:-15}; N=${2:-2}; LAG=${3:-0}; LOSS=${4:-0}
rm -f /tmp/net-join*.log
timeout ${LIMIT:-50} "$G" --headless -- --net-test=host,$S,$N ${SITE:+--site=$SITE} > /tmp/net-host.log 2>&1 &
for i in $(seq 2 "$N"); do timeout ${LIMIT:-50} "$G" --headless -- --net-test=join,$S,$N --net-lag=$LAG --net-loss=$LOSS ${SITE:+--site=$SITE} > /tmp/net-join$i.log 2>&1 & done
wait
grep -hE "BILAN|SCRIPT ERROR|ERROR:.*(rpc|RPC|peer)" -A1 /tmp/net-host.log /tmp/net-join*.log | grep -vE "^--|Pages in use" | head -30
python3 - /tmp/net-host.log /tmp/net-join*.log <<'P'
import sys
def read(f):
    return {(int(a[1]), int(a[2])): (float(a[3]), float(a[4]), int(a[5]), int(a[6])) for a in (l.split() for l in open(f, errors="replace") if l.startswith("POS"))}
ref = read(sys.argv[1])
for f in sys.argv[2:]:
    got = read(f)
    both = sorted(set(ref) & set(got))
    if not both: print("COMPARAISON vide", f); continue
    gaps = sorted(((ref[k][0]-got[k][0])**2 + (ref[k][1]-got[k][1])**2) ** .5 for k in both)
    same = sum(ref[k][2] == got[k][2] for k in both) / len(both)
    print("COMPARAISON %s : %d relevés, écart moyen %.3f m, 99 %% sous %.3f m, max %.2f m, même geste %.0f %%, vie max %d" % (f.split("/")[-1], len(both), sum(gaps)/len(gaps), gaps[int(len(gaps)*.99)], gaps[-1], same*100, max(abs(ref[k][3]-got[k][3]) for k in both)))
P
