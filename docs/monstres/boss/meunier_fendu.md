# Fiche boss : Meunier Fendu (`meunier_fendu`)

**À VALIDER par le créateur avant implémentation.** Fiche de conception, aucun code.

Zone : Sillons de sel (`zone_champs_de_sel`, niveaux 21 à 50), sol **Grass** avec patches **Sand** (`ContinentData.lua`). Boss de niveau **70**. Golem (silhouette `golem`), hauteur **11 studs**. Stats du Bestiaire : healthFactor 1,5, damageFactor 2,2, xpFactor 20.

## Constantes utilisées

- Marche : 16 studs/s. Sprint (Ctrl) : 26 studs/s, voir section 7. Pendant un coup : 10. Garde : 9.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (plafond 16). Roulade : 13,7 studs. Invulnérable 0,3 s, recharge 1,2 s.
- I = rayon inscrit de la zone. Règle de marche : I / 16 > d + 0,06 s. Règle d'esquive : I < 13 studs. Surface simultanée : 70 % de l'arène au plus.
- Arène proposée : **rayon 20 studs** (1 257 studs²).

## 1. Apparence et palette

Colosse de bois et de pierre : ailes de moulin sur les bras, fissures lumineuses sur le torse, grand chapeau de meunier. Silhouette reconnaissable par ses quatre ailes.

| Rôle | Hex | RGB | Part visible | Contraste sur Grass (lum. 0,67) |
|---|---|---|---|---|
| Corps (brun meunier, **proposition**) | `#604632` | 96, 70, 50 | ~60 % | 0,29, écart relatif 57 % : fort |
| Secondaire (pierre de meule) | `#B0A084` | 176, 160, 132 | ~30 % | 0,63, écart 6 % : **trop faible**, d'où l'inversion |
| Accent (fissures, voiles) | `#EEA034` | 238, 160, 52 | ~10 % | Accent émissif, lisible par la teinte |

**Changement proposé :** le Bestiaire place le beige en corps et le brun en secondaire. Sur l'herbe, le beige se fond dans le sol (écart 6 %). L'inversion donne un corps brun (écart 57 %) et un beige pour les parties claires (meule, chapeau).

Sur les patches Sand (lum. 0,85), le corps brun garde un écart de 66 %.

## 2. Attaques de base

- **M1 « Coup de voile »** : portée allonge, 13 studs. Deux coups d'aile de moulin en arc. Préparation 0,35 s. Non esquivable.
- **Charge** : marqueur rectangle 20 × 11 studs. Préparation = durée du marqueur, 0,65 s. Esquive latérale.
- **Cône** : 90°, portée 13 studs, préparation 0,65 s. Esquive latérale.

## 3. Attaque personnalisée : reprise de « Loup des sillons »

- **Monstre le plus fort de la zone** : Loup des sillons (`loup_gris`), healthFactor 1,0 × damageFactor 1,2 = **1,20**. Pas d'égalité.
- **Source** : niveau inférieur à 100, donc pas d'attaque personnalisée. La reprise est une proposition, fondée sur le bond, la crinière et la queue du loup.
- **Nom** : « Bond de farine ».
- **Forme** : disque de rayon I = 11,5 studs, centré sur le joueur à t0. Une seule vague.
- **Adaptation** : le loup mesure 3,4 studs. La zone de réception fait 23 studs de diamètre, imposée par la règle de marche, soit environ 7 fois la taille du loup.
- **Préparation** : 0,65 s. Le meunier s'accroupit, ailes repliées.
- **Impact** : à t0 + 0,65 s, il retombe sur la zone dans un nuage de farine.
- **Récupération** : 0,9 s.
- **VFX** : nuage de grains clairs qui se disperse.
- **Son** : souffle, puis impact sourd.

## 4. Compétences

Règles communes : pose à t0, signal sonore à t0, marqueur de 0,65 s, impact à la fin du remplissage.

### 4.1 « Pales du moulin » (croix centrée sur le boss)

