# Références visuelles (vidéos du 2026-12-09)

Quatre vidéos d'un autre jeu en développement (non affilié) servent de **référence d'ambiance et d'interface**. On s'en inspire pour le style ; on ne copie ni noms, ni mise en page exacte, ni assets. Constats tirés des images :

## 1. Cinématique d'une grotte (créature à gros yeux lumineux)
- Ambiance sombre, torche en main, particules (poussière, étincelles), veines rouges dans la roche, brume.
- Une petite créature (un « rocher » aux yeux blancs) parle dans une bulle de dialogue : cadre parchemin, onglet avec le nom du personnage, texte qui s'écrit.
- Mise en scène : plan sur le joueur, plan large, gros plan sur la créature, invite « appuyer sur F pour cibler », puis **carte-titre** : une icône bleue, un mot en grandes lettres espacées, une phrase d'accroche en italique.
- Repris pour notre cinématique d'arrivée (slime Gélatin, `src/client/ui/Cinematic.lua`).

## 2. Monde en plein jour (coucher de soleil)
- Herbe haute, dense, animée ; arbres arrondis aux feuillages en blocs ; arches de roche ; chemin de terre ; moulin ; ciel peint avec nuages ; lumière chaude et rasante.
- Barre d'objets en bas de l'écran (6 emplacements arrondis) suivie de 5 petites icônes de menu.
- Dialogue de PNJ en gros plan (visage expressif) avec boîte parchemin ; effets de coup (éclats de roche) ; **fondu au noir** à la mort ou à la fin de scène.

## 3. Pages « livre » (carte et journal)
- La carte est un **parchemin tenu en main**, avec légende, échelle, sceau de cire rouge, « terre inconnue » ; zoom et déplacement à la souris.
- Le journal est un **livre relié** à anneaux avec onglets latéraux : Quêtes, Histoire, Collections, Statistiques ; page « Quêtes » avec filtres (Tout, Principales, Annexes, Quotidiennes, Hebdomadaires) ; page « Collections » avec silhouettes à découvrir ; page de statistiques en deux colonnes.
- Style : papier crème, encre brune, accents rouges, polices à empattements.

## 4. Inventaire et personnage
- Panneau de **cuir brun cousu** avec grille d'emplacements (≈ 5 x 4), pagination « 1 / 1 », emplacements d'équipement autour du personnage, or en haut.
- Colonne « Personnage » à droite : dégâts, parade, santé, chance de critique, armure, vitesse.
- HUD : barres de vie et d'énergie en bas à gauche, **mini-carte ronde** en bas à droite, barre d'objets au centre.

## Ce que cela change pour notre interface
- Palette actuelle (bleu nuit) provisoire : cible = **cuir et parchemin** (bruns, crème, encre, rouge sceau), polices à empattements pour les titres.
- Navigation par **onglets latéraux** dans une page unique de type livre, plutôt que des fenêtres séparées.
- À prévoir en phase 11 : barre d'objets, mini-carte, carte du monde, journal (quêtes, collections, statistiques), grille d'inventaire avec pagination, dialogues de PNJ en gros plan, cartes-titres.
- À prévoir en phase A : herbe animée, ciel et lumière de fin de journée, arbres arrondis, brume et particules en grotte, fondus.
- Questions à trancher : style jour ensoleillé (réf. 2, 3) ou sombre (réf. 1) pour la zone de départ ? Les deux, selon la région (cendres sombres, plaines claires) est proposé.
