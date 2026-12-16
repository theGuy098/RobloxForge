# Gardien du Col Glacé

**À VALIDER par le créateur avant implémentation.**

Zone : Crêtes gelées (`couronne_blanche`, sol **Snow**). Boss golem, hauteur 13 studs. Source : `Bestiary.lua`, zone `zone_couronne_blanche`, boss `gardien_du_col_glace`.

## Constantes utilisées

- Marche : 16 studs/s. Pendant un coup : 10. Sprint (Ctrl) : 26, voir section 6.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (roulade : 13,7). Invulnérable 0,3 s, recharge 1,2 s.
- Arène proposée : **rayon 42 studs** (surface 5 542 studs², plafond 70 % = 3 879 studs²).
- Corps du boss : emprise de 5 studs de rayon (hypothèse).
- Règle de marche : I / 16 > durée + 0,06 s, où I est le rayon inscrit de la zone.
- Règle d'esquive : I < 13 studs.

## 1. Apparence et palette

Traits du Bestiaire : plaques, cristaux, couronne, épée géante. Colosse de glace : plaques d'acier givré, cristaux qui poussent sur les épaules, épée géante tenue à deux mains.

| Rôle | Hex | RGB | Contraste sur Snow | Note |
|---|---|---|---|---|
| Corps (plaques d'acier givré) | `#3A5A7A` | 58, 90, 122 | 6,4 | Acier bleu, net sur la neige |
| Secondaire (jointures, couronne, épée) | `#1B2A3C` | 27, 42, 60 | 13,0 | Bleu nuit, ligne de contour |
| Détail (cristaux, lueur) | `#8FE8FF` | 143, 232, 255 | 1,2 | Accent : contour `#1B2A3C` obligatoire |

Palette d'origine : (150, 200, 228) pour le corps, contraste 1,6 sur la neige. Le boss se fondrait dans le sol, d'où le changement. Contrastes calculés sur une approximation RGB du matériau Snow (240, 242, 245), à vérifier en Studio.

## 2. Attaques de base

- **M1** : non esquivable, portée Allonge (10 à 14 studs, 12 pour ce boss). Coup d'épée géante en arc. Préparation 0,35 s.
- **Charge** : marqueur rectangle 20 × 9 studs. Préparation = durée du marqueur.
- **Cône** : 120°, portée 14 studs. Préparation : le colosse recule le torse.
- Point à trancher : charge (I = 4,5 studs, marche 0,28 s) et cône (I = 6,5 studs, marche 0,41 s) hors règle de marche (voir section 6).

## 3. Attaque personnalisée : Balayage glacé

- Monstre le plus fort de la zone : **Yéti de crête** (healthFactor 1,7 × damageFactor 1,1 = **1,87**).
- Taille : 7,0 studs pour le yéti, 13,0 pour le boss, facteur ×1,86. La largeur et la longueur sont fixées par la règle de marche et l'arène, pas par le facteur.
- **Forme** : cône de **120°**, longueur **24 studs**.
- **Marqueur** : **0,60 s**.
- **Animation** : préparation, le gardien ramène l'épée vers l'arrière de l'épaule. Impact : balayage horizontal de l'épée, de droite à gauche. Récupération 1,0 s.
- **VFX** : traînée de givre blanc-bleu qui suit la lame, éclats de cristal sur le trajet.
- **Son** : sifflement de la lame, puis craquement de glace.
- **Vérification** : D = 11,1 studs, marche 0,70 s contre 0,60 s (marge 0,10). Esquive 14 > 11,1 (marge 2,9). Surface 603 studs² (11 %).

## 4. Compétences

### C1 : série de trois cercles qui suivent le joueur

- **Forme** : 3 disques de **rayon 12** (Ø 24), placés chacun sur la position du joueur au début de son marqueur.
- **Marqueur** : **0,60 s** par disque. Espacement **1,3 s** entre deux disques (la recharge d'esquive est de 1,2 s : il faut une esquive par disque).
- **Animation** : préparation, le gardien frappe le sol de la main gauche (0,60 s). Impact : une stalagmite de glace à chaque disque. Récupération 1,0 s après le troisième impact.
- **VFX** : anneau de givre au sol, pics de glace qui sortent à chaque impact.
- **Son** : bruit de craquement lent à chaque marqueur, puis fracas à l'impact.
- **Vérification** : I = 12, marche 0,75 s contre 0,60 s (marge 0,15). Esquive 14 > 12 (marge 2). Surface 452 studs² par disque (8 %), un seul disque actif à la fois. Durée totale : 3,2 s.

### C2 : croix de glace

- **Forme** : deux bandes de **24 × 36 studs** qui se croisent au centre du boss (les quatre quartiers ouverts sont les issues).
- **Marqueur** : **0,65 s**.
- **Animation** : préparation, le gardien plante l'épée devant lui et se redresse (0,65 s). Impact : deux éclairs de glace partent en croix. Récupération 1,2 s.
- **VFX** : deux arêtes de glace qui montent du sol, puis retombent en éclats.
- **Son** : craquement qui part du centre, puis double fracas.
- **Vérification** : I = 12, marche 0,75 s contre 0,65 s (marge 0,10). Esquive perpendiculaire à un bras : 14 > 12 (marge 2). Surface 1 152 studs² (21 %).

### C3 : cercle puis anneau (deux vagues)

- **Vague 1** : disque de rayon **11** (Ø 22) centré sur le joueur, marqueur 0,55 s, impact à T.
- **Vague 2** : anneau de rayon intérieur **16** et extérieur **36**, centré sur le boss, marqueur 0,55 s, impact à **T + 0,35 s**.
- **Issue** : à T + 0,35 s, être à moins de 16 studs du boss (esquive vers le boss) ou au-delà de 36. Piège : une esquive vers l'extérieur depuis un point à 2 à 22 studs du boss.
- **Animation** : préparation, la tête se baisse et les épaules se referment (0,55 s). Impact 1 : coup poing au sol. Impact 2 : onde de givre qui part de la main, 0,35 s plus tard. Récupération 1,0 s.
- **VFX** : disque de givre à l'impact 1, anneau de cristaux à l'impact 2.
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
4. **Série de C1** : trois esquives espacées de 1,3 s. Si le joueur n'a pas la recharge prête, la série est injouable. À vérifier en test.
5. **Rayon d'arène** : 42 studs, imposé par la vague en anneau de C3.
