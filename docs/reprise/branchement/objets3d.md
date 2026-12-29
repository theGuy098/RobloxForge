# Vrais objets en main et dans le prologue (drapeau `objets3D`, éteint)

Éteint, ou modèles pas encore importés : objets en pièces et points lumineux d'aujourd'hui, rien ne change.

## Lignes à ajouter (pilote)
- `ServerConfig.lua`, `features`, sous `gestesVie` : `objets3D = false, -- vrais modèles en main et au prologue (ReplicatedStorage.ObjetsTenus, ObjetsHistoire) ; à voir en Studio`
- `tests/FeatureFlags.spec.lua` : `"objets3D"` aux deux listes où figure `"gestesVie"`.
- `EmoteData.lua`, objet `mug`, première ligne : `modele = "chope",` (puis retirer `mug` de `EN_PIECES` dans `tests/ObjetsTenus.spec.lua`).
- Rien dans les deux `init`, aucun remote, aucun texte.

Le drapeau ne joue aucun geste lui-même. Il faut aussi, selon l'objet : `gestesVie` et ses appels (récolte, pêche, cuisine : `docs/animations/gestes_vie_branchement.md`), `interfaceGestures` (carte, sac, carnet, contrat), `forgeGestes`, `emotes`, `story` (objets du prologue), `ouverture` (éclats du ciel).

## Import, session du PC (le lot est déjà préparé et essayé ici)
Mode d'emploi complet : `tools/studio/LISEZMOI_POSE.md`. À faire pour `objets3d_1` (42 objets tenus) puis `objets3d_2` (32 objets d'histoire) :
1. Envoyer `art/export/envoi/pose/objets3d_1_maillages.glb`, puis `python tools/carte/lots_village.py noter objets3d_1_maillages <numéro>`.
2. `python tools/carte/lots_village.py preparer objets3d_1 "objets_tenus/*"` (pour le 2 : `"objets_histoire/*"`), envoyer le `.rbxm` écrit, puis `noter objets3d_1 <numéro>`.
3. En Edit, sous verrou, jusqu'à « 0 restent » :
   `return require(game.ServerStorage._Outils_carte.Fabrique:Clone())(<numéro>, { secondes = 100, bib = "ModelesObjets3D" })`
4. Une fois les deux lots fabriqués, lancer `tools/studio/installer_objets3d.luau`. Attendu : « ObjetsTenus : 42 rangés », « ObjetsHistoire : 32 rangés », aucun « MANQUENT ».
5. Vérifier dans l'explorateur : `ReplicatedStorage.ObjetsTenus.pioche`, pivot à l'origine. Puis enregistrer la place et la publier comme d'habitude.

## Qui fait quoi
| Fichier | Rôle |
|---|---|
| `data/ObjetsTenusData` | quel modèle pour quel objet, pour quel point de l'histoire |
| champ `modele` dans `GestureData`, `gestes/Objets`, `ForgeAnimData` | clé vers cette table ; stations inchangées |
| `ui/HeldObjects` | prend le vrai modèle s'il est complet, sinon les pièces |
| `DialogueController` | objets au point de l'histoire ; l'éclat ramassé part avec le point, le poulailler reste |
| `OuvertureDecor` | éclats qui tombent, petit éclat qui vient vers la main |

`ForgeScene.lua` : **aucune ligne à changer**. Les anciennes pièces restent, invisibles ; il les colore et la pièce `Chaud` du modèle suit.

## Tests
`lune run tools/lune/run_tests ObjetsTenus`, puis `AnimVie`, `Gestes`, `ForgeAnim`, `MarqueAvantBras`, `Ouverture`.

## À regarder dans Studio
1. Pioche, canne, couteau, carte, sac : bien dans le poing, à l'endroit. Tous à l'envers : le demi-tour de l'import a été mal corrigé, refaire l'étape 3.
2. Forge : la lame et le lingot rougissent, le marteau non.
3. Carte : elle s'étire entre les mains, les bâtons restent aux poings.
4. Prologue : éclats, herbes et gravats posés au sol ; poulailler et poules dans la cour de Bastien, hors du potager ; ardoise à la halle.
5. Pêche : `PecheService` soude déjà une canne ; passer `sansOutils` tant qu'il le fait, sinon deux cannes.

## Restent sans vrai modèle, exprès
Lueurs de la marque, pincée de sel, toile d'étal, outils des habitants (balai, bêche, scie…).

## Livrés, pas posés
- `grand_tableau_a` (58 studs de haut) : à poser pour de bon avec `poser_modele.luau`, près de (-697, 2186). Les fleurs viennent toutes seules à ce point.
- `echelle_a` : il faut le mur exact. `livre_*`, `livret_a` : aucun point au sol dans cette scène. `montant_a`, `latte_a`, `jouet_a`, `cuvette_a` : dans la chambre, à la main. `fragment_plante`, `trace_a`, `bol`, `trousse_outils`, `bourse`, `lanterne_main`, `panier` : aucun geste ni effet ne les demande.

## Non testé
Rien n'a tourné dans Roblox : import, matières, place réelle des objets, fluidité. La première apparition d'un modèle peut arriver avec un léger retard, le temps du chargement.
