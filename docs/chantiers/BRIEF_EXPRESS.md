# Monstres des fiches : voie rapide

Consigne du créateur (27 décembre, 18 h 40) : **aller vite**. Le résultat doit ressembler à l'image de la fiche, sans chercher à la dépasser. Ce brief remplace `BRIEF_BESTIAIRE.md`. Ne lis rien d'autre que ce fichier, la fiche, l'image et **un** script d'exemple.

## Règle d'arrêt
Trois rendus par monstre, quatre au plus : 1. grandes formes et couleurs ; 2. corrections ; 3. `--express`. Puis monstre suivant. Pas de perfectionnement, pas de note, pas de `fidelite.md`, pas d'animation, pas de film.
**Bon pour livrer** si, à 30 studs : même silhouette que l'image, mêmes couleurs aux mêmes endroits, visage qui a la bonne expression, détail signature bien visible, rien qui flotte ou manque.
**À corriger** seulement si l'un de ces points est faux, ou si le kit dit ERREUR.

## Entrées
`assets_src/monstres/bestiaire/<id>/fiche.md` et `reference.jpg` (regarde l'image d'abord : elle fait foi ; sans image, la fiche fait foi). La « consigne du tri », en bas de certaines fiches, est prioritaire. Ne sculpte pas le socle dessiné sous le monstre. Aucun mot de la fiche n'est montré aux joueurs.

## Écrire `art/blender/bestiaire/<id>.py` (150 à 300 lignes), en une fois
Exemples, un seul à lire, le plus proche : `sanglier_chenelame.py` (quadrupède), `hibou_augure.py` (volant), `tronc_grincheux.py` (massif), `dryade_sauvageonne.py` (humain), `chaman_cepe.py` (petit bipède, objet tenu).
```python
from outils_express import *
ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "herisson_orageux", "Quadrupede", 4, 4300, "commun"   # hauteur et triangles : ceux de la fiche
ARTICULATIONS_EN_PLUS = {}                       # {"Chapeau": "Tete"} : nom -> parent, seulement si ça doit bouger seul
MATIERES = {"dos": {"hex": "#4C3A63", "matiere": "poil"}, "pointe": {"hex": "#FFE13B", "matiere": "lueur"}, ...}
def modele(m): ...
THEME = "foudre"
JEU = {"m1": "morsure", "allure": "trot", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "roulade"}}
```
- `matiere` : bois, ecorce, mousse, poil, plume, feuille, ecaille, pierre, metal, tissu, cuir, os, peau, champignon, cristal, lueur (Neon). Texture simple : pas d'autre réglage.
- `THEME` (effets) : nature, eau, poison, feu, glace, foudre, sable, pierre, cristal, ombre, astral, lumiere, encre, sang. `COULEURS_EFFET = ((r,g,b),(r,g,b))` si la palette est différente.
- `JEU` : m1 = griffes, morsure, ecrasement, coup_poing, coup_queue, corne, piqure, bec, lame, pince, tentacule, crachat. allure = standard, trot, lourd, rampant, bondissant, glissant, furtif, boiteux, tremblant. cone = balayage, souffle, jet, cri, onde, attrape, tourbillon, rayon. charge = ruee, bond, roulade, plongeon. effet = brulure, gel, poison, attire, repousse, etourdit, saignement.

**Les animations viennent du jeu.** Elles ne marchent que si le morphotype est juste, si TOUS ses pivots sont posés et si chaque pièce est sculptée dans la bonne articulation (`with m.art("Tete"):`).

| Morphotype | Articulations (toutes à poser ; G = gauche, D = droite) |
|---|---|
| Quadrupede | Racine, Bassin, Colonne, Poitrine, Cou, Tete, Machoire, Queue1, Queue2, EpauleAv, CoudeAv, PatteAv, HancheAr, GenouAr, PatteAr |
| Bipede | Racine, Bassin, Poitrine, Cou, Tete, Epaule, Coude, Main, Hanche, Genou, Pied |
| BipedeBestial | Bipede + Machoire |
| Massif (golem, sans cou) | Racine, Bassin, Poitrine, Tete, Epaule, Coude, Poing, Hanche, Genou, Pied |
| Volant (oiseau, dragon debout, papillon) | Racine, Corps, Tete, Aile, BoutAile, Serre |
| Flottant (spectre, méduse, robe sans jambes) | Racine, Corps, Tete, Bras |
| Serpentiforme | Racine, Tete, S1 à S7 (de la tête vers la queue) |
| Crustace | Racine, Corps, Tete, PinceBras, PinceMain, P1Cuisse, P1Tarse, P2…, P3… |
| Hexapode (insecte) | Racine, Corps, Tete, Mandibules, AvCuisse, AvTarse, Mi…, Ar… |
| Octopode (araignée, scorpion) | Racine, Corps, Tete, Queue1, Queue2, Dard, P1Cuisse, P1Tarse, … P4 |
| Amorphe (slime) | Racine, Corps |

Un objet tenu se sculpte dans `MainD` (ou `PoingD`) : il suivra la main. Une cape dans `Poitrine`, un chapeau dans `Tete`. 30 pièces au plus (45 pour un boss) : une par articulation, plus les lueurs.

