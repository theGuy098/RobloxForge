# Branchement : son vivant

Drapeau `sonVivant`, éteint. Éteint : volumes, plafonds et sons identiques (facteurs à 1, aucune écoute en plus).

## État réel
- **`AudioAssets.ids` est vide** : aucun fichier de `art/export/audio` ne s'entend (20 pas, 9 boucles d'ambiance, bandes forge et cloches, 10 bruitages d'action, 4 musiques). Les 584 sons de combat d'`art/audio/sfx` non plus.
- On entend : les sons officiels Roblox de `SfxData` et 96 répliques de PNJ (219 sans identifiant).
- Muet avant, sonne avec le drapeau (sons Roblox **remplaçants**) : annonce et changement de phase de boss, appel et descente de monture, quête terminée, quête rare, boss de monde, actions de `sonsActions`.
- Dormait, branché : ambiance par région, ville, donjon, météo, combat, jour et nuit, en fondu (`AmbianceRegions`), sans toucher à la lumière.
- Événements déclarés que rien n'appelle : `ui.recompense`, `ui.alerte`, `recolte.ferrer`, `forge.etincelle`, `cuisine.servir`, `habitant.porte`, `monstre.grogne`, `monde.cloche`, `monde.cloche_lointaine`, `monde.goutte`.

## Fait
- Priorité : voix et annonce de danger (boss, monstre qui prévient), puis le joueur, les autres, le décor. Le reste baisse à 45 % pendant voix et danger, musique comprise (`music`).
- Téléphone : 12 sons à la fois (24 sur PC), boucles, musique et voix comptées ; au moins 4 sons brefs restent possibles ; les pas ne comptent pas. Plein : le moins important est coupé.
- Volumes : « général », « ambiance », « interface » et « voix » n'avaient aucun effet (général : musique seule). Ils agissent en direct. Le curseur « effets » continue de baisser aussi l'ambiance, comme avant.

## Lignes à ajouter
- `ServerConfig.lua`, `features` : `sonVivant = false,` ; pour l'essayer, `"sonVivant",` dans `tranche`.
- `init.client.lua`, avec les autres `startOptional` :
  `startOptional("sonVivant", "SonVivantController", function()`
  `	return require(script.controllers.SonVivantController)`
  `end)`
- `FeatureFlags.spec.lua` : le nom, si la liste y est fermée.
- Vont avec : `audioBalade`, `music`, `caveAmbience`, `dayNightWeather` (sans lui, ciel toujours clair).

## Fichiers
Neufs : `shared/logic/SonVivant.lua`, `client/controllers/{SonMixage,SonVivantController}.lua`, `tests/SonVivant.spec.lua`. Modifiés : `SfxController`, `AudioBaladeController`, `MusicController`, `MusicDuck`, `NpcVoiceController`, `FootstepController`, `AtmosphereController`.

## À fabriquer ou envoyer (d'ici là : remplaçant ou silence)
1. Envoyer : `art/export/audio/a_envoyer_actions.txt` et `musique_a_envoyer.txt`, puis les 219 répliques.
2. Fabriquer : annonce de boss, changement de phase, rugissement de boss de monde ; sabots et appel de monture ; quête terminée, quête rare ; pluie, tonnerre, chouette, mouettes, rapaces, clapotis, foule de ville (voir `ambiance_regions.md`).
3. Toujours muets : factions (adhésion, rang), récompense du jour à l'ouverture, faille du monde, compétence en recharge, échos des grottes.

## À écouter dans Studio (rien n'a été entendu ni essayé)
Marcher de la ville à la campagne, jour puis nuit ; un boss en pleine mêlée ; parler à un habitant ; chaque curseur de volume ; monter en selle.

## Suite : nos fichiers et leurs déclencheurs
- Boss, monture, quêtes : `SonVivant.files`. Pluie, chouette, clapotis : couches d'ambiance (`layerFiles`), tonnerre pendant l'orage.
- Échos de grotte (`echoes`), bannière rejointe et rang gagné (`BannierePage`, rang vu seulement page ouverte),
  récompense du jour prise, compétence en recharge, sabots au-delà de 20 studs/s.
- Sabots, pluie et échos : muets ou inchangés tant que le fichier n'est pas envoyé.
- Envoi : `python3 tools/assets/envoyer_sons.py` (essai), `--envoyer` pour de vrai ; numéros dans `data/AudioIds.lua`.
