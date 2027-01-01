# Branchement : bugs constatés

**Aucun drapeau, aucune ligne à ajouter dans un fichier réservé.** Ce sont des corrections sans effet voulu à l'écran.
`Strings.lua` : seul `Localizer.get` a changé.

| N° | Bug | Résultat |
|---|---|---|
| 1 | `BossBar` à chaque image | Déjà corrigé (`SEARCH_SECONDS = 0.25`, commit `f49dcaba`) |
| 2 | Effets coupés à 2,5 s | Déjà corrigé (`RetoursCombat.debrisLife`, testé dans `RetoursCombat.spec`) |
| 3 | Heure serveur sans le cycle court | Corrigé : `GameClock` lit le profil en cours |
| 4 | Texte français sans protection | Corrigé : `Localizer.get` |
| 5 | Menu : attentes sans délai | Corrigé : 10 s au plus pour le personnage, fondus minutés (pas de test) |
| 6 | Lumières du soir d'un coup | Corrigé : 100 pièces par image (`NightLightsController.spec`) |
| 7 | Horloge de `DeathService` | Écarté : `blow.at` vient d'`os.clock` (`CombatService.lua:267`) ; `currentTime()` mélangerait deux horloges |
| 8 | Dossier `MonsterVisuals` mémorisé | Corrigé : recherché à chaque demande (pas de test) |
| 9 | `foesNear` sans attaquant | Écarté : il est passé (`CombatActionService.lua:307`, `SkillService.lua:79`) |
| 10 | Réglages perdus à la reconnexion | Décrit ci-dessous |

## 10. Ce qu'il faudrait
Les champs existent (`settings.accessibility`, `audioMix`, `quality`, `options` qui accepte un texte, donc la langue),
mais rien ne relie le client au profil. Il manque :
1. `src/shared/data/remotes/Reglages.lua` : envoi (client vers serveur) et lecture (serveur vers client) ;
2. un service serveur, débit limité, qui repasse le reçu dans `SettingsModel.deserialize` puis écrit
   `settings.accessibility`, `settings.audioMix` (= volumes), `settings.quality`, `settings.options.language` ;
3. `SettingsScreen` : envoyer `SettingsModel.serialize(model)` à la fermeture, appliquer le profil à l'arrivée ;
4. la ligne du service dans `init.server.lua`, derrière un drapeau. `balade` n'a pas de sauvegarde : rien à y gagner.

## Tests
`lune run tools/lune/run_tests --seulement NightLightsController NightLights StringsRouting GameClock`

## Studio (non vu)
Soir : les vitres s'allument toujours ensemble à l'oeil. Menu d'arrivée puis entrée en jeu. Profil à monstres :
modèles importés visibles.

## Hors territoire
`HazardService.lua:68` lit `DayNight.clockTime(now)` sans le profil : passer par `GameClock.hour`.
