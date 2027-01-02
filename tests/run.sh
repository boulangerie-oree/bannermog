#!/bin/bash
# Lance tous les tests en parallèle (4 à la fois). Usage : GODOT=/chemin/godot tests/run.sh
cd "$(dirname "$0")/.."
export G="${GODOT:-$HOME/godot/godot}" L="${LOGS:-/tmp/bm-tests}"
mkdir -p "$L"
tests/doublons.sh
"$G" --headless --import > "$L/import.log" 2>&1
one() {
	local name="$1" file="$2"; shift 2
	timeout 240 "$G" --headless -s "tests/$file.gd" -- "$@" > "$L/$name.log" 2>&1
	echo "code $? : $name"
}
export -f one
printf '%s\n' \
	"duel-regles test_combat regles" "duel-facile test_combat facile" \
	"duel-normal test_combat normal" "duel-difficile test_combat difficile" \
	"bat-regles test_battle regles" "bat-vb test_battle stats valbrume bandits" \
	"villages test_villages -" "bat-vf test_battle stats valbrume fer_serment" "bat-fb test_battle stats fer_serment bandits" |
	xargs -P 4 -I{} bash -c 'one {}' | sort
XDG_DATA_HOME=$(mktemp -d) timeout 240 "$G" --headless -s tests/menu.gd > "$L/menu.log" 2>&1; echo "code $? : menu"
grep -hE "ECHEC |SCRIPT ERROR|Parse Error|get_pixel|victoires|durée moyenne" "$L"/*.log
