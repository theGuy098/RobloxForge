# Branchement `sons`

**Drapeau** : `sonsActions` (déjà déclaré, déjà dans `tranche`). Éteint : aucune écoute, aucun son en plus, comme avant. Rien à ajouter dans les fichiers réservés.

**Deux lignes à ajouter (hors territoire son)**
- `src/client/controllers/RecolteController.lua` : avec les `require`, `local SfxController = require(script.Parent.SfxController)` ; dans `gather`, branche réussie (`result.units > 0`), avant `showResult` : `SfxController.action("butin.objet", nil, true)`
- `src/client/ui/pages/ArbrePage.lua` : avec les `require`, `local SfxController = require(script.Parent.Parent.Parent.controllers.SfxController)` ; dans `envoyer`, après `recevoir(reponse)` : `if reponse.ok and remote == "ArbreAcheter" then SfxController.action("arbre.noeud", nil, true) end`

**Les dix minutes**

| Moment | État |
|---|---|
| Monstre qui prévient (attribut `Annonce`) | branché ici, voix neuve |
| Son attaque, sa mort | bruit déjà branché, voix ajoutée (8 espèces, `AudioEventsData.betes`) |
| Coup reçu, montée de niveau, poisson pris | déjà branché |
| Ouverture de la marque | branché ici (son Roblox réutilisé) |
| Nœud de l'arbre, objet récolté au geste | son prêt, les deux lignes ci-dessus |
| Cinq gestes de forge, arme nommée | déjà branché (`ForgeGestesData.sons`) |
| Réplique de dialogue | branché ici (feuille de papier) ; voix des habitants non envoyées pour la plupart |

**Voix sur téléphone** : 12, plus 6 réservées au joueur ; l'ambiance en prend 6 au plus, et le son d'un autre ne fait plus taire le même son du joueur (drapeau allumé).

**Envois à faire par le PC** (liste : `art/export/audio/a_envoyer_actions.txt`, puis `AudioAssets.ids["<nom>"]`)
1. `art/export/audio/act_bete_alerte.ogg`, `act_bete_attaque.ogg`, `act_bete_mort.ogg` (d'abord)
2. `art/export/audio/act_soufflet.ogg`, `act_polissage.ogg`, `act_refus.ogg`, `act_boire.ogg`, `act_grille.ogg`, `act_manger.ogg`, `act_trinquer.ogg`
3. `art/export/audio/bandes/bande_metier.ogg` (enclume et trempe de la forge)

**Tests** : `lune run tools/lune/run_tests --seulement SonsActions` (puis `AudioEvents`, `Sfx`). Mesures : `art/export/audio/mesures_actions.json` (les trois voix : pic -3 dBFS, 0,26 à 0,65 s, début sous 1 ms).

**Dans Studio** : approcher un loup, un mulot, un corbeau ; se faire frapper ; les tuer ; ouvrir la roue ; parler à un habitant ; forger ; vérifier que rien ne se couvre à trois monstres.

**Pas testé** : rien n'a été entendu ; hauteurs et volumes à juger à l'oreille ; aucun essai Studio. Restent muets : compétence en recharge, échos des grottes, repères de l'ouverture, pas (moteur).
