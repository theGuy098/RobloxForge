# Kit du bestiaire : mode d'emploi

Un monstre = un script `art/blender/bestiaire/<id>.py`. Le kit fait le reste. Exemple complet : `chaman_cepe.py`.

    sh tools/blender/file4.sh art/blender/bestiaire/kit.py -- <id> --apercu     forme + couleurs peintes, 10 à 15 s, rien n'est exporté
    ... -- <id> --texture      dépliage, cuisson, GLB, rig.json, planche
    ... -- <id> --anim         animations, effets, film (reprend la texture déjà cuite)
    ... -- <id> --tout         tout, avec les contrôles du brief (code de sortie 1 s'il reste une erreur)

Images d'essai : `/tmp/claude-0/s/466780341681/scratchpad/bestiaire/<id>/`. Options d'aperçu :
- `--vues "28,9 0,3,Tete 200,10"` : vues au choix, « lacet,tangage[,Articulation+Articulation à cadrer] » (0 = face, 90 = sa gauche, 180 = dos) ;
- `--uni` : en gris, pour juger la forme ; `--px 500` : taille des images ;
- avec `--anim` : `--images 8` donne une planche de 8 images par animation au lieu du film, `--seulement attaque,mort` ne filme que celles-là.

## Le script
```python
ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "chaman_cepe", "Bipede", 6.5, 5400, "rare"
ARTICULATIONS_EN_PLUS = {"Chapeau": "Tete"}                  # nom -> parent
MATIERES = {"rouge": {"hex": "#C8452F", "matiere": "champignon"}, "oeil": {"hex": "#B6FF7A", "matiere": "lueur"}}
def modele(m): ...                                            # m est une Sculpture (sculpture_b.py), sans limite de pièces
ANIMATIONS = {...}; EFFETS = {...}                            # facultatifs tant qu'on sculpte
```
Facultatif : `CENTRE = (x, y)` place l'origine sur le tronc plutôt qu'au centre de la boîte (utile quand un grand objet dépasse d'un côté) ;
`VUE = (lacet, tangage)` de la grande image ; `ZONE_TETE = ((x0,y0,z0),(x1,y1,z1))` du gros plan.
`ARTICULATIONS_EN_PLUS` peut aussi **changer le parent** d'une articulation standard : `{"Cou2": "Cou", "Cou3": "Cou2", "Tete": "Cou3"}`.
Parent inconnu ou boucle : erreur. Le parent réel est écrit dans `rig.json`.
`CACHEES = ("Arbre",)` : articulations (et leurs enfants) enfermées dans le corps, qui ne sortent que dans certaines animations. Pas d'ombre cuite,
ignorées par `coller` et le contrôle du sol ; le kit vérifie qu'on ne les voit ni au repos ni en marche.
Volume rond posé à la main (chapeau, bouclier) : `with m.rayonnant(centre, axe, rayon): m._verser(faces)` fait rayonner le motif.
Le kit appelle lui-même `m.fermer()` et `m.normaliser()` (hauteur exacte, pieds à 0) : ne pas le faire.
Tous les pivots du morphotype doivent être posés (`m.pivot`, `m.pivot2`), même sans maillage.

## MATIERES
`matiere` : bois, ecorce, mousse, poil, plume, feuille, ecaille, pierre, metal, tissu, cuir, os, peau, champignon, cristal, lueur.
Le motif suit la **ligne du loft** : fil du bois, nervure de la feuille, rang d'écailles vont dans le bon sens tout seuls. Une feuille ou une
plume = un loft (ou `plume`, `meche`, `plaque`) : la nervure tombe au milieu de `cote`.
Réglages facultatifs : `hex2` (couleur du bout de chaque pièce), `force2` (0 à 1), `force` (motif), `echelle` (taille du motif),
`degrade` (haut clair, bas sombre), `arete` (arêtes claires), `variation` (écart de ton entre deux pièces),
`ombre` (creux assombris), `facette` (écart entre facettes) et `fibre` pour le champignon ; 1 = normal. `lisse: True` : ombrage continu (ventre, moustache, verre).
Chaque pièce (loft) reçoit un ton un peu différent : vingt feuilles d'un même rôle ne sont pas vingt copies.
Les rôles `lueur` sortent de la texture : une pièce Neon par couleur et par articulation. Une couleur : `lueur` ; plusieurs : `lueur_<role>`.
Budget de pièces : une `peau` par articulation, plus les lueurs. Le nombre de rôles de couleur texturés est libre.

## ANIMATIONS
```python
"attaque": {"duree": 1.4, "boucle": False, "reperes": {"prepare": 0.0, "impact": 0.7, "fin": 1.4},
            "cles": [(0, {}, "doux"), (0.45, {"Bassin": (-8, 0, 0), "EpauleD": (0, 0, -40, 0, 0.1, 0)}, "vif"), (1.4, {}, "doux")]}
```
- Repère du jeu : X = droite du monstre, Y = haut, **avant = -Z**. Valeurs `(rx, ry, rz[, tx, ty, tz])` en degrés et studs, autour du pivot :
  rx > 0 lève le museau et lance un bras ou une jambe qui pend vers l'**avant** ; ry > 0 tourne vers sa gauche ; rz > 0 penche vers sa gauche
  (un bras droit qui pend s'écarte avec rz > 0, le gauche avec rz < 0). Ordre : Ry, Rx, Rz (`CFrame.fromOrientation`).
- Chaque articulation a sa piste : absente d'une clé, elle est interpolée entre ses voisines. Une clé vide au début et à la fin = pose de repos.
- L'easing d'une clé vaut jusqu'à la suivante : `lineaire`, `doux` (défaut), `entree` (part lentement), `sortie` (arrive lentement), `vif` (frappe),
  `tenu` (reste, puis saute), `rebond`, `elastique`, `depasse` (dépasse puis revient).
- **Pieds plantés** : dans une clé, `"@PiedG": (dx, dy, dz[, rx])` pose la cheville à cet écart de sa place de repos (studs, repère du modèle) ;
  le kit calcule hanche et genou. `"@PiedG": (0, 0, 0)` à toutes les clés : le pied ne bouge plus, quoi que fasse le bassin. Marche aussi pour
  `@MainG`, `@PoingD`, `@PatteAvG`, `@PatteArD`.
- `"coller"` (vrai par défaut, faux pour Volant et Flottant) : le kit monte ou descend `Racine` pour que le point le plus bas touche le sol.
  `"vol": [(t0, t1)]` : pendant un saut, il empêche seulement de traverser le sol. `"suite": {"Barbe": ("Tete", 0.12, 0.6)}` : la barbe suit la
  rotation de la tête avec 0,12 s de retard et 60 % d'amplitude, en sens inverse (parties souples). `"filmer": 2` : nombre de tours filmés.
- **Marche toute faite** : `"pas": {"pieds": {"PiedG": 0, "PiedD": 0.5}, "foulee": 0.7, "leve": 0.3, "appui": 0.6, "cheville": 16}` pose les pieds sans
  glisser (nombre = décalage dans le cycle) ; les clés ne servent plus qu'au corps. Pattes d'insecte (`Tarse…`) : la cible est la pointe.
- **Objet tenu** : `"&Baton": (tx, ty, tz, rx, ry, rz)` place l'objet dans le repère du modèle, quoi que fasse le bras ; `"tient": {"MainD": {"objet":
  "Baton", "de": 0, "a": 1.2, "fondu": 0.2}}` colle la main dessus. Main qui le saisit en route : `"point"` (endroit de l'objet au repos) et `"prise"`
  (creux de la paume). `"@MainD": (0, 0.7, 0)` la fait glisser le long. Voir `speciale` et `mort` de `chaman_cepe.py`.
- Contrôles : sol (pire enfoncement, avec la pièce et l'instant), glissement des appuis (**erreur** si une marche n'a aucun appui), écart du fichier
  Roblox relu avec le film (0,012 x hauteur). Le film cache ce qui est sous le sol : se fier au contrôle, pas à l'image.
- Le kit cuit tout en clés linéaires serrées dans `animations.json` et `animations.rbxmx`, et donne la vitesse de marche sans glissement.

## EFFETS
`{"attack_<id>": {"layers": [{"kind": "burst", "anchor": "caster", "joint": "Chapeau", "offset": (0, 1, -1), "repere": "impact", "texture": "spark",
"color": (r,g,b), "size": 1, "duration": 0.6, "count": 20, "speed": 8}]}}` : format de `src/shared/logic/Vfx.lua`, 5 couches au plus, vérifié par le kit.
Le film montre `attack_` sur `attaque`, `special_` sur `speciale`, `ultimate_` sur `ultime`, `death_` sur `mort`, `aura_` partout.
