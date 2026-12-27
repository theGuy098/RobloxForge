# Poser une ville avec les modèles d'Atelier

Trois outils, déjà installés dans `ServerStorage._Outils_carte` (Fabrique, Poseur, Verif). Copies du dépôt : `tools/studio/{fabrique_village,poser_village,verifier_collisions}.luau`. Ne les modifie pas : demande à `pose`.

## 1. Préparer les fichiers (sans Studio)
```
python tools/carte/importer_modeles.py controler cote_port/capitainerie   # faces, poids, couleurs
python tools/carte/lots_village.py preparer cote_1 cote_port/capitainerie cote_port/auberge_ancre
```
`preparer` ajoute seul les intérieurs et les vantaux, mesure la solidité et liste les GLB qui manquent en ligne.
4 à 8 bâtiments par lot. Donne à tes lots ton nom de ville : `cote_1`, `nord_2`.

## 2. Envoyer (verrou Studio, `open_cloud_invoke`)
Tous les GLB d'un lot partent en **un seul fichier** : deux envois par lot au lieu de vingt.
1. `preparer` a écrit `art/export/envoi/pose/<lot>_maillages.glb` : POST `/assets/v1/assets`, champ de fichier `fileContent`, scopes `asset:read` et `asset:write`, corps `{"request":{"assetType":"Model","displayName":"<lot>_maillages","description":"Decor","creationContext":{"creator":{"userId":"3490173567"}}}}`.
2. Note l'opération dans ton journal, lis `/assets/v1/operations/<id>` jusqu'à `done`, puis `lots_village.py noter <lot>_maillages <assetId>`.
3. Relance `preparer` (il écrit `<lot>.rbxm`), envoie ce fichier de la même façon, puis `lots_village.py noter <lot> <assetId>`.

20 Mo au plus par fichier. Un GLB déjà noté ne se renvoie jamais. `envois_modeles.json` est partagé : une commande `noter` ou `controler` à la fois, sans l'éditer à la main.

## 3. Fabriquer la bibliothèque (Studio, sous verrou)
```lua
return require(game.ServerStorage._Outils_carte.Fabrique:Clone())(NUMERO_DU_LOT, { secondes = 100, bib = "ModelesCote" })
```
Relance jusqu'à « 0 restent ». Une bibliothèque par ville.

## 4. Poser
```lua
return require(game.ServerStorage._Outils_carte.Poseur:Clone())({
	dossier = "Cote.Mareval", -- sous Workspace.Carte
	bib = "ModelesCote",
	solDessous = nil, -- case de matière sous les bâtiments à la place de l'herbe (30 au Val d'Aube)
	arbres = nil, -- dossier d'arbres à dégager (rangés dans ServerStorage.ArbresDeplaces)
	couloirs = {}, -- rues sans arbre : { demi-largeur, x, z, x, z, ... }
	poses = [[
capitainerie -27400 1010 90
auberge_ancre -27350 980 -45 mur=238,222,188 cle=auberge
	]],
})
```
- Façade vers +Z à 0°, vers +X à 90°. Clés d'une pose : `y=`, `sol=garder` (quai, pont, sol déjà plat), `mur=`, `toit=`, `cle=`, `avec=modele@x,y,z`.
- Le sol est mis à plat sous l'emprise, avec un raccord de 18 studs ; ses matières peintes restent. Pose APRÈS le terrain.
- Relancer remplace la même clé, sans doublon. Mieux vaut 3 ou 4 bâtiments par appel : la place reste propre.

## 5. Vérifier (obligatoire)
```lua
return require(game.ServerStorage._Outils_carte.Verif:Clone())({ workspace.Carte.Cote.Mareval.auberge }, 200)
```
Attendu : « 0 pièce traversable », peu de rayons sur du vide, portes à « 0 passage bouché ». Puis une capture à hauteur de joueur, et une ligne par lot dans `docs/chantiers/RETOURS_STUDIO.md`.

## Ce que contient un bâtiment posé
`Visuel` (maillages, version lointaine SLIM), `Collisions` (boîtes invisibles), `Points` (attaches `PointCarte`), un modèle par intérieur (`InterieurCarte`), un modèle `Porte_<nom>` par battant (`PorteCarte`, attributs `Ouvrable`, `Ouverte`, `AngleOuvert`, pivot sur les gonds).

## Pièges connus
- Solidité : « maillage » = collision calculée sur les faces ; elle bouche les embrasures, donc jamais sur les murs d'un bâtiment ouvert. `preparer` s'en charge et écrit « À RELIRE » s'il reste un trou.
- Studio refuse les adresses 127.0.0.1 : tout passe par un modèle envoyé.
- `CreateMeshPartAsync` est lent : compter 5 à 15 s par bâtiment.
- Un script de plus de 5 min perd le verrou : utilise `secondes`.
