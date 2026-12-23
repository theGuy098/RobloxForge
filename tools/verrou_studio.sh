#!/usr/bin/env bash
# File d'attente équitable pour Studio (premier arrivé, premier servi).
# Usage :
#   bash tools/verrou_studio.sh prendre <nom> [attente_max_s]   attend son tour, puis pose le verrou (défaut 540 s)
#   bash tools/verrou_studio.sh rendre  <nom>                   rend le verrou, seulement s'il est à <nom>
#   bash tools/verrou_studio.sh reste   <nom>                   secondes avant le retrait automatique
#   bash tools/verrou_studio.sh etat                            qui tient le verrou, qui attend
# « prendre » peut finir sans le verrou (code 3) : relancer la même commande aussitôt, la place est gardée 2 min 30.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)/.claude"
lock="$root/studio.lock"; queue="$root/studio.file"
STALE=360     # verrou périmé après 6 min
TICKET=150    # ticket oublié après 2 min 30 sans nouvelle (il est touché toutes les 4 s pendant l'attente)
mkdir -p "$queue"
age() { echo $(( $(date +%s) - $(stat -c %Y "$1" 2>/dev/null || date +%s) )); }
owner() { awk '{print $1; exit}' "$lock/qui" 2>/dev/null; }
# Retrait atomique : le dossier est renommé d'un coup, donc un seul appelant peut le retirer.
drop_lock() { local old="$root/studio.ancien.$$.$RANDOM"; mv "$lock" "$old" 2>/dev/null && { rm -f "$old"/*; rmdir "$old" 2>/dev/null; }; return 0; }
clean() {
	if [ -d "$lock" ]; then
		if [ -f "$lock/qui" ]; then
			local before; before="$(cat "$lock/qui" 2>/dev/null)"
			# Relu juste avant le retrait : un verrou repris entre-temps n'est pas touché.
			[ "$(age "$lock/qui")" -gt "$STALE" ] && [ "$(cat "$lock/qui" 2>/dev/null)" = "$before" ] && drop_lock
		else [ "$(age "$lock")" -gt 15 ] && drop_lock; fi
	fi
	return 0
}
first() { ls "$queue" 2>/dev/null | sort | head -1; }
cmd="${1:-etat}"; name="${2:-}"
if [ -n "$name" ] && ! [[ "$name" =~ ^[a-z0-9_]+$ ]]; then echo "Nom refusé : lettres minuscules, chiffres et _ seulement."; exit 2; fi
case "$cmd" in
prendre)
	[ -z "$name" ] && { echo "Donne ton nom."; exit 2; }
	[ "$(owner)" = "$name" ] && { echo "Tu tiens déjà le verrou."; exit 0; }
	ticket="$(ls "$queue" 2>/dev/null | awk -F- -v n="$name" '$2 == n' | sort | head -1)"
	[ -z "$ticket" ] && { ticket="$(date +%s%N)-$name"; : > "$queue/$ticket"; }
	limit=$(( $(date +%s) + ${3:-540} ))
	while :; do
		touch "$queue/$ticket"
		for t in "$queue"/*; do [ -f "$t" ] && [ "$(age "$t")" -gt "$TICKET" ] && rm -f "$t"; done
		# Seul le premier de la file nettoie un verrou périmé.
		[ "$(first)" = "$ticket" ] && clean
		if [ "$(first)" = "$ticket" ] && mkdir "$lock" 2>/dev/null; then
			echo "$name $(date +%T)" > "$lock/qui"; rm -f "$queue/$ticket"
			echo "VERROU PRIS par $name à $(date +%T). À rendre avant 5 minutes."; exit 0
		fi
		[ "$(date +%s)" -ge "$limit" ] && { echo "Pas encore ton tour. Tiens : $(cat "$lock/qui" 2>/dev/null). File : $(ls "$queue" | sort | sed 's/^[0-9]*-//' | tr '\n' ' ')"; exit 3; }
		sleep 4
	done ;;
rendre)
	if [ "$(owner)" = "$name" ]; then drop_lock; echo "Verrou rendu à $(date +%T)."
	else echo "Le verrou n'est pas à toi (tenu par : $(cat "$lock/qui" 2>/dev/null))."; exit 1; fi ;;
reste)
	if [ "$(owner)" = "$name" ]; then echo "$(( STALE - $(age "$lock/qui") )) secondes avant le retrait."; else echo "Tu ne tiens pas le verrou."; exit 1; fi ;;
etat)
	echo "Tient : $(cat "$lock/qui" 2>/dev/null || echo personne)"; echo "File : $(ls "$queue" | sort | sed 's/^[0-9]*-//' | tr '\n' ' ')" ;;
*) echo "Commande inconnue : $cmd"; exit 2 ;;
esac
