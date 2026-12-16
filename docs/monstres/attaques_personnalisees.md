# Attaques personnalisées des monstres de haut niveau

**Proposition à valider.** Aucune donnée ni code n'est écrit à ce stade. Les valeurs sont des points de départ, à régler dans les modules d'équilibrage.

Source : `src/shared/data/Bestiary.lua` (zones, niveaux, espèces, palettes RGB) et `C:\Users\Utilisateur\.claude\uploads\7799e0db-018e-49a2-856e-c04b070f7408\4915aea4-04_pnj_monstres_animations.md`, sections 5.3, 7.4, 10, 11.3 et 15.

---

## 1. Seuil de niveau

**Proposition : niveau 100.**

Pourquoi 100 :
- C'est le premier palier de progression : 61 h pour l'atteindre (question 10, tranchée).
- Les Fosses du Col (niveaux 80 à 109) sont la première zone qui dépasse 100, et les Dunes de verre commencent à 105. Avant 100, les monstres n'ont que M1, charge et cône.
- La question 23 envisage un éveil de 100 à 120 : un seuil à 100 le prépare sans le décider.

Le seuil s'applique **au niveau du monstre, pas à la zone**. Dans les Fosses du Col, une espèce de niveau 80 à 99 n'a que M1, charge et cône ; à partir de 100, elle reçoit ses attaques personnalisées.

Bilan : 30 espèces sur 54 sont au-dessus du seuil (5 zones), 24 sont sous le seuil.

---

## 2. Conventions

