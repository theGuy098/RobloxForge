#!/bin/sh
# Lance Blender en file d'attente (un seul rendu de matériaux à la fois). Usage : sh tools/blender/verrou.sh <script.py> -- <args>
S="$1"; shift
exec flock "${TMPDIR:-/tmp}/rf_materiaux.lock" sh "$(dirname "$0")/blender" --background --python "$S" "$@"
