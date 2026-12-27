# Nouveautés à intégrer dans Roblox Studio

**Commence par [`INTEGRATION.md`](INTEGRATION.md)** (marche à suivre complète) et [`ETAT.md`](ETAT.md) (ce qui est fait ou non).

Ce guide s'adresse à la session Claude qui a accès à Roblox Studio. Branche : `claude/gifted-faraday-yd9n2b`.
Rien ici n'a encore été ouvert dans Studio : tout a été contrôlé par simulation. Travaille dans une copie de la place.

| Lot | État |
|---|---|
| `materiaux/` : 2 294 matériaux (modèles 3D et images d'inventaire) | **prêt** |
| `batiments/` : bibliothèque, tour de la guilde, cathédrale et prison | **à importer**, formes secondaires encore à affiner (voir `ETAT.md`) |

Ce dossier n'est pas synchronisé par Rojo : rien n'arrive dans le jeu sans les étapes ci-dessous.

## 1. Code des matériaux

Déjà en place dans `src/` sur cette branche (données, butin, recettes, boutiques, forge, fiches). Rojo suffit.
À contrôler en jeu :
- un monstre ordinaire lâche les objets de son espèce, un boss les siens ;
- l'inventaire et le marché restent fluides ;
- la fiche d'un matériau affiche rareté, stats, usages et provenance ;
- une recette de drop apparaît à l'atelier dès qu'on possède son ingrédient.

## 2. Images d'inventaire (144 planches)

`materiaux/icones/planche_001.png` à `planche_144.png` : 1024 px, 16 images de 256 px chacune. `index.json` donne la place de chaque matériau.

1. Le créateur fournit lui-même sa clé par variables d'environnement. **Ne jamais l'écrire dans un fichier ni dans le chat.**
2. Depuis la racine du dépôt :
   ```sh
   python3 tools/assets/upload.py materiaux
   python3 art/blender/materiaux/assembler_planches.py --lua "nouveautés à intégrer/materiaux/icones" "nouveautés à intégrer/materiaux/icones/asset_ids.json"
   ```
   La seconde commande remplit `src/shared/data/MaterialIcons.lua`.
3. **Contrôle d'abord une seule planche** dans un `ImageLabel`. L'outil envoie des « Decal » : si l'image reste vide, le numéro est celui du décalque et non de l'image. Dans ce cas, récupère le vrai numéro dans la barre de commande, puis remplace-le dans `asset_ids.json` :
   ```lua
   print(game:GetService("InsertService"):LoadAsset(NUMERO):FindFirstChildWhichIsA("Decal", true).Texture)
   ```

Tant que `MaterialIcons.lua` est vide, l'interface garde ses pictogrammes : rien ne casse.

## 3. Modèles 3D (55 paquets)

`materiaux/modeles/*.glb` : 60 matériaux au plus par paquet, 152 à 1 800 triangles par matériau. Les `.json` décrivent leur contenu.

1. Importe les `.glb` avec *Import 3D*, sans fusionner les meshes et sans rien renommer (pièces nommées `<id>__<partie>`). Autre possibilité : `python3 tools/assets/upload.py materiauxmodeles`.
2. *Insert from File…* sur `ServerStorage` : `materiaux/outils_materiaux.rbxmx`.
3. Barre de commande :
   ```lua
   require(game.ServerStorage.OutilsMateriaux.Ranger).ranger()
   ```
   Le script crée `ServerStorage.ModelesMateriaux`, un modèle par matériau, avec couleur, matière et transparence. Il annonce combien manquent et peut être relancé après chaque paquet.
4. Contrôle un modèle de chaque sorte : verre, gelée, métal, lueur. Vérifie aussi l'échelle, prévue à environ 2 studs.

**À décider avec le créateur** : aucun script du jeu n'affiche encore ces modèles, le butin va directement dans l'inventaire. Ils peuvent servir au butin posé au sol, aux étals ou à une vue 3D de la fiche. Ne place pas les 2 294 modèles dans `ReplicatedStorage` : chaque joueur les chargerait tous. Copie seulement ceux qui servent.

## 4. Bâtiments

`batiments/<nom>/` contient les pièces (`kit_*.glb`) et le plan d'assemblage, `batiments/textures/` les 252 images. Deux donjons s'ajoutent aux trois bâtiments : les Archives Ensablées (`docs/chantiers/archives_ensablees.md`) et le Temple-Colosse (`docs/chantiers/temple_colosse.md`). Marche à suivre : `INTEGRATION.md`, étapes 3, 5 et 6. Les versions de secours et les fichiers Blender sont seulement dans les zips remis au créateur.
