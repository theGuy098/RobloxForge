# Reconstruire les bâtiments géants dans Roblox Studio

Trois bâtiments : `bibliotheque`, `tour_guilde`, `cathedrale`. La méthode est la même pour les trois. Pour chacun, tout se trouve dans `nouveautés à intégrer/batiments/<nom>/` (ou `art/export/batiments/<nom>/` après une fabrication).

**À savoir avant de commencer** : la pose a été vérifiée hors de Studio (positions, orientation, échelle), mais jamais dans Studio lui-même. Commence par un seul secteur, dans une copie de ta place.

## Les fichiers

| Fichier | Rôle | Dans Studio ? |
|---|---|---|
| `kit_*.glb` | les pièces uniques : murs, voûtes, vitraux, meubles | **oui, tous** |
| `plan_<nom>.rbxmx` | l'assembleur et la position de chaque pièce, secteur par secteur | **oui** |
| `secteur_*.glb` | le bâtiment déjà monté, découpé en 4 ou 9 morceaux | seulement en secours (voir plus bas) |
| `<nom>.blend` | le bâtiment complet, pour le regarder ou le modifier dans Blender | non |
| `manifeste.json` | nombre de pièces, triangles, contenu des secteurs | non |

Pourquoi un kit ? Une travée de rayonnage posée 800 fois reste un seul mesh en mémoire. Importer le bâtiment entier d'un bloc serait bien plus lourd, et refusé par Roblox au-delà de 20 000 triangles par mesh.

## Étapes

1. **Ouvre une copie de ta place** dans Studio.
2. **Importe les kits.** Onglet *Avatar* ou *Home*, bouton *Import 3D* (Importer 3D), puis choisis chaque `kit_*.glb` du bâtiment.
   - Désactive toute option de fusion des meshes (*Merge Meshes*).
   - Laisse l'échelle et l'orientation proposées : l'assembleur les corrige grâce aux trois petits cubes `REPERE_…`. **Ne supprime et ne déplace pas ces cubes séparément.**
   - Ne renomme rien. Attends que tous les meshes soient chargés avant de continuer.
3. **Range les kits** : dans l'Explorateur, glisse les modèles importés dans `ServerStorage`.
4. **Insère le plan** : clic droit sur `ServerStorage`, *Insert from File…*, puis `plan_<nom>.rbxmx`. Un dossier `Plan_<nom>` apparaît.
5. **Pose un premier secteur.** Affiche la barre de commande (*View > Command Bar*) et colle :
   ```lua
   require(game.ServerStorage.Plan_bibliotheque.Assembleur).construire({ position = Vector3.new(0, 0, 0), secteurs = { "B1" } })
   ```
   `position` est le centre du bâtiment, à la hauteur du sol. La façade principale regarde vers +Z.
6. **Vérifie** : les pièces se touchent, un personnage marche sur le sol, il est arrêté par les murs (touche F5 pour essayer).
7. **Pose le reste** avec la même commande sans `secteurs`. Compte plusieurs minutes ; la fenêtre *Output* annonce chaque secteur terminé.
8. **Enregistre.** Tu peux ensuite retirer de `ServerStorage` les kits et le dossier `Plan_<nom>` : le bâtiment posé n'en dépend pas.

## Options de l'assembleur

| Option | Effet |
|---|---|
| `position = Vector3.new(x, y, z)` | centre du bâtiment au sol |
| `rotation = 90` | tourne le bâtiment, en degrés |
| `secteurs = { "A1", "B1" }` | pose seulement ces secteurs ; relancer un secteur le remplace |
| `creuser = true` | **vide le terrain** dans le volume des sous-sols. Obligatoire pour la prison de la cathédrale si elle est posée sur du terrain. Impossible à limiter ensuite : enregistre avant |
| `lumieres = false` | ne crée aucune lumière ponctuelle |
| `kits = { dossier }` | cherche les pièces dans ce dossier au lieu de tout `Workspace` et `ServerStorage` |

Garde la même `position` et la même `rotation` pour tous les secteurs d'un bâtiment. Si tu poses plusieurs bâtiments, importe et pose-les l'un après l'autre, en retirant les kits du précédent.

## Les secteurs

Vue de dessus, façade en bas. Colonnes de gauche à droite : A, B, C. Rangées de l'avant vers l'arrière : 1, 2, 3.

```
A3  B3  C3        A2  B2
A2  B2  C2        A1  B1
A1  B1  C1
   façade          façade
(9 secteurs)    (4 secteurs)
```

Le contenu de chaque secteur est décrit dans la fiche du bâtiment (`bibliotheque.md`, `tour_guilde.md`, `cathedrale.md`).

## Réglages indispensables

- `Workspace.StreamingEnabled = true`, avec `StreamingTargetRadius` vers 1 000 et `StreamingMinRadius` vers 256. Sans cela, un téléphone chargera tout le bâtiment.
- `Lighting.Technology` : *Future* ou *ShadowMap*. Une ambiance intérieure trop noire se corrige avec `Lighting.Ambient`.
- Essaie sur un vrai téléphone avant de publier : les performances n'ont pas été mesurées.

## En cas de problème

| Message ou symptôme | Cause probable |
|---|---|
| « Kit non importé ou cubes REPERE supprimés » | un `kit_*.glb` manque, ou il a été importé avec fusion des meshes |
| « Pièces absentes des kits importés » | des meshes ont échoué à l'import ou ont été renommés : réimporte le fichier concerné |
| Une seule grosse pièce à l'import | fusion des meshes activée |
| On tombe au travers du sol | le secteur n'a pas été posé par l'assembleur, qui crée aussi les blocs invisibles nommés `Collision` |
| Le terrain remplit le sous-sol | relance avec `creuser = true` |

**En secours, sans script** : importe les `secteur_*.glb`, qui contiennent les pièces déjà en place. Il faudra alors aligner les morceaux, régler matériaux, transparence, lumières et collisions à la main ; l'import sera long. À réserver à un coup d'œil.

## Modifier un bâtiment

Change `art/blender/batiments/<nom>.py`, puis :

```
sh tools/blender/blender --background --python art/blender/batiments/<nom>.py -- --final
python3 tools/batiments/verifier_assemblage.py <nom>
```

La deuxième commande exige `lune` (voir `rokit.toml`). Elle compare chaque pièce posée par l'assembleur avec le modèle Blender.

## Textures (à faire avant d'assembler les bâtiments)
Sans cette étape les bâtiments s'assemblent quand même, avec les matières simples de Roblox.

1. Envoyer les images : `python3 tools/assets/upload.py batiments` (164 images ; `ROBLOX_API_KEY` et `ROBLOX_CREATOR_ID` définies par le créateur dans l'environnement, jamais dans un fichier). Les identifiants vont dans `nouveautés à intégrer/batiments/textures/asset_ids.json`.
2. Écrire l'installateur : `python3 tools/batiments/gen_outils_textures.py "nouveautés à intégrer/batiments/textures/asset_ids.json" textures_batiments.rbxmx`.
3. L'insérer dans ServerStorage, puis dans la barre de commande : `require(game.ServerStorage.TexturesBatiments.Installer).installer()`.
4. Vérifier dans le Material Manager que les 41 matières `RF_...` ont leurs quatre cartes, puis poser une pièce d'essai avant le bâtiment entier.

À contrôler en premier dans Studio (simulé hors Studio seulement) : rendu de la variante sur `Glass`, et taille des carreaux sur les MeshParts.
