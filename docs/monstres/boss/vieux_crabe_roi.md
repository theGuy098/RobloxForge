# Fiche boss : Vieux Crabe-Roi (`vieux_crabe_roi`)

**À VALIDER par le créateur avant implémentation.** Fiche de conception, aucun code.

Zone : Grèves de Mareval (`zone_rives`, niveaux 1 à 30), sol **Grass** avec plaques **LeafyGrass** (`ContinentData.lua`). Boss de niveau **50** (maximum de zone + 20). Crustacé (silhouette `carapace`), hauteur **8,5 studs**. Stats du Bestiaire : healthFactor 1,5, damageFactor 2,2, xpFactor 20.

## Constantes utilisées

- Marche : 16 studs/s (`MovementController`, WALK_SPEED). Sprint (Ctrl) : 26 studs/s, voir section 7. Pendant un coup : 10. Garde : 9.
- Esquive (`Balance.dodge`) : 70 studs/s pendant 0,2 s, soit **14 studs** (plafond `maxDistance` 16). Roulade : 13,7 studs. Invulnérable 0,3 s, recharge 1,2 s.
- I = rayon inscrit de la zone (disque : rayon ; bande ou croix : demi-largeur).
- Règle de marche : I / 16 > d + 0,06 s. Règle d'esquive : I < 13 studs. Surface simultanée : 70 % de l'arène au plus.
- Arène proposée : **rayon 20 studs** (1 257 studs²).

## 1. Apparence et palette

Crabe trapu et bombé, carapace rouge brique, deux grandes pinces levées, couronne d'épines sur le dos, coquillages incrustés, antennes. Silhouette lisible de loin grâce aux pinces.

| Rôle | Hex | RGB | Part visible | Contraste sur le sol Grass (lum. 0,67) |
|---|---|---|---|---|
| Corps (carapace) | `#92342C` | 146, 52, 44 | ~60 % | 0,28, écart relatif 58 % : fort |
| Secondaire (pinces, épines) | `#D6A05C` | 214, 160, 92 | ~30 % | luminance proche (0,65), mais teinte sable opposée au vert : passe par la teinte. Liseré sombre obligatoire |
| Détail (couronne, coquillages) | `#E6BE46` | 230, 190, 70 | ~7 % | Accent doré, lisible par la teinte |
| Articulations, yeux (proposition) | `#3C2420` | 60, 36, 32 | ~3 % | Écart 76 % |

Palette d'origine conservée : elle est déjà lisible sur l'herbe, rouge sur vert étant un contraste de couleurs complémentaires. Le sol de la zone a aussi des plaques LeafyGrass (0,60) : le corps y garde un écart de 53 %.

**Point à trancher :** le marqueur de zone est rouge par convention (document 03, section 8). Un corps rouge brique et un marqueur rouge se ressemblent. Proposition : marqueurs du boss en rouge-orangé vif `#E0452A` avec bord clair, ou corps brun-rouge `#782C24` (120, 44, 36).

## 2. Attaques de base

- **M1 « Coup de pince »** : portée allonge, 12 studs, arc devant le boss. Deux coups alternés, gauche puis droite. Préparation 0,35 s. Non esquivable (règle M1, document PNJ et monstres, section 7.1). Interrompu par un combo (section 7.4).
- **Charge** : marqueur rectangle 18 × 9 studs devant le boss. Préparation = durée du marqueur (0,70 s). Charge en ligne droite, glissade de 0,8 s vulnérable à l'arrêt. Esquive latérale.
- **Cône** : 100°, portée 12 studs, préparation 0,70 s. Balayage des deux pinces. Esquive latérale.

Charge et cône de base suivent les sections 8 et 9 du document, pas les règles de zone de boss. Leur esquive reste latérale.

## 3. Attaque personnalisée : reprise de « Naufragé errant »

- **Monstre le plus fort de la zone** : Naufragé errant, healthFactor 1,1 × damageFactor 1,0 = **1,10**.
- **Égalité** : la Lamproie des marées donne aussi 1,0 × 1,1 = 1,10. Départage proposé par le healthFactor (1,1 contre 1,0), à valider.
- **Source** : le Naufragé n'a pas d'attaque personnalisée (niveau inférieur à 100, voir `docs/monstres/attaques_personnalisees.md`). La reprise est donc une proposition, fondée sur son trait distinctif, le crochet (`crochet`) et ses haillons.
- **Nom** : « Fauchage au crochet ».
- **Forme** : bande de 25 × 12 studs devant le boss (I = 12,5).
- **Adaptation à la taille** : le crochet du Naufragé fait environ 6 studs de large. La règle de marche impose I ≥ 16 × 0,70 + 0,06 soit 11,3 studs, donc une largeur d'au moins 22,6 studs. La zone est donc quatre fois plus large que le crochet. C'est la pince du crabe, relevée en crochet, qui porte le coup.
- **Préparation** : 0,70 s, la pince se relève derrière la tête.
- **Impact** : la pince s'abat en arc dans l'axe de la bande, à t0 + 0,70 s.
- **Récupération** : 0,8 s.
- **VFX** : sable soulevé en éventail, couleur secondaire.
- **Son** : claquement métallique sec, puis frottement.

## 4. Compétences

Règles communes : la pose a lieu à t0, signal sonore à t0. Le marqueur se remplit du bord vers le centre pendant d = 0,70 s. L'impact a lieu à la fin du remplissage, même horodatage serveur.

### 4.1 « Claquement de pinces » (deux vagues)

