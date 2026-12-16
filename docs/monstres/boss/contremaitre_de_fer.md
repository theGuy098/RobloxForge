# Fiche boss : Contremaître de Fer (`contremaitre_de_fer`)

**À VALIDER par le créateur avant implémentation.** Fiche de conception, aucun code.

Zone : Fosses du Col (`zone_col_noir`, niveaux 80 à 109), sol **Rock** avec patches **Grass** (`ContinentData.lua`). Boss de niveau **129**. Golem (silhouette `golem`), hauteur **12,5 studs**. Stats du Bestiaire : healthFactor 1,5, damageFactor 2,2, xpFactor 20.

## Constantes utilisées

- Marche : 16 studs/s. Sprint (Ctrl) : 26 studs/s, voir section 7. Pendant un coup : 10. Garde : 9.
- Esquive : 70 studs/s pendant 0,2 s, soit **14 studs** (plafond 16). Roulade : 13,7 studs. Invulnérable 0,3 s, recharge 1,2 s.
- I = rayon inscrit de la zone. Règle de marche : I / 16 > d + 0,06 s. Règle d'esquive : I < 13 studs. Surface simultanée : 70 % de l'arène au plus.
- Arène proposée : **rayon 22 studs** (1 521 studs²).

## 1. Apparence et palette

Contremaître de mine en armure de plaques, marteau-pilon dans une main, cheminées de vapeur sur le dos, fissures de braise sur le torse. Silhouette massive, reconnaissable à son marteau.

| Rôle | Hex | RGB | Part visible | Contraste sur Rock (lum. 0,59) |
|---|---|---|---|---|
| Corps (acier gris, original) | `#5C5E66` | 92, 94, 102 | ~60 % | 0,37, écart relatif 38 % : passe, mais gris sur gris |
| Secondaire (rouille) | `#8C5C38` | 140, 92, 56 | ~30 % | 0,39, écart 34 % : passe |
| Accent (braise, cheminées) | `#FF9628` | 255, 150, 40 | ~10 % | Accent émissif, lisible par la teinte |

**Option proposée :** acier plus sombre `#464A56` (70, 74, 86), lum. 0,29, écart 51 %, valeur HSV 0,34. Il évite le gris sur gris de la roche. Le choix reste au créateur : la palette d'origine passe le contrôle chiffré.

Sur les patches Grass (lum. 0,67), le corps d'origine garde un écart de 45 %.

## 2. Attaques de base

- **M1 « Coup de marteau »** : portée allonge, 13 studs. Deux coups de marteau en arc. Préparation 0,35 s. Non esquivable.
- **Charge** : marqueur rectangle 18 × 12 studs. Préparation 0,55 s. Esquive latérale.
- **Cône** : 90°, portée 12 studs, préparation 0,55 s. Esquive latérale.

## 3. Attaque personnalisée : reprise de « Golem de schiste »

- **Monstre le plus fort de la zone** : Golem de schiste (`golem_de_schiste`), healthFactor 1,8 × damageFactor 1,0 = **1,80**. Écart net avec le Bouquetin ferreux (1,32).
- **Source** : le Golem de schiste a des attaques personnalisées dans `docs/monstres/attaques_personnalisees.md`, section 4.1 (niveaux 100 et plus, le boss est au niveau 129). Les attaques sont « Piétinement fendu » (1 des 2) et « Poing de schiste » (2 des 2). Le Contremaître reprend la première.
- **Nom** : « Piétinement fendu ».
- **Forme d'origine** : rectangle de 10 × 6 studs, préparation 0,9 s, ralentissement ×0,6 pendant 2 s.
- **Adaptation** : la largeur de 6 studs ne passe pas la règle de marche (I = 3 ; il faut I > 16 × 0,55 + 0,06 = 8,86). La bande passe à **20 × 8 studs**, soit I = 10, élargie par la règle.
- **Préparation** : 0,55 s (fixée par la durée de marqueur, au lieu de 0,9 s).
- **Impact** : à t0 + 0,55 s, les deux pieds frappent le sol.
- **Récupération** : 0,9 s.
- **Effet** : dégâts et ralentissement ×0,6 pendant 2 s, comme l'original.
- **VFX** : poussière de pierre et fissures.
- **Son** : pas lourds, puis fracas de roche.

