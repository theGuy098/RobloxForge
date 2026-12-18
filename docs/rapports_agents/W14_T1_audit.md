# Rapport W14_T1_audit : audit sécurité et robustesse des nouveaux services et remotes

## 1. Fichiers créés (aucun fichier existant modifié)

- `docs/audit_nouveaux_services.md` (nouveau) : audit complet, constats classés avec fichier:ligne et correctif.
- `tests/RemotesAudit.spec.lua` (nouveau) : 15 tests statiques sur les remotes déclarés.
- `docs/rapports_agents/W14_T1_audit.md` (ce rapport).

## 2. Comportement

Audit par lecture des dix services listés, des modules `src/shared/data/remotes/*.lua` et de la garde
`RemoteService`. Chaque entrée client a été examinée sur six points : validateurs, cadence, autorité serveur,
nettoyage à la déconnexion, erreurs isolées, double dépense ou récompense.

Le test vérifie, sur la liste construite par `RemoteDefinitions.build` : unicité des noms, présence des remotes
des nouveaux services, cadences positives, validateur pour chaque argument, refus d'une chaîne de 10 000
caractères et d'une table par tout validateur client vers serveur, et bornes de ChatSend, QuestTrack,
TutorialSkip, DialogueChoose, CinematicSeen, PartyRespond, PartyInvite, PartyKick.

Constats par gravité : **1 CRITIQUE**, **6 MOYENS**, **8 FAIBLES**.

- CRITIQUE C1 : XP de dialogue répétable (`DialogueService.lua:127-153` et choix `giveXp` sans marque « déjà
  accordé » dans `DialogueTrees.lua`). Bloquant avant d'activer `dialogue`.
- MOYENS : consommables de quête jamais accordés (M1), boucle du tutoriel sans `pcall` (M2), cinématique marquée
  vue sans lecture (M3), positions client pour les portées (M4), annulation de profil après flush non confirmé à
  valider (M5), remotes de montures non branchés (M6).

Aucun constat DANGEREUX sur la production actuelle : tous les drapeaux concernés sont coupés dans
`ServerConfig.features`.

## 3. LIGNES DE BRANCHEMENT À FAIRE par l'orchestrateur

Aucune ligne n'est nécessaire pour les deux fichiers créés (le test se charge via `Loader`).

Optionnel, à faire après stabilisation de W13 (`Mounts.lua` est non suivi par git) : dans
`src/shared/data/RemoteDefinitionsExtra.lua`, après la ligne 21 (`require("./remotes/Dialogue") :: any,`), ajouter :

```lua
	require("./remotes/Mounts") :: any,
```

Sans cette ligne, `MountSummon`, `MountDismiss` et `GliderToggle` n'existent pas côté serveur (constat M6).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests RemotesAudit` : 15 passés, 0 échoué.
- `stylua` appliqué au spec, `stylua --check` OK.
- `selene tests/RemotesAudit.spec.lua` : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : seulement `UnknownGlobal` sur `it` et `expect`, comme les autres specs du dépôt.
- `rojo sourcemap` généré dans le scratchpad, pas dans le dépôt.

## 5. Limites et points fragiles, à valider en Studio

- Les tests sont statiques : ils ne vérifient ni la logique des services, ni le nombre réel d'arguments attendus
  (un validateur manquant en fin de liste n'est pas détecté), ni les cadences sous charge.
- Les constats C1 et M4 supposent que la position `HumanoidRootPart` est celle que le serveur voit, sans
  anti-triche branchée. Valider après branchement de `AntiCheatService`.
- M5 (annulation du profil après flush non confirmé) dépend du comportement réel de ProfileStore : à vérifier.
- F8 (coût de `GetChatForUserAsync` par destinataire) : à mesurer en Studio avant d'activer `social`.
- Aucun test ni exécution en Studio : rien n'a été lancé dans un environnement Roblox réel.
