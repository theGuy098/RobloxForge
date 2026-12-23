#!/usr/bin/env bash
# Erreurs de types Luau limitées aux fichiers donnés (chemins depuis la racine du dépôt).
# Usage : bash tools/types_fichiers.sh src/client/ui/PageManager.lua [autres fichiers]
# La carte des sources est écrite dans un fichier temporaire : aucun effet sur Rojo ni sur le dépôt.
set -u
cd "$(dirname "$0")/.." || exit 1
if [ $# -eq 0 ]; then echo "Donne au moins un fichier."; exit 2; fi
map="$(mktemp --suffix=.json)"
trap 'rm -f "$map"' EXIT
rojo sourcemap fusion.project.json -o "$map" > /dev/null || exit 1
errors="$(luau-lsp analyze --sourcemap="$map" --defs=tools/luau/globalTypes.d.luau --base-luaurc=.luaurc "$@" 2>&1 \
	| tr '\\' '/' | grep -F "$(printf '%s\n' "$@")" | sed -E 's/ \[game[^]]*\]//' | sort -u)"
if [ -n "$errors" ]; then
	echo "$errors"
	exit 1
fi
echo "Aucune erreur de type dans : $*"
