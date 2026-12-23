#!/usr/bin/env bash
# File d'attente de Blender : 2 processus au plus en même temps (le PC a 16 Go, dont 2 libres).
# Usage : bash tools/verrou_blender.sh <commande blender complète>
# Attend une place, lance la commande, libère la place même en cas d'erreur.
set -u
dir="$(cd "$(dirname "$0")/.." && pwd)/.claude/blender.places"
mkdir -p "$dir"
PERIME=900 # une place tenue plus de 15 min par un processus mort est reprise
[ $# -eq 0 ] && { ls "$dir"; exit 0; }
while :; do
	for n in 1 2; do
		place="$dir/$n"
		if [ -d "$place" ]; then
			pid="$(cat "$place/pid" 2>/dev/null)"
			age=$(( $(date +%s) - $(stat -c %Y "$place" 2>/dev/null || date +%s) ))
			if [ "$age" -gt 10 ] && { [ -z "$pid" ] || ! kill -0 "$pid" 2>/dev/null || [ "$age" -gt "$PERIME" ]; }; then
				rm -f "$place/pid"; rmdir "$place" 2>/dev/null
			fi
		fi
		if mkdir "$place" 2>/dev/null; then
			echo $$ > "$place/pid"
			trap 'rm -f "$place/pid"; rmdir "$place" 2>/dev/null' EXIT
			"$@"; exit $?
		fi
	done
	sleep 5
done
