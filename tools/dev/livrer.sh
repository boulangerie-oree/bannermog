#!/bin/bash
# Exporte le jeu et fait le zip de livraison. Usage : tools/dev/livrer.sh 0.55
# Le dépôt de fichiers refuse plus de 500 Mo : les modèles sont rangés non compressés dans l'exe, le zip les serre mieux ainsi (environ 10 %).
set -e
cd "$(dirname "$0")/../.."
R=$PWD; rm -rf assets/partage
G=~/godot/godot; V=$1; S=/tmp/imported_garde
timeout 900 $G --headless --import 2>&1 | grep -iE "^error" | head -5 || true
rm -rf $S; mkdir -p $S; cp -p .godot/imported/*.scn $S/
trap "cp -p /tmp/imported_garde/*.scn '$R/.godot/imported/'; rm -rf '$R/assets/partage'" EXIT
$G --headless -s tools/dev/deballe.gd 2>&1 | grep -iE "error|modèles" | head -5 || true
cp docs/LISEZMOI.txt build/
$G --headless --export-release Windows build/BannerMog.exe 2>&1 | grep -iE "^error" | head -5 || true
cd build; rm -f BannerMog-v*.zip; zip -9q BannerMog-v$V.zip BannerMog.exe LISEZMOI.txt
ls -la BannerMog.exe BannerMog-v$V.zip
[ $(stat -c %s BannerMog-v$V.zip) -lt 524000000 ] || { echo "TROP GROS : 500 Mo au plus"; exit 1; }
