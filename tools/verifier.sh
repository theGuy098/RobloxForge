#!/bin/sh
# Vérification complète avant un envoi : format, types, construction Rojo et tous les tests, en parallèle.
# Usage : sh tools/verifier.sh [nombre de parts, 4 par défaut]. Code de sortie 0 si tout est vert.
# Outils attendus dans le PATH : stylua, lune, rojo, luau-lsp, selene (voir rokit.toml).
export LC_ALL=C
cd "$(dirname "$0")/.." || exit 2
N="${1:-4}"
T="$(mktemp -d)"
run() { nom="$1"; shift; if "$@" >"$T/$nom.txt" 2>&1; then echo ok >"$T/$nom.etat"; else echo echec >"$T/$nom.etat"; fi; }
# Le dépôt contient des défauts anciens de format et de types : seuls les fichiers modifiés depuis la branche
# de référence sont contrôlés pour le format, et seules les erreurs de types nouvelles font échouer.
# Mettre à jour la liste connue : sh tools/verifier.sh --types-connus
CONNUS=tools/luau/types_connus.txt
REF="$(git merge-base HEAD "${VERIF_REF:-origin/main}" 2>/dev/null || git rev-parse HEAD)"
fichiers() { { git diff --name-only --diff-filter=d "$REF" -- src tests; git ls-files -o --exclude-standard -- src tests; } | grep '\.lua$' | sort -u; }
format() { f="$(fichiers)"; [ -z "$f" ] || echo "$f" | xargs stylua --check; }
analyse() {
	[ -f tools/luau/globalTypes.d.luau ] || { mkdir -p tools/luau; curl -sSL -o tools/luau/globalTypes.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau; }
	rojo sourcemap default.project.json -o sourcemap.json &&
		luau-lsp analyze --definitions=tools/luau/globalTypes.d.luau --sourcemap=sourcemap.json --base-luaurc=.luaurc src 2>&1 |
		grep -E '^[^ ].*\([0-9]+,[0-9]+\): ' | sed -E "s#^$PWD/##; s# \[game/[^]]*\]##"
}
sans_ligne() { sed -E 's/\([0-9]+,[0-9]+\)//' | sort | uniq -c | sort; }
types() {
	analyse >"$T/analyse.txt"
	[ -s "$T/analyse.txt" ] || [ ! -s "$CONNUS" ] || { echo "analyse vide : outil en panne ?"; return 1; }
	sans_ligne <"$T/analyse.txt" >"$T/a.txt"
	# Fichier modifié : ni erreur d'un genre nouveau, ni erreur connue en plus grand nombre. Fichier intact : seul
	# un genre nouveau compte, car le nombre d'erreurs d'un gros fichier généré varie d'une analyse à l'autre.
	fichiers >"$T/modifies.txt"
	nouveaux="$(awk '
		FILENAME == ARGV[1] { modifie[$0] = 1; next }
		{ n = $1; ligne = $0; sub(/^ *[0-9]+ /, ""); f = $0; sub(/:.*/, "", f) }
		FILENAME == ARGV[2] { connu[$0] = n; next }
		!($0 in connu) || ((f in modifie) && n > connu[$0]) { print ligne }
	' "$T/modifies.txt" "$CONNUS" "$T/a.txt")"
	[ -z "$nouveaux" ] || { echo "$nouveaux"; echo "--- lignes ---"; echo "$nouveaux" | sed -E 's/^ *[0-9]+ //; s/:.*//' | sort -u | while read -r x; do grep -F "$x(" "$T/analyse.txt"; done | head -40; return 1; }
}
if [ "$1" = "--types-connus" ]; then analyse | sans_ligne >"$CONNUS"; wc -l "$CONNUS"; rm -rf "$T"; exit 0; fi
run format format &
run types types &
run construction rojo build default.project.json -o "$T/build.rbxl" &
[ -f roblox.yml ] && { run lint selene src tests & }
i=1
while [ "$i" -le "$N" ]; do run "tests$i" lune run tools/lune/run_tests --part "$i/$N" & i=$((i + 1)); done
wait
code=0
for e in "$T"/*.etat; do
	nom="$(basename "$e" .etat)"
	if [ "$(cat "$e")" = ok ]; then echo "OK     $nom  $(grep '^Total' "$T/$nom.txt")"; else
		echo "ECHEC  $nom"; grep -A1 '^ÉCHEC' "$T/$nom.txt" | head -40; case "$nom" in tests*) tail -5 "$T/$nom.txt";; *) tail -25 "$T/$nom.txt";; esac; code=1; fi
done
[ -f roblox.yml ] || echo "(lint Selene non lancé : roblox.yml absent, faire « selene generate-roblox-std »)"
rm -rf "$T"
exit $code
