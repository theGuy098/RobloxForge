#!/bin/sh
# Lance Blender avec au plus quatre exécutions en même temps sur la machine (les autres attendent leur tour).
# Usage : sh tools/blender/file4.sh <script.py> -- <args>
S="$1"; shift
D="${TMPDIR:-/tmp}/rf_blender_places"; mkdir -p "$D"
while :; do
	for n in 1 2 3 4; do
		exec 9>"$D/$n"
		if flock -n 9; then nice -n 10 sh "$(dirname "$0")/blender" --background --python "$S" "$@"; exit $?; fi
	done
	sleep 2
done
