# Archiviste Desséché

**À VALIDER par le créateur avant implémentation.**

Zone : Dunes de verre (`sablerune`, sol **Sand**). Boss humanoïde, hauteur 11 studs. Source : `Bestiary.lua`, zone `zone_sablerune`, boss `archiviste_desseche`.

## Constantes utilisées

- Marche : 16 studs/s (`MovementController`, `WALK_SPEED`). Pendant un coup : 10 (`Balance.attackWalkSpeed`).
- Esquive : vitesse 70 studs/s pendant 0,2 s, soit **14 studs** (roulade : 13,7). Invulnérable 0,3 s, recharge 1,2 s (`Balance.dodge`).
- Arène proposée : **rayon 42 studs** (diamètre 84). Surface 5 542 studs², plafond à 70 % = 3 879 studs².
- Corps du boss : emprise de 5 studs de rayon (hypothèse).
- Règle de marche : rayon inscrit I de la zone (distance du point le plus central au bord). Il faut I / 16 > durée + 0,06 s.
- Règle d'esquive : I < 13 studs (une esquive de 14 studs sort du point le plus central, avec 1 stud de marge).

## 1. Apparence et palette

Traits du Bestiaire : bandelettes, capuche, sceptre, couronne, livres. Silhouette de momie-savant : robe longue, bandelettes brunes, sceptre à lueur turquoise, livres ouverts à la ceinture.

| Rôle | Hex | RGB | Contraste sur Sand | Note |
|---|---|---|---|---|
| Corps (robe, capuche) | `#2A1F3A` | 42, 31, 58 | 7,4 | Violet nuit, net sur le sable |
| Secondaire (cuir, reliures, bandelettes) | `#6B4F2A` | 107, 79, 42 | 3,6 | Brun, remplace le beige d'origine |
| Détail (lueur du sceptre, yeux) | `#5FE3EA` | 95, 227, 234 | 1,4 | Accent : contour sombre 1 px obligatoire |

Palette d'origine du Bestiaire : (206, 190, 150) pour le corps, contraste 1,15 sur le sable : le boss se confondrait avec le sol. Elle est remplacée ci-dessus. Les contrastes sont calculés sur une approximation RGB du matériau Sand (194, 178, 128), à vérifier en Studio.

## 2. Attaques de base

- **M1** : non esquivable, portée Allonge (10 à 14 studs), arc devant le boss. Préparation 0,35 s (sceptre levé).
- **Charge** : marqueur rectangle de 20 × 8 studs. Préparation = durée du marqueur.
- **Cône** : 120°, portée 14 studs. Préparation : le bras du sceptre recule.
- Point à trancher : la charge (I = 4 studs, soit 0,25 s de marche) et le cône (I = 6,5 studs, soit 0,41 s) ne passent pas la règle de marche de la section 11.3 si on les traite comme AOE de boss. Décision à prendre (voir section 6).

## 3. Attaque personnalisée : Sillon du ver

