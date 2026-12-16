# Fiche boss : Cerf Blanc des Brumes (`cerf_blanc_des_brumes`)

**À VALIDER par le créateur avant implémentation.** Fiche de conception, aucun code.

Zone : Futaies grises (`zone_sylve_grise`, niveaux 40 à 69), sol **LeafyGrass** avec patches **Grass** (`ContinentData.lua`). Boss de niveau **89**. Bête (silhouette `bete`), hauteur **12 studs**. Stats du Bestiaire : healthFactor 1,5, damageFactor 2,2, xpFactor 20.

## Constantes utilisées

- Marche : 16 studs/s. Sprint (Ctrl) : 26 studs/s, voir section 7. Pendant un coup : 10. Garde : 9.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (plafond 16). Roulade : 13,7 studs. Invulnérable 0,3 s, recharge 1,2 s.
- I = rayon inscrit de la zone. Règle de marche : I / 16 > d + 0,06 s. Règle d'esquive : I < 13 studs. Surface simultanée : 70 % de l'arène au plus.
- Arène proposée : **rayon 22 studs** (1 521 studs²).

## 1. Apparence et palette

Cerf de brume, pelage blanc argenté, bois ramifiés qui s'éclairent, long cou, crinière, couronne de lueur. Le blanc et le cyan se détachent sur le vert de la forêt.

| Rôle | Hex | RGB | Part visible | Contraste sur LeafyGrass (lum. 0,60) |
|---|---|---|---|---|
| Corps (blanc argenté, **proposition**) | `#CED0CC` | 206, 208, 204 | ~60 % | 0,81, écart relatif 35 % : passe |
| Secondaire (gris-bleu de brume) | `#ACC4C4` | 172, 196, 196 | ~30 % | 0,75, écart 25 % : limite, teinte bleutée |
| Détail (lueur des bois et des yeux) | `#8CF0E6` | 140, 240, 230 | ~10 % | Accent émissif, lisible par la teinte |

**Changement proposé :** le blanc d'origine `#E4E8E4` (228, 232, 228) a une valeur HSV de 0,89, au-dessus du plafond de 0,85 de la règle de palette. Le corps passe à `#CED0CC`, qui reste clair et respecte la règle.

## 2. Attaques de base

- **M1 « Coup de ramure »** : portée allonge, 13 studs. Deux coups de bois en arc. Préparation 0,35 s. Non esquivable.
- **Charge** : marqueur rectangle 20 × 12 studs. Préparation 0,60 s. Esquive latérale.
- **Cône** : 90°, portée 12 studs, préparation 0,60 s. Esquive latérale.

## 3. Attaque personnalisée : reprise de « Sanglier cuirassé »

- **Monstre le plus fort de la zone** : Sanglier cuirassé (`sanglier_cuirasse`), healthFactor 1,4 × damageFactor 1,0 = **1,40**. Pas d'égalité ; il devance la Souche marcheuse (1,28).
- **Source** : niveau inférieur à 100, pas d'attaque personnalisée. Reprise proposée, fondée sur les défenses (`defenses`) et les plaques.
- **Nom** : « Balayage des défenses ».
- **Forme** : bande horizontale de 22 × 8 studs devant le boss, perpendiculaire à son axe. I = 11.
- **Adaptation** : le sanglier mesure 3,6 studs. La bande fait 22 studs de large, imposé par la règle de marche (2 × 0,60 × 16 environ, soit 19,2 minimum).
- **Préparation** : 0,60 s. Le cerf rabat la tête vers l'arrière, bois à l'horizontale.
- **Impact** : à t0 + 0,60 s, la tête balaie de gauche à droite, bois en avant.
- **Récupération** : 0,9 s.
- **VFX** : terre et brume soulevées en ligne.
- **Son** : sifflement de bois, choc sourd.

## 4. Compétences

Règles communes : pose à t0, signal sonore à t0, marqueur de 0,60 s, impact à la fin du remplissage.

### 4.1 « Pluie de lueur » (deux vagues)