- **Forme** : deux bandes croisées sur le boss. Bras de 23 studs de large, 12 studs de long de chaque côté. I = 11,5. Une vague.
- **Durée** : 0,65 s. Impact à t0 + 0,65 s.
- **Animation** : préparation, le meunier déploie les bras en croix, comme des ailes. Impact, il frappe les quatre bras au sol. Récupération 0,9 s.
- **VFX** : quatre gerbes de sel, une par bras.
- **Son** : sifflement de pales, puis impact.

### 4.2 « Trémie » (bande)

- **Forme** : bande de 23 × 16 studs, du ventre du boss (trémie) vers le joueur. Direction figée à t0. I = 11,5.
- **Durée** : 0,65 s. Impact à t0 + 0,65 s.
- **Animation** : préparation, il se penche en arrière et ouvre sa trémie. Impact, il déverse un flot de grains le long de la bande. Récupération 0,9 s.
- **VFX** : grains blancs qui roulent sur la bande.
- **Son** : grondement de meule, puis déversement.

### 4.3 « Meule » (deux vagues)

- **Forme** : vague 1, disque de rayon I = 11,5 studs, centré sur le joueur à t0. Vague 2, disque identique, centré à 14 studs de P1, du côté du centre de l'arène.
- **Piège** : esquive vers le centre dans un cône d'environ ±48° : atterrissage dans la vague 2.
- **Durée** : 0,65 s. Impact vague 1 à t0 + 0,65 s, vague 2 à t0 + 1,00 s (décalage 0,35 s).
- **Animation** : préparation, le meunier tourne lentement sur lui-même (la meule). Impact 1, frappe au sol en tournant. Impact 2, frappe de l'autre aile. Récupération 0,9 s.
- **VFX** : anneau de farine à chaque impact.
- **Son** : meule qui grince, puis deux claquements.

## 5. Vérification chiffrée

Formes : croix, bande, disque deux vagues. Anneau et cône exclus (voir la fiche du Vieux Crabe-Roi, section 5, pour la raison).

| Compétence | I (studs) | d (s) | I / 16 (s) | Marge sur d (s) | Règle I < 13 | Surface (studs²) | Part de l'arène |
|---|---|---|---|---|---|---|---|
| 4.1 Pales (croix) | 11,5 | 0,65 | 0,72 | +0,07 ✓ | ✓ | 575 | 46 % ✓ |
| 4.2 Trémie (bande) | 11,5 | 0,65 | 0,72 | +0,07 ✓ | ✓ | 368 | 29 % ✓ |
| 4.3 Meule (pire cas, deux vagues) | 11,5 | 0,65 | 0,72 | +0,07 ✓ | ✓ | 716 | 57 % ✓ |
| 2 Bond de farine (reprise) | 11,5 | 0,65 | 0,72 | +0,07 ✓ | ✓ | 416 | 33 % ✓ |

**Conclusions**

- Marge de marche : +0,07 s. Dash : I + 1 = 12,5 studs, sous le plafond de 14.
- **Fenêtre d'esquive** : 0,65 − 11,5 / 70 = **0,49 s**.
- **Sprint** : 26 × 0,65 = 16,9 studs, supérieur à I. Le sprint doit être désactivé dans l'arène.

## 6. Rythme

- **Délai minimum entre compétences** : 3,5 s.
- **Vulnérabilité** après chaque compétence : 1,4 s.
- **Cycle type** : 0,65 + 0,35 + 0,9 + 1,4 ≈ 3,3 s, arrondi à 3,5 s.
- Le M1 reste non esquivable et soumis à la section 7.4.

## 7. Points à trancher

1. **Sprint désactivé** dans l'arène (commun à tous les boss).
2. **Inversion beige / brun** : palette proposée (section 1).
3. **Bond de farine** : zone de 23 studs pour un loup de 3,4 studs. Le rapport de taille est perdu, c'est la règle qui le impose.
4. **Sol** : Grass, patches Sand, d'après `ContinentData.lua`. Contrastes à vérifier en Studio.
