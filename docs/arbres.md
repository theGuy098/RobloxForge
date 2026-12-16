# Arbres et buissons d'Orrevane (modèles Blender)

Générés par script (aucun asset externe, aucune dépendance nouvelle) :

| Fichier | Rôle |
|---|---|
| `art/blender/trees.py` | 54 arbres (24 espèces), outils géométriques partagés |
| `art/blender/bushes.py` | 25 buissons et sous-bois (13 types) |
| `art/export/arbres/*.glb` | un GLB par modèle |
| `art/export/arbres/manifeste.json` | triangles par pièce, tailles, couleurs par défaut, régions |
| `art/export/arbres/apercus/*.png` | un rendu par famille, à comparer à `art/references/arbres_reference.png` |

Régénérer : `blender --background --python art/blender/trees.py` puis `... bushes.py` (environ 5 min avec les rendus). Options après `--` : `--only chene,sapin`, `--no-render`, `--previews-only`, `--fast` (rendu basse qualité), `--prev-dir <dossier>`, `--cols N`. Les deux scripts écrivent dans le même `manifeste.json` (chacun remplace sa catégorie). Le GLB d'un modèle est reproductible : la graine est `"<espèce>-<n>"`.

**Rien n'est envoyé sur Roblox** : ces GLB sont des fichiers locaux. L'upload/import demande l'accord du créateur.

## 1. La référence, telle que je la lis

`art/references/arbres_reference.png` : deux arbres de style dessin animé sur fond de ciel bleu, sol gris dallé, ombre portée feuillue.

- **Gauche (vert)** : gros tronc bas avec empattement de racines, qui se **divise en V** vers 25 % de la hauteur en deux maîtres-brins courbes ; quelques branches fines visibles qui partent des brins et portent des **plaques de feuillage horizontales** (étages) ; une longue branche latérale basse. Couronne en 6 à 8 amas aplatis, plus larges que hauts, qui se chevauchent. Largeur ~ hauteur.
- **Droite (orange, automne)** : **tronc droit** épais à écorce claire, couronne en **pyramide d'étages** (4 à 5 niveaux d'amas horizontaux, de plus en plus petits vers le haut). Même grammaire, autre silhouette.
- **Feuillage** : feuilles d'érable pointues (5 lobes) en **grappes denses** ; l'amas est lisible comme une masse (jamais une boule lisse), bord déchiqueté, dessus clair et dessous sombre. Pas de trous : on ne voit presque pas le ciel à travers.
- **Palette** : vert vif (feuilles ~ 60,200,30 clair / 30,140,20 sombre), orange (250,170,30 / 220,90,20), écorce brun chaud (190,140,80), très saturée.

## 2. Grammaire formelle

Un arbre = un **squelette** (tronc, charpentières, rameaux) + des **amas de feuillage** posés sur le squelette. Tout est tiré d'une graine ; les plages `(a, b)` sont tirées par graine (entiers : `randint`, flottants : `uniform`).

### 2.1 Style `broad` (feuillus, pins parasols, arbres morts, mangrove, jungle)