- **Forme** : vague 1, disque de rayon I = 11 studs, centré sur le joueur à t0. Vague 2, disque identique, centré à 14 studs de P1, du côté du centre de l'arène.
- **Piège** : esquive vers le centre dans un cône d'environ ±46° : atterrissage dans la vague 2.
- **Durée** : 0,60 s. Impact vague 1 à t0 + 0,60 s, vague 2 à t0 + 0,95 s (décalage 0,35 s).
- **Animation** : préparation, le cerf lève le bois, des particules cyan montent. Impact 1, il frappe le sol du sabot. Impact 2, la tête s'abaisse en avant. Récupération 0,9 s.
- **VFX** : colonnes de lueur cyan au-dessus de chaque zone, anneau de brume à l'impact.
- **Son** : carillon brumeux à la pose, sabot à l'impact 1, sabot plus sec à l'impact 2.

### 4.2 « Ramure » (croix posée sous le joueur)

- **Forme** : croix centrée sur P1. Bras de 22 studs de large, 10 studs de long de chaque côté. I = 11. Une vague.
- **Piège** : le joueur doit sortir par un bras, perpendiculairement, à 11 studs.
- **Durée** : 0,60 s. Impact à t0 + 0,60 s.
- **Animation** : préparation, le cerf rabat le bois en arrière. Impact, le bois frappe en croix. Récupération 0,9 s.
- **VFX** : quatre éclats de lueur, un par bras.
- **Son** : craquement de bois, impact sec.

### 4.3 « Course blanche » (bande)

- **Forme** : bande de 22 × 18 studs, de l'épaule du cerf vers le joueur. Direction figée à t0. I = 11.
- **Durée** : 0,60 s. Impact à t0 + 0,60 s.
- **Animation** : préparation, le cerf se cabre sur ses postérieurs. Impact, charge en ligne dans l'axe de la bande. Récupération 0,9 s.
- **VFX** : traînée de brume le long de la bande.
- **Son** : galop étouffé, puis choc.

## 5. Vérification chiffrée

Formes : disque deux vagues, croix, bande, bande de la reprise. Anneau et cône exclus.

| Compétence | I (studs) | d (s) | I / 16 (s) | Marge sur d (s) | Règle I < 13 | Surface (studs²) | Part de l'arène |
|---|---|---|---|---|---|---|---|
| 4.1 Pluie (pire cas, deux vagues) | 11 | 0,60 | 0,69 | +0,09 ✓ | ✓ | 666 | 44 % ✓ |
| 4.2 Ramure (croix) | 11 | 0,60 | 0,69 | +0,09 ✓ | ✓ | 396 | 26 % ✓ |
| 4.3 Course (bande) | 11 | 0,60 | 0,69 | +0,09 ✓ | ✓ | 396 | 26 % ✓ |
| 3 Balayage (reprise) | 11 | 0,60 | 0,69 | +0,09 ✓ | ✓ | 176 | 12 % ✓ |

**Conclusions**

- Dash : I + 1 = 12 studs, sous le plafond de 14.
- **Fenêtre d'esquive** : 0,60 − 11 / 70 = **0,44 s**.
- **Sprint** : 26 × 0,60 = 15,6 studs, supérieur à I. Le sprint doit être désactivé dans l'arène.

## 6. Rythme

- **Délai minimum entre compétences** : 3,5 s.
- **Vulnérabilité** après chaque compétence : 1,3 s.
- **Cycle type** : 0,60 + 0,35 + 0,9 + 1,3 ≈ 3,2 s, arrondi à 3,5 s.
- Le M1 reste non esquivable et soumis à la section 7.4.

## 7. Points à trancher

1. **Sprint désactivé** dans l'arène (commun à tous les boss).
2. **Blanc du corps** : `#CED0CC` proposé au lieu de `#E4E8E4`, pour respecter le plafond de valeur HSV.
3. **Balayage des défenses** : 22 studs de large pour un sanglier de 3,6 studs.
4. **Sol** : LeafyGrass avec patches Grass, d'après `ContinentData.lua`. Contrastes à vérifier en Studio.
