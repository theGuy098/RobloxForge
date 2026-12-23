# Organiser un long travail

## Avec des sous-agents
Seulement si le créateur en demande.
- **Un bâtiment = un agent = un script.** Aucun fichier partagé modifié en même temps, sauf ajouts compatibles.
- **Un brief écrit** (`docs/batiments/BRIEF.md`), pas de longues consignes répétées dans les messages : dimensions, limites, qualité, règles, livrables, rapport.
- Interdits : commit, envoi vers Roblox, téléchargement, sous-agents en cascade.
- Demander un rapport court et honnête : vu, pas vu, défauts restants.
- **Ne pas croire le rapport** : relancer soi-même la vérification d'assemblage et regarder les images.
- Donner des retours précis, lieu par lieu : « bains : dalles de sol mal posées, jets trop épais ».
- Toujours garder un export valide, pour pouvoir livrer à tout moment.

## Machine
- 4 cœurs : trois ou quatre Blender au plus en même temps, rendus sur un fil.
- Ébauches en 960 × 540 et 8 échantillons ; vues finales en 1 280 × 720 et 24 échantillons. Les textures multiplient le temps de rendu par quatre environ.
- Rendus longs en arrière-plan. `verrou.sh` met en file les séries.

## Sauvegarde
Le conteneur est temporaire : committer les sources à chaque étape vérifiée. Les exports se refont à partir des scripts ; les livrer sans doublons dans l'historique git.

## Limites d'usage
Travailler par lots courts et livrables. Programmer une reprise après la remise à zéro. À la reprise : état de git, processus en cours, dernières images, puis relance.

## Validation du créateur
Montrer tôt et souvent. Valider une **pièce témoin** avant d'appliquer un style partout : refaire une pièce prend des minutes, refaire trois bâtiments prend des heures.
