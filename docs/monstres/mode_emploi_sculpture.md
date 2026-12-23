# Sculpter les monstres : mode d'emploi

Tiré du journal de l'agent qui a fait les modèles de référence (lots b_01 et b_02). Lire aussi `docs/brief_monstres_chaine.md`. Avant `m.normaliser()`, toujours appeler `m.fermer()`.

# Mode d'emploi : sculpter comme lot_b_01 (sculpture_b.py + anatomie_b.py)
Importer sans modifier : tes fonctions `def <id>(m)` vont dans TON fichier, `m` est une `Sculpture(id, morphotype, taille)`.
Copie `construire_b.py` + `especes_b.py` sous ton suffixe. Aperçu : `bash tools/verrou_blender.sh "<blender.exe>" -b --python <ton construire> -- --ids <id> --px 480 --angles 32,0,90`.
Repère : avant -Y, haut +Z, gauche du monstre +X. Unités libres (tout est remis à `size`). Exemples complets : `chaine_b_01.py`.

1. **Couleurs** : `m.couleur("corps", (246,166,98), "SmoothPlastic")`, "Neon" pour les yeux et lueurs. Une pièce = (articulation, rôle) : 30 au plus, donc 3 rôles par
   gros volume et 1 seul par segment de patte (le dégradé se fait d'un segment à l'autre : épaule claire, avant-bras sombre, pied vif).
2. **Volume** `m.loft(sections, peintre, n=8)` : sections = (centre, demi-largeur, demi-haut[, demi-bas]). `phase=0.5` : dessus plat ; `bruit=0.04` : facettes taillées ;
   `debut/fin` = "rond", "plat", "pointe", "rien" ; `arts=[...]` : une articulation par tronçon (joints bouchés seuls). `courbe(sections, 2)` lisse une ligne.
   Ex. `m.loft([((0,2,1.7),.5,.5), ((0,.6,1.7),1,.8), ((0,-1,1.9),.9,.9)], peau, n=10, arts=["Bassin","Poitrine"])`
3. **Dégradé, bandes, ventre** : `peau = lambda f: "ventre" if f.h < -0.5 else "dos" if f.h > (0.1 if f.i % 3 == 0 else 0.65) else "corps"`
   (f.h -1 dessous..1 dessus, f.i tronçon, f.c côté, f.t 0..1 le long, f.p point). Bouts colorés : `lambda f: "rouge" if f.i == 2 else "dos"`.
4. **Gueule ouverte** `gueule(m, haut, bas, charniere, angle, peintre_haut, peintre_bas, dents_haut, dents_bas, r_dent=.09)` : `bas` se décrit bouche FERMÉE, puis tourne de
   `angle` (0,4 à 0,6). Palais : `"sombre" if f.h < -0.62 and f.i >= 2` ; intérieur : `"bouche" if f.h > 0.62`. Dents : (t le long, part de largeur, longueur), ex.
   `((0.97,.72,.42),(0.88,.95,.22))` : grand croc devant, petites derrière. Langue posée seule (`langue=None` pour aucune). Sans joint Machoire : `art_bas="Tete"`, puis reposer
   le pivot Tete et retirer un pivot inconnu.
5. **Yeux**, après la tête et AVANT l'arcade : `with m.art("Tete"), m.miroir(): m.oeil((.58,-2.24,2.62), (.42,-.95,.25), .32, .31, incl=.3)` (centre, normale, largeur, hauteur ;
   incl > 0 = dur, < 0 = triste ; `fente=False` = pupille ronde). Il sort seul de la peau. Arcade : loft de 3 sections juste au-dessus, coin interne plus bas que l'externe.
6. **Fourrure en plaques** : `meche(m, "brume", base, direction, L, l, ep, leve=.3, cote=...)` = une plaque ; `collerette(m, "brume", centre, (0,1,0), rx, rz, 7, L, l, .17, debut=-.25,
   fin=pi+.25, ouverture=.5)` = un rang ; 2 ou 3 rangs décalés d'arrière en avant se recouvrent. `plume(...)` : même idée, bout large.
7. **Pattes** : `pivots_quadrupede(m, bassin, colonne, poitrine, cou, tete, machoire, queue1, queue2)`, puis
   `jambe_avant(m, epaule, coude, poignet, (r1,r2,r3), ("corps","dos","dos"), (l, L, h, griffe[, doigts]))` et `jambe_arriere(m, hanche, genou, jarret, cheville, (r1..r4), roles, pied)`.
   Miroir compris : ne décrire que la gauche. Dernier argument : rôle des griffes.
