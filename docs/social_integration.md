# Intégration des services sociaux (groupes et chat filtré)

Périmètre : W9_T3. Groupes (parties) et chat, côté serveur et client. Les guildes ne sont pas
branchées ici (pas de service de guilde ni de persistance). Rien n'est encore déclaré dans
`RemoteDefinitions` : les lignes ci-dessous sont à brancher par l'orchestrateur.

## 1. Fichiers

| Fichier | Rôle |
|---|---|
| `src/shared/logic/SocialFlow.lua` | Orchestration pure : groupes, invitations, anti-spam, horloge injectée. |
| `src/shared/data/remotes/Social.lua` | Définitions des remotes groupe et chat (builder `(validators) -> {Definition}`). |
| `src/server/services/PartyService.lua` | Couche Roblox des groupes : handlers, état en mémoire, diffusion `PartyState`. |
| `src/server/services/ChatService.lua` | Couche Roblox du chat : routage `ChatChannels`, filtrage `TextService`, diffusion `ChatMessage`. |
| `src/client/controllers/SocialController.lua` | Écoute `PartyState` et `ChatMessage`, abonnements, envois. |
| `tests/SocialIntegration.spec.lua` | 14 tests de l'orchestration, sur un faux serveur (horloge et joueurs simulés). |

## 2. Remotes

| Nom | Type | Arguments | Cadence (capacité / recharge par s) |
|---|---|---|---|
| `PartyInvite` | event | `targetUserId` : entier ≥ 1 | 5 / 0,5 |
| `PartyRespond` | event | `accept` : booléen | 5 / 0,5 |
| `PartyLeave` | event | aucun | 2 / 0,2 |
| `PartyKick` | event | `targetUserId` : entier ≥ 1 | 5 / 0,5 |
| `PartyState` | serverEvent | charge utile d'état (voir 4) | 1 / 1 |
| `ChatSend` | event | `text` : chaîne de 1 à 800 octets (200 caractères UTF-8 au plus) | 6 / 1 |
| `ChatMessage` | serverEvent | charge utile de message (voir 4) | 1 / 1 |

Le client n'envoie ni identifiant de groupe ni canal destinataire : le serveur les déduit de son état.

## 3. Règles appliquées

- **Groupe** : taille maximale `SocialConfig.party.maxSize`, invitations en attente comprises.
- **Invitation** : valable `SocialConfig.invite.ttlSeconds` (expire à exactement ce délai).
- **Invitations** : un joueur ne peut pas s'inviter lui-même, ni inviter une cible déjà dans un autre groupe.
- **Anti-spam d'invitations** : au plus 5 invitations par joueur sur 30 s (constantes `INVITE_LIMIT` et
  `INVITE_WINDOW` dans `SocialFlow.lua`, proposition, à déplacer dans `SocialConfig.invite`).
- **Acceptation** : une seule invitation à la fois. Accepter retire les autres invitations du joueur.
- **Exclusion** : réservée au chef. **Chef sortant** : succession au membre le plus ancien.
- **Déconnexion** : le joueur quitte son groupe (`Players.PlayerRemoving`). Dernier départ : groupe dissous.
- **Chat** : `ChatChannels.route` applique la portée, la cadence (rafale 4, 1 message / 1,5 s),
  l'anti-spam (mute 30 s après 3 messages identiques) et les commandes `/l /p /g /t`.
  Le canal guilde est refusé faute de guilde.

## 4. Charges utiles

- `PartyState` : `{ inParty, members = { {userId, name} }, leaderId, lootMode, invitedBy?, reason? }`.
  `reason` n'est présent que pour le joueur dont l'action vient d'être refusée.
- `ChatMessage` : `{ channel, senderId, senderName, text }`. Un message système a `channel = "system"`
  et `senderId = 0`.

## 5. Filtrage du texte

- Le texte passe par `TextService:FilterStringAsync(body, senderId)` dans `ChatService` uniquement,
  après le routage (donc après les contrôles de cadence et de mute).
- Chaque destinataire reçoit la version `GetChatForUserAsync(destinataireId)`. Un destinataire pour
  lequel Roblox ne renvoie rien ne reçoit pas le message.
- Si le filtrage échoue, le message est refusé et l'échec est journalisé (`chat_filter_failed`).

## 6. Branchement (à faire par l'orchestrateur)

Voir `docs/rapports_agents/W9_T3_social.md`, section 3, pour les lignes exactes.

## 7. À valider en Studio

- Noms exacts de l'API : `FilterStringAsync`, `GetChatForUserAsync`, `Players:GetPlayerByUserId`.
- Horloge : `os.clock()` est utilisé comme instant serveur, comme le reste des remotes. À comparer avec
  `workspace:GetServerTimeNow()` si les délais d'invitation paraissent faux.
- Distances du canal « local » : calculées à partir de `HumanoidRootPart`, sans vérification de la
  présence du personnage au moment de l'envoi.
- Affichage : le client ne fait aucun rendu. L'interface de chat et de groupe reste à écrire.