## Outils
Repère Blender : **avant = -Y, haut = +Z, gauche du monstre = +X (« G »)**, sol à z = 0. La fiche donne (x, y, z) du jeu : écris (x, z, y) ; son avant -Z devient -Y. 1 unité = 1 stud ; le kit met la hauteur exacte et les pieds à 0.
- `m.pivot("Tete", (0, -1, 3))`, `m.pivot2("Epaule", (1, 0, 4))` (pose G et D). Membre d'un seul côté : `with m.art("MainD")`.
- `with m.miroir():` tout ce qui est fait dedans est posé aussi de l'autre côté (décrire le côté gauche, x > 0, articulations en G).
- `L(m, [((x,y,z), demi_largeur, demi_hauteur), ...], role, n=8, debut="rond|plat|pointe|rien", fin=..., arts=[...], cote=(1,0,0), exposant=1)` : l'outil principal (corps, tête, membre). `role` peut être une fonction : `lambda f: "ventre" if f.h < -.3 else "dos"` (f.h dessous/dessus, f.t le long, f.c côté). `courbe(sections, k=2)` adoucit. `arts` : une articulation par tronçon.
- `tube(m, role, pts, r)` ; `m.bloc(role, centre, (rx,ry,rz), bruit=.05)` ; `boite(m, role, centre, (l,p,h))` ; `revolution(m, roles, [(rayon, hauteur)...], axe=, centre=)` (chapeau, bouclier, coquille).
- `m.corne(role, pts, r)`, `m.griffe(role, base, direction, longueur, r)`, `m.patte(role, centre_au_sol, l, L, h, griffes=role, doigts=3)`, `m.crocs(role, bases, direction, longueur, r)`, `m.plaque(role, contour, epaisseur)` (aile, nageoire, lame), `meche(m, role, base, direction, L, l, ep)` (poil, feuille, écaille), `plume(m, role, base, direction, L, l, ep, cote)`, `collerette(m, role, centre, axe, rx, rz, nb, L, l, ep)`.
- `m.oeil(centre, normale, l, h, incl=.35, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire")` : pose un œil avec cerne et reflet ; ces quatre rôles doivent exister dans MATIERES.
- `gueule(m, haut, bas, charniere, angle, peintre_haut, peintre_bas, dents_haut=[(t, cote, longueur)], dents_bas=...)` : tête et mâchoire ouvertes, rôles `bouche` et `ivoire`.
- `bras(m, "G", epaule, coude, poignet, (r1,r2,r3), (role_haut, role_bas))`, `main_ouverte(m, role, poignet, direction, dos, k)`, `poing(m, role, p, axe, avant, k)`, `jambe(m, "G", hanche, genou, cheville, (r1,r2,r3), (role, role), (demi_l, long, h))`, `jambe_avant(m, epaule, coude, poignet, r3, roles3, (l,L,h,griffe))`, `jambe_arriere(m, hanche, genou, jarret, cheville, r4, roles3, (l,L,h,griffe))` (ces deux-là font déjà le miroir et posent les pivots).
- `sur_peau(m, origine, direction)` : point et normale de la peau, pour poser un détail sans qu'il flotte.
En cas d'erreur sur un outil, lis sa définition avec `grep -n -A20 "def nom" art/blender/monstres_v2/*.py art/blender/bestiaire/outils_express.py` : rien d'autre.

Triangles : la cible de la fiche à 15 % près. Trop peu : ajoute les détails de la fiche (plaques, mèches, écailles), pas des côtés invisibles. Proportions des planches : **grosse tête, yeux bien visibles, mains et pieds généreux, formes simples et nettes**.

Pièges déjà payés :
- `HAUTEUR` = celle de `docs/monstres/selection_fiches.md`, sinon la livraison est refusée.
- Tube ou volume qui fait un **arc** : ajoute `cote=` la direction perpendiculaire au plan de l'arc (arc vu de face : `cote=(0, 1, 0)`), sinon la moitié se retourne (« PERCÉ »).
- Pas de socle, de nuage sous les pattes ni d'anneau magique figé : ce sont des effets du jeu.
- Style `m1` « ecrasement » : jamais pour un Bipede ni un Massif, il se plie en deux bras en l'air ; prends `coup_poing`, `lame` ou `griffes`.
- Le visage d'abord : des yeux, oreilles ou un museau deux fois trop gros changent l'animal.

## Commandes
```
sh tools/blender/file4.sh art/blender/bestiaire/kit.py -- <id> --apercu     # rendu 1 et 2 : /tmp/claude-0/s/466780341681/scratchpad/bestiaire/<id>/apercu.png (la référence est à côté)
sh tools/blender/file4.sh art/blender/bestiaire/kit.py -- <id> --express    # livraison : GLB, texture, rig, effets, jeu.json, planche, et poses.png (vraies poses du jeu)
```
Lance avec `2>&1 | grep -E "ERREUR|avis|Error|line|^==" | cut -c1-200`. Dans `poses.png`, corrige seulement une pièce mal rattachée (tête qui se détache, bras arraché).
Écris le script du monstre suivant pendant que le précédent se calcule. Ne touche à aucun autre fichier. Pas de git, pas de sous-agent.

## Message final, 6 lignes au plus
Pour chaque monstre : id, triangles, erreurs restantes, et l'écart avec l'image s'il y en a un.