- **Forme** : vague 1, disque de rayon I = 12,5 studs (diamètre 25), centré sur le joueur à t0 (point P1). Vague 2, disque identique, centré à 14 studs de P1, du côté du centre de l'arène.
- **Piège** : une esquive vers le centre de l'arène, dans un cône d'environ ±53° autour de cette direction, atterrit dans la vague 2. Hors de ce cône, le joueur sort des deux vagues.
- **Durée** : 0,70 s pour les deux marqueurs, affichés dès t0. Impact vague 1 à t0 + 0,70 s. Impact vague 2 à t0 + 1,05 s (décalage 0,35 s).
- **Animation** : préparation (0,70 s), le crabe se cabre sur ses pattes arrière, pinces ouvertes au-dessus de la tête. Impact 1 : les deux pinces frappent le sol. Impact 2 : la pince droite seule frappe, plus bas. Récupération 0,9 s, carapace enfoncée dans le sol, vulnérable.
- **VFX** : anneau de sable à chaque impact. Marqueur en disque vide qui se remplit, couleur selon le point 1 de la palette. Éclats de coquillage.
- **Son** : claquement sec à la pose, craquement de carapace à l'impact 1, claquement plus aigu à l'impact 2.

### 4.2 « Balayage de carapace » (bande)

- **Forme** : bande de 25 × 17 studs, du bord du corps jusqu'à 20 studs (bord d'arène), dans l'axe boss vers joueur. Direction figée à t0. I = 12,5.
- **Durée** : 0,70 s. Impact à t0 + 0,70 s.
- **Animation** : préparation, le crabe pivote de biais et rentre les pinces (recul de 1 stud). Impact, la carapace pivote et balaie dans l'axe de la bande. Récupération 0,8 s.
- **VFX** : traînée de sable en stries le long de la bande.
- **Son** : grincement de carapace, puis choc sourd.

### 4.3 « Croix de couronne » (croix centrée sur le boss)

- **Forme** : deux bandes croisées sur le centre du boss. Bras de 25 studs de large, 12 studs de long de chaque côté. I = 12,5. Une seule vague.
- **Durée** : 0,70 s. Impact à t0 + 0,70 s.
- **Animation** : préparation, le crabe se cabre et déploie ses épines. Impact, les épines s'abattent en croix sur quatre directions. Récupération 0,9 s.
- **VFX** : quatre gerbes de sable, une par bras.
- **Son** : bruissement d'épines, puis quatre impacts courts.

## 5. Vérification chiffrée

Formes retenues : disque, bande, croix. **Anneau exclu** : sa largeur doit dépasser 2 × I, soit environ 25 studs, et il dépasse vite 70 % d'une arène de rayon 20. **Cône exclu** pour les zones de boss : le sommet se quitte à pied en quelques dixièmes de seconde.

| Compétence | I (studs) | d (s) | I / 16 (s) | Marge sur d (s) | Règle I < 13 | Surface (studs²) | Part de l'arène |
|---|---|---|---|---|---|---|---|
| 4.1 Claquement (pire cas, deux vagues) | 12,5 | 0,70 | 0,78 | +0,08 ✓ | ✓ | 822 | 65 % ✓ |
| 4.2 Balayage (bande) | 12,5 | 0,70 | 0,78 | +0,08 ✓ | ✓ | 425 | 34 % ✓ |
| 4.3 Croix | 12,5 | 0,70 | 0,78 | +0,08 ✓ | ✓ | 575 | 46 % ✓ |
| 2 Fauchage (reprise) | 12,5 | 0,70 | 0,78 | +0,08 ✓ | ✓ | 300 | 24 % ✓ |

Surface 4.1 : union de deux disques de rayon 12,5 dont les centres sont séparés de 14 studs (cas où le joueur a dashé vers le centre) : 2 × 490,9 − 160 = 822.

**Conclusions**

- **Le 0,9 s demandé pour la première zone n'est pas réalisable** avec un dash de 14 studs. Il faudrait I > 14,4 et I < 13. Le maximum réaliste est 0,75 s. **0,70 s est retenu.**
- **Fenêtre d'esquive** : de t0 à t0 + d − I / 70 = 0,70 − 0,18 = **0,52 s**.
- **Sprint** : 26 × 0,70 = 18,2 studs, supérieur à I = 12,5. Le sprint sort de toutes les zones ; il doit être désactivé dans l'arène (point 1).
- Les valeurs de dash supposent une vitesse constante sur 0,2 s. À mesurer en Studio.

## 6. Rythme

- **Délai minimum entre deux compétences** : 4,0 s, avec tirage aléatoire sans répétition immédiate.
- **Fenêtre de vulnérabilité** après chaque compétence : 1,5 s (dégâts reçus × 1,5, proposition).
- **Cycle type** : préparation 0,70 + décalage 0,35 + récupération 0,9 + vulnérabilité 1,5, soit environ 3,5 s, arrondi à 4,0 s.
- Les M1 non esquivables restent soumis à l'interruption par combo (section 7.4). La résistance aux contrôles reste à décider (question ouverte).

## 7. Points à trancher

1. **Sprint désactivé dans l'arène du boss.** Sans cela, aucune zone ne tient.
2. **Couleur du marqueur** face au corps rouge (section 1).
3. **Égalité Naufragé / Lamproie** : départage par healthFactor proposé.
4. **Fauchage élargi** à 25 studs contre 6 studs pour le crochet d'origine.
5. **0,70 s au lieu de 0,90 s** pour la première zone. Si le dash atteint le plafond de 16 studs, la limite monte à environ 0,85 s.
6. **Sol** : Grass avec plaques LeafyGrass, d'après `ContinentData.lua`. Contrastes calculés sur la formule de luminance du catalogue. À vérifier en Studio.
