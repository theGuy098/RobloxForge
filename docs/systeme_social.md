# Système social : groupes, guildes et chat

Statut : logique pure et réglages écrits et testés hors Studio (Lune). Aucun remote n'est encore déclaré,
aucun service ni contrôleur n'est branché. Tout ce qui touche au réseau ou au texte reste à valider en Studio.

Modules concernés :
- `src/shared/logic/Party.lua` : groupes (tests : `tests/Party.spec.lua`, 59 tests)
- `src/shared/logic/Guild.lua` : guildes (tests : `tests/Guild.spec.lua`, 70 tests)
- `src/shared/logic/ChatChannels.lua` : canaux de chat (tests : `tests/ChatChannels.spec.lua`, 39 tests)
- `src/shared/data/SocialConfig.lua` : tous les chiffres, marqués « proposition » quand ils restent à valider

## Principes
- Le serveur décide de tout. Le client n'envoie que des intentions (inviter, quitter, écrire…), validées une à une.
- Les modules purs ne lisent ni `game`, ni les services, ni l'horloge : `now` (secondes) et les distances sont fournis par l'appelant.
- Chaque opération renvoie `(true, nouvel état)` ou `(false, raison)`. L'état reçu n'est jamais modifié.

## 1. Groupes (`Party`)
- Taille maximale : 5 membres. Une invitation en attente compte comme une place réservée.
- Invitation valable 60 s. À exactement 60 s elle est expirée.
- Seul le chef peut exclure et transmettre la direction. Les membres peuvent inviter, sauf si
  `SocialConfig.party.membersCanInvite` vaut faux.
- Le chef qui part transmet la direction au membre le plus ancien. Le dernier membre qui part dissout le groupe.
- Partage d'XP (`Party.xpShare`) : éligibles = le tueur et les membres à 150 studs au plus. Chaque éligible reçoit
  l'XP du monstre × (1 + bonus), bonus = +10 % par éligible supplémentaire, plafonné à +40 %.
  **Interprétation à valider** : l'XP n'est pas divisée entre les membres. Une division absorberait le bonus de groupe
  et ferait passer chaque part sous l'XP solo, ce que le cahier des charges interdit. Un tueur hors groupe reçoit l'XP solo.