## 4. Compétences

Règles communes : pose à t0, signal sonore à t0, marqueur de 0,55 s, impact à la fin du remplissage.

### 4.1 « Marteau-pilon » (deux vagues)

- **Forme** : vague 1, disque de rayon I = 10 studs, centré sur le joueur à t0. Vague 2, disque identique, centré à 14 studs de P1, du côté du centre de l'arène.
- **Piège** : esquive vers le centre dans un cône d'environ ±42° : atterrissage dans la vague 2.
- **Durée** : 0,55 s. Impact vague 1 à t0 + 0,55 s, vague 2 à t0 + 0,90 s (décalage 0,35 s).
- **Animation** : préparation, le boss lève le marteau au-dessus de la tête. Impact 1, le marteau s'abat. Impact 2, second coup, du bras libre. Récupération 0,9 s.
- **VFX** : étincelles au point d'impact, onde de poussière.
- **Son** : marteau qui tombe, enclume, deuxième claquement.

### 4.2 « Fissures » (croix centrée sur le boss)

- **Forme** : croix centrée sur le boss. Bras de 20 studs de large, 9 studs de long de chaque côté. I = 10. Une vague.
- **Durée** : 0,55 s. Impact à t0 + 0,55 s.
- **Animation** : préparation, des fissures de braise apparaissent sur le sol en croix. Impact, le sol s'ouvre sur les bras. Récupération 0,9 s.
- **VFX** : fissures lumineuses qui dessinent la croix pendant le marqueur.
- **Son** : craquement de roche qui monte, puis rupture.

### 4.3 « Coulée de vapeur » (bande)

- **Forme** : bande de 20 × 17 studs, des cheminées du dos vers le joueur. Direction figée à t0. I = 10.
- **Durée** : 0,55 s. Impact à t0 + 0,55 s.
- **Animation** : préparation, le boss se tourne vers le joueur, cheminées ouvertes. Impact, jet de vapeur dans l'axe de la bande. Récupération 0,9 s.
- **VFX** : vapeur et braise le long de la bande.
- **Son** : sifflement de vapeur, puis souffle.

## 5. Vérification chiffrée

Formes : disque deux vagues, croix, bande, bande de la reprise. Anneau et cône exclus.

| Compétence | I (studs) | d (s) | I / 16 (s) | Marge sur d (s) | Règle I < 13 | Surface (studs²) | Part de l'arène |
|---|---|---|---|---|---|---|---|
| 4.1 Marteau (pire cas, deux vagues) | 10 | 0,55 | 0,625 | +0,075 ✓ | ✓ | 569 | 37 % ✓ |
| 4.2 Fissures (croix) | 10 | 0,55 | 0,625 | +0,075 ✓ | ✓ | 320 | 21 % ✓ |
| 4.3 Vapeur (bande) | 10 | 0,55 | 0,625 | +0,075 ✓ | ✓ | 340 | 22 % ✓ |
| 3 Piétinement (reprise) | 10 | 0,55 | 0,625 | +0,075 ✓ | ✓ | 160 | 11 % ✓ |

**Conclusions**

- Dash : I + 1 = 11 studs, sous le plafond de 14.
- **Fenêtre d'esquive** : 0,55 − 10 / 70 = **0,41 s**.
- **Sprint** : 26 × 0,55 = 14,3 studs, supérieur à I. Le sprint doit être désactivé dans l'arène.

## 6. Rythme

- **Délai minimum entre compétences** : 3,0 s.
- **Vulnérabilité** après chaque compétence : 1,0 s.
- **Cycle type** : 0,55 + 0,35 + 0,9 + 1,0 ≈ 2,8 s, arrondi à 3,0 s.
- Le M1 reste non esquivable et soumis à la section 7.4.
- Ce boss est le plus rapide de la série : il tient le délai le plus court.

## 7. Points à trancher

1. **Sprint désactivé** dans l'arène (commun à tous les boss).
2. **Acier** : garder `#5C5E66` (passe le contrôle chiffré) ou passer à `#464A56` (écart plus net).
3. **Piétinement élargi** : 20 studs au lieu de 6, imposé par la règle de marche.
4. **Sol** : Rock avec patches Grass, d'après `ContinentData.lua`. À vérifier en Studio.
