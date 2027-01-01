# Relecture des ajouts depuis 3e298a1a (écus, objets, expérience, profil)

Lecture seule, drapeaux du profil `tranche`. **Aucun chemin trouvé qui double un objet, perd un profil ou crée des écus sans fin.**

## Défauts

1. **Faible, prouvé par calcul (lune). La fonte gonfle la revente des butins de monstres.** `ForgeService.lua:406-414` compare seulement le **nombre** de matières à `Melt.units`, pas leur valeur.
   Scénario : 6 butins à 1 écu (vente : 6) → pièce d'armure en forge libre → fonte (`atelier`) → 2 à 3 `lingot_fer` à 4 écus (vente à l'étal : 8 à 12). Même chose avec `cuir_tanne` et `tissu_lin` (5 écus). Il faut toujours tuer les monstres : multiplicateur, pas boucle.
   Correction : noter les matières payées sur la pièce et n'en rendre qu'une part à la fonte (ou refuser les butins à 1 écu en forge libre quand `atelier` est allumé).

2. **Faible, fragile (non prouvé). `MarketService.forget` n'est appelé nulle part** (`MarketService.lua`, commentaire « à appeler AVANT la libération »).
   Les annonces d'un joueur parti ne sont retirées qu'à la demande suivante (`evictClosedSessions`), ce qui suppose que `DataService.get` rende nil dès `EndSession`. Le code de ProfileStore n'était pas lisible ici. Si ce n'est pas immédiat : achat d'un objet que le vendeur garde.
   Correction : `PlayerService.onLeaving(MarketService.forget)` dans `MarketService.start`.

## Vérifié sans défaut (lecture)

- `passerLaFete` : récompense unique (`done[c0_00]`), rejouée exclue, `StoryFlow.load` garde `done` ; une coupure avant la fin n'écrit rien.
- Drapeau `lanterne` jamais posé : les étapes qui le lisent (c6_05, c8_11) sont sautées, pas bloquées.
- Passeurs : un seul débit, à l'arrivée ; combat, mort ou départ annulent sans payer.
- Marché : objet porté invendable, coffre hors de portée du marché, lecture et écriture sans attente.
- Réparer, fondre, améliorer : près d'une forge, objet porté non fondu, coffre introuvable, niveau visé confirmé.
- Arme forgée en gestes : la fonte rend moins que le coût (ligne « forge » toujours gardée).
- `capModel` : ne touche que le butin neuf. Effets de lame : combat et usure seulement.
- `ReputationService.receive` : des points seulement, plafonnés par jour, aucun gain d'écus ni d'objet.
- `combatsVal` : expérience à 0,75, places de meute sans effet sur les récompenses.

## Limites

- `rewards` (récompense du jour) et `trade` (échanges) sont **éteints** dans `tranche` : rien à doubler par là. À relire avant de les allumer (passeurs et marché face aux écus promis).
- Marché : deux profils sauvegardés séparément, un arrêt brutal du serveur entre les deux reste un risque (non déclenchable par un joueur).
- Rien essayé dans Studio ni à deux joueurs.
