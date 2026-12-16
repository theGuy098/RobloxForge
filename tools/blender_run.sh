#!/usr/bin/env bash
# Lance Blender en arrière-plan avec au plus 3 exécutions simultanées sur la machine (8 cœurs, 16 Go).
# Usage : bash tools/blender_run.sh art/blender/carte/mon_script.py [-- options du script]
# Les agents n'appellent JAMAIS blender.exe directement.
BL="/c/Program Files/Blender Foundation/Blender 5.3/blender.exe"
SLOTS=3
LOCKROOT="${TMPDIR:-/tmp}/blender_slots"
mkdir -p "$LOCKROOT"
got=""
while [ -z "$got" ]; do
  for i in $(seq 1 $SLOTS); do
    if mkdir "$LOCKROOT/slot$i" 2>/dev/null; then got=$i; break; fi
    # verrou périmé (plus de 25 min) : on le libère
    if [ -n "$(find "$LOCKROOT/slot$i" -maxdepth 0 -mmin +25 2>/dev/null)" ]; then rmdir "$LOCKROOT/slot$i" 2>/dev/null; fi
  done
  [ -z "$got" ] && sleep $((5 + RANDOM % 6))
done
trap 'rmdir "$LOCKROOT/slot$got" 2>/dev/null' EXIT INT TERM
script="$1"; shift
"$BL" --background --python "$script" "$@"
