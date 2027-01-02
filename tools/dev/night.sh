i=0
for v in "$@"; do i=$((i+1)); (VILLAGE="$v" HEURE=0.9 XDG_DATA_HOME=$(mktemp -d) timeout 170 tests/game_shot.sh village,-1,3,/tmp/v$i.png 2>&1 | grep -A3 "ERR.*:" | grep -v note | head)& done; wait
python3 tools/dev/stack.py /tmp/s.jpg /tmp/v1.png /tmp/v2.png
