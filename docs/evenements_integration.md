# Évènements mondiaux : annonce serveur et bandeau client (W15_T7)

Annonce seulement : boss mondial à horaire fixe et saisons. Aucun monstre n'apparaît, et aucun combat n'est modifié.
**Désactivé** : `ServerConfig.features.worldEvents = false` (à ajouter, voir §4). Rien ne démarre tant que ce drapeau est coupé.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/WorldEventFlow.lua` | Pur. `snapshot(now, bosses?, killedAt?)` calcule ce qui est affiché ; `keyOf(snapshot)` donne l'empreinte pour ne renvoyer que les changements. Contient la liste `WorldEventFlow.bosses` (planning proposé de `docs/donjons_evenements.md` §2). |
| `tests/WorldEventFlow.spec.lua` | 30 tests : pré-alerte, alerte, apparition, mort, saisons, passage à l'heure d'été, horloge qui recule, instants invalides, empreinte. |
| `src/shared/data/remotes/WorldEvents.lua` | Déclare la remote `WorldEventState` (serveur vers client). |
| `src/server/services/WorldEventService.lua` | Calcule l'état chaque seconde, envoie à la connexion (délai de 3 s) et à chaque changement d'empreinte. Expose `clock` (horloge injectable, `os.time` par défaut) et `recordKill(bossId, at?)`. |
| `src/client/controllers/WorldEventController.lua` | Écoute `WorldEventState`. Expose `start()`, `current()` et `onChanged(callback)` (renvoie la fonction de désabonnement). N'affiche rien. |
| `src/client/ui/WorldEventBanner.lua` | Bandeau sous le haut de l'écran, textes via `Strings.get`. |

## 2. Comportement

Le boss montré est choisi ainsi : une fenêtre ouverte l'emporte sur une préparation ; ensuite le début le plus proche ; à égalité, l'ordre de la liste.

| Phase | Quand | Texte (clé `ui_evenement_*`) |
|---|---|---|
| `prealerte` | 10 min à 1 min avant l'apparition | « Boss mondial dans N min : NOM » |
| `alerte` | moins de 1 min avant l'apparition | « Boss mondial dans moins d'une minute : NOM » |
| `apparition` | pendant la fenêtre de 25 min | « Boss mondial : NOM est là, il reste N min » |
| `mort` | boss tué pendant sa fenêtre (`recordKill`) | « Boss mondial : NOM a été vaincu » |

- Sans boss, le bandeau affiche la saison en cours (« Événement en cours : NOM ») s'il y en a une.
- Les minutes affichées sont arrondies au-dessus. Une empreinte ne change que si la phase, la minute affichée ou la saison change : pas de flot de messages.
- Un instant invalide (NaN, infini, non-nombre) donne un état vide sans erreur.
- Tout est en UTC : aucun décalage au changement d'heure (testé le 29 mars 2026).

## 3. Textes à ajouter (non faits ici, `Strings.lua` non modifié)

Les clés ci-dessous sont absentes de `Strings.lua` et de `StringsEn.lua`. Tant qu'elles manquent, `Strings.get` renvoie la clé brute. Ajouter ces clés aux **deux** tables (`Locale.verify` contrôle la parité) :

| Clé | Français | Arguments (dans l'ordre) |
|---|---|---|
| `ui_evenement_prealerte` | `Boss mondial dans %d min : %s` | minutes, nom |
| `ui_evenement_alerte` | `Boss mondial dans moins d'une minute : %s` | nom |
| `ui_evenement_apparition` | `Boss mondial : %s est là, il reste %d min` | nom, minutes |
| `ui_evenement_mort` | `Boss mondial : %s a été vaincu` | nom |
| `ui_evenement_saison` | `Événement en cours : %s` | nom de la saison |

Attention à l'ordre des arguments : `ui_evenement_prealerte` prend les minutes en premier, `ui_evenement_apparition` le nom en premier.

## 4. Branchements (à faire par l'orchestrateur)

Voir le rapport `docs/rapports_agents/W15_T7_evenements.md`, section 3, pour les lignes exactes.

## 5. Limites

- Aucun test Roblox Studio : le bandeau (taille, position par rapport à la BossBar et au ZoneTitle), la réception de la remote après la connexion et le délai de 3 s restent à valider.
- `recordKill` n'est appelé par personne : le combat ne signale pas encore la mort d'un boss mondial. Sans cet appel, le bandeau n'affiche jamais « vaincu ».
- Les trois boss du planning ne sont pas validés par le design. Leur liste est dans `WorldEventFlow.bosses` ; elle deviendra un fichier de données si le design la retient.
- Les saisons sont affichées par leur nom seulement. Le décor et les quêtes liés (`SeasonEventData`) ne sont pas branchés.
