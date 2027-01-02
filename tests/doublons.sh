#!/bin/bash
# Deux programmes de tools/ qui fabriquent un modèle du même nom : le second écraserait le premier (c'est arrivé à la porte des gnomes).
cd "$(dirname "$0")/.."
twice=$(for f in tools/build_*.py; do /usr/bin/env python3 - "$f" <<'P'
import ast, sys
t = ast.parse(open(sys.argv[1]).read())
for n in t.body:
    if isinstance(n, ast.Assign) and getattr(n.targets[0], "id", "") == "NAMES" and isinstance(n.value, ast.List):
        print("\n".join(getattr(e, "id", "") or str(getattr(e, "value", "")) for e in n.value.elts))
P
done | sort | uniq -d)
if [ -n "$twice" ]; then echo "ERROR: modèles fabriqués deux fois : $twice"; exit 1; fi
echo "Noms de modèles : aucun doublon"
