# Gestes d'armes : branchement

Drapeau `gestesArmes` (éteint). Coups normaux et coup final de six jeux de poses : épées, haches, lances, dagues, masses, bâtons. Fléaux, arcs, arbalètes et toutes les compétences gardent leurs poses.

## Lignes à ajouter
- `ServerConfig.lua`, table `features`, après `retoursCombat` :
  `gestesArmes = false, -- coups de base refaits : élan, frappe, tenue, retour (data/combat/gestes) ; à voir en Studio`
- `ServerConfig.lua`, profil d'essai voulu, après `"retoursCombat",` : `"gestesArmes",`
- `FeatureFlags.spec.lua` : suivre la règle du fichier pour un drapeau neuf.
- Rien dans les deux `init`, ni remote, ni texte.

## Défauts vus sur les planches, et corrigés
- Arme cachée par le corps à l'impact, l'image que l'arrêt sur image fige (épée 1, hache 1, masse 1, dagues 3 et 4).
- Dégâts donnés de dos : tour final de l'épée et coup 4 des dagues. L'épée finit son tour avant l'impact ; la dague fauche au ras du sol, de face, sans tour.
- Main gauche à travers le ventre ou le dos (hache, masse, même au repos) ; mains et manche dans la tête (hache 3, masse 3, bâton 4).
- Jambes figées d'un coup à l'autre : un pas par coup, bassin qui descend, buste qui s'arme.
- Fin molle : la pose de fin est tenue jusqu'au coup suivant, puis retour lent.
- Lance : coups 1 et 2 pareils ; le 2 part maintenant de l'épaule. Bâton 3 : moulinet illisible (un tour en 0,1 s) remplacé par un grand cercle par-dessus l'épaule.

## Comment c'est fait
- `data/combat/gestes/<arme>.lua` remplace des poses et des images clés. Durée, impacts, avance, annulation, marqueurs : lus dans `moves/`, jamais ici.
- `Choreo` : deux options de pose clé, `pas` (trajet résolu en route) et `tenir`. Aucune donnée d'origine ne les utilise.
- `AnimPlayer` : pendant un coup sur place, l'élan ne mélange plus les jambes avec la course (joueur local seulement).

## Tests
`GestesArmes`, `CombatAnim`, `CombatProfiles`.
Planche : `blender -b -P tools/combat/planches_armes.py -- epees art/preview/combat_anim`.
Mesures : `lune run tools/combat/poses_armes.luau apres - epees,haches`.

## À regarder dans Studio (téléphone)
Enchaînement complet de chaque arme, sur place puis en courant ; poignet et manches des armures ; traînée de l'arme ; petit arrêt au moment d'équiper.

## Non testé
Rien n'a été vu en jeu. Il reste un glissement des pieds sur les coups qui avancent beaucoup : épée 4 (2,5 à 3 studs, un peu plus qu'avant), lance 4, hache 3, masse 3. Préparer une arme demande plus de calcul (jusqu'à deux fois), étalé sur plusieurs images.
