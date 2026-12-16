# Fiche boss : Mère des Noyés (`mere_des_noyes`)

**À VALIDER par le créateur avant implémentation.** Fiche de conception, aucun code.

Zone : Tourbières noires (`zone_brume_noire`, niveaux 60 à 89), sol **Mud** avec patches **LeafyGrass** (`ContinentData.lua`). Boss de niveau **109**. Spectre (silhouette `spectre`), hauteur **12 studs**. Stats du Bestiaire : healthFactor 1,5, damageFactor 2,2, xpFactor 20.

## Constantes utilisées

- Marche : 16 studs/s. Sprint (Ctrl) : 26 studs/s, voir section 7. Pendant un coup : 10. Garde : 9.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (plafond 16). Roulade : 13,7 studs. Invulnérable 0,3 s, recharge 1,2 s.
- I = rayon inscrit de la zone. Règle de marche : I / 16 > d + 0,06 s. Règle d'esquive : I < 13 studs. Surface simultanée : 70 % de l'arène au plus.
- Arène proposée : **rayon 22 studs** (1 521 studs²).

## 1. Apparence et palette

Spectre de tourbe drapé d'une capuche, chaînes qui pendent, couronne d'orbes, tentacules de vase. Silhouette flottante, sans pattes.

| Rôle | Hex | RGB | Part visible | Contraste sur Mud (lum. 0,45) |
|---|---|---|---|---|
| Corps (bleu nuit, **proposition**) | `#193755` | 25, 55, 85 | ~60 % | 0,20, écart relatif 56 % : fort |
| Secondaire (vert-gris de l'original) | `#426864` | 66, 104, 100 | ~30 % | 0,375, écart 17 % : faible, teinte différente |
| Accent (orbes, couronne) | `#AAF5CD` | 170, 245, 205 | ~10 % | Accent émissif, lisible par la teinte |

**Changement proposé :** le Bestiaire place le vert-gris en corps. Sur la vase (lum. 0,45), le corps passe à 17 % d'écart, donc trop proche du sol. Le bleu nuit donne 56 %. Sa valeur HSV (0,33) respecte aussi le plancher de 0,30.

Sur les patches LeafyGrass (lum. 0,60), le corps bleu nuit garde un écart de 67 %.

## 2. Attaques de base

- **M1 « Tentacule »** : portée allonge, 13 studs. Trois coups de fouet en arc, enchaînés. Préparation 0,35 s. Non esquivable.
- **Charge** : marqueur rectangle 18 × 12 studs. Préparation 0,575 s. Esquive latérale.
- **Cône** : 90°, portée 12 studs, préparation 0,575 s. Esquive latérale.

## 3. Attaque personnalisée : reprise de « Tortue de fange »

- **Monstre le plus fort de la zone** : Tortue de fange (`tortue_de_fange`), healthFactor 1,7 × damageFactor 0,7 = **1,19**. Devance le Crapaud de tourbe (1,3 × 0,9 = 1,17).
- **Source** : niveau inférieur à 100, pas d'attaque personnalisée. Reprise proposée, fondée sur le dôme et la mousse de la carapace.
- **Nom** : « Traînée de fange ».
- **Forme** : bande de 21 × 10 studs, centrée sur le joueur à t0. I = 10,5.
- **Préparation** : 0,575 s. Le boss rentre la tête sous son dôme, la mousse se détache.
- **Impact** : à t0 + 0,575 s, la fange se propage le long de la bande.
- **Récupération** : 0,9 s.
- **VFX** : nappe brune et grumeaux verts.
- **Son** : succion de vase, puis éclaboussure.

## 4. Compétences

Règles communes : pose à t0, signal sonore à t0, marqueur de 0,575 s, impact à la fin du remplissage.

### 4.1 « Chant des noyés » (deux vagues)

- **Forme** : vague 1, disque de rayon I = 10,5 studs, centré sur le joueur à t0. Vague 2, disque identique, centré à 14 studs de P1, du côté du centre de l'arène.
- **Piège** : esquive vers le centre dans un cône d'environ ±44° : atterrissage dans la vague 2.
- **Durée** : 0,575 s. Impact vague 1 à t0 + 0,575 s, vague 2 à t0 + 0,925 s (décalage 0,35 s).
- **Animation** : préparation, le boss se dresse, capuche relevée, chaînes tendues. Impact 1, les chaînes frappent le sol. Impact 2, des orbes descendent et éclatent. Récupération 0,9 s.
- **VFX** : volutes vert pâle, orbes lumineux qui convergent vers le marqueur.
- **Son** : chant grave étouffé, claquements de chaîne.

### 4.2 « Chaînes croisées » (croix centrée sur le boss)

- **Forme** : croix centrée sur le boss. Bras de 21 studs de large, 10 studs de long de chaque côté. I = 10,5. Une vague.
- **Durée** : 0,575 s. Impact à t0 + 0,575 s.
- **Animation** : préparation, les chaînes se tendent en croix. Impact, elles claquent au sol. Récupération 0,9 s.
- **VFX** : traînées vert-eau sur les bras.
- **Son** : chaînes qui se tendent, puis claquement.

### 4.3 « Vague tentaculaire » (bande)

- **Forme** : bande de 21 × 18 studs, du boss vers le joueur. Direction figée à t0. I = 10,5.
- **Durée** : 0,575 s. Impact à t0 + 0,575 s.
- **Animation** : préparation, le boss se penche en avant, tentacules déployés. Impact, un fouet parcourt la bande. Récupération 0,9 s.
- **VFX** : lueur qui suit la bande.
- **Son** : fouet, ruissellement.

## 5. Vérification chiffrée

Formes : disque deux vagues, croix, bande, bande de la reprise. Anneau et cône exclus.

| Compétence | I (studs) | d (s) | I / 16 (s) | Marge sur d (s) | Règle I < 13 | Surface (studs²) | Part de l'arène |
|---|---|---|---|---|---|---|---|
| 4.1 Chant (pire cas, deux vagues) | 10,5 | 0,575 | 0,66 | +0,08 ✓ | ✓ | 617 | 41 % ✓ |
| 4.2 Chaînes (croix) | 10,5 | 0,575 | 0,66 | +0,08 ✓ | ✓ | 399 | 26 % ✓ |
| 4.3 Vague (bande) | 10,5 | 0,575 | 0,66 | +0,08 ✓ | ✓ | 378 | 25 % ✓ |
| 3 Traînée (reprise) | 10,5 | 0,575 | 0,66 | +0,08 ✓ | ✓ | 210 | 14 % ✓ |

**Conclusions**

- Dash : I + 1 = 11,5 studs, sous le plafond de 14.
- **Fenêtre d'esquive** : 0,575 − 10,5 / 70 = **0,43 s**.
- **Sprint** : 26 × 0,575 = 15,0 studs, supérieur à I. Le sprint doit être désactivé dans l'arène.

## 6. Rythme

- **Délai minimum entre compétences** : 3,0 s.
- **Vulnérabilité** après chaque compétence : 1,2 s.
- **Cycle type** : 0,575 + 0,35 + 0,9 + 1,2 ≈ 3,0 s.
- Le M1 reste non esquivable et soumis à la section 7.4.

## 7. Points à trancher

1. **Sprint désactivé** dans l'arène (commun à tous les boss).
2. **Corps bleu nuit** : proposition en remplacement du vert-gris. Le bleu nuit respecte le contraste et le plancher de valeur HSV.
3. **Sol de la Brume-Noire** : Mud d'après `ContinentData.lua`, alors que la bible parlait de marais. À vérifier en Studio, car un sol plus sombre que 0,45 réduirait le contraste du corps.
4. **Trois coups au M1** : confirmer qu'un M1 à trois coups reste lisible à 13 studs.
