# Poses des compétences de classe (agent `anim_joueur`)

**Drapeau `animCompetences`**, éteint = comme avant. Ne touche ni aux dégâts, ni aux recharges, ni aux gestes d'armes (`gestesArmes`).

**Avant** : toutes les compétences partageaient 10 poses, qui rejouaient le 1er, le 2e ou le dernier coup de l'arme tenue.
**Maintenant** : un geste par compétence des 42 classes de combat (élan, frappe, suite, retour en garde), avec une allure par classe (massier bas et large, duelliste droit et de profil...). Marche avec les douze armes, à gauche comme à droite. Arc et arbalète gardent leur tenue de tir.
La frappe tombe à l'instant où l'effet et la zone s'affichent (`VfxRules.timing`). Le serveur, lui, applique les dégâts dès l'appui : inchangé.

## Lignes à ajouter (pilote)
- `ServerConfig.lua`, `features` : `animCompetences = false, -- un geste propre à chaque compétence de classe` ; profil `tranche` : `"animCompetences",`.
- `tests/FeatureFlags.spec.lua` : déclarer le drapeau aux deux endroits, comme `animMonstres`.
- Rien dans les `init`, ni remote, ni texte.

## Fichiers
Neufs : `src/shared/data/combat/PosesCompetences.lua` (les gestes, à retoucher ici), `src/shared/logic/combat/GestesCompetences.lua` (calcul, sur le moteur `Choreo` existant), `src/client/controllers/combat/GestesClasse.lua`, `tests/GestesCompetences.spec.lua`, `tools/lune/planche_competences.luau`, `tools/animations_planche_competences.py`, `docs/animations/apercus/competences_*.png`.
Modifiés, quelques lignes : `Performer.lua` (`pose` reçoit l'identifiant), `VfxController.lua` (le transmet, lance la préparation).

**Une nouvelle compétence** : ajouter sa ligne dans `PosesCompetences.gestes`, sinon le test échoue.

## Tests
`lune run tools/lune/run_tests --seulement GestesCompetences` (environ 55 s de calcul, plus de 2 minutes si la machine est chargée), puis `CombatAnim CombatProfiles Skills FeatureFlags`.
Vérifié : impact, élan, retour exact en garde, coudes et genoux, arme hors du corps (0,3 stud) et du sol (0,4), aucune paire de compétences semblable. Avec les douze armes : compétences des classes communes, niveaux 1 et 10 seulement.

Refaire une planche : `lune run tools/lune/planche_competences /tmp/a.json epeiste,archer`, puis `python3 tools/animations_planche_competences.py /tmp/a.json sortie.png`. Colonne orange = impact.

## À regarder dans Studio (rien n'y a été essayé)
1. Les classes communes à l'arrêt : la frappe tombe avec l'effet.
2. En courant : les jambes suivent la course (règle d'`AnimPlayer`), seul le haut du corps fait le geste.
3. Changer d'arme puis lancer aussitôt une compétence : l'ancienne pose peut sortir une fois, le temps du calcul. Pareil pour la première compétence vue chez un autre joueur.
4. Sur téléphone : pas d'à-coup dans la seconde qui suit un changement d'arme (un geste calculé par image, 3 ou 4 au total ; coût sur téléphone non mesuré).
5. Arc en main avec une classe de mêlée : lisible mais étrange par nature.

**Limites** : sur les préparations de 0,12 s, l'élan dure 4 images ; la pointe ou un pied peut mordre le sol d'un tiers de stud une image. Les classes rares et épiques n'ont été contrôlées qu'avec l'arme de leur classe, ou l'épée.
