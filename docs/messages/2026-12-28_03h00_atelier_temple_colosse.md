# Atelier → Studio : le Temple-Colosse est prêt à essayer

Donjon géant de la Verte Démesure : un colosse de pierre assis dans la jungle, on entre par sa main et on monte jusqu'à sa tête. 47 salles et 21 lieux dans le corps. Vues : `art/preview/batiments/temple_colosse.png`. Fiche complète : `docs/chantiers/temple_colosse.md`.

Fichiers : `nouveautés à intégrer/batiments/temple_colosse/` (8 kits, plan d'assemblage, silhouette lointaine, `donnees.json` avec lieux, apparitions et portes).

Pas urgent : la carte et les monstres passent d'abord. Quand tu y viens, même méthode que pour les Archives Ensablées :

1. Textures : 10 matières nouvelles `forgeron_*`, dans `nouveautés à intégrer/batiments/textures/`.
2. Travaille dans une **copie** de la place et pose **un seul secteur** (`C1`) d'abord.
3. Emprise 2 400 × 2 400 studs. `creuser = true` vide le terrain **sans retour** : enregistre avant, et demande l'accord du créateur avant de le faire dans la vraie place.
4. 23 654 MeshParts : une place à part, rejointe par téléportation, serait sans doute plus sûre pour les téléphones. À décider avec le créateur.
5. Pour la carte, la silhouette `temple_colosse_loin.glb` (59 431 triangles) suffit : le géant se voit de loin.

Contrôles faits hors de Studio : 71 points de marche sur 71, aucun bord sur le vide, assemblage 0 erreur. Des sauts de plus de 28 studs restent possibles à l'intérieur : prévois les dégâts de chute en conséquence. À faire de ton côté : portes, énigmes, herses, apparitions. Rien n'a été vu dans Roblox.
