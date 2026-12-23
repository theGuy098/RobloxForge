# Contrat des modèles de monstres (ce que ModelAnimator et Poses attendent vraiment)

Pour les agents « bestiaire » (259 espèces statiques à refaire articulées) et « faune » (37 animaux).
Sources de vérité : `src/client/controllers/ModelAnimator.lua`, `src/shared/logic/monstres/Poses.lua` et `poses/*.lua`,
`src/shared/data/monstres/squelettes.lua`, `catalogue.lua`, `tools/studio/installer_rigs.luau` (constructeur de référence).
Un modèle qui respecte ce document s'anime sans autre code. Un écart se paie en poses fausses, pas en erreur.

## 1. Où il vit, comment il s'appelle
- `ReplicatedStorage.MonsterVisuals.<id>` : un `Model` nommé comme l'espèce du bestiaire (`rat_des_cales`).
  Un boss n'a PAS de modèle : c'est une variante (`variantOf`) du modèle de son espèce d'origine (ex. `vieux_crabe_roi` utilise `naufrage_errant`).
- Le catalogue (`catalogue.lua`) doit avoir une entrée au même id : `morphotype`, `taille`, `animParams`, `m1.membre`.
- Pas de script, pas de Humanoid, pas d'AnimationController (ModelAnimator les détruit). Attributs de modèle : libres, copiés.

## 2. Repère, échelle, pivots
- Repère du modèle : **avant = -Z**, haut = +Y, gauche du monstre = -X, droite = +X (`G` = gauche, `D` = droite dans les noms).
- Origine = point `Racine` : **au sol, au centre du tronc**, sur la verticale du centre de la boîte du monstre.
- Pieds au repos : le point le plus bas des pièces visibles touche Y = 0 (écart toléré 0,05 stud). `ModelAnimator.colle` rattrape ensuite
  le reste, dans la limite de 0,35 x hauteur : ce n'est pas une excuse pour livrer un modèle qui flotte.
- **Échelle réelle, 1 unité = 1 stud, aucun `ScaleTo` à faire.** Hauteur du modèle au repos (boîte des pièces visibles, tête et
  oreilles comprises, queue comprise) = `size` du bestiaire à 15 % près. Les poses sont exprimées en **fractions de cette hauteur** :
  un modèle de 3 studs dont la boîte en mesure 6 se plie deux fois trop.
- Axes : toutes les pièces d'articulation sont **alignées sur les axes du modèle** (rotation identité). Les rotations de pose
  sont donc des rotations autour des axes du modèle : rx = tangage (positif lève le museau), ry = lacet, rz = roulis.
- Pivot de chaque articulation = point où le segment tourne vraiment : épaule, coude, hanche, genou au centre de l'articulation
  anatomique, `Cou` à la base du cou, `Machoire` à la charnière, `Queue1` à l'attache. Un pivot au centre du segment fait tourner
  l'os autour de son milieu : le membre part de travers.

## 3. Pièces et articulations
- **Une `Part` invisible par articulation**, nommée exactement comme dans `squelettes.lua`, `Size` 0,1, `Transparency` 1,
  `CanCollide/CanQuery/CanTouch` faux, `Massless`. `PrimaryPart` = `Racine`, seule pièce `Anchored`.
