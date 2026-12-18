# Intégration de la console d'administration (W16_T5)

La console d'administration est livrée **inactive**. Elle ne s'active qu'en renseignant un UserId dans
`src/shared/data/AdminConfig.lua` **et** en mettant le drapeau `features.admin` à `true`. Aucun identifiant
n'est écrit dans le dépôt.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/AdminFlow.lua` | Déroulé pur : droits, analyse, rejeu, cadence, exécution protégée, journal. Testé sous Lune (`tests/AdminFlow.spec.lua`). |
| `src/shared/logic/AdminCommands.lua` | Analyse stricte d'une ligne `/commande ...` (déjà existant, inchangé). |
| `src/shared/logic/AdminPolicy.lua` | Droits fondés sur les UserId (déjà existant, inchangé). |
| `src/shared/data/remotes/Admin.lua` | Remote `AdminCommand` (client vers serveur, fonction, une chaîne de 1 à 200 caractères). Déclaré seulement si la console est active. |
| `src/server/services/AdminService.lua` | Branche les actions réelles sur les API de service existantes et répond au remote. |

## 2. Activation (à faire par l'orchestrateur ou le créateur)

1. Ouvrir le profil Roblox du créateur, relever le nombre de `roblox.com/users/<UserId>/profile`, puis le
   placer dans `adminUserIds` de `src/shared/data/AdminConfig.lua`. Ne jamais écrire un nom de compte.
2. Ajouter le drapeau dans `src/shared/data/ServerConfig.lua`, dans `features` :
   ```lua
   admin = false, -- console d'administration : à activer après renseignement de AdminConfig.adminUserIds
   ```
3. Brancher le service dans `src/server/init.server.lua`, après le bloc `startFeature("training", ...)` :
   ```lua
   startFeature("admin", "AdminService", function()
   	return require(script.services.AdminService)
   end)
   ```
4. Brancher le remote dans `src/shared/data/RemoteDefinitionsExtra.lua`, dans la table `builders`, juste après
   la ligne `require("./remotes/House") :: any,` :
   ```lua
   require("./remotes/Admin") :: any,
   ```

Tant qu'une de ces conditions manque, rien ne démarre et aucun remote n'existe :
- `features.admin` absent ou faux : `startFeature` ne charge pas le service, et le builder `Admin.lua`
  ne déclare aucun remote ;
- `adminUserIds` vide : le builder ne déclare aucun remote, et `AdminService.start` journalise
  `admin_inactive` puis s'arrête sans enregistrer de handler ;
- aucun branchement dans `RemoteDefinitionsExtra` : le remote n'est pas créé.

## 3. Commandes

| Commande | Effet | État |
|---|---|---|
| `/give <objet> <quantité>` | `ecus` : donne des écus (`ProgressionService.grant`). Sinon : matériau (`ForgeService.addMaterial`). 1 à 999. | Disponible |
| `/kick <joueur> [raison]` | Expulse un joueur présent. Refuse de cibler un administrateur. | Disponible |
| `/heal [joueur]` | Remet la vie au maximum (le joueur lui-même par défaut). | Disponible |
| `/tp <x> <y> <z>` | Déplace le personnage ; accorde 3 s à l'anti-triche avant le déplacement. Coordonnées dans ±5000. | Disponible |
| `/ban`, `/mute`, `/announce`, `/setlevel`, `/spawn` | Analyse validée, mais aucune API de service n'existe encore : réponse « unavailable ». | Non disponible |

## 4. Règles de sécurité

- Un non-administrateur est refusé **en silence** : le serveur ne répond rien, et la tentative est journalisée
  avec son UserId et le motif `not_admin`.
- Aucun nom envoyé par le client ne décide d'un droit. Les modérateurs n'existent pas dans cette console :
  seuls les UserId de `adminUserIds` ont accès.
- Chaque action exécutée (et chaque refus signalé) est journalisée par `AuditLog` (`admin_command`) avec
  l'identité de l'administrateur et le résultat.
- Rejeu : une ligne identique dans les 2 s précédentes est refusée (code `replay`).
- Cadence : au plus 5 actions par fenêtre de 10 s (code `rate_limited`), et le remote lui-même limite
  les appels (seau à jetons, capacité 3, recharge 0,5/s).
- Une erreur dans une action est isolée (`pcall`) ; le client reçoit un code, jamais le détail.

## 5. Limites

- Rien n'est testé en Studio. Les actions `kick`, `heal` et `tp` dépendent du comportement réel de
  Roblox (`Player:Kick`, `Model:PivotTo`, `Humanoid.Health`) à valider.
- Le remote est une fonction : un administrateur reçoit `{ ok, reason }` ; un joueur sans droit ne reçoit rien.
- Les actions `ban`, `mute`, `announce`, `setlevel` et `spawn` demandent une API de service dédiée
  (persistance des sanctions, annonce globale, niveau, apparition de monstre) avant d'être branchées.
