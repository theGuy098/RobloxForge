# Chantier crime_pvp

Règles pures écrites et testées sous Lune. **Aucun service, aucun écran : rien n'est jouable**, rien n'a tourné
dans Studio. La session Studio reprend le code (voir `REPARTITION_DU_TRAVAIL.md`).

## API (`src/shared/logic`, réglages `PvpData`, `CrimeData`, `PrisonData`)
- `Pvp.zoneAt(x, z, onRoad?)` -> sure / gardee / sauvage. `Pvp.canHit(attacker, victim, {now, aggression})`
  -> `true, nil, {zone, duel, selfDefense, crime}` ou `false, raison`. `Pvp.record / prune / isSelfDefense`.
- `CombatLogout.new / touch / inCombat / leave / body / hit / rejoin / expire` (corps 20 s, une seule mort).
- `Crime.read / write / hourly / witnesses / aggression / murder / tick / quoteFine / payFine / repair /
  deposit / effects` sur `data.crime` (absent ou abîmé accepté).
- `Prison.jail / tick / startWork / finishWork / assignCell / newEscape / escapeStep / caught / escaped`.
  Après `escapeStep`, `caught`/`escaped` s'appliquent aux joueurs de `escape.last` seulement.
- `Bounty.board / take / hasContract / claim`.
- Données des écrans : `PvpState {zone, hostile, inCombat, refusal?}` ; `CrimeState {state, bounty, deposit,
  fine?, suspectLeft, guardsHostile, pricesRefused, victims}` ; `PrisonState {cell, sentence, sentenceTotal,
  worked, work?, escapeStage, escapeMembers}` ; tableau `{userId, level, bounty}` + nom ajouté par le serveur.
  Textes `textes/Crime.lua` : refus = `crime_refus_<raison>`, états = `crime_etat_<état>`.

## Choix faits quand le plan se taisait
- Mode attaque coupé par défaut : sans lui on ne frappe personne (un paisible n'est jamais fiché). Riposte
  permise 30 s. « Région de départ » = tout le Val d'Aube ; « abords » = 800 studs autour des villes.
- L'écart de 30 niveaux n'interdit pas le coup : il supprime la perte (`DeathPenalty`, déjà fait).
- La « part de la ville » de la prime est saisie sur le criminel à la capture : aucun écu n'est créé. La part
  déposée par une victime est perdue si la prime s'éteint autrement (reddition, temps, amende, paie refusée).
- Les témoins gonflent la prime (+10 % chacun, 5 au plus) ; la victime suffit à ficher.
- Réparation : la prime baisse de la somme, la victime en touche la moitié (contre les comptes doubles).
- Pas fait : effacement par les Sans-Sceau ; capture sans tuer ; tableau entre serveurs.

## À écrire par la session Studio
Remotes et textes sont déjà déclarés (`RemoteDefinitionsExtra`, `StringsExtra`) ; aucun service ne les écoute.

Drapeaux à créer, coupés : `ServerConfig.features.pvp`, `crime`, `prison` ; les trois `startFeature`.

### `PvpService`
- Mode attaque (`PvpSetHostile`), `arrivedAt` (arrivée, réapparition, voyage), `onRoad`, `duelWith`, groupe,
  guilde (`data.guildId`), registre d'agressions, `Pvp.prune`, `CombatLogout.touch` sur les DEUX joueurs.
- Fournit les cibles joueurs : une `Foe` par joueur que `canHit` accepte (part = racine, effets =
  `CombatService.effectsOf`). `damage` : `amount / healthPool(victime) * DuelRules.pvpFactor()`, puis `CombatService.hitPlayer` (garde et esquive comptent), puis :
  - duel : borner la fraction à `(Health - 1) / MaxHealth` avant le coup (un duel ne tue jamais) ;
  - si `info.crime` : `Crime.aggression(data, niveau)` ;
  - si `Humanoid.Health <= 0`, tout de suite (avant le signal `Died`) :
    `DeathService.reportPlayerKill(victime, attacker.UserId, niveau)`, `Crime.murder` si `info.crime`
    (témoins : `Crime.witnesses`), `Bounty.claim` si l'attaquant a un contrat.
- Corps : à la sortie, cloner le personnage, `CombatLogout.leave`, garder le profil ouvert. Corps tué :
  `DeathFlow.apply(data, {cause = "player", ...})` une fois, objets tombés, crime et prime comme ci-dessus.
  Retour : retirer le corps, rendre la vie (`rejoin`). Les monstres ne frappent pas les corps.

### `CrimeService` et `PrisonService`
- Toutes les quelques secondes de jeu actif (le joueur a bougé ou agi) : `Crime.tick` ou `Prison.tick`.
- Vérifier la distance : garde (amende, reddition), tableau de la Tour (primes), même serveur.
- `day = os.time() // 86400`. Reddition = `Prison.jail(data, "reddition")`.
- Prison : cellule (`assignCell` avec la prime avant `jail`), positions des 34 cellules à fournir (cathédrale
  pas posée), ramener au-delà de `leashStuds`, replacer après réapparition, sortie à `releaseTown`.
- Un seul ouvrage à la fois par prisonnier (garder le `Work` en mémoire) ; évasion : `Random` serveur.
- Gardes hostiles et boutiques fermées : lire `Crime.effects`.
### Raccords
`CombatService.lua` :
```lua
local pvpFoes: ((attacker: Player, position: Vector3, radius: number) -> { Foe })? = nil
function CombatService.setPvpFoes(provider) pvpFoes = provider end
-- foesNear prend un 3e argument `attacker: Player?` ; avant son `return list` :
	if attacker and pvpFoes then
		for _, foe in pvpFoes(attacker, position, radius) do table.insert(list, foe) end
	end
```
- `CombatActionService.resolve` : `CombatService.foesNear(center, reach, actor.player)` ; idem dans
  `SkillService` (ligne 78, passer le joueur) ; `push` ne doit pas déplacer un joueur.
- `DeathService` : **rien à changer** pour la mort (`reportPlayerKill` existe). Son compte des meurtres répétés
  est oublié à la déconnexion : à conserver si on veut fermer la triche « dix fois la même personne ».
- `PlayerService` : avant `DataService.release`, laisser `PvpService` retenir le profil 20 s ; avant
  `DataService.loadAsync`, lui faire retirer le corps et fermer l'ancien profil (sinon « session en double »).
## Non vérifié
Rien en jeu. Aucune donnée de routes (`onRoad` à fournir). Changer de serveur pendant les 20 s peut
éviter la perte (ProfileStore reprend la session). Équilibrage des primes vu en simulation seulement.
