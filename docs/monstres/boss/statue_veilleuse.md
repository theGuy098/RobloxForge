# Statue Veilleuse

**À VALIDER par le créateur avant implémentation.**

Zone : Ruines de la Couronne (`antique_couronne`, sol **Grass**, fragments de **Slate**). Boss golem, hauteur 15 studs. Source : `Bestiary.lua`, zone `zone_antique_couronne`, boss `statue_veilleuse`.

## Constantes utilisées

- Marche : 16 studs/s. Pendant un coup : 10. Sprint (Ctrl) : 26, voir section 6.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (roulade : 13,7). Invulnérable 0,3 s, recharge 1,2 s.
- Arène proposée : **rayon 42 studs** (surface 5 542 studs², plafond 70 % = 3 879 studs²).
- Corps du boss : emprise de 5 studs de rayon (hypothèse). Trou central de l'anneau : rayon 6.
- Règle de marche : I / 16 > durée + 0,06 s, où I est le rayon inscrit de la zone.
- Règle d'esquive : I < 13 studs.

## 1. Apparence et palette

Traits du Bestiaire : plaques, runes, couronne, lance, ailes de pierre. Statue de gardien : pierre claire, runes qui brillent, couronne et lance dorées, ailes de pierre repliées dans le dos.

| Rôle | Hex | RGB | Contraste sur Grass | Note |
|---|---|---|---|---|
| Corps (pierre claire) | `#E8E4D4` | 232, 228, 212 | 3,1 | Pierre pâle, net sur l'herbe |
| Secondaire (couronne, lance, dorure) | `#FFD45C` | 255, 212, 92 | 2,8 | Or clair, contour `#2E2A3A` conseillé |
| Détail (runes, veilleuse) | `#96DCFF` | 150, 220, 255 | 2,6 | Bleu lumineux, contour `#2E2A3A` conseillé |

Palette d'origine : (204, 198, 180) pour le corps, contraste 2,3 sur l'herbe ; or (196, 160, 70) à 1,6 ; bleu (150, 220, 255) à 2,6. Le corps est éclairci et l'or est rendu plus clair. Contrastes sur une approximation RGB du matériau Grass (96, 140, 64), à vérifier en Studio.

## 2. Attaques de base

- **M1** : non esquivable, coup de lance, portée Allonge (14 studs, la lance est longue). Préparation 0,35 s.
- **Charge** : marqueur rectangle 20 × 9 studs. Préparation = durée du marqueur.
- **Cône** : 120°, portée 14 studs. Préparation : la statue recule le bras de la lance.
- Point à trancher : charge (I = 4,5 studs) et cône (I = 6,5 studs) hors règle de marche (voir section 6).

## 3. Attaque personnalisée : Estocade runique

- Monstre le plus fort de la zone : **Sentinelle de pierre** (healthFactor 1,7 × damageFactor 1,0 = **1,70**).
- Taille : 7,0 studs pour la sentinelle, 15,0 pour le boss, facteur ×2,14. Dimensions fixées par la règle de marche et l'arène.
- **Forme** : bande de **22 × 36 studs** partant du boss, en ligne droite (lance).
- **Marqueur** : **0,60 s**, remplissage de la base vers la pointe.
- **Animation** : préparation, la statue ramène la lance à la verticale au-dessus de l'épaule (0,60 s). Impact : estocade au sol, la lance trace la bande. Récupération 1,0 s.
- **VFX** : runes qui s'allument le long de la bande, éclat de lumière bleue à la pointe.
- **Son** : tintement de métal, puis choc de pierre.
- **Vérification** : I = 11, marche 0,69 s contre 0,60 s (marge 0,09). Esquive 14 > 11 (marge 3). Surface 792 studs² (14 %).

## 4. Compétences

### C1 : couronne de runes (anneau)

- **Forme** : anneau centré sur le boss, de rayon intérieur **6** et extérieur **29** (largeur 23 studs).
- **Marqueur** : **0,60 s**, remplissage du bord extérieur vers le centre.
- **Issue** : un joueur entre r = 16 et 29 esquive vers l'extérieur (atterrissage à r + 14, au-delà de 29). Un joueur entre r = 8 et 15 esquive vers le boss et atterrit dans le trou central. Un joueur collé au boss (r = 6 à 8) sort à pied vers le trou (2 studs au plus).
- **Animation** : préparation, la statue lève les deux bras et les runes s'allument (0,60 s). Impact : onde runique qui part du boss. Récupération 1,2 s.
- **VFX** : anneau de runes bleues au sol, arc de lumière à l'impact.
- **Son** : carillon grave au début du marqueur, puis résonance.
- **Vérification** : I = 11,5, marche 0,72 s contre 0,60 s (marge 0,12). Surface 2 529 studs², soit 46 % de l'arène.

### C2 : regard de pierre (cône 90°)

- **Forme** : cône de **90°**, longueur **28 studs** depuis le boss.
- **Marqueur** : **0,60 s**.
- **Animation** : préparation, la tête de la statue se tourne vers la cible (0,60 s). Impact : un faisceau de lumière balaie l'arc du cône, le buste suit. Récupération 1,0 s.
- **VFX** : faisceau bleu qui laisse une traînée au sol, poussière de pierre.
- **Son** : bourdonnement qui monte, puis coup de tonnerre sourd.
- **Vérification** : D = 11,6 studs (28 × sin 45° / (1 + sin 45°)), marche 0,725 s contre 0,60 s (marge 0,125). Esquive 14 > 11,6 (marge 2,4). Surface 616 studs² (11 %).

### C3 : cercle puis anneau (deux vagues)

- **Vague 1** : disque de rayon **11** (Ø 22) centré sur le joueur, marqueur 0,55 s, impact à T.
- **Vague 2** : anneau de rayon intérieur **16** et extérieur **36**, centré sur le boss, marqueur 0,55 s, impact à **T + 0,35 s**.
- **Issue** : à T + 0,35 s, être à moins de 16 studs du boss (esquive vers le boss) ou au-delà de 36. Piège : une esquive vers l'extérieur depuis un point à 2 à 22 studs du boss.
- **Animation** : préparation, la statue abaisse la lance et se fige (0,55 s). Impact 1 : la lance frappe le sol. Impact 2 : l'onde d'or part de la lance, 0,35 s plus tard. Récupération 1,0 s.
- **VFX** : disque de poussière dorée à l'impact 1, anneau d'or et de runes à l'impact 2.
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
4. **Trou central de C1** : le joueur collé au boss sort à pied. Il faut vérifier que le corps du boss ne bloque pas ce trou en jeu.
5. **Rayon d'arène** : 42 studs, imposé par la vague en anneau de C3.
