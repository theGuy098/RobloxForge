# Rapport W5_T3_gameplay_misc : verrouillage, montures, planeur, administration

Suggestions : #33, #48, #49, #106. Statut : OK pour la logique pure et les tests Lune. Rien n'est branché
ni validé en Studio.

## 1. Fichiers créés (et seulement ceux-là)

- `src/shared/logic/LockOn.lua`
- `tests/LockOn.spec.lua`
- `src/shared/logic/Mounts.lua`
- `src/shared/data/MountData.lua`
- `tests/Mounts.spec.lua`
- `src/shared/logic/Glider.lua`
- `tests/Glider.spec.lua`
- `src/shared/logic/AdminCommands.lua`
- `tests/AdminCommands.spec.lua`
- `docs/gameplay_divers.md`
- `docs/rapports_agents/W5_T3_gameplay_misc.md` (ce fichier)

Aucun fichier existant n'a été modifié. Aucun fichier interdit (init, default.project.json,
RemoteDefinitions.lua, journal.md) n'a été touché.

## 2. Comportement résumé

- **LockOn** : `pick` (score proximité + alignement, boss prioritaire, hystérésis 25 %), `cycle`
  (gauche/droite par angle, bouclage), `shouldRelease` (mort, allié, 90 studs, obstacle > 1,5 s),
  `assistAim` (au plus la moitié de l'écart, borné à ±15°). Cône de 70° d'ouverture totale.
- **Mounts** : 9 montures (1,5× à 2,4× la marche), `canMount` (combat, grotte, intérieur refusés),
  `speed` avec pénalité de terrain adoucie par la résistance, endurance du galop, invocation de 2 s
  annulable par un coup. `speedCap` et `maxSpeedCeiling` pour l'anti-triche.
- **Glider** : chute limitée à 18 studs/s, avance 24 à 40 studs/s selon l'inclinaison, endurance
  8 à 16 par seconde, plafond 30 studs au-dessus du déploiement, `landing` (sans dégât jusqu'à
  18 studs/s). Déploiement après 0,4 s dans les airs et à 12 studs du sol.
- **AdminCommands** : analyse stricte de 9 commandes, bornes et formats vérifiés, durées `m`, `h`, `d`,
  `perm` (ban seulement), droits par UserId (admin : tout ; modérateur : kick et mute), ligne
  d'audit stable avec horodatage injecté.

## 3. Lignes de branchement à faire par l'orchestrateur

Rien dans `src/client/init.client.lua`, `src/server/init.server.lua` ou `default.project.json` n'est requis
pour cette tâche : les modules sont purs et ne sont encore appelés par personne.

Remotes à ajouter dans `src/shared/data/RemoteDefinitions.lua`, dans la liste retournée par
`RemoteDefinitions.build`, juste après l'entrée `DebugEcho` (avant le `}` qui ferme la liste) :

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

Services à créer ensuite (hors de cette tâche) : `MountService`, `GliderService`,
`AdminCommandService` (côté serveur), `LockOnController`, `MountController`, `GliderController`
(côté client). Détails dans `docs/gameplay_divers.md`, section 5.

## 4. Résultats des commandes

Commandes exécutées depuis `/home/user/RobloxForge` :

| Commande | Résultat |
|---|---|
| `lune run tools/lune/run_tests LockOn` | 48 passés, 0 échoué (exigé : 25) |
| `lune run tools/lune/run_tests Mounts` | 40 passés, 0 échoué (exigé : 20) |
| `lune run tools/lune/run_tests Glider` | 33 passés, 0 échoué (exigé : 15) |
| `lune run tools/lune/run_tests AdminCommands` | 45 passés, 0 échoué (exigé : 25, dont injections) |
| `stylua` (9 fichiers) | formaté |
| `selene` (9 fichiers) | 0 erreur, 5 avertissements dans les specs (globales TestEZ, comme les autres specs) |
| `luau-lsp analyze` (5 modules + 4 specs) | aucune erreur de type ; seuls les `UnknownGlobal` TestEZ dans les specs, comme `AdminPolicy.spec.lua` |

Total de cette tâche : 166 tests, tous passés.

Le sourcemap Rojo a été généré hors dépôt (dans le dossier scratchpad de la session) pour ne pas
toucher à `sourcemap.json`.

## 5. Limites, points fragiles, à valider en Studio

- **Anti-triche : bloquant pour montures et planeur.** `AntiCheat.new()` fixe un plafond global de
  26 studs/s (× 1,25 = 32,5). Le loup (35,2), le cerf (32 : passe), la bête des neiges (33,6), le lézard
  (38,4) et le planeur (40) dépassent ce plafond et seraient ramenés en arrière. Il faut un plafond par
  joueur dans `AntiCheat` (non modifié ici : fichier hors liste). `grantGrace` ne convient pas.
- **Ciblage serveur.** `SkillTargeting` ignore la cible envoyée par le client. Le verrouillage ne fera
  effet qu'avec un `targetId` optionnel et validé dans le remote de compétence (non traité).
- **Signatures élargies.** `LockOn.cycle` prend `origin` et `facing` en plus (sans eux, le sens gauche/droite
  ne se mesure pas). `LockOn.pick` prend un 5e argument optionnel `current` (hystérésis). Aucun appel
  existant n'est cassé, car le module est nouveau.
- **Valeurs non validées** : portées, cône, endurances, vitesses, 2 s d'invocation, seuils de chute
  (18 et 180 studs/s), plafond de 30 studs. Toutes sont des propositions.
- **Pas de persistance.** Les sanctions (ban, mute), les montures possédées et l'endurance ne sont pas
  sauvegardées. Le service devra les écrire dans le profil.
- **`AdminCommands.authorize`** accepte une liste `moderatorIds` absente de `AdminPolicy.Config`. Il faut
  l'ajouter à la configuration serveur si ce rôle est retenu.
- **Repère.** Les angles supposent le regard par défaut à -Z et la droite à +X, comme `Hitbox`. À vérifier
  en Studio avec la caméra réelle.
- **Non testé en moteur.** Aucun test dans Studio : pas de vrai terrain, pas de vraie physique, pas de
  vraie caméra. Les tests portent sur la logique seule.
