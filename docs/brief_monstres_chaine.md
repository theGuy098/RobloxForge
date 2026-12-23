# Refonte du bestiaire à la chaîne (demande de l'utilisateur, 22 décembre, 18 h 40)

Tous les monstres de la version 92 (297 au bestiaire) ont des modèles « cheap » : formes géométriques posées, sans vraies couleurs ni identité. Chacun est refait au niveau des 38 créatures récentes. Les 38 s'ajoutent au bestiaire, elles ne remplacent personne et ne sont pas à refaire ni à copier.

Lis aussi `docs/brief_premium_3d.md` (files d'attente Blender et Studio, budgets) et `docs/monstres/contrat_modeles.md`.

## Références de qualité (à regarder avec Read avant de commencer)
Dossier `C:/Users/Utilisateur/.claude/uploads/f8944a68-732d-487b-87dc-b51ec3831f0b/` : `26754d25-image.jpg` (fleur), `5ac3110b-image.jpg` (kitsune), `1092b8db-image.jpg` (T-Rex), `5edb01fc-image.jpg` (smilodon), `ca19e293-image.jpg` (orque).
Ce qu'elles ont en commun : une idée forte lisible en une seconde, tête et gueule surdimensionnées, regard expressif, grosses pattes et griffes claires, volumes fondus les uns dans les autres, facettes nettes, deux couleurs vives et un accent, un détail unique.

## La chaîne, un monstre à la fois
1. `python tools/monstres/file_refonte.py prendre <ton nom>` : la fiche du prochain monstre.
2. Regarde l'ancien modèle si son apparence n'est pas claire (chemin dans la fiche ; planches `art/preview/monstres_1.png` à `_5.png`).
3. DESCRIPTION, 5 à 8 lignes dans `art/blender/monstres_v2/descriptions/<id>.md` : ce qu'il est d'après son NOM et sa région, ce qu'on garde de l'ancien (silhouette, couleurs, accessoire : c'est son identité), l'idée forte, posture et caractère, palette exacte, détail unique, ce qui doit bouger.
4. MODÈLE d'après la description, avec les outils de `art/blender/monstres_v2` (noyau, familles, palettes). Une famille sert de squelette, jamais de copie : deux monstres de la même famille ne doivent pas se confondre en silhouette noire.
5. CRITIQUE sur l'image, à côté d'une référence : identité, silhouette, couleurs, regard, finition, chacune sur 10. Écris les défauts, corrige, recommence. 4 tours au plus.
6. À 8/10 partout : `python tools/monstres/file_refonte.py fini <ton nom> <id> <note>`, puis reviens au point 1.
Tous les 8 monstres : un lot (GLB, JSON, planche), `generer_donnees.py`, test `MonsterModelIdsV2`, et un rapport de 12 lignes au plus au pilote, qui relit, envoie sur Roblox et te relance.

## Règles
- 3 000 triangles et 30 pièces au plus ; boss 5 000. Articulations selon le contrat.
- Nom de lot : `lot_<ton suffixe>_<nn>` pour ne pas écraser celui d'un autre agent.
- Fichiers de familles : crée les tiens, ne réécris pas ceux d'un autre agent.
- Jamais `sed -i` (il fait planter Rojo). Un seul Blender à la fois par `tools/verrou_blender.sh`.

## Retour du pilote sur le premier lot (22 décembre, 19 h) : à vérifier sur CHAQUE monstre
Le crabe est au niveau. Le loup, le crapaud et la rainette ne le sont pas : ce sont encore des volumes unis avec des détails posés dessus. Ce qui sépare ces modèles des références :
1. **Zones de couleur.** Une référence n'a jamais un grand volume d'une seule teinte. Au moins 3 tons par volume : dos sombre, flanc moyen, ventre clair ; dégradé peint par faces vers les extrémités (pattes, queue, oreilles, ailes) ; un motif net (bande, masque, marque).
2. **Gueule ouverte.** Vraie mâchoire inférieure séparée, intérieur sombre, langue, dents plantées dans une gencive. Pas de dents collées sur un museau fermé.
3. **Plaques superposées.** Fourrure, écailles, plumes et armure se font par couches de plaques facettées qui se recouvrent (collerette, joues, épaules, cuisses), pas par une rangée de cônes.
4. **Anatomie.** L'animal se reconnaît sans couleur. Un loup a un museau long et fin, un poitrail en fourrure, une taille étroite, des pattes hautes, une queue touffue. Le premier jet ressemblait à un sanglier.
5. **Rien de détaché.** Doigts, griffes, crocs et sourcils entrent dans le volume qui les porte.
6. **Yeux** grands, iris vif cerné de sombre, un seul reflet, paupière ou arcade qui donne l'expression.
Si une seule de ces six lignes échoue, la note ne peut pas dépasser 7.

## NOUVELLE RÉFÉRENCE INTERNE (23 h 50) : `art/preview/monstres_v2/lot_b_01_final_gros_plans.png`
Regarde cette planche avant chaque monstre : lamproie, ours brumeux, serpent côtier, ours de l'écume, flamant, homard du phare. C'est le niveau exigé, pour tous.
Pourquoi elle réussit : une idée tirée du NOM (le homard « du phare » porte un phare), la gueule articulée avec gencives et dents plantées, de grands yeux en amande cernés de noir avec pupille en fente, des plaques qui se chevauchent, deux tons par membre, des extrémités d'une autre couleur, une posture vivante.
Outils à réutiliser sans les modifier : `art/blender/monstres_v2/sculpture_b.py` et `anatomie_b.py` ; mode d'emploi en tête de `.claude/agents_journal/bestiaire_b.md`. Préfère-les à la fonction `gueule` du noyau.
Avant de noter 8, pose ton image à côté de cette planche : si ton monstre y ferait tache, il n'est pas fini.

## Contrôle obligatoire : faces à l'envers (23 décembre)
Roblox ne dessine pas l'envers d'une face, Blender si : un défaut reste donc invisible sur tes planches. Avant toute livraison, rends une vue où l'envers des faces est en magenta (nœud Geometry > Backfacing, ou le contrôle de `art/blender/premium/villes_immeubles.py`) et corrige tout magenta visible de l'extérieur, versions lointaines comprises. Exception : les cartes de feuilles, en MeshPart.DoubleSided.
Outil exact et commun, à passer sur chaque GLB avant livraison : `python tools/verifier_faces.py <fichier.glb>` (26 vues, environ 10 s par monstre, tout objet « PERCÉ » est à corriger ; `verifier_c.py` ne voit pas une pièce à moitié retournée).

