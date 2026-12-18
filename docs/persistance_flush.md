# Sauvegarde immédiate : `DataService.flush(player)`

Cette fonction rend durable, tout de suite, le profil d'un joueur. Elle sert aux actions dont l'effet ne doit
jamais être perdu avant que le joueur ait été servi, par exemple un achat : Roblox ne doit recevoir « livré »
qu'une fois l'écriture confirmée.

## Contrat

```lua
DataService.flush(player: Player): boolean
```

- Renvoie **`true` uniquement** si ProfileStore a confirmé l'écriture du contenu actuel du profil, ou si le profil
  est déjà identique à sa dernière sauvegarde confirmée (rien à écrire).
- Renvoie **`false`** dans tous les autres cas, sans lever d'erreur :
  - profil non chargé sur ce serveur, ou session perdue au profit d'un autre serveur ;
  - profil refusé par `DataSchema.validate` : il n'est jamais écrit dans cet état ;
  - écriture non confirmée dans le délai (échec DataStore, verrou tenu ailleurs) ;
  - horloge invalide (ne devrait pas arriver avec `os.clock`).
- Un `false` ne fait rien perdre : le profil reste en mémoire et la sauvegarde automatique reprend. Un appelant
  qui reçoit `false` pour un achat doit répondre `NotProcessedYet` à Roblox, qui rejouera le reçu plus tard.

## Chemin de sauvegarde

`flush` ne contient aucune seconde logique d'écriture. Il appelle `profile:Save()` de ProfileStore, le même chemin
que la sauvegarde automatique : verrou de session, nouvelles tentatives et contrôle de propriété de la session
sont donc ceux du reste du jeu.

ProfileStore ne renvoie rien à `Save()`. La confirmation vient du signal `OnAfterSave` : `flush` s'y abonne,
puis n'accepte l'accusé que si le contenu sauvegardé est identique à `profile.Data` au moment de l'accusé
(`FlushPolicy.sameContent`). Cette comparaison évite deux fautes :

- un accusé d'une sauvegarde automatique déjà en cours (antérieure à la modification) ne confirme pas à tort ;
- une modification faite pendant l'attente ne fait pas passer une écriture incomplète pour complète.

## Étapes de `flush`

1. Si le profil est absent ou inactif : `false`.
2. `FlushPolicy.decide` (voir ci-dessous) :
   - profil identique à la dernière sauvegarde confirmée (`profile.LastSavedData`) : `true`, sans écriture ;
   - écriture trop proche de la précédente : attente du reste de l'intervalle, puis nouvelle décision ;
   - horloge invalide : `false`.
3. `DataSchema.validate` sur `profile.Data`. Refus : `false`, journal `flush_refused`. `flush` ne répare pas le
   profil : une réparation est faite au chargement (`DataHealth`). Un profil qui en aurait encore besoin n'est pas
   écrit.
4. Écriture par `profile:Save()` et attente de l'accusé, au plus `FLUSH_CONFIRM_TIMEOUT_SECONDS` (10 s).
5. Accusé reçu : `true`. Sinon : `false`, journal `flush_unconfirmed`.

## Limite de fréquence (`FlushPolicy`)

- Module pur : `src/shared/logic/FlushPolicy.lua`, horloge injectée.
- Un profil propre n'est jamais réécrit.
- Deux écritures forcées d'un même joueur sont espacées d'au moins `MIN_INTERVAL_SECONDS` = 6 s.
  Une écriture trop rapprochée attend au plus 6 s, puis la décision est relue.
- Une horloge reculée attend au plus 6 s ; une horloge NaN ou infinie fait refuser l'écriture.

## Délai maximal

Un appel dure au plus environ **16 s** : au plus 6 s d'attente de `FlushPolicy`, puis au plus 10 s d'attente
de l'accusé. Aucune boucle n'est infinie : l'attente de l'accusé s'arrête à la fin de sa limite ou quand la session
se termine.

## Branchement

- Aucune ligne à brancher dans `init.server.lua` pour `flush` lui-même : c'est une fonction de `DataService`.
- Le service d'achat l'appelle à travers son `save` (voir `docs/monetisation_integration.md`, section 4 c) :
  `pcall(DataService.flush, player)` puis `confirmed == true`.

## Tests

- `tests/FlushPolicy.spec.lua` : 26 tests (décisions, bornes de l'intervalle, horloges invalides, comparaison de
  contenus, NaN, profondeur maximale, déterminisme).
- `flush` lui-même dépend de `Players`, de ProfileStore et de `os.clock` : il n'est pas exécutable sous Lune.

## À valider en Studio

- Un flush sur un profil modifié renvoie `true`, et le DataStore contient la modification (vérifier avec le
  store simulé, puis sur une clé de test).
- Deux flushs rapprochés (moins de 6 s) : le second attend, sans dépasser 16 s au total.
- Une écriture en échec (DataStore coupé) renvoie `false` dans le délai, sans erreur levée.
- Un joueur qui quitte pendant l'attente : `false`, pas d'erreur, pas d'écriture après la fin de session.