- **Morphotype** : proposé d'après `silhouette` et `features` du Bestiary. À confirmer par l'inventaire (section 2 du document).
- **Préparation** : égale à la durée d'affichage du marqueur, jamais moins de 0,5 s (section 11.3, point 1).
- **Esquive** : toute attaque avec zone utilise le marqueur rouge au sol et respecte les points 1 à 3 de la section 11.3 : marqueur d'au moins 0,5 s, zone impossible à quitter en marchant, issue atteignable en un dash (vérifié par le serveur à la pose).
- **Dégâts** : aucun chiffre ici. Ils découlent du `damageFactor` de l'espèce et des modules d'équilibrage.
- **Effets** : étourdissement, gel, ralentissement ×0,6 et brûlure, aux valeurs de la question 43.
- **Palette** : triplet corps / secondaire / détail, copié du Bestiary (RGB).
- **Briques** : noms décrits dans les sections 6.2 et 7.3 (frappe, morsure, battement d'ailes, onde latérale, écrasement, trépied, etc.).

---

## 3. Espèces sous le seuil (24)

Elles gardent M1, charge et cône seulement.

- **Grèves de Mareval (1 à 30)** : Gélatin, Crabe de roche, Mouette charognarde, Rat des cales, Lamproie des marées, Naufragé errant.
- **Sillons de sel (21 à 50)** : Épouvantail cendré, Loup des sillons, Héron de sel, Saunier creux, Croûte vive, Mulot meunier.
- **Futaies grises (40 à 69)** : Sanglier cuirassé, Araignée de bruine, Cerf-spectre, Souche marcheuse, Chouette grise, Spore errante.
- **Tourbières noires (60 à 89)** : Crapaud de tourbe, Noyé, Feu-follet, Sangsue géante, Libellule des vases, Tortue de fange.

---

## 4. Espèces au-dessus du seuil (30 espèces, 36 attaques)

Chaque attaque est active à partir du niveau 100 de l'espèce.

### 4.1 Fosses du Col (80 à 109)

**Gobelin mineur** (bipède humanoïde, 3,8 studs)
- **Éboulis** (1 attaque)
  - Zone : cercle de 6 studs de diamètre, centré à 7 studs devant le gobelin.
  - Préparation : 0,8 s.
  - Effet : dégâts de zone et recul de 3 studs.
  - Briques : frappe verticale d'arme tenue (pioche), buste qui plonge.
  - Palette : corps 112/146/70, secondaire 102/76/52, détail 250/200/60.
  - Esquive : marqueur de 0,8 s, sortie par dash.

**Golem de schiste** (massif, 6,4 studs)
- **Piétinement fendu** (1 des 2)
  - Zone : rectangle de 10 × 6 studs devant le golem.
  - Préparation : 0,9 s.
  - Effet : dégâts et ralentissement ×0,6 pendant 2 s.
  - Briques : pas lourds, poussière au sol.
  - Palette : corps 84/90/102, secondaire 56/60/70, détail 120/180/240 (cristal).
  - Esquive : sortie latérale par dash, la zone est une bande.
- **Poing de schiste** (2 des 2)
  - Zone : cercle de 7 studs de diamètre, à 6 studs devant.
  - Préparation : 1,0 s.
  - Effet : dégâts et étourdissement de 0,5 s.
  - Briques : poing levé puis abattu.
  - Palette : identique au piétinement.
  - Esquive : marqueur de 1,0 s, sortie par dash.

**Chauve-souris de fosse** (volant, 3,0 studs)
- **Piqué en rafale** (1 attaque)
  - Zone : ligne de 12 × 3 studs vers le joueur.
  - Préparation : 0,6 s.
  - Effet : dégâts et recul vertical de 2 studs.
  - Briques : battements rapides, puis piqué.
  - Palette : corps 66/52/60, secondaire 130/86/90, détail 240/80/60 (crocs).
  - Esquive : sortie latérale par dash.

**Scolopendre de veine** (serpentiforme à pattes, 2,6 studs)
- **Fouet de segments** (1 attaque)
  - Zone : cône de 90°, portée 8 studs.
  - Préparation : 0,6 s.
  - Effet : dégâts et ralentissement ×0,6 pendant 1,5 s.
  - Briques : onde latérale partant de la tête, pattes qui claquent.
  - Palette : corps 128/66/44, secondaire 220/160/70, détail 40/30/28.
  - Esquive : sortie du cône par dash.

**Bouquetin ferreux** (quadrupède, 4,2 studs)
- **Fauchage de cornes** (1 attaque)
  - Zone : cône de 100°, portée 6 studs.
  - Préparation : 0,7 s.
  - Effet : dégâts et recul de 4 studs.
  - Briques : coup de tête de quadrupède, tête basse puis relevée.
  - Palette : corps 122/108/96, secondaire 78/82/90, détail 210/200/180 (cornes).
  - Esquive : sortie du cône par dash.

**Cloporte de minerai** (crustacé, 2,6 studs)
- **Roulade** (1 attaque)
  - Zone : anneau de 6 studs de diamètre, centre sûr.
  - Préparation : 0,9 s.
  - Effet : dégâts sur le bord de l'anneau.
  - Briques : enroulement en boule, puis déroulé.
  - Palette : corps 70/76/86, secondaire 150/110/80, détail 230/140/60.
  - Esquive : se placer au centre de l'anneau par dash.

### 4.2 Dunes de verre (105 à 134)

**Scorpion de verre** (octopode, 3,2 studs)
- **Dard de verre** (1 des 2)
  - Zone : ligne de 8 × 1,5 studs devant.
  - Préparation : 0,7 s.
  - Effet : dégâts et ralentissement ×0,6 pendant 1,5 s.
  - Briques : dard frappant vers le bas depuis la queue levée.
  - Palette : corps 120/196/190, secondaire 210/240/232, détail 240/120/60.
  - Esquive : sortie latérale par dash.
- **Vague de sable** (2 des 2)
  - Zone : cercle de 9 studs de diamètre, à 5 studs devant.
  - Préparation : 0,9 s.
  - Effet : dégâts et recul de 3 studs.
  - Briques : pattes avant frappant le sol en alternance.
  - Palette : identique au dard.
  - Esquive : sortie par dash.

**Momie de sel** (bipède humanoïde, 5,6 studs)
- **Nuée de sel** (1 attaque)
  - Zone : cercle de 8 studs de diamètre, à 4 studs devant.
  - Préparation : 1,0 s.
  - Effet : dégâts et ralentissement ×0,6 pendant 2 s.
  - Briques : bras en avant, paumes qui soufflent.
  - Palette : corps 216/204/176, secondaire 168/148/112, détail 90/200/220 (bandelettes).
  - Esquive : marqueur de 1,0 s, sortie par dash.

**Ver des dunes** (serpentiforme, 5,2 studs)
- **Émergence** (1 des 2)
  - Zone : cercle de 6 studs de diamètre, à 8 studs devant.
  - Préparation : 1,0 s.
  - Effet : dégâts et étourdissement de 0,5 s.
  - Briques : tête qui jaillit verticalement, puis retombe.
  - Palette : corps 190/142/90, secondaire 232/200/142, détail 120/50/40.
  - Esquive : sortie par dash.
- **Frappe en ligne** (2 des 2)
  - Zone : rectangle de 14 × 3 studs devant.
  - Préparation : 0,8 s.
  - Effet : dégâts.
  - Briques : enroulement de la partie arrière, puis tête qui fouette en ligne.
  - Palette : identique à l'émergence.
  - Esquive : sortie latérale par dash.

**Chacal vitreux** (quadrupède, 3,4 studs)
- **Cri vitreux** (1 attaque)
  - Zone : anneau de 8 studs de diamètre, centré sur le chacal, centre sûr.
  - Préparation : 0,8 s.
  - Effet : dégâts et ralentissement ×0,6 pendant 1,5 s.
  - Briques : tête levée, mâchoire ouverte, cri sans charge.
  - Palette : corps 204/156/92, secondaire 70/56/52, détail 110/220/230 (cristaux).
  - Esquive : se placer au centre de l'anneau par dash.

**Vautour des ruines** (volant, 4,2 studs)
- **Ombre de charognard** (1 attaque)
  - Zone : cercle de 7 studs, centré sur la position du joueur au moment de la pose.
  - Préparation : 0,9 s.
  - Effet : dégâts.
  - Briques : piqué à la verticale, ailes repliées.
  - Palette : corps 92/66/52, secondaire 214/170/150, détail 228/190/70.
  - Esquive : sortie par dash.

**Mirage** (flottant, 5,0 studs)
- **Anneaux miroirs** (1 attaque, deux vagues)
  - Vague 1 : cercle de 6 studs, centré sur le joueur, impact à 0,6 s.
  - Vague 2 : anneau extérieur de 10 studs, impact à 0,95 s.
  - Effet : dégâts à chaque vague.
  - Briques : ondulation verticale, orbe lancé de la main.
  - Palette : corps 236/184/110, secondaire 250/226/170, détail 110/230/240.
  - Esquive : sortir du cercle de 10 studs après la première vague, sans partir trop tôt.

### 4.3 Couronne blanche : Crêtes gelées (130 à 159)

**Loup blanc** (quadrupède, 3,8 studs)
- **Morsure de givre** (1 attaque)
  - Zone : cône de 100°, portée 7 studs.
  - Préparation : 0,6 s.
  - Effet : dégâts et ralentissement ×0,6 pendant 1,5 s.
  - Briques : morsure, cou projeté vers l'avant, pattes avant fléchies.
  - Palette : corps 232/238/244, secondaire 168/188/208, détail 80/180/240.
  - Esquive : sortie du cône par dash.

**Yéti de crête** (massif, 7,0 studs)
- **Frappe de givre** (1 des 2)
  - Zone : cercle de 8 studs de diamètre, à 5 studs devant.
  - Préparation : 1,0 s.
  - Effet : dégâts et étourdissement de 0,5 s.
  - Briques : poing abattu.
  - Palette : corps 222/228/232, secondaire 120/142/166, détail 70/150/220.
  - Esquive : sortie par dash.
- **Cri de crête** (2 des 2)
  - Zone : anneau de 12 studs de diamètre, centré sur le yéti, centre sûr.
  - Préparation : 1,1 s.
  - Effet : dégâts et ralentissement ×0,6 pendant 2 s.
  - Briques : bras levés, poitrine gonflée, puis frappe au sol.
  - Palette : identique à la frappe.
  - Esquive : se placer au centre de l'anneau par dash.

**Revenant gelé** (bipède humanoïde, 5,6 studs)
- **Taille oblique** (1 attaque)
  - Zone : bande de 8 × 3 studs en diagonale devant.
  - Préparation : 0,7 s.
  - Effet : dégâts.
  - Briques : taille en diagonale à l'épée.
  - Palette : corps 146/184/204, secondaire 74/90/112, détail 180/240/255.
  - Esquive : sortie latérale par dash.

**Gelée de givre** (amorphe, 3,4 studs)
- **Projection de givre** (1 attaque)
  - Zone : cercle de 5 studs de diamètre, à 7 studs devant.
  - Préparation : 0,6 s.
  - Effet : dégâts et ralentissement pendant 1 s.
  - Briques : écrasement (hauteur ×0,7, largeur ×1,2), puis projection.
  - Palette : corps 150/208/236, secondaire 220/244/252, détail 40/80/130.
  - Esquive : sortie par dash.

**Harfang tranchant** (volant, 4,0 studs)
- **Rafale d'ailes** (1 attaque)
  - Zone : cône de 110°, portée 9 studs.
  - Préparation : 0,6 s.
  - Effet : dégâts.
  - Briques : rafale de battements rapides, corps incliné vers l'avant.
  - Palette : corps 240/242/244, secondaire 130/150/170, détail 250/196/40.
  - Esquive : sortie du cône par dash.

**Tique des neiges** (octopode, 2,8 studs)
- **Pique épineuse** (1 attaque)
  - Zone : cercle de 4 studs de diamètre, à 3 studs devant.
  - Préparation : 0,6 s.
  - Effet : dégâts et ralentissement pendant 1 s.
  - Briques : mandibules, pattes avant en crochet.
  - Palette : corps 176/196/214, secondaire 96/116/150, détail 200/60/70.
  - Esquive : sortie par dash.

### 4.4 Coulées de Brasillon (150 à 179)

**Salamandre** (quadrupède, 2,8 studs)
- **Souffle de braise** (1 attaque)
  - Zone : cône de 90°, portée 8 studs.
  - Préparation : 0,8 s.
  - Effet : dégâts et brûlure pendant 3 s.
  - Briques : tête relevée, gueule ouverte, cou tendu.
  - Palette : corps 208/82/36, secondaire 250/180/50, détail 40/26/24.
  - Esquive : sortie du cône par dash.

**Élémentaire de lave** (massif, 6,4 studs)
- **Éruption** (1 des 2)
  - Zone : cercle de 6 studs de diamètre, à 8 studs devant.
  - Préparation : 1,0 s.
  - Effet : dégâts et brûlure pendant 2 s.
  - Briques : poing frappant le sol, lave qui jaillit.
  - Palette : corps 52/42/42, secondaire 240/100/30, détail 255/200/60.
  - Esquive : sortie par dash.
- **Fissure ardente** (2 des 2)
  - Zone : ligne de 16 × 2,5 studs.
  - Préparation : 0,9 s.
  - Effet : dégâts.
  - Briques : poing frappant le sol, fissure qui se propage le long de la ligne.
  - Palette : identique à l'éruption.
  - Esquive : sortie latérale par dash.

**Forgeron calciné** (bipède humanoïde, 6,0 studs)
- **Coup de marteau** (1 attaque)
  - Zone : cercle de 6 studs de diamètre, à 5 studs devant.
  - Préparation : 1,0 s.
  - Effet : dégâts et recul de 2 studs.
  - Briques : marteau levé à deux mains, abattage.
  - Palette : corps 58/50/48, secondaire 120/76/50, détail 255/130/30.
  - Esquive : sortie par dash.

**Scarabée-braise** (hexapode, 2,8 studs)
- **Trois braises** (1 attaque)
  - Zone : trois cercles de 3 studs de diamètre, à 3, 6 et 9 studs devant le joueur.
  - Préparation : 0,7 s.
  - Effet : dégâts et brûlure pendant 1,5 s.
  - Briques : pose en trépied, corne levée.
  - Palette : corps 44/36/40, secondaire 232/92/28, détail 255/196/60.
  - Esquive : sortie latérale des trois cercles.

**Phalène de cendre** (volant, 3,6 studs)
- **Nuage de cendre** (1 attaque)
  - Zone : cercle de 8 studs, centré sur le joueur.
  - Préparation : 0,9 s.
  - Effet : dégâts et brûlure pendant 2 s.
  - Briques : battement lent, tourbillon de poussière.
  - Palette : corps 138/128/124, secondaire 232/128/50, détail 255/214/90.
  - Esquive : sortie par dash.

**Scorie bouillante** (amorphe, 3,6 studs)
- **Éclaboussure** (1 attaque)
  - Zone : cercle de 5 studs de diamètre, à 6 studs devant.
  - Préparation : 0,6 s.
  - Effet : dégâts et brûlure pendant 2 s.
  - Briques : écrasement, puis projection.
  - Palette : corps 82/40/34, secondaire 244/116/32, détail 255/220/90.
  - Esquive : sortie par dash.

### 4.5 Ruines de la Couronne (170 à 199)

**Sentinelle de pierre** (massif, 7,0 studs)
- **Estocade de lance** (1 des 2)
  - Zone : ligne de 14 × 2 studs devant.
  - Préparation : 1,0 s.
  - Effet : dégâts et recul de 3 studs.
  - Briques : lance tenue en avant, pivot du buste.
  - Palette : corps 178/172/156, secondaire 116/112/102, détail 240/200/90 (runes).
  - Esquive : sortie latérale par dash.
- **Dalle runique** (2 des 2)
  - Zone : cercle de 9 studs de diamètre, à 5 studs devant.
  - Préparation : 1,1 s.
  - Effet : dégâts et étourdissement de 0,5 s.
  - Briques : deux poings abattus au sol.
  - Palette : identique à l'estocade.
  - Esquive : sortie par dash.

**Ombre des archives** (flottant, 5,4 studs)
- **Pages du vide** (1 attaque)
  - Zone : cercle de 6 studs, centré sur le joueur.
  - Préparation : 0,8 s.
  - Effet : dégâts et ralentissement pendant 1,5 s.
  - Briques : ondulation verticale, tourbillon de pages.
  - Palette : corps 48/40/66, secondaire 92/76/120, détail 200/150/255.
  - Esquive : sortie par dash.

**Gargouille ébréchée** (volant, 4,4 studs)
- **Piqué de pierre** (1 attaque)
  - Zone : ligne de 10 × 3 studs.
  - Préparation : 0,7 s.
  - Effet : dégâts et recul de 2 studs.
  - Briques : ailes de membrane, piqué à la verticale.
  - Palette : corps 138/138/134, secondaire 92/96/98, détail 240/200/90.
  - Esquive : sortie latérale par dash.

**Limier de marbre** (quadrupède, 4,0 studs)
- **Éclat de marbre** (1 attaque)
  - Zone : cercle de 7 studs de diamètre, à 6 studs devant.
  - Préparation : 0,9 s.
  - Effet : dégâts et étourdissement de 0,5 s.
  - Briques : morsure, tête baissée puis relevée.
  - Palette : corps 214/210/200, secondaire 200/164/72, détail 130/100/240 (lueur).
  - Esquive : sortie par dash.

**Scribe mécanique** (octopode, 3,4 studs)
- **Crochet de rouage** (1 attaque)
  - Zone : ligne de 6 × 1,5 studs.
  - Préparation : 0,6 s.
  - Effet : dégâts et ralentissement pendant 1 s.
  - Briques : pattes en crochet, antennes qui se redressent.
  - Palette : corps 178/138/62, secondaire 104/82/54, détail 140/220/250.
  - Esquive : sortie latérale par dash.

**Encre vivante** (amorphe, 3,8 studs)
- **Étreinte d'encre** (1 attaque)
  - Zone : cercle de 7 studs, centré sur la position du joueur au moment de la pose.
  - Préparation : 0,9 s.
  - Effet : ralentissement ×0,6 pendant 2 s.
  - Briques : projection de matière, tentacules qui se déplient.
  - Palette : corps 36/30/54, secondaire 104/80/160, détail 230/200/255.
  - Esquive : sortie par dash.

---

## 5. Points à valider

1. Seuil à 100, appliqué au niveau du monstre (question 41).
2. Morphotypes proposés d'après les silhouettes ; l'inventaire les confirmera. Cas limites : tortue de fange (quadrupède à carapace, non concernée ici), cloporte, scolopendre, tique.
3. Les durées de préparation et les tailles sont des valeurs de départ, à tester en salle d'exposition.
4. Les boss ne sont pas traités ici : ils ont une fiche par boss (section 11.5). Leur niveau est le maximum de zone + 20 : Cendrier Premier et Wyrm de la Faille (Coulées de Brasillon, 179 + 20 = 199) ; Statue Veilleuse et Souvenir du Premier Forgeron (Ruines de la Couronne, 199 + 20 = 219) ; Contremaître de Fer et Matriarche des galeries (Fosses du Col, 109 + 20 = 129) ; Archiviste Desséché (Dunes de verre, 134 + 20 = 154) ; Gardien du Col Glacé (Crêtes gelées, 159 + 20 = 179).