- **Un `Motor6D` par articulation (sauf Racine)**, nommé comme l'articulation, `Part0` = parent du squelette, `Part1` = la Part de
  l'articulation, parenté sous `Part1`. `C0 = Part0.CFrame:ToObjectSpace(Part1.CFrame)`, **`C1 = identité`**, `Transform` laissé à
  zéro au repos (c'est la pose de repos du modèle). ModelAnimator ne lit ni ne règle rien d'autre.
- **Maillages** : `MeshPart` nommés `Monstre_<id>__<Articulation>__<role>`, soudés à la Part de leur articulation par un `Weld`
  (ModelAnimator convertit aussi les `WeldConstraint`) ; un Weld par maillage, `C0` = décalage articulation -> maillage.
  Plusieurs maillages par articulation sont permis (un par rôle de couleur). Tout maillage doit dépendre d'une articulation :
  un maillage sans joint ne bougera pas avec le corps (il est « libre », déplacé pièce à pièce, cher et faux).
- `<role>` = le rôle de couleur (`corps`, `ventre`, `corne`, `oeil`, `sombre`...). Les couleurs sont lues sur le maillage
  (`Color`, `Material`) : on les fixe au rôle près, voir `correctifs_couleurs.lua` pour les remplacements par rôle. Pas de
  `TextureID`, pas de couleur de sommet : le rendu vient de `Color`, `Material`, `Reflectance`.
- Découpe : un membre = au moins 3 segments (haut, milieu, bas) quand le morphotype en a (voir §4). Coudes et genoux visibles
  (maillage coupé au pivot, léger recouvrement) : un membre d'un seul bloc ne plie pas.

## 4. Articulations par morphotype (les noms sont ceux de `squelettes.lua`, parents d'abord)
| Morphotype | Chaîne | Ce que les poses animent réellement |
|---|---|---|
| Quadrupede | Racine > Bassin > Colonne > Poitrine > Cou > Tete > Machoire ; Bassin > Queue1 > Queue2 ; Poitrine > EpauleAv{G,D} > CoudeAv{G,D} > PatteAv{G,D} ; Bassin > HancheAr{G,D} > GenouAr{G,D} > PatteAr{G,D} | tout |
| Bipede, BipedeBestial, Massif | Racine > Bassin > Poitrine > Cou > Tete (+ Machoire pour BipedeBestial) ; Poitrine > Epaule{G,D} > Coude > Main (Massif : Poing) ; Bassin > Hanche > Genou > Pied. Massif : Racine > Bassin > Poitrine > Tete, sans Cou | tout (Bipede.lua) |
| Volant | Racine > Corps > Tete ; Corps > Aile{G,D} > BoutAile{G,D} ; Corps > Serre{G,D} | Corps, Tete, Aile, BoutAile, Serre |
| Flottant | Racine > Corps > Tete ; Corps > Bras{G,D} | Corps, Tete seulement (les bras suivent le corps) |
| Amorphe | Racine > Corps | Corps, échelle (écrasement, étirement) |
| Crustace, Hexapode, Octopode | voir `squelettes.lua` | **pattes animées** (`poses/Arthropode.lua`, cycle 4) : `P1..P3` / `Av,Mi,Ar` / `P1..P4` + `Cuisse<c>` et `Tarse<c>`, `PinceBras<c>` et `PinceMain<c>` (crabe), `Mandibules` (insecte), `Queue1`, `Queue2`, `Dard` (araignée). Repère de chaque patte : elle part du corps vers son côté ; avancer = rotation autour de Y du modèle, se lever = rotation autour de Z. Pivots au corps (cuisse) et au genou (tarse). Modèle sans ces articulations (un bloc) : le calque `VieStatique` fait trotter le corps entier |
| Serpentiforme | voir `squelettes.lua` | **corps entier seulement** (Racine, Tete) : pas d'ondulation par anneau tant que sa pose n'est pas écrite. Poser quand même toutes les articulations, elles serviront |

Règles : un nom d'articulation absent du modèle est ignoré sans erreur (la pose est perdue, pas le jeu). Un morphotype faux
dans le catalogue donne la mauvaise marche. Un modèle qui n'a AUCUN `Motor6D` est « statique » : tout bouge d'un bloc par
`Racine` puis `Corps`/`Bassin` (voir `VieStatique`) ; c'est le repli, pas la cible.

## 5. Attributs et rendu
- Le serveur ne place pas le modèle : il pose un Part-ancre (`Species`, `AnimState`, `AttackKind`...) et le client clone le gabarit
  (liste dans `types.lua`). Ne mettre aucun attribut de jeu sur le modèle.
- Boss / variante : `MonsterVisuals` applique proportions, buste penché et contour (pas de pièce ajoutée). Un modèle ne doit donc
  pas contenir de couronne ni de pièce « de boss ».
- Budget mobile : moins de 10 000 triangles par modèle (visé : 3 000), au plus 40 MeshParts (le suivi du contact au sol regarde
  24 pièces basses), aucune pièce transparente autre que les articulations, `CastShadow` faux sur les petites pièces.
- Lisibilité : silhouette reconnaissable à 60 studs, pas de grande surface unie de plus de 40 % du volume, couleurs franches
  (jamais noir pur : valeur >= 0,2 ; `Teinte.ajuster` relève les couleurs trop sombres des statiques, mais pas des modèles riggés).

## 6. Vérifier un modèle avant de le rendre
1. `tools/monstres/studio/planche_debutant.luau` (`IDS = { "<id>" }`, `SYNCHRO = true`) : 6 poses (repos, marche G, marche D,
   préparation du coup, coup reçu, mort), écart au sol mesuré par pose : **au plus 0,1 stud**.
2. Hauteur de boîte contre `size` du bestiaire (15 %), 0 maillage libre (`ModelAnimator.new(model).libres` vide), moins de
   10 000 triangles.
3. Capture à 60 studs : la silhouette se reconnaît.
4. Test Lune : `lune run tools/lune/run_tests.luau Catalogue` (une entrée catalogue par modèle).

## 7. Gestes d'animaux (module `logic/monstres/Gestes.lua`, données `data/monstres/gestes_animaux.lua`)
Ajoutés par-dessus la pose du morphotype, sans nouvelle articulation. Un modèle d'animal doit donc avoir les joints ci-dessous ;
sans eux le geste disparaît (rien ne casse) :
| Geste (clé de gestes_animaux) | Quand | Joints lus |
|---|---|---|
| `famille = "brouter"` (Quadrupede herbivore) | repos : tête au sol, mâchoire, puis tête levée en alerte, regard qui balaie (cycle de 12 s) | Poitrine, Cou, Tete, Machoire |
| `famille = "picorer"` (Volant au sol) | repos : séries de coups de bec, puis regard autour (cycle de 7 s) | Corps, Tete |
| `envol = true` (oiseau de terre) | course : l'oiseau décolle en 1,1 s, ailes battantes, serres repliées | Racine, AileG/D, BoutAileG/D, SerreG/D |
| `nage = true` | dès que le sol sous le monstre est de l'eau (relevé d'un voxel toutes les 0,6 s, proche seulement) : corps enfoncé de 28 %, cou relevé, pattes qui pagayent | Racine, Cou, EpauleAvG/D, HancheArG/D |
| `fuite = true` (Quadrupede) | course : galop tête haute (allure `fuite` de poses/Quadrupede) | tous les joints du squelette |
Un modèle statique reçoit seulement un décalage de `Racine` (révérence, tangage, enfoncement). Pour qu'une espèce ait ces gestes, ajouter une
ligne dans `gestes_animaux.lua` (et une entrée `catalogue.lua` au même id : sans elle le morphotype est « Generique » et l'allure `fuite` n'est pas appliquée) ; aucun code à toucher. Hauteur de tête : au repos la tête doit être à sa place anatomique, car la pose
de broute ajoute -0,75 rad au cou et -0,35 rad à la tête : un cou trop court ou une tête déjà baissée ne touche pas le sol.

## 8. Ce que ce contrat ne couvre pas
- Les crustacés, hexapodes, octopodes et serpents n'ont pas encore de poses de membres (§4).
- Le rendu final dépend de l'éclairage de la place (Exposure, Atmosphere, ColorCorrection) : les couleurs des modèles sont exactes
  (écart moyen de 1/255 avec les GLB) mais paraissent délavées avec l'éclairage actuel (voir le rapport du cycle 3).
- `require` garde le code en cache dans une session de Studio : pour tester un module modifié, en charger une copie (`:Clone()`).