| Paramètre | Sens |
|---|---|
| `H`, `R` | longueur du tronc jusqu'au sommet (studs, hors amas) ; rayon de base |
| `flare`, `roots`, `root_mul`, `root_reach`, `root_z` | empattement (rayon multiplié à la base), nombre de racines apparentes, leur rayon relatif, leur portée relative à `R`, leur hauteur de départ (contreforts de jungle : `R` et `root_mul` grands) |
| `lean`, `wig` | inclinaison initiale, tortuosité (bruit par segment) |
| `fork_p`, `fork_h`, `leaders` | probabilité de **fourche** (tronc qui se divise en V comme la photo), hauteur de la fourche (fraction de `H`), nombre de maîtres-brins (2 à 3), courbés vers le haut (tropisme) |
| `nb`, `start` | nombre de charpentières ; hauteur du premier départ (fraction du brin) |
| `elev` = (haut, bas) | angle depuis la verticale en haut / en bas du tronc : les branches basses sont plus horizontales |
| `reach`, `profile` | longueur des charpentières ; profil `cone` (pyramide d'étages, arbre de droite), `round`, `flat`, `umbrella` |
| `btrop` | tropisme des branches (> 0 relève, < 0 fait pendre) |
| `nsub`, `sublen` | rameaux par charpentière (ordre 2) ; longueur relative |
| `lobe`, `squash` | rayon des amas aux extrémités ; aplatissement vertical (0,5 = plaque comme la photo, 0,22 = acacia) |
| `fill`, `core` | probabilité d'amas intermédiaires sur la branche ; probabilité d'un gros amas central (remplit le cœur) |
| `drape` | lanières pendantes par amas (saule, arbre de brume) |
| `stilts` | racines-échasses arquées (palétuvier) |
| `twigs`, `nolobes` | brindilles terminales sans feuillage (arbres morts, brûlés) |
| `accent` | `fruit`, `fleur`, `marques` (bouleau), `braises` (cendre) |

Construction : tronc (courbe à rayon décroissant, 7 faces) ; fourche éventuelle ; `nb` charpentières réparties à l'angle d'or avec inclinaison fonction de la hauteur ; `nsub` rameaux par charpentière (angle 32 à 58 deg, biais vers le haut) ; un amas à chaque extrémité (rayon pondéré par la longueur de la branche), au sommet de chaque brin, éventuellement au milieu des branches et au centre de la couronne.

### 2.2 Autres styles

- **`conifer`** (sapin, épicéa, mélèze) : tronc droit ; `tiers` étages entre `start` (fraction nue) et la pointe ; chaque étage est une **jupe festonnée** (2 x `lobes_n` points alternant pointes pendantes et creux), rayon `rbase * (1 - t)^pw`, hauteur `tier_h`, retombée `droop`. Bande centrale éclairée en `Foliage_B`, sommet et dessous en `Foliage_A`.
- **`column`** (peuplier, cyprès) : tronc court + `n` amas empilés (ellipsoïdes allongés, `squash` > 1) dont le rayon suit `sin(pi * t^skew)^pw` ; `rmax` rayon maximal.
- **`palm`** : tronc arqué annelé, `fronds` palmes (arcs avec retombée, bords en zigzag, double face), noix en `Accent`.
- Le **pin sylvestre** est un `broad` à départ de branches très haut (`start` 0,7) et amas plats.

### 2.3 Amas de feuillage (le cœur du rendu)

Un amas = **un cœur** (ellipsoïde bosselé de 32 triangles, à 72 % du rayon) + **cartes-feuilles** (losanges de 2 triangles, orientation et inclinaison aléatoires) posées à sa surface à 97-112 % du rayon, ce qui fabrique le bord déchiqueté. Cartes du dessus en `Foliage_B` (clair), dessous en `Foliage_A` (sombre) : l'éclairage « peint » est dans la géométrie, pas dans une texture. Le nombre de cartes par amas est calculé pour **consommer exactement le budget de triangles** de l'arbre (proportionnel à la surface de l'amas) ; la taille des cartes s'adapte au nombre.

## 3. Pièces nommées et couleur en jeu (important pour Luau)

Chaque GLB contient un nœud racine `Arbre_<espece>_<NN>` (ou `Buisson_<type>_<NN>`) et, dessous, au plus quatre `MeshPart` aux noms **exacts** :

| Nom de la pièce (et du matériau) | Contenu | Couleur par défaut |
|---|---|---|
| `Trunk` | tronc, branches, racines, tiges, ronces | `couleurs_defaut.Trunk` du manifeste |
| `Foliage_A` | cœurs d'amas, dessous des feuilles, bas des jupes de conifères | idem |
| `Foliage_B` | dessus des feuilles, bande éclairée des étages | idem |
| `Accent` | **facultatif** : pommes, fleurs, marques du bouleau, braises, baies, épis | idem |

Les pièces absentes (arbre mort sans feuillage, par exemple) n'existent pas : toujours tester `FindFirstChild`. Aucune texture n'est cuite et aucun vertex color n'est utilisé : une pièce = une couleur uniforme, donc `part.Color = Color3.fromRGB(...)` (et `Material`) suffit. La couleur de départ est portée par le matériau du GLB (Principled BSDF, base color, rugosité 0,92, non métallique) ; la façon exacte dont l'importeur Roblox la reporte sur la pièce n'est pas vérifiée, mais `Color` la remplace de toute façon.

Exemple de recoloration (proposition, non écrite dans le dépôt) :

```lua
local function tint(model: Model, palette: { Trunk: Color3?, Foliage_A: Color3?, Foliage_B: Color3?, Accent: Color3? })
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local c = palette[d.Name]
			if c then d.Color = c end
		end
	end
end
-- automne : tint(clone, { Foliage_A = Color3.fromRGB(204, 80, 18), Foliage_B = Color3.fromRGB(250, 164, 34) })
```

Les teintes de départ de chaque modèle sont dans `manifeste.json` (`couleurs_defaut`), à saisonnaliser par graine ou par biome (variation HSV de quelques % pour éviter l'effet « clone »).

## 4. Budget, échelle, orientation

- **Triangles** : `art_pipeline.md` §9 n'a pas encore figé de budget par arbre (« à mesurer en phase G ») ; j'ai donc appliqué celui de la tâche : **≤ 3 000 par arbre, ≤ 800 par buisson**, vérifié par `assert` à la génération et reporté dans le manifeste. Arbres : min **424** (palmier) à max **2 976** ; conifères 806 à 1 278 ; arbres morts 1 291 à 1 680. Buissons : voir manifeste (≈ 270 à 770). Aucune pièce unique ne dépasse 1 600 triangles (limite Roblox : 20 000 par mesh).
- **Unité** : 1 unité Blender = 1 stud, pied du tronc en (0, 0, 0) (racines enfoncées de 0,5 sous le sol), Z haut dans Blender (le GLB est en Y haut). Hauteurs : feuillus 17 à 28, fruitiers 11 à 15, conifères 28 à 44, jungle ~ 38, buissons 1 à 7. À valider à l'import : échelle du Studio 3D Importer (1 unité glTF = 1 stud attendu, **non vérifié**).
- **Double face** : les cartes sont orientées vers l'extérieur (visibles de l'extérieur sans double face) ; les éléments minces vus des deux côtés (brins d'herbe, pinnules de fougère, palmes, lanières de saule) sont **dupliqués en face arrière** dans la géométrie, sans dépendre du drapeau `doubleSided` du matériau (que le GLB pose à vrai ; sa prise en compte par l'importeur Roblox n'est pas vérifiée).

## 5. Catalogue (54 arbres, 24 espèces)

Région = région de `bible_monde.md` §3.3 ou continent (`ysmark`, `sahrane`, `thornavel`, `oryndel`).

| Famille (aperçu) | Espèce (variantes) | Régions suggérées | Notes |
|---|---|---|---|
| `feuillus` | chene (3) | Rives de Mareval, Champs de Sel, Antique Couronne | fourche 40 %, étages plats |
| | hetre (2) | Champs de Sel, Sylve Grise | écorce grise lisse, couronne dense |
| | bouleau (3) | Champs de Sel, Sylve Grise, Ysmark, Couronne Blanche | écorce blanche, marques `Accent` |
| | erable (2) | Rives, Champs de Sel | fourche en V : lecture directe de la photo (gauche) |
| | erable_automne (2) | Champs de Sel, Sylve Grise, Ysmark | pyramide d'étages (photo, droite) |
| `fruitiers` | pommier (2) | Rives, Champs de Sel | pommes en `Accent` |
| | cerisier (2) | Rives, Champs de Sel | feuillage rose, fleurs `Accent` |
| | tilleul (2) | Champs de Sel, Antique Couronne | |
| `coniferes` | sapin (3) | Sylve Grise, Col Noir, Ysmark | |
| | epicea (3) | Sylve Grise, Col Noir, Ysmark, Couronne Blanche | étroit, retombant |
| | meleze (2) | Col Noir, Sylve Grise, Couronne Blanche | doré |
| | pin_sylvestre (2) | Col Noir, Sylve Grise, Rives | houppier haut en plaques |
| `elances` | peuplier (2) | Champs de Sel, Rives | colonne |
| | cypres (2) | Rives, Sablerune, Sahrane | colonne sombre |
| | saule (2) | Rives, Champs de Sel, Brume-Noire | lanières pendantes |
| | brume (3) | Sylve Grise, Brume-Noire | « arbre de brume » : gris-bleu, lanières longues, baies pâles en `Accent` |
| `cotiers` | pin_parasol (2) | Rives, Sablerune, Sahrane | |
| | olivier (2) | Rives, Sablerune | tordu, feuillage argenté |
| | acacia (2) | Sablerune, Sahrane | plaque plate de savane |
| | palmier (2) | Sablerune, Sahrane, Thornavel, Oryndel | |
| `marais_jungle` | paletuvier (2) | Brume-Noire, Thornavel | racines-échasses |
| | jungle (2) | Thornavel | contreforts, grande couronne |
| `morts` | mort (3) | Brume-Noire, Sylve Grise, Cendres Vives, Couronne Blanche, Antique Couronne | sans feuillage |
| | cendre (2) | Cendres Vives, Oryndel | bois noirci, braises `Accent` |

Le nom de fichier d'« épicéa » est `Arbre_epicea_NN.glb` (sans accent).

### Buissons (25 modèles, 13 types)

`herbe_haute` (2), `herbe_doree` (1), `fougere` (2), `dense` (2), `baies` (2), `ronces` (2), `ronces_mortes` (1), `genet` (2), `massif_fleuri` (3), `bruyere` (2), `ajonc` (2), `roseaux` (2), `sous_bois` (2). Fichiers `Buisson_<type>_<NN>.glb`. Mêmes pièces nommées ; `Accent` = fleurs, baies, épis. Aperçu : `apercus/buissons.png`. Styles : brins courbes double face (herbe, roseaux, genêt), frondes à pinnules triangulaires (fougère), amas serrés (buisson dense, baies, massifs, bruyère), cannes arquées épineuses + feuilles + mûres (ronces), boule d'épines (ajonc), rosettes plaquées au sol (sous-bois).

## 6. Écarts avec la référence que je n'ai pas pu réduire

1. **Finesse des feuilles** : la photo montre des feuilles d'érable à 5 pointes, très nombreuses (centaines par amas). Mon budget (3 000 triangles) donne ~ 500 losanges de 2 triangles par arbre : l'effet « paquet de feuilles » est là, mais en plus grossier.
2. **Dégradés** : la photo a des dégradés de lumière continus ; ici deux teintes (`Foliage_A`/`B`) par pièce et de l'ombrage plat. Le relief de couleur doit venir de l'éclairage Roblox et de variations de teinte entre arbres.
3. **Densité** : la couronne de la photo est quasi opaque ; ici le cœur des amas est plein mais on distingue des vides entre amas et par endroits des cartes isolées sur les bords (voulu pour la silhouette, plus aéré que la photo).
4. **Ramification** : deux ordres (charpentières + rameaux), pas de ramification fine visible comme les petites branches de la photo. La fourche en V est reproduite (érable, chêne, saule, etc.), mais avec des brins moins épais et moins sinueux que le dessin.
5. **Saturation** : la photo est très saturée (vert fluo, orange vif). Les couleurs par défaut sont plus sobres pour rester dans `direction_artistique.md` (« pas de couleurs saturées hors objets de jeu ») ; la recoloration Luau permet d'aller vers la photo (ex. `Foliage_B = (100, 220, 40)`).
6. **Écorce** : pas de texture, donc ni veinage ni mousse ; seul le bouleau a des marques (`Accent`).
7. **Rendu des aperçus** : Cycles avec éclairage simple, pas l'éclairage de Roblox ; l'aspect final dépendra de `05_lumiere.luau`.

## 7. Proposition d'intégration dans `VegetationController` (non écrite)

État actuel : `VegetationController.lua` construit à la volée, par cellule de monde, des arbres en pièces primitives (`roundTree`, `pine`, tirés selon la hauteur, la neige, le foyer) et retourne un `Plant` (`pivot`, `strength`, `parts` oscillantes). Proposition pour poser les GLB :

1. **Données** (`src/shared/data/TreeKit.lua`, hors périmètre de cette tâche) : table `espèce -> { assets = {rbxassetid...}, palettes = {...}, regions = {...}, echelle = {min, max} }`, générée à partir de `manifeste.json` ; chaque entrée garde la liste des variantes (`graine`) pour que la même espèce ne se répète pas à moins de ~ 40 studs.
2. **Import** : après accord du créateur, importer les GLB (3D Importer ou Open Cloud) dans `ReplicatedStorage.TreeTemplates` (un `Model` par fichier, pièces `Trunk`, `Foliage_A`, `Foliage_B`, `Accent`). Vérifier à l'import : échelle, `Anchored`, pivot au pied.
3. **Choix** : dans `makeCell`, remplacer le tirage `roundTree` / `pine` par `pickSpecies(biome, matériau, altitude, rng)` -> `TreeKit` -> gabarit ; la graine de cellule existante (`cx * 73856093 + cz * 19349663`) sert à choisir la variante, le lacet (rotation Y aléatoire) et l'échelle (0,8 à 1,3).
4. **Mise en place** : `Clone()`, `PivotTo(CFrame.new(ground) * CFrame.Angles(0, yaw, 0))`, puis `tint(model, palette)` (§3) avec une palette dépendante du biome et de la saison + jitter HSV par graine. Réglages : `CanCollide = false`, `CanQuery = false`, `CanTouch = false` partout ; pour la collision, une seule pièce invisible cylindrique autour du tronc plutôt que le mesh. `CastShadow = true` seulement sur `Foliage_B` et `Trunk` pour les arbres proches.
5. **Vent** : les pièces sont déjà séparées. Balancer uniquement `Foliage_A` et `Foliage_B` par une petite rotation autour du pivot du pied (`Plant.parts` = les deux feuillages, `strength` proportionnel à la hauteur du modèle), dans le rayon `sway` et le plafond `parts` de `DESKTOP` / `MOBILE` ; en dehors de `near`, ne rien instancier (ou une version « lointaine » : `Trunk` seul + `Foliage_A`).
6. **Qualité** : sur mobile (`MOBILE.parts = 90`) ne garder que les espèces à ≤ 1 300 triangles dans le rayon proche (conifères, mort, cendre) et les feuillus au-delà d'une certaine distance, ou n'instancier qu'un arbre sur deux. À mesurer avec `rbx-perf-profiling` avant de généraliser.
7. **Buissons** : même chaîne (`TreeKit.buissons`), en remplacement de `bush` / `tuft` ; les herbes et fougères peuvent partager la rotation de vent des feuillages.
8. **Monde statique** (`world/03_vegetation.luau`) : même logique de choix, en posant des clones au lieu de `leafy` / `pine`.
