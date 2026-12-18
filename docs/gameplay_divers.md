# Gameplay divers : verrouillage, montures, planeur, administration

Suggestions couvertes : #33 (verrouillage de cible et assistance mobile), #48 (montures),
#49 (planeur, verticalité), #106 (outils d'administration).

Statut : logique pure et tests Lune écrits. Rien n'est branché : il n'y a ni service, ni contrôleur,
ni remote pour ces systèmes. Tout reste à valider en Studio (aucun test en moteur n'a été fait).

## 1. Verrouillage de cible (`shared/logic/LockOn.lua`)

Principes : une cible est un ennemi vivant, visible, dans la portée (60 studs) et dans le cône de
vision (70° d'ouverture totale, soit ±35° autour du regard). Un boss à portée passe toujours devant.

| Fonction | Rôle |
|---|---|
| `LockOn.pick(origin, facing, candidates, config?, current?)` | Choisit la cible. Score = 0,5 × proximité + 0,5 × alignement, plus 2 pour un boss. Hystérésis : la cible actuelle est gardée sauf si le meilleur score dépasse le sien de 25 %. |
| `LockOn.cycle(origin, facing, current, candidates, direction, config?)` | Bascule à gauche ou à droite par angle. Revient à l'autre bout de la liste. Ne filtre pas sur le cône. |
| `LockOn.shouldRelease(origin, target, config?)` | Lâche la cible si morte, devenue alliée, au-delà de 90 studs, ou masquée plus de 1,5 s. Renvoie la raison. |
| `LockOn.assistAim(origin, facing, target, strength, config?)` | Correction de visée mobile, en degrés signés. Au plus la moitié de l'écart, et jamais plus de ±15°. |

Écart avec la consigne initiale : `cycle` et `assistAim` prennent l'origine et le regard, sans lesquels
l'angle gauche/droite ne peut pas être mesuré.

Repère : le regard par défaut est -Z, la droite est +X (même convention que `Hitbox`).

## 2. Montures (`shared/data/MountData.lua`, `shared/logic/Mounts.lua`)

Neuf montures, de 1,5× à 2,4× la marche (16 studs/s). Chacune a une `source` textuelle (quête, achat,
butin ou capture) et un `price` en écus (0 si elle ne s'achète pas).

Règles :

- Invocation : 2 secondes. Un coup reçu pendant l'invocation l'annule (`Mounts.stepSummon`).
- Interdit en combat, dans une grotte et à l'intérieur (`Mounts.canMount`, raisons `in_combat`,
  `in_cave`, `indoors`).
- Vitesse de galop = `maxSpeedStudsPerSecond` × facteur de terrain. Marais 0,6, neige 0,7, sable 0,85,
  roche 0,9. La résistance de la monture réduit cette pénalité (une monture adaptée perd moins).
- Trot (galop refusé ou endurance nulle) = marche × facteur de terrain.
- Endurance : le galop la vide à 1 par seconde, le repos la recharge à `rechargePerSecond`. Chaque
  monture a son propre compteur. Un galop demandé à endurance nulle compte comme du repos.

Plafonds pour l'anti-triche : `Mounts.speedCap(state)` pour le joueur monté, `Mounts.maxSpeedCeiling()`
pour la borne globale (38,4 studs/s, lézard de Brasillon).

## 3. Planeur (`shared/logic/Glider.lua`)

Cas d'usage : les falaises du plateau (120 studs), qu'un joueur ne peut pas descendre sans dégâts.

- Déploiement possible après 0,4 s dans les airs, à au moins 12 studs du sol, avec de l'endurance.
- En vol, la vitesse de chute est limitée à 18 studs/s (9 studs/s à plat, 18 en piqué).
- Avance de 24 studs/s à plat, jusqu'à 40 studs/s en piqué.
- Endurance : 8 par seconde à plat, 16 en piqué. À zéro, le planeur décroche.
- Plafond d'altitude : 30 studs au-dessus du point de déploiement (les courants ascendants seuls font monter).
- Atterrissage (`Glider.landing`) : impact jusqu'à 18 studs/s sans dégât. Au-delà, dégât proportionnel
  jusqu'à 180 studs/s (dégât plein). Le jeu convertit la fraction en dégâts de chute.
- `Glider.step` découpe les longs pas en 1/30 s et s'arrête au premier contact avec le sol.
- `groundY` doit être tenu à jour par l'appelant (sol sous le joueur).

Les valeurs (`CONFIG` en tête de module) sont à valider en Studio.

## 4. Commandes d'administration (`shared/logic/AdminCommands.lua`)

Commandes : `/tp x y z`, `/give objet quantité`, `/kick joueur [raison]`, `/ban joueur durée|perm [raison]`,
`/mute joueur durée [raison]`, `/announce texte`, `/heal [joueur]`, `/setlevel joueur niveau`,
`/spawn monstre`.

Analyse stricte : une liste fermée de commandes, des mots typés (nom de joueur 3 à 20 caractères,
identifiant en minuscules, entiers bornés), des durées `30m`, `2h`, `7d` ou `perm` (ban seulement).
Bornes : coordonnées ±5000, quantité 1 à 999, niveau 1 à 100, ban 1 min à 365 j, mute 1 min à 7 j,
raison 120 caractères, annonce 200. Aucune évaluation de code : une charge utile est un simple texte.

Droits (`AdminCommands.authorize`) : fondés sur les UserId de `AdminPolicy` (jamais sur les noms).
Administrateur : tout. Modérateur (liste `moderatorIds` facultative) : `kick` et `mute` seulement.

Journal : `AdminCommands.auditLine(actorId, command, outcome, timestamp)` produit une ligne stable
(arguments triés) pour `AuditLog`. L'horodatage est injecté pour rester pur.

## 5. Remotes et services à créer

Remotes proposés (à ajouter dans `RemoteDefinitions.build`, juste avant le `}` final, après `DebugEcho`) :

```lua
		-- Montures, planeur et administration (W5_T3).
		{
			name = "MountSummon",
			kind = "function",
			args = { validators.string(1, 40) },
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "MountDismount",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "GliderDeploy",
			kind = "function",
			args = {},
			rate = { capacity = 4, refill = 1 },
		},
		{
			name = "AdminCommand",
			kind = "function",
			args = { validators.string(1, 300) },
			rate = { capacity = 5, refill = 0.5 },
		},
		{
			name = "MountChanged",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 1, refill = 1 },
		},
```

Services et contrôleurs à créer (ensuite, hors de cette tâche) :

- `src/server/services/MountService.lua` : état `Mounts` par joueur, `Mounts.canMount` / `startSummon` /
  `stepSummon`, endurance, remote `MountSummon`, `MountDismount`, `MountChanged`.
- `src/server/services/GliderService.lua` : état `Glider` par joueur, `groundY` depuis le terrain,
  `Glider.landing` pour les dégâts de chute, remote `GliderDeploy`.
- `src/server/services/AdminCommandService.lua` : `AdminCommands.parse`, `authorize` avec la config
  d'`AdminPolicy` (et les modérateurs), exécution, `AuditLog.record("admin_command", ...)` avec
  `auditLine`, remote `AdminCommand`.
- `src/client/controllers/LockOnController.lua` : construit les candidats depuis les monstres visibles,
  appelle `pick`, `cycle`, `shouldRelease`, puis `assistAim` sur tactile. N'envoie qu'un identifiant.
- `src/client/controllers/MountController.lua` et `GliderController.lua` : entrées et affichage, sans
  logique de règle.

## 6. Limites et points à traiter

- **Anti-triche (bloquant pour les montures et le planeur).** `AntiCheat.new()` fixe un plafond unique
  de 26 studs/s (× 1,25). Un loup (35,2), un cerf (32), un lézard (38,4) et le planeur (40) seraient
  pris pour des vitesses anormales et subiraient des retours en arrière. Il faut un plafond par
  joueur, par exemple un paramètre `speedCap` dans `detector:check`, alimenté par `Mounts.speedCap`
  (et une valeur de 40 pendant le planeur). `grantGrace` ne convient pas : il ne couvre que les téléportations.
  `AntiCheat.lua` n'appartient pas à cette tâche : modification à confier à son propriétaire.
- **Ciblage côté serveur.** `SkillTargeting` vise lui-même le plus proche ennemi et ignore toute cible
  envoyée par le client. Le verrouillage n'a donc d'effet que si le remote de compétence accepte un
  `targetId` optionnel, validé côté serveur (ennemi vivant, à portée). Non traité ici.
- **Planeur et chute.** Le plafond du planeur est 30 studs au-dessus du déploiement : il ne sert que
  pour les courants ascendants, qui n'existent pas encore dans le monde.
- **Valeurs de jeu non validées.** Toutes les valeurs (portées, endurances, vitesses, 2 s d'invocation,
  seuils d'atterrissage 18 et 180) sont des propositions à régler en Studio.
- **Ban et mute.** Les sanctions ne sont pas persistées ici : le service devra les enregistrer (DataStore)
  et les faire respecter à la connexion.
- **Modérateurs.** La liste `moderatorIds` n'existe pas dans `AdminPolicy.Config` ; elle est acceptée
  en plus. Elle doit être ajoutée à la configuration serveur si le besoin est confirmé.

## Tests

Suites Lune : `LockOn` (48), `Mounts` (40), `Glider` (33), `AdminCommands` (45). Tous passent.
Commandes : `lune run tools/lune/run_tests <filtre>`.
