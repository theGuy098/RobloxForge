# Branchement : le cavalier et sa monture

**Drapeau** : `mounts` (existe, éteint). Aucun fichier réservé à modifier, aucun remote ni texte neuf.

**Fichiers** : neufs `src/shared/logic/montures/{Allures,Securite}.lua`, `src/shared/data/montures/RigsMontures.lua` (produit par `lune run tools/montures/generer_rigs`, à relancer si un `rig.json` change), `src/client/controllers/monture/{MontureModele,MontureAffichage}.lua`, `tests/Cavalier.spec.lua`, `tools/montures/*`. Modifiés : `MountController.lua`, `MovementController.lua` (`ride`), `MountService.lua`, `MountFlow.lua`.

**Bugs serveur corrigés** : vitesse de monture écrasée à chaque image par MovementController ; vitesse gardée après la descente ; galop presque sans fin une fois épuisé ; monture gardée par un nouveau personnage ; téléportation jamais signalée (`onTeleport` n'est appelé par personne) ; « InCombat » et « Indoors » posés par personne (désormais : coup reçu 6 s, toit proche, eau, siège, grande chute).

**Tests** : `lune run tools/lune/run_tests --seulement Cavalier MountFlow Mounts AntiCheat RemotesAudit`. Planche : `docs/reprise/branchement/cavalier_planche.jpg`.

**Lignes facultatives pour le pilote**
- Donjon et prison, après `MountService.start()` : `MountService.addBlocker(function(player) return if DungeonService.isInside(player) then "in_cave" else nil end)`.
- Attaquer en selle ne fait pas descendre tant que CombatService ne le dit pas : poser l'attribut `InCombat` à vrai pendant le combat suffit.

**Modèles** (à envoyer) : gabarit `ReplicatedStorage.MountVisuals.<id>` (Model, pièce `Racine`, Motor6D nommés comme dans `rig.json`, C1 identité). Absent : monture en blocs, même squelette, mêmes allures.

**Avant d'allumer** : le profil n'a pas de champ `mounts` (personne ne possède de monture) ; au téléphone, il n'y a aucun bouton pour monter (touche M seulement).

**Dans Studio** : monter avec M, marcher doucement, courir, sauter, descendre ; regarder un second joueur ; les jambes du cavalier (elles traversent-elles les sacs de la mule ?) ; les portes et les arches ; l'eau.

**Non testé** : tout ce qui tourne dans Roblox (affichage, Transform des avatars, rayons, MountService). Seuls la logique, les types et la planche sont prouvés. La collision reste celle du personnage au sol : la monture n'a pas de corps physique.
