# Fiche boss : Matriarche des galeries (`matriarche_des_galeries`)

**À VALIDER par le créateur avant implémentation.** Fiche de conception, aucun code.

Zone : Fosses du Col (`zone_col_noir`, niveaux 80 à 109), sol **Rock** avec patches **Grass** (`ContinentData.lua`). Boss de niveau **129**. Volant (silhouette `volant`), hauteur **9,5 studs**. Stats du Bestiaire : healthFactor 1,2, damageFactor 2,64, xpFactor 20.

## Constantes utilisées

- Marche : 16 studs/s. Sprint (Ctrl) : 26 studs/s, voir section 7. Pendant un coup : 10. Garde : 9.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (plafond 16). Roulade : 13,7 studs. Invulnérable 0,3 s, recharge 1,2 s.
- I = rayon inscrit de la zone. Règle de marche : I / 16 > d + 0,06 s. Règle d'esquive : I < 13 studs. Surface simultanée : 70 % de l'arène au plus.
- Arène proposée : **rayon 20 studs** (1 257 studs²). Le boss vole au-dessus de l'arène ; les zones restent au sol.

## 1. Apparence et palette

Matriarche ailée à membrane, cornes courbes, oreilles pointues, crocs et couronne de plaques. Elle plane au-dessus de l'arène et pique sur ses cibles.

| Rôle | Hex | RGB | Part visible | Contraste sur Rock (lum. 0,59) |
|---|---|---|---|---|
| Corps (pourpre sombre, **proposition**) | `#603E54` | 96, 62, 84 | ~60 % | 0,28, écart relatif 53 % : fort |
| Secondaire (rouge de membrane) | `#964650` | 150, 70, 80 | ~30 % | 0,34, écart 42 % : passe |
| Accent (crocs, yeux, couronne) | `#FF5A32` | 255, 90, 50 | ~10 % | Accent émissif, lisible par la teinte |

**Changement proposé :** le Bestiaire donne `#342632` (52, 38, 50) en corps. Sa valeur HSV est de 0,20, sous le plancher de 0,30 de la règle de palette, donc trop sombre pour une couleur dominante. Le pourpre `#603E54` garde la même famille et passe la règle (valeur 0,38).

Sur les patches Grass (lum. 0,67), le corps proposé garde un écart de 59 %.

## 2. Attaques de base

- **M1 « Coup de crocs »** : portée allonge, 12 studs. Deux morsures en arc. Préparation 0,35 s. Non esquivable.
- **Charge (piqué)** : marqueur rectangle 18 × 12 studs. Préparation 0,55 s. Esquive latérale.
- **Cône** : 90°, portée 12 studs, préparation 0,55 s. Rafale d'ailes. Esquive latérale.

## 3. Attaque personnalisée : reprise de « Golem de schiste »

- **Monstre le plus fort de la zone** : Golem de schiste (`golem_de_schiste`), healthFactor 1,8 × damageFactor 1,0 = **1,80**.
- **Source** : attaques personnalisées dans `docs/monstres/attaques_personnalisees.md`, section 4.1 : « Piétinement fendu » et « Poing de schiste ». Le Contremaître reprend le piétinement. La Matriarche, qui vole, reprend le **Poing de schiste**.
- **Nom** : « Piqué de schiste ».
- **Forme d'origine** : cercle de 7 studs de diamètre, à 6 studs devant le golem, préparation 1,0 s, étourdissement de 0,5 s.
- **Adaptation** : une Matriarche qui vole n'a pas de poing. L'attaque devient un piqué : elle tombe sur le joueur et frappe le sol. La zone est un disque de rayon I = 10 posé sous le joueur, imposé par la règle (I doit dépasser 8,86). Le cercle de 3,5 studs de rayon d'origine est remplacé.
- **Préparation** : 0,55 s, la Matriarche se met en vrille au-dessus de la cible.
- **Impact** : à t0 + 0,55 s, le piqué frappe le sol. Étourdissement de 0,5 s conservé.
- **Récupération** : 0,9 s.
- **VFX** : plumes de membrane, poussière.
- **Son** : sifflement de piqué, puis choc.

## 4. Compétences

Règles communes : pose à t0, signal sonore à t0, marqueur de 0,55 s, impact à la fin du remplissage.

### 4.1 « Rafale de crocs » (deux vagues)