8. **Griffe, corne, dent** : `m.griffe("ivoire", base, direction, L, r)` ; corne = `m.loft(courbe([...]), "ivoire", n=6, debut="rien", fin="pointe")` ; `m.crocs("ivoire", [points], dir, L, r)`.
   La base doit être DANS le volume. `m.surface(origine, direction)` donne le point de peau où poser un détail.
9. **Ce qui donne le niveau** : une idée tirée du nom qui change la silhouette (phare, vague, capuche) ; tête à peu près aussi large que le tronc ; accent vif répété à 2 ou 3 endroits ;
   regarder l'image, corriger 1 ou 2 fois. Pièges : oeil caché par une arcade trop basse, lame vue par la tranche, crête en arceaux vides (donner du volume à la base).
10. **Trous** : appeler `m.fermer()` juste AVANT `m.normaliser()` dans ton construire (voir construire_b.py). Il bouche les bouts ouverts visibles ("rien"). Compter 50 à 150
   triangles de plus : viser 2 850 au premier jet. Contrôle final : `python tools/verifier_faces.py <lot>.glb`.

# Journal
bestiaire_b 22/12 outils: sculpture_b.py (loft facetté peint par face, oeil, griffe, patte), construire_b.py, especes_b.py, chaine_b_01.py. FAIT lamproie_des_marees 8,5 (bouche-ventouse, 3 anneaux de crocs).
bestiaire_b 19:04 FAIT ours_brumeux 9 : cape de brume, cornes en vague
bestiaire_b 19:08 FAIT serpent_cotier 9 : vipere lovee, capuche feu, sonnette en coquillage
bestiaire_b 19:17 FAIT ours_de_l_ecume 8.5 : vague deferlante sur l'echine, bois de corail vert
bestiaire_b 19:21 FAIT flamant_des_falaises 8.8 : bec-piolet rouge et noir, cou en strates, une patte levee
bestiaire_b 23:37 FAIT homard_du_phare 9 : phare raye sur le dos, lanterne verte, pinces asymetriques (Hexapode au catalogue : pinces portees par Tete). EN COURS: lot_b_01 (6 monstres).
bestiaire_b 23:51 FAIT lot_b_01 (6 monstres, 1 128 192 o, jamais envoye), donnees + installateur regeneres. Prochain lot : lot_b_02, file_refonte.py prendre bestiaire_b (rien en cours).
bestiaire_b 00:02 FAIT marmotte_blanche 8.5 : incisives de cristal, dos en dalles de sel
bestiaire_b 04:37 REPRISE homard_du_phare en Crustace (PinceBras/PinceMain G et D), lot_b_01.glb regenere (1 130 916 o) : A RENVOYER.
bestiaire_b 04:37 FAIT pretre_des_salines 8.7 : mitre a deux pans, barbe de stalactites, crosse-marteau de sel
bestiaire_b 04:49 FAIT grue_rose 9 : ailes en eventails coucher de soleil, revérence de duel, aigrettes a goutte
bestiaire_b 04:59 FAIT mouflon_des_bassins 8.8 : cornes ammonites a sillons bleus, charge, patte qui gratte
bestiaire_b 23/12 09:56 FAIT chasseur_des_salines 9 ; trous bouches (sens des cones a 2 sections corrige, fermer()) ; lot_b_01 (1 141 348 o) A RENVOYER, lot_b_02 (5 monstres, 1 105 376 o) A ENVOYER. Rien en cours, suite = lot_b_03.
bestiaire_b 23/12 10:13 INSTALLES dans Studio lot_b_01 (140703328072413) + lot_b_02 (106121605720308) : 11/11 ok, hauteur exacte, ecart <= 0,001, PrimaryPart = Racine, visage -Z ; captures 2111-2113. Neon : Roblox eclaircit et decale (vert vif -> cyan/jaune), choisir des neons plus sombres. EN COURS araignee_de_bruine (lot_b_03).
bestiaire_b 10:14 FAIT araignee_de_bruine 8.8 : abdomen nuage de pluie a gouttes lumineuses, huit yeux
bestiaire_b 10:16 FAIT cerf_spectre 9 : cage thoracique ouverte sur une ame turquoise, crane nu, mousse aux bois
