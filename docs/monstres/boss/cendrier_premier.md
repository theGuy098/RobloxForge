# Cendrier Premier

**À VALIDER par le créateur avant implémentation.**

Zone : Coulées de Brasillon (`cendres_vives`, sol **Basalt**, fissures de **CrackedLava**). Boss golem, hauteur 14 studs. Source : `Bestiary.lua`, zone `zone_cendres_vives`, boss `cendrier_premier`.

## Constantes utilisées

- Marche : 16 studs/s. Pendant un coup : 10. Sprint (Ctrl) : 26, voir section 6.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (roulade : 13,7). Invulnérable 0,3 s, recharge 1,2 s.
- Arène proposée : **rayon 42 studs** (surface 5 542 studs², plafond 70 % = 3 879 studs²).
- Corps du boss : emprise de 5 studs de rayon (hypothèse).
- Règle de marche : I / 16 > durée + 0,06 s, où I est le rayon inscrit de la zone.
- Règle d'esquive : I < 13 studs.

## 1. Apparence et palette

Traits du Bestiaire : fissures, cornes courbes, couronne, flammes de dos, marteau. Golem de cendre : corps de pierre volcanique craquelée, lave qui suinte des fissures, cornes et couronne en pierre pâle, marteau de forge.

| Rôle | Hex | RGB | Contraste sur Basalt | Note |
|---|---|---|---|---|
| Corps (pierre de cendre) | `#9A8F8A` | 154, 143, 138 | 3,7 | Gris chaud, net sur le basalte |
| Secondaire (cornes, couronne) | `#D8CFC6` | 216, 207, 198 | 7,6 | Pierre pâle, très lisible |
| Détail (fissures de lave) | `#FFB13B` | 255, 177, 59 | 6,4 | Orange-jaune, distinct du rouge du marqueur |

Palette d'origine : (46, 36, 38) pour le corps, contraste 1,3 sur le basalte : le boss disparaît dans le sol. Le secondaire d'origine (244, 92, 24) est un orange-rouge trop proche du marqueur rouge. Le détail d'origine (255, 208, 70) est gardé en teinte proche. Contrastes sur une approximation RGB du matériau Basalt (58, 56, 58), à vérifier en Studio.

## 2. Attaques de base

- **M1** : non esquivable, portée Allonge (12 studs). Coup de marteau en arc. Préparation 0,35 s.
- **Charge** : marqueur rectangle 20 × 9 studs. Préparation = durée du marqueur.
- **Cône** : 120°, portée 14 studs. Préparation : le boss s'accroupit, le marteau derrière.
- Point à trancher : charge (I = 4,5 studs) et cône (I = 6,5 studs) hors règle de marche (voir section 6).

## 3. Attaque personnalisée : Onde de magma

- Monstre le plus fort de la zone : **Élémentaire de lave** (healthFactor 1,6 × damageFactor 1,1 = **1,76**).
- Taille : 6,4 studs pour l'élémentaire, 14,0 pour le boss, facteur ×2,19. Dimensions fixées par la règle de marche, pas par le facteur.
- **Forme** : anneau centré sur le boss, de rayon intérieur **6** et extérieur **29** (largeur 23 studs). Le centre (rayon ≤ 6) est le corps du boss et le contact immédiat.
- **Marqueur** : **0,60 s**, remplissage du bord vers le centre.
- **Animation** : préparation, le boss frappe le sol du marteau, puis se redresse en lâchant la lave (0,60 s). Impact : onde de lave qui part du boss, vers l'extérieur. Récupération 1,0 s.
- **VFX** : fissures lumineuses qui se propagent sur le sol, nuage de cendre à l'impact.
- **Son** : sifflement de lave, puis choc sourd.
- **Vérification** : I = 11,5, marche 0,72 s contre 0,60 s (marge 0,12). Une esquive vers l'extérieur part de 17,5 studs et atterrit à 31,5 studs, hors de l'anneau (marge 2,5). Surface 2 529 studs², soit 46 % de l'arène.

## 4. Compétences

### C1 : ligne de fissure

- **Forme** : bande de **24 × 36 studs** partant du boss, comme une fissure qui court sur le sol.
- **Marqueur** : **0,65 s**.
- **Animation** : préparation, le boss pose les deux mains au sol (0,65 s). Impact : la fissure s'ouvre et jette une gerbe de lave sur toute la longueur. Récupération 1,2 s.
- **VFX** : ligne orangée qui s'illumine de l'intérieur, petites gerbes à intervalles réguliers.
- **Son** : craquement qui court le long de la ligne, puis explosion sourde.
- **Vérification** : I = 12, marche 0,75 s contre 0,65 s (marge 0,10). Esquive 14 > 12 (marge 2). Surface 864 studs² (16 %).

### C2 : gerbe de braise

- **Forme** : cône de **120°**, longueur **25 studs**.
- **Marqueur** : **0,60 s**.
- **Animation** : préparation, le boss se penche en arrière, le marteau levé (0,60 s). Impact : il se redresse d'un coup, une gerbe de braises en éventail. Récupération 1,0 s.
- **VFX** : braises orangées qui montent en éventail puis retombent, halo de chaleur sur le sol.
- **Son** : soufflet de forge, puis crépitement.
- **Vérification** : D = 11,6 studs, marche 0,725 s contre 0,60 s (marge 0,125). Esquive 14 > 11,6 (marge 2,4). Surface 654 studs² (12 %).

### C3 : cercle puis anneau (deux vagues)

- **Vague 1** : disque de rayon **11** (Ø 22) centré sur le joueur, marqueur 0,55 s, impact à T.
- **Vague 2** : anneau de rayon intérieur **16** et extérieur **36**, centré sur le boss, marqueur 0,55 s, impact à **T + 0,35 s**.
- **Issue** : à T + 0,35 s, être à moins de 16 studs du boss (esquive vers le boss) ou au-delà de 36. Piège : une esquive vers l'extérieur depuis un point à 2 à 22 studs du boss.
- **Animation** : préparation, les cornes se dressent et la couronne s'illumine (0,55 s). Impact 1 : coup de marteau au sol, cercle de fissures. Impact 2 : le boss abat le marteau à nouveau, une onde part vers l'extérieur 0,35 s plus tard. Récupération 1,0 s.
- **VFX** : disque de braises à l'impact 1, anneau de lave à l'impact 2.
- **Son** : signal sourd au début de la vague 1, craquement à chaque impact.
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
3. **Attaque personnalisée** : non définie dans les données. La forme ci-dessus est une proposition. L'anneau de 46 % de l'arène est le plus grand élément de la fiche : à relire pour la lisibilité.
4. **Rayon d'arène** : 42 studs, imposé par la vague en anneau de C3.