- **Forme** : vague 1, disque de rayon I = 10 studs, centré sur le joueur à t0. Vague 2, disque identique, centré à 14 studs de P1, du côté du centre de l'arène.
- **Piège** : esquive vers le centre dans un cône d'environ ±42° : atterrissage dans la vague 2.
- **Durée** : 0,55 s. Impact vague 1 à t0 + 0,55 s, vague 2 à t0 + 0,90 s (décalage 0,35 s).
- **Animation** : préparation, la Matriarche décrit un cercle au-dessus de l'arène, ailes repliées. Impact 1, elle plonge sur la cible. Impact 2, battement d'ailes qui rabat le sol. Récupération 0,9 s.
- **VFX** : plumes de membrane, souffle de poussière à chaque impact.
- **Son** : battements d'ailes, sifflement de piqué, claquement de crocs.

### 4.2 « Toile de cornes » (croix posée sous le joueur)

- **Forme** : croix centrée sur P1. Bras de 20 studs de large, 9 studs de long de chaque côté. I = 10. Une vague.
- **Piège** : le joueur doit sortir par un bras, perpendiculairement, à 10 studs.
- **Durée** : 0,55 s. Impact à t0 + 0,55 s.
- **Animation** : préparation, la Matriarche descend en vrille. Impact, les cornes frappent en croix. Récupération 0,9 s.
- **VFX** : traînées de membrane sur les bras de la croix.
- **Son** : sifflement de cornes, puis impact sec.

### 4.3 « Vol rasant » (bande)

- **Forme** : bande de 20 × 16 studs, du corps du boss vers le joueur. Direction figée à t0. I = 10.
- **Durée** : 0,55 s. Impact à t0 + 0,55 s.
- **Animation** : préparation, la Matriarche bascule et ajuste sa course. Impact, passage rasant dans l'axe de la bande. Récupération 0,9 s.
- **VFX** : poussière soulevée par les ailes le long de la bande.
- **Son** : sifflement d'air, puis souffle.

## 5. Vérification chiffrée

Formes : disque deux vagues, croix, bande, disque de la reprise. Anneau et cône exclus.

| Compétence | I (studs) | d (s) | I / 16 (s) | Marge sur d (s) | Règle I < 13 | Surface (studs²) | Part de l'arène |
|---|---|---|---|---|---|---|---|
| 4.1 Rafale (pire cas, deux vagues) | 10 | 0,55 | 0,625 | +0,075 ✓ | ✓ | 569 | 45 % ✓ |
| 4.2 Toile (croix) | 10 | 0,55 | 0,625 | +0,075 ✓ | ✓ | 320 | 25 % ✓ |
| 4.3 Vol (bande) | 10 | 0,55 | 0,625 | +0,075 ✓ | ✓ | 320 | 25 % ✓ |
| 3 Piqué (reprise) | 10 | 0,55 | 0,625 | +0,075 ✓ | ✓ | 314 | 25 % ✓ |

**Conclusions**

- Dash : I + 1 = 11 studs, sous le plafond de 14.
- **Fenêtre d'esquive** : 0,55 − 10 / 70 = **0,41 s**.
- **Sprint** : 26 × 0,55 = 14,3 studs, supérieur à I. Le sprint doit être désactivé dans l'arène.

## 6. Rythme

- **Délai minimum entre compétences** : 3,0 s.
- **Vulnérabilité** après chaque compétence : 1,0 s, au sol. Un boss volant est vulnérable à l'atterrissage, à définir.
- **Cycle type** : 0,55 + 0,35 + 0,9 + 1,0 ≈ 2,8 s, arrondi à 3,0 s.
- Le M1 reste non esquivable et soumis à la section 7.4.

## 7. Points à trancher

1. **Sprint désactivé** dans l'arène (commun à tous les boss).
2. **Corps** : `#603E54` proposé au lieu de `#342632`, pour respecter le plancher de valeur HSV.
3. **Vulnérabilité d'un boss volant** : au sol seulement, ou aussi pendant le vol ? Question ouverte.
4. **Piqué de schiste** : reprise détournée du Poing de schiste, puisque la Matriarche ne peut pas frapper au poing.
5. **Sol** : Rock avec patches Grass, d'après `ContinentData.lua`. À vérifier en Studio.