- Butin (`Party.nextLooter`) : `free` (nil : premier qui ramasse), `roundRobin` (tour à tour dans l'ordre d'arrivée,
  curseur porté par l'appelant), `leaderChoice` (le chef). Déterministe.

## 2. Guildes (`Guild`)
### Nom
- 3 à 20 caractères une fois les accents retirés. Lettres, chiffres, espaces simples et tirets seulement.
- Refusé s'il contient un mot de `SocialConfig.guild.bannedWords` après normalisation : sans casse, sans accents,
  leetspeak simple (`4dm1n` → `admin`), lettres répétées réduites (`moddoo` → `modo`).
- L'unicité du nom n'est PAS vérifiée par le module : le service doit comparer `Guild.comparisonKey(name)` dans son magasin.

### Rangs et permissions

| Rang | Niveau | Inviter | Exclure | Promouvoir | Retirer du coffre | Message du jour |
|---|---|---|---|---|---|---|
| chef | 4 | oui | oui | oui | oui (100 000 écus / 50 objets par jour) | oui |
| officier | 3 | oui | oui | non | oui (20 000 / 20) | oui |
| membre | 2 | non | non | non | oui (2 000 / 5) | non |
| recrue | 1 | non | non | non | non | non |

- Tout membre peut déposer, sans limite.
- Un rang n'agit que sur les rangs strictement inférieurs. Le chef ne peut être exclu par personne.
- Promotion : d'un seul rang à la fois, jamais au rang du chef (passage par `transferLeadership`).
- Journal : 100 entrées au plus, les plus anciennes sont retirées.

### Coffre
- Représentation plate compatible `Transaction` : clé `ecus` pour les écus, `item:<id>` pour les objets.
- Retraits plafonnés **par joueur et par jour**, selon son rang. Le compteur repart à zéro quand le jour change
  (jour = `floor(now / 86400)`).

### Niveau, taille et succession
- Niveau selon l'XP cumulée : seuils `{0, 1000, 3000, 6000, 10000, 15000, 21000, 28000, 36000, 45000}` (proposition).
- Taille : 50 au départ, +5 par niveau, plafonnée à 100.
- Succession : si le chef n'a pas été actif depuis 14 jours, la direction passe au membre actif le plus gradé, puis au
  plus ancien, puis au plus petit identifiant. Sans membre actif, rien ne change. L'activité est signalée par `Guild.touch`.

## 3. Chat (`ChatChannels`)
### Canaux et commandes

| Canal | Commande | Destinataires |
|---|---|---|
| local | (défaut) | joueurs à 120 studs au plus de l'émetteur |
| groupe | `/p` | membres du même groupe |
| guilde | `/g` | membres de la même guilde |
| commerce | `/t` | tout le serveur |
| système | aucune | annonces du serveur uniquement |

### Règles
- Normalisation : espaces réduits, bords coupés, caractères de contrôle retirés. Longueur 1 à 200 caractères (UTF-8).
- Cadence : rafale de 4 messages, puis 1 message toutes les 1,5 s (seau à jetons). Un refus pour cadence ne consomme rien.
- Anti-spam : le troisième message identique d'affilée est refusé et déclenche un mute de 30 s.
- Blocage : un destinataire qui a bloqué l'émetteur ne reçoit pas ses messages (`ChatChannels.isBlocked`).

## 4. Exigences de sécurité (à respecter côté service)
1. **Filtrage du texte obligatoire.** `ChatChannels.needsFilter` est toujours vrai. Chaque message de chat, le nom de guilde
   et le message du jour passent par `TextService:FilterStringAsync(texte, idEmetteur)`. Pour chaque destinataire, le texte
   est ensuite obtenu avec `GetChatForUserAsync(idDestinataire)`. À vérifier : les noms exacts de ces méthodes dans l'API courante.
   Un texte non filtré n'est jamais envoyé à un autre joueur.
2. **Distances calculées par le serveur** à partir des positions des personnages. Les distances envoyées par le client sont ignorées.
3. **Horloge serveur** : `now` vient d'une source serveur (`workspace:GetServerTimeNow()` à vérifier), jamais du client.
4. **Validation des arguments** de chaque remote avec `Validators` avant tout appel au module, puis `RemoteGuard` pour la cadence.
5. **Identifiants** : un joueur ne peut agir qu'en son nom. Les identifiants cibles sont des entiers positifs (`Validators.integer(1)`).
6. **Pas de persistance ici** : les groupes sont éphémères (un serveur). Les guildes et les listes de blocage devront être
   stockées dans le profil ou un magasin dédié, avec une version de schéma et une migration (voir `docs/serveurs.md`).
7. **Journal d'audit** : les refus de permission répétés et les mutes sont à journaliser via `AuditLog`.

## 5. Remotes proposés (non déclarés)
À ajouter plus tard dans `src/shared/data/RemoteDefinitions.lua`, avec leur cadence. Aucun n'est déclaré aujourd'hui.

| Remote | Arguments (validateurs) | Cadence proposée |
|---|---|---|
| `PartyInvite` | `targetUserId` : integer(1) | 5 / 10 s |
| `PartyRespondInvite` | `accept` : boolean | 5 / 10 s |
| `PartyLeave` | aucun | 2 / 10 s |
| `PartyKick` | `targetUserId` : integer(1) | 5 / 10 s |
| `PartyPromote` | `targetUserId` : integer(1) | 5 / 10 s |
| `PartySetLoot` | `mode` : oneOf(free, roundRobin, leaderChoice) | 5 / 10 s |
| `GuildCreate` | `name` : string(3, 60) (la longueur réelle est vérifiée par le module) | 1 / 60 s |
| `GuildInvite` | `targetUserId` : integer(1) | 5 / 10 s |
| `GuildRespondInvite` | `accept` : boolean | 5 / 10 s |
| `GuildLeave` | aucun | 2 / 10 s |
| `GuildKick` | `targetUserId` : integer(1) | 5 / 10 s |
| `GuildPromote` | `targetUserId` : integer(1) | 5 / 10 s |
| `GuildTransfer` | `targetUserId` : integer(1) | 2 / 30 s |
| `GuildSetMotd` | `text` : string(0, 560) (560 octets pour 140 caractères UTF-8) | 2 / 30 s |
| `GuildBank` | `kind` : oneOf(deposit, withdraw), `ecus` : optional integer(1), `itemId` : optional string(1, 40), `count` : optional integer(1, 999) | 10 / 10 s |
| `ChatSend` | `text` : string(1, 800) (200 caractères UTF-8 au plus), `senderGroupId`/`senderGuildId` non envoyés par le client | 4 / 6 s |
| `ChatBlock` | `targetUserId` : integer(1) | 5 / 30 s |
| `ChatUnblock` | `targetUserId` : integer(1) | 5 / 30 s |

Notes :
- `GuildBank` est aplati (un objet par appel) : `Validators` n'a pas de validateur de table. Le lot complet n'est pas accepté d'un coup.
- Le service déduit `groupId` et `guildId` de l'état serveur du joueur. Le client ne les envoie jamais pour le chat.

## 6. À faire en Studio (non testé hors Studio)
- Garder le groupe dans le même serveur après une téléportation ou une mort ; vérifier l'annulation des invitations à la déconnexion.
- Mesurer le partage d'XP réel sur un monstre tué à plusieurs : le bonus de +40 % est-il lisible et équilibré ?
- Appels `TextService` : vérifier les noms exacts des méthodes, le filtrage par destinataire et le comportement hors Studio.
- Affichage du chat : canaux, couleurs, bulles au-dessus des personnages, défilement sur mobile.
- Cadence et mute : tester avec un vrai client, y compris la reprise après le délai de 30 s.
- Tous les chiffres de `SocialConfig` (marqués « proposition ») sont à valider par l'équilibrage et la modération.
- La liste `bannedWords` est un exemple : elle doit être remplacée par la liste de modération validée.
