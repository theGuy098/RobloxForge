# Économie : fonte sans gain, marché au départ, parcours

- Fonte : jamais plus (au prix de l'étal) que les matières de l'objet. Forge libre, recettes et cinq gestes notent ce prix sur la ligne « forge » de l'histoire de l'objet (aucun champ neuf).
- Pièce forgée ancienne : au plus le prix de matières communes à 1 écu. Objet trouvé ou acheté : niveau et rareté, comme avant.
- Pas de drapeau neuf (la fonte est déjà derrière `atelier`) ; rien à brancher. Une part peut être annoncée « 0 à 0 ».
- Marché : `MarketService.forget` est déjà appelé au départ (`launcher.each("forget")`, init.server.lua) : la relecture se trompait, commentaire précisé.
- Parcours : `combatsVal` compté ; récompense de `c1_02` 1900 -> 2500 xp (chasse la plus longue : 6,1 -> 5,0 min, sans marge).
- Tests : `lune run tools/lune/run_tests FonteSansGain`, `ParcoursTranche`, `Atelier`, `ForgeGestes`.
- Pas essayé dans Studio : la page Atelier (fourchettes, ligne « Forgée par » d'une recette ratée).
