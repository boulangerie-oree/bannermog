#!/bin/bash
# Image d'une vraie partie avec un Vulkan logiciel. Voir tests/view_battle.gd pour les arguments.
cd "$(dirname "$0")/.."
VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json} timeout ${LIMITE:-150} xvfb-run -a -s "-screen 0 1280x800x24" ~/godot/godot --fixed-fps 60 --resolution ${RES:-1000x620} --windowed -- "--battle-view=$1" ${SITE:+--site=$SITE} "${VILLAGE:+--village=$VILLAGE}" 2>&1 | grep -E -A3 "SCRIPT ERROR|SHADER ERROR|affichage|triangles .* appels"
