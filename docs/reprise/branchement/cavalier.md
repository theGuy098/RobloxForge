# Branchement : le cavalier et sa monture

**Drapeau** : `mounts` (existe, éteint). Une ligne réservée à ajouter (voir « Écurie »).

**Fichiers** : neufs `src/shared/logic/montures/{Allures,Securite}.lua`, `src/shared/data/montures/RigsMontures.lua` (produit par `lune run tools/montures/generer_rigs`, à relancer si un `rig.json` change), `src/client/controllers/monture/{MontureModele,MontureAffichage}.lua`, `tests/Cavalier.spec.lua`, `tools/montures/*`. Modifiés : `MountController.lua`, `MovementController.lua` (`ride`), `MountService.lua`, `MountFlow.lua`.

**Bugs serveur corrigés** : vitesse de monture écrasée à chaque image par MovementController ; vitesse gardée après la descente ; galop presque sans fin une fois épuisé ; monture gardée par un nouveau personnage ; téléportation jamais signalée (`onTeleport` n'est appelé par personne) ; « InCombat » et « Indoors » posés par personne (désormais : coup reçu 6 s, toit proche, eau, siège, grande chute).

**Tests** : `lune run tools/lune/run_tests --seulement Cavalier MountFlow Mounts AntiCheat RemotesAudit`. Planche : `docs/reprise/branchement/cavalier_planche.jpg`.

**Modèles** (à envoyer) : gabarit `ReplicatedStorage.MountVisuals.<id>` (Model, pièce `Racine`, Motor6D nommés comme dans `rig.json`, C1 identité). Absent : monture en blocs, même squelette, mêmes allures.

**Dans Studio** : monter (M ou le bouton), marcher doucement, courir, sauter, descendre ; regarder un second joueur ; les jambes du cavalier (elles traversent-elles les sacs de la mule ?) ; les portes et les arches ; l'eau.

**Non testé** : tout ce qui tourne dans Roblox (affichage, Transform des avatars, rayons, MountService). Seuls la logique, les types et la planche sont prouvés. La collision reste celle du personnage au sol : la monture n'a pas de corps physique.

## Écurie et bouton (suite)

**Obtention** : mule à la fin de `c0_10`, étalon à la fin de `c4_03` (relu à chaque contrôle, rétroactif) ; montures à prix dont le modèle existe, chez Baïrek à Selvent (30 studs), débit unique. Champ de profil `mounts = { owned, chosen }`, facultatif, version inchangée (`DataSchema`, `DataHealth`).

**Fichiers** : neufs `logic/Ecurie.lua`, `ui/pages/EcuriePage.lua`, `data/textes/Montures.lua`, `tests/Ecurie.spec.lua`, `tools/interface/{controler,scene}_ecurie.luau`. Modifiés : `MountService`, `MountController` (bouton « Monter / À pied »), `remotes/Mounts.lua` (3 remotes), `RemoteService` (`observe` : une attaque fait descendre), `HudLayout` (`mount`), `MenuEntries` et `Hud.lua` (page au menu). Dans `MountService.start` : en donjon (`dungeons`) ou en prison (`crime`) on ne monte pas.

**Ligne réservée à ajouter**, dans la table `packs` de `src/shared/data/StringsExtra.lua` (sans elle, le menu montre la clé `ecurie_titre`) :

```lua
	Montures = optional("Montures", "mounts"),
```

**Tests** : `lune run tools/lune/run_tests --seulement Ecurie HudLayout InterfaceMobile TextesEnDur HudMenuEntries` ; `lune run tools/interface/controler_ecurie 640x360 tout`.

**Dans Studio** : acheter chez Baïrek (solde à l'écran), finir `c0_10`, bouton au téléphone, attaquer en selle, entrer en donjon.
