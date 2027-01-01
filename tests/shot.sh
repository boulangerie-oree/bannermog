#!/bin/bash
# usage: shot.sh script args...   (Vulkan logiciel)
cd "$(dirname "$0")/.."; s=$1; shift
VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json timeout 90 xvfb-run -a -s "-screen 0 1280x800x24" ~/godot/godot --fixed-fps 60 --resolution ${RES:-1200x760} --windowed -s $s -- "$@" > /tmp/shot.log 2>&1; grep -E "SCRIPT ERROR|Vulkan|res://.*:[0-9]" /tmp/shot.log | head
