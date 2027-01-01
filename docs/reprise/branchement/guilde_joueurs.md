# Branchement : guildes de joueurs (PD §17.3 et §17.4), drapeau `guildeJoueurs` (éteint)

Fichiers neufs : `services/GuildeJoueursService.lua`, `ui/pages/GuildeJoueursPage.lua`, `logic/GuildeJoueurs.lua`, `data/GuildeJoueursData.lua`, `data/remotes/` et `data/textes/GuildeJoueurs.lua`, `tests/GuildeJoueurs.spec.lua`. `Guild.lua` inchangé. Rien à voir avec `GuildeService` (Tour des aventuriers).

## Lignes à ajouter (pilote)
- `ServerConfig.features` : `guildeJoueurs = false, -- guildes de joueurs (GuildeJoueursService), jamais vues dans Studio` (et le même nom dans la liste d'un profil pour l'allumer).
- `RemoteDefinitionsExtra` : `require("./remotes/GuildeJoueurs") :: any,`
- `StringsExtra.packs` : `GuildeJoueurs = optional("GuildeJoueurs", "guildeJoueurs"),`
- `init.server.lua`, après `mentor` : `startFeature("guildeJoueurs", "GuildeJoueursService", function() return require(script.services.GuildeJoueursService) end)`
- `MenuEntries` : SPECS `{ id = "guildeJoueurs", key = "gj_menu", shortcut = "Unknown", feature = "guildeJoueurs" }` ; `"guildeJoueurs"` dans WHEEL_ORDER (après `guilde`) et dans SOCIAL_IDS. Mettre à jour la liste attendue de `tests/HudMenuEntries.spec.lua`.
- `Hud.OPTIONAL_PAGES` : `guildeJoueurs = function() return require(script.Parent.pages.GuildeJoueursPage) end,`
- Chat `/g` (ChatService, qui met aujourd'hui `guildId = nil` deux fois) : si le drapeau est allumé, `guildId = GuildeJoueursService.guildIdOf(userId)` (destinataires : `other.UserId`).

## Profil (agent `sauvegarde`)
Champ facultatif neuf `guildOutbox = { seq = nombre, ops = { [id] = opération } }`, créé au premier dépôt ou retrait : intentions de coffre pas encore confirmées (forme : `export type Op` dans `logic/GuildeJoueurs`). Le schéma l'accepte déjà tel quel. **Ne jamais l'effacer ni le « réparer »** : une opération supprimée perd le bien. À déclarer dans DataSchema avant tout nettoyage des champs inconnus.

## Réglages à valider
Coffre ouvert à Auréval seulement (`GuildeJoueursData.chestTowns`), pour ne pas servir de transport gratuit. Fondation gratuite. Rangs, plafonds, tailles : `SocialConfig.guild`.

## Studio
API des magasins activée ; fonder à deux joueurs ; nom grossier refusé ; déposer à Auréval, couper le serveur, revenir ; page sur téléphone (saisie des TextBox, clavier ouvert).

## Non prouvé
Jamais lancé dans Studio (vrai DataStore, TextService, budgets de requêtes). Un retrait repris après une panne peut dépasser le poids porté (jamais de perte). La succession du chef se déclenche quand un membre ouvre la page. Pseudos affichés gardés dans le document de guilde : à prévoir pour les demandes d'effacement. Les documents de guildes dissoutes restent (voulu : une opération tardive doit y lire « dissoute »).

## Pas fait : ce qu'il faudrait
- Étage de la Tour : lieu instancié, `HousePlan` partagé avec droits par rang, atelier et table communs, tableau des projets.
- Boss de guilde : compteur hebdomadaire dans le document (`UpdateAsync`), instance réservée, `BossScaling`, butin par reçu.
- Lieux à tenir (§17.4) : magasin « lieu -> guilde » à part, horaire annoncé, serveur de bataille réservé, part des ventes prise par `MarketService`, deux lieux au plus.