- Monstre le plus fort de la zone : **Ver des dunes** (healthFactor 1,5 × damageFactor 1,1 = **1,65**).
- Taille : 5,2 studs pour le ver, 11,0 pour le boss, facteur ×2,1. Le facteur ne s'applique pas tel quel : la largeur est imposée par la règle de marche (22 studs), la longueur est plafonnée par l'arène.
- **Forme** : bande de **22 × 36 studs** partant du boss, vers la périphérie.
- **Marqueur** : 0,60 s, remplissage de la base vers la pointe.
- **Animation** : le boss plante le sceptre dans le sable, une ondulation parcourt la bande (le ver passe sous le sol), impact = le sable se soulève en vagues sur toute la longueur.
- **VFX** : bande de sable qui se soulève, poussière de couleur Sand ; fente lumineuse turquoise au centre.
- **Son** : grondement sourd au début du marqueur, craquement de sable à l'impact.
- **Vérification** : I = 11 studs, marche 0,69 s contre 0,60 s (marge 0,09 s). Esquive latérale 14 > 11 (marge 3). Surface 792 studs² (14 % de l'arène).

## 4. Compétences

### C1 : cercle puis anneau (deux vagues)

- **Vague 1** : disque de **rayon 11** (Ø 22) centré sur le joueur. Marqueur 0,55 s. Impact à T.
- **Vague 2** : anneau de rayon intérieur **16** et extérieur **36**, centré sur le boss. Marqueur 0,55 s. Impact à **T + 0,35 s** (le marqueur apparaît dès T − 0,20 s).
- **Issue** : à T, quitter le disque. À T + 0,35 s, être à moins de 16 studs du boss (esquive vers le boss, atterrissage à |D − 14| studs du boss) ou au-delà de 36.
- **Piège** : une esquive vers l'extérieur, faite depuis un point situé à 2 à 22 studs du boss, atterrit dans l'anneau à T + 0,35 s.
- **Animation** : préparation, sceptre levé et livres ouverts (0,55 s). Impact vague 1 : coup de sceptre au sol. Impact vague 2 : balayage du sceptre, onde circulaire 0,35 s plus tard. Récupération 1,0 s.
- **VFX** : anneau de sable à l'impact 1, onde turquoise à l'impact 2.
- **Son** : signal sourd au début de la vague 1, craquement à chaque impact.
- **Vérification** :
  - Vague 1 : I = 11, marche 0,69 s contre 0,55 s (marge 0,14). Esquive 14 > 11 (marge 3).
  - Vague 2 : I = 10, marche 0,625 s contre 0,55 s (marge 0,075). Une esquive vers le boss sort de l'anneau.
  - Surfaces simultanées : 3 647 studs², soit 65,8 % de l'arène (≤ 70 %).

### C2 : cône « Souffle de parchemin »

- **Forme** : cône de **120°**, longueur **27 studs** depuis le boss.
- **Marqueur** : **0,70 s**.
- **Animation** : préparation, le boss ramène les livres contre sa poitrine (0,70 s). Impact : balayage de feuillets. Récupération 1,2 s.
- **VFX** : feuillets brun foncé (`#6B4F2A`) qui tourbillonnent, plutôt que clairs, pour rester lisibles sur le sable.
- **Son** : froissement de papier, puis souffle.
- **Vérification** : D = 12,5 studs (27 × sin 60° / (1 + sin 60°)), marche 0,78 s contre 0,70 s (marge 0,08). Esquive 14 > 12,5 (marge 1,5). Surface 763 studs² (14 %).

### C3 : bande « Rangée de livres »

- **Forme** : bande de **24 × 36 studs**, partant du boss.
- **Marqueur** : **0,65 s**.
- **Animation** : préparation, le boss ouvre un livre au-dessus de la tête (0,65 s). Impact : il frappe le sol, une traînée de livres glisse sur toute la bande. Récupération 1,0 s.
- **VFX** : pages et poussière, arc turquoise au point d'impact.
- **Son** : claquement de reliure, puis glissement.
- **Vérification** : I = 12, marche 0,75 s contre 0,65 s (marge 0,10). Esquive 14 > 12 (marge 2). Surface 864 studs² (16 %).

## 5. Rythme

- **Délai minimum** entre la fin d'une compétence (dernier impact) et le début de la suivante : **3,0 s**. La recharge de l'esquive (1,2 s) tient dans ce délai.
- **Fenêtre de vulnérabilité** : 1,5 s après le dernier impact. Dégâts reçus × 1,25 (valeur de départ à valider).
- Les M1 non esquivables restent soumis à la section 7.4 (interruption, résistance aux contrôles).

## 6. Points à trancher

1. **Sprint** : `MovementController` accorde 26 studs/s avec Ctrl, sans restriction en combat. À 26 studs/s, un joueur sort de toute zone de rayon inscrit < 14 studs en moins de 0,55 s, et toutes les zones de cette fiche deviennent franchissables à la course. Recommandation : plafonner à 16 studs/s pendant un marqueur de boss (`MovementController.limit` existe déjà).
2. **Charge et cône de base** : hors règle de marche (voir section 2). Décider s'ils sont des attaques de mêlée (sans règle) ou s'ils sont élargis.
3. **Attaque personnalisée** : aucune attaque personnalisée n'est définie dans les données (ni `Bestiary.lua`, ni `monstres/`). La forme ci-dessus est une proposition.
4. **Rayon d'arène** : 42 studs proposés. C'est la vague en anneau (rayon 36) de C1 qui impose ce minimum.
