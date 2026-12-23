#!/usr/bin/env bash
# Sert le projet à Studio et redémarre Rojo s'il plante (bug connu de 7.7.1 : fichier temporaire créé puis supprimé
# dans un dossier surveillé, par exemple par `sed -i`). Arrêt : créer .claude/STOP_ROJO.
cd "$(dirname "$0")/.." || exit 1
while [ ! -f .claude/STOP_ROJO ]; do
	rojo serve fusion.project.json --port 34872
	echo "$(date '+%F %T') Rojo arrêté : redémarrage" | tee -a .claude/rojo_redemarrages.log
	sleep 3
done
