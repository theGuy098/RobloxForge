# Salle des Chroniques (drapeau `chroniques`, éteint)

Premiers du jeu (chapitres 1 à 8, niveaux 50, 100, 125, 50 malades aidés), notés une fois dans `WorldStateService`
(domaine `chroniques`, ajouté à `logic/WorldState`), nom d'affichage passé par le filtre de Roblox. Une page de
chapitre reste scellée (ni numéro ni nom) tant que le joueur ne l'a pas fini. « Mes pages » vient du profil.

## Lignes du pilote

- `ServerConfig.features` : `chroniques = false, -- premiers du monde et pages personnelles`
- `init.server.lua` : `startFeature("chroniques", "ChroniquesService", function() return require(script.services.ChroniquesService) end)`
- `StringsExtra.lua` : `Chroniques = optional("Chroniques", "chroniques"),`
- `RemoteDefinitionsExtra.lua` : `require("./remotes/Chroniques") :: any,`
- `Hud.lua`, OPTIONAL_PAGES : `chroniques = function() return require(script.Parent.pages.ChroniquesPage) end,`
- `src/shared/logic/MenuEntries.lua` : entrée `chroniques` (libellé `chroniques_menu`, titre `chroniques_titre`).
- `tests/FeatureFlags.spec.lua` : ajouter `"chroniques"` aux deux listes.

## À savoir

- Le service démarre lui-même `WorldStateService` (sans effet s'il l'est déjà).
- Les anciens joueurs sont notés à leur première visite après l'allumage : « premier » veut dire premier vu.
- Boss : ceux de la page « Boss connus » (`storyFlags`, donc remplis seulement avec le drapeau `pageBoss`) ; un boss
  jamais rencontré ne part pas au client.
- Classements (`logic/Records`, magasin `Chroniques_classements_v1`) : forgeron de la saison (niveau de forge le plus
  haut, dès 10), guilde (expérience, avec `guildeJoueurs`, `GuildeJoueursService.summaryOf`), objet (poids de ses
  souvenirs `ItemHistory`, dès 200), cinq bâtisseurs par chantier (points de la plaque, avec `chantiers`). Relus au
  plus toutes les 5 min ; écrits seulement quand ils changent, au plus une fois par 10 min et par joueur.
- Seuls les joueurs présents sont comptés. Le nom d'un objet est refiltré avant d'être écrit.
- Rien n'est vérifié en Studio.
