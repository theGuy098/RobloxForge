# Souvenir du Premier Forgeron

**À VALIDER par le créateur avant implémentation.**

Zone : Ruines de la Couronne (`antique_couronne`, sol **Grass**, fragments de **Slate**). Boss spectre, hauteur 13 studs. Source : `Bestiary.lua`, zone `zone_antique_couronne`, boss `souvenir_du_premier_forgeron`.

## Constantes utilisées

- Marche : 16 studs/s. Pendant un coup : 10. Sprint (Ctrl) : 26, voir section 6.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (roulade : 13,7). Invulnérable 0,3 s, recharge 1,2 s.
- Arène proposée : **rayon 42 studs** (surface 5 542 studs², plafond 70 % = 3 879 studs²).
- Corps du boss : emprise de 5 studs de rayon (hypothèse).
- Règle de marche : I / 16 > durée + 0,06 s, où I est le rayon inscrit de la zone.
- Règle d'esquive : I < 13 studs.

## 1. Apparence et palette

Traits du Bestiaire : capuche, couronne, anneaux, marteau, orbes. Spectre de forgeron : silhouette de capuche qui flotte, marteau de forge fantomatique, orbes et anneaux dorés qui tournent autour de la tête.

| Rôle | Hex | RGB | Contraste sur Grass | Note |
|---|---|---|---|---|
| Corps (capuche, robe fantomatique) | `#2E2250` | 46, 34, 80 | 3,6 | Indigo très sombre, net sur l'herbe |
| Secondaire (couronne, anneaux, marteau) | `#FFD45C` | 255, 212, 92 | 2,8 | Or clair, contour `#2E2250` conseillé |
| Détail (orbes, lueur du spectre) | `#FFF6D0` | 255, 246, 208 | 3,6 | Blanc chaud, lisible sur l'herbe et l'indigo |

Palette d'origine : (70, 60, 110) pour le corps, contraste 2,5 sur l'herbe ; or (212, 170, 76) à 1,8 ; détail (255, 236, 170) à 3,4. Le corps devient plus sombre, l'or plus clair. Contrastes sur une approximation RGB du matériau Grass (96, 140, 64), à vérifier en Studio.

## 2. Attaques de base

- **M1** : non esquivable, coup de marteau fantomatique, portée Allonge (12 studs). Préparation 0,35 s.
- **Charge** : ruée spectrale, marqueur rectangle 20 × 8 studs. Préparation = durée du marqueur.
- **Cône** : 120°, portée 14 studs. Préparation : le marteau recule derrière le spectre.
- Point à trancher : charge (I = 4 studs) et cône (I = 6,5 studs) hors règle de marche (voir section 6).

## 3. Attaque personnalisée : Marteau de mémoire

- Monstre le plus fort de la zone : **Sentinelle de pierre** (healthFactor 1,7 × damageFactor 1,0 = **1,70**). Le spectre reprend son identité (runes, impact au sol), pas son corps.
- Taille : 7,0 studs pour la sentinelle, 13,0 pour le boss, facteur ×1,86. Dimensions fixées par la règle de marche.
- **Forme** : disque de **rayon 11** (Ø 22) centré sur le joueur (une seule frappe).
- **Marqueur** : **0,55 s**, remplissage du bord vers le centre.
- **Animation** : préparation, le marteau se lève au-dessus du spectre (0,55 s). Impact : le marteau s'abat sur la cible, le sol se fend en runes. Récupération 1,0 s.
- **VFX** : runes dorées qui s'allument dans le disque, éclat blanc à l'impact.
- **Son** : tintement d'enclume, puis choc métallique.
- **Vérification** : I = 11, marche 0,69 s contre 0,55 s (marge 0,14). Esquive 14 > 11 (marge 3). Surface 380 studs² (7 %).

## 4. Compétences

### C1 : série de trois cercles qui suivent le joueur

- **Forme** : 3 disques de **rayon 11** (Ø 22), placés chacun sur la position du joueur au début de son marqueur.
- **Marqueur** : **0,55 s** par disque. Espacement **1,3 s** entre deux disques (recharge d'esquive 1,2 s).
- **Animation** : préparation, les orbes se rapprochent du spectre (0,55 s). Impact : un orbe tombe sur la cible à chaque disque. Récupération 1,0 s après le troisième impact.
- **VFX** : disque de lumière blanche au sol, orbe qui descend du ciel.
- **Son** : carillon court à chaque marqueur, puis fracas léger.
- **Vérification** : I = 11, marche 0,69 s contre 0,55 s (marge 0,14). Esquive 14 > 11 (marge 3). Surface 380 studs² par disque (7 %), un seul disque actif à la fois. Durée totale : 3,1 s.

### C2 : enclume (ligne)

- **Forme** : bande de **22 × 36 studs** partant du boss.
- **Marqueur** : **0,55 s**.
- **Animation** : préparation, le spectre frappe son enclume fantôme de côté (0,55 s). Impact : le marteau frappe le sol, l'onde dorée court le long de la bande. Récupération 1,2 s.
- **VFX** : traînée dorée au sol, étincelles qui montent.
- **Son** : deux coups de marteau, puis résonance métallique qui s'éloigne.
- **Vérification** : I = 11, marche 0,69 s contre 0,55 s (marge 0,14). Esquive 14 > 11 (marge 3). Surface 792 studs² (14 %).

### C3 : cercle puis anneau (deux vagues)

- **Vague 1** : disque de rayon **11** (Ø 22) centré sur le joueur, marqueur 0,55 s, impact à T.
- **Vague 2** : anneau de rayon intérieur **16** et extérieur **36**, centré sur le boss, marqueur 0,55 s, impact à **T + 0,35 s**.
- **Issue** : à T + 0,35 s, être à moins de 16 studs du boss (esquive vers le boss) ou au-delà de 36. Piège : une esquive vers l'extérieur depuis un point à 2 à 22 studs du boss.
- **Animation** : préparation, le spectre se déplie, les anneaux tournent plus vite (0,55 s). Impact 1 : le marteau frappe le sol au point du joueur. Impact 2 : onde d'or qui part du boss, 0,35 s plus tard. Récupération 1,0 s.
- **VFX** : disque de lumière à l'impact 1, anneau doré à l'impact 2.
- **Son** : signal sourd au début de la vague 1, fracas à chaque impact.
- **Vérification** :
  - Vague 1 : I = 11, marche 0,69 s contre 0,55 s (marge 0,14). Esquive 14 > 11 (marge 3).
  - Vague 2 : I = 10, marche 0,625 s contre 0,55 s (marge 0,075).
  - Surfaces simultanées : 3 647 studs², soit 65,8 % de l'arène.

## 5. Rythme

- **Délai minimum** entre la fin d'une compétence et le début de la suivante : **3,0 s**.
- **Fenêtre de vulnérabilité** : 1,5 s après le dernier impact, dégâts reçus × 1,25 (valeur de départ à valider).
- Les M1 non esquivables restent soumis à la section 7.4.

## 6. Points à trancher

1. **Sprint** : à 26 studs/s, toutes les zones de cette fiche se franchissent à la course. Recommandation : plafonner à 16 studs/s pendant un marqueur de boss.
2. **Charge et cône de base** : hors règle de marche. À décider.
3. **Attaque personnalisée** : non définie dans les données. La forme ci-dessus est une proposition.
4. **Variante de C3** : identique à celle des autres boss. Elle est à différencier si le créateur le souhaite.
5. **Rayon d'arène** : 42 studs, imposé par la vague en anneau de C3.
