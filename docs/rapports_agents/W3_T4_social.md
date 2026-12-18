# Rapport W3_T4_social : groupes, guildes et chat (suggestions #70, #71, #72)

## 1. Fichiers créés (aucun fichier existant modifié)
- `src/shared/logic/Party.lua`
- `tests/Party.spec.lua`
- `src/shared/logic/Guild.lua`
- `tests/Guild.spec.lua`
- `src/shared/logic/ChatChannels.lua`
- `tests/ChatChannels.spec.lua`
- `src/shared/data/SocialConfig.lua`
- `docs/systeme_social.md`
- `docs/rapports_agents/W3_T4_social.md`

## 2. Comportement
- **Party** : groupe de 5 au plus, invitations valables 60 s, chef transmissible (succession au plus ancien membre),
  dissolution au dernier départ, exclusion réservée au chef, partage d'XP entre membres à 150 studs ou moins avec bonus
  de +10 % par membre supplémentaire (plafond +40 %), butin `free` / `roundRobin` / `leaderChoice`. Chaque opération
  renvoie un nouvel état.
- **Guild** : nom validé (3 à 20 caractères, accents acceptés, mots interdits après normalisation leetspeak / casse /
  lettres répétées), rangs chef / officier / membre / recrue avec permissions explicites, invitations, exclusion et
  promotion hiérarchiques, transmission de direction, coffre à plat compatible `Transaction` avec plafonds de retrait
  par rang et par jour, niveau et XP de guilde, message du jour (140 caractères), journal borné à 100 entrées,
  succession automatique après 14 jours d'inactivité du chef.
- **ChatChannels** : canaux local (120 studs), groupe, guilde, commerce, système (réservé au serveur). Commandes
  `/l /p /g /t`. Normalisation, longueur 1 à 200, cadence (rafale 4, un message toutes les 1,5 s), anti-spam
  (3e message identique d'affilée → mute 30 s), blocage, `needsFilter` toujours vrai.
- **SocialConfig** : tous les chiffres, marqués « proposition » quand ils restent à valider.

## 3. Lignes de branchement pour l'orchestrateur
Aucune. Aucun remote n'est déclaré et aucun module existant n'est modifié. Les modules sont purs et ne sont
appelés par rien pour l'instant. Les remotes proposés (`docs/systeme_social.md`, section 5) restent à déclarer plus tard
dans `src/shared/data/RemoteDefinitions.lua`, après validation.

## 4. Résultats des vérifications
- `lune run tools/lune/run_tests Party` : 59 passés, 0 échoué.
- `lune run tools/lune/run_tests Guild` : 70 passés, 0 échoué.
- `lune run tools/lune/run_tests ChatChannels` : 39 passés, 0 échoué.
- Total : 168 tests, 0 échoué. Seuils demandés : Party ≥ 30, Guild ≥ 30, ChatChannels ≥ 25.
- `stylua` appliqué aux fichiers créés.
- `selene` : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : aucune erreur sur les modules. Les specs n'affichent que les globales TestEZ
  (`describe`, `it`, `expect`), comme les autres specs du dépôt.

## 5. Choix d'interprétation à valider
1. **Partage d'XP** : chaque éligible reçoit l'XP × (1 + bonus) sans division. Une division rendrait le bonus inutile
   et ferait passer les parts sous l'XP solo, ce que le cahier des charges interdit. Si le design attend une division, il
   faut revoir `Party.xpShare`.
2. **Invitation** : valable tant que `now - sentAt < 60`. À 60 s pile, elle est expirée.
3. **Groupe plein** : les invitations en attente comptent comme des places réservées.
4. **Succession de guilde** : le successeur doit lui-même être actif sur la fenêtre de 14 jours.
5. **Mute** : le troisième message identique d'affilée est refusé et déclenche le mute. Il consomme un jeton de cadence.

## 6. Limites, points fragiles et reste à valider en Studio
- **Filtrage du texte** : le module ne filtre rien. Chat, nom de guilde et message du jour DOIVENT passer par
  `TextService:FilterStringAsync` côté serveur, avant tout envoi à un autre joueur (exigence documentée dans le module
  et dans `docs/systeme_social.md`). Les noms exacts des méthodes d'API sont à vérifier en Studio.
- **Unicité des noms de guilde** : non vérifiée ici. Le service doit comparer `Guild.comparisonKey`.
- **Persistance** : rien n'est sauvegardé. Les guildes et les blocages demandent une version de schéma et une migration.
- **Horloge** : `now` doit venir d'une source serveur (`workspace:GetServerTimeNow()` à vérifier), jamais du client.
- **Distances** : doivent être calculées par le serveur à partir des positions.
- **Liste de mots interdits** : exemple seulement, à remplacer par la liste de modération.
- **Chiffres d'équilibrage** : tous à valider (`SocialConfig`).
- **Non testé en Studio** : aucun comportement réseau, TextService, affichage du chat ou rendu mobile n'a été vérifié.
