#!/usr/bin/env bash
# Tous les tests, un fichier à la fois sur chaque cœur, les plus longs d'abord : même contrôle que
# `lune run tools/lune/run_tests`, en bien moins de temps. Code de sortie 1 si un test échoue.
# Usage : bash tools/tests_paralleles.sh [nombre de processus, 4 par défaut]
set -u
cd "$(dirname "$0")/.." || exit 2
N="${1:-4}"
DUREES="tools/lune/durees_tests.txt" # secondes par fichier ; ne sert qu'à l'ordre, un fichier absent passe en premier
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export T
un() {
	d=$(date +%s.%N)
	lune run tools/lune/run_tests --seulement "$1" >"$T/$1.txt" 2>&1 || echo "$1" >"$T/$1.echec"
	f=$(date +%s.%N); awk -v a="$d" -v b="$f" -v n="$1" 'BEGIN { printf "%.1f %s\n", b - a, n }' >"$T/$1.duree"
}
export -f un
LISTE="$(ls tests/*.spec.lua | sed 's#tests/##; s#\.spec\.lua$##')" # figée : un fichier ajouté pendant l'essai attend le suivant
echo "$LISTE" | awk -v f="$DUREES" '
	BEGIN { while ((getline l < f) > 0) { split(l, c, " "); d[c[2]] = c[1] } }
	{ print (($1 in d) ? d[$1] : 9999), $1 }' | sort -rn | cut -d' ' -f2 | xargs -P "$N" -I{} bash -c 'un {}'
[ "${ECRIRE_DUREES:-}" = 1 ] && cat "$T"/*.duree | sort -rn >"$DUREES"
cat "$T"/*.txt | awk '/^Total/ { p += $3; e += $5; n++ } END { printf "Total : %d passés, %d échoués (%d fichiers)\n", p, e, n }'
if ls "$T"/*.echec >/dev/null 2>&1; then
	for e in "$T"/*.echec; do n="$(cat "$e")"; echo "ÉCHEC : $n"; grep -A3 '^ÉCHEC' "$T/$n.txt" || tail -15 "$T/$n.txt"; done
	exit 1
fi
[ "$(ls "$T"/*.txt | wc -l)" = "$(echo "$LISTE" | wc -l)" ] || { echo "Des fichiers de test n'ont pas été lancés."; exit 1; }
