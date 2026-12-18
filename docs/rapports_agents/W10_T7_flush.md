# W10_T7_flush : `DataService.flush(player)` (sauvegarde immédiate confirmée)

## 1. Fichiers

**Créés**
- `src/shared/logic/FlushPolicy.lua` : décision pure (profil sale ? espacement des écritures ?) et comparaison de contenus.
- `tests/FlushPolicy.spec.lua` : 26 tests.
- `docs/persistance_flush.md` : contrat, chemin de sauvegarde, limites, délai maximal.
- `docs/rapports_agents/W10_T7_flush.md` : ce rapport.

**Modifiés**
- `src/server/persistence/DataService.lua` : ajouts seulement (92 lignes, 0 suppression). Ajouts : require de
  `FlushPolicy`, constantes de délai, table `lastFlushAt`, remise à zéro dans le `OnSessionEnd` existant,
  fonctions locales `saveAndConfirm` et `flushInput`, et `DataService.flush`. Aucune signature existante modifiée.

**Non modifiés** : `PurchaseService.lua`, `ServerConfig.lua`, `init.server.lua`, `DataSchema.lua`, `DataHealth.lua`.
`sourcemap.json` a été régénéré par `rojo sourcemap` comme demandé.

## 2. Comportement de `DataService.flush(player) -> boolean`

- `true` seulement si ProfileStore confirme l'écriture du contenu actuel du profil, ou si le profil est identique à
  sa dernière sauvegarde confirmée (`profile.LastSavedData`, rien à écrire).
- `false` sans erreur levée : profil non chargé ou session perdue, profil refusé par `schema.validate`, écriture
  non confirmée dans le délai.
- Chemin de sauvegarde : `profile:Save()` de ProfileStore, le même que la sauvegarde automatique (verrou de session,
  nouvelles tentatives). Aucune seconde logique d'écriture.
- Confirmation : abonnement à `profile.OnAfterSave`. L'accusé n'est accepté que si `FlushPolicy.sameContent(profile.Data,
  savedData)`. Raison : `Save()` ne renvoie rien, et un accusé d'une sauvegarde automatique antérieure ne doit pas
  confirmer une modification plus récente.
- Espacement : deux écritures forcées d'un même joueur sont séparées d'au moins 6 s (`FlushPolicy.MIN_INTERVAL_SECONDS`).
  Une écriture trop proche attend le reste de l'intervalle, puis la décision est relue.
- Délai maximal : au plus 6 s d'attente de l'espacement, puis au plus 10 s d'attente de l'accusé
  (`FLUSH_CONFIRM_TIMEOUT_SECONDS`), soit environ 16 s. Aucune boucle infinie.
- Journaux `AuditLog` : `flush_refused` (décision refusée ou validation échouée), `flush_unconfirmed` (accusé absent).

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune ligne à ajouter dans un fichier non possédé pour `flush` lui-même. Pour le service d'achat :

- `PurchaseService.lua` ne référence pas `DataService` ni `flush` : il reçoit `save` en dépendance. La fonction `save`
  est construite dans `init.server.lua` (voir `docs/monetisation_integration.md`, section 4 c). Elle doit appeler
  exactement :
  ```lua
  local flushOk, confirmed = pcall(DataService.flush, player)
  if flushOk and confirmed == true then
  	return true
  end
  ```
  Le contrat est respecté : `flush` renvoie un booléen et ne lève jamais d'erreur.
- Le nom exact est `flush` (pas `flushAsync` ni `save`).

## 4. Résultats des commandes

Depuis `/home/user/RobloxForge`, avec `PATH` incluant `~/bin` :
- `lune run tools/lune/run_tests FlushPolicy` : **26 passés, 0 échoué**
- `stylua src/shared/logic/FlushPolicy.lua tests/FlushPolicy.spec.lua src/server/persistence/DataService.lua` : formaté
- `selene` sur les 3 fichiers : **0 erreur, 0 avertissement**
- `rojo sourcemap default.project.json -o sourcemap.json` : régénéré
- `luau-lsp analyze` sur `FlushPolicy.lua` et `DataService.lua` : **0 erreur** dans mes fichiers

Les tests ne lancent pas `DataService` (dépend de `Players`, `RunService` et ProfileStore). Il n'a été vérifié que
par le linter, le formatage et la relecture.

## 5. Limites, points fragiles, à valider en Studio

- **`flush` n'est pas exécutable sous Lune.** Il dépend de ProfileStore, `Players` et `os.clock`. Seule la logique
  (`FlushPolicy`) est testée.
- **Confirmation par comparaison de contenu.** Si une modification arrive pendant l'attente, l'accusé ne correspond
  plus et `flush` renvoie `false` après le délai. C'est volontairement conservateur : au pire, le reçu est rejoué.
- **Validation sans réparation.** `flush` valide le profil mais ne le répare pas : la réparation a lieu au
  chargement (`DataHealth`). Un profil qui en aurait encore besoin est refusé, sans écriture.
- **Retour arrière de `save`.** Si `flush` renvoie `false` après un `Save()` qui a réussi côté DataStore, le
  reçu est rejoué et trouvera l'achat déjà enregistré : c'est sans risque, mais le retour arrière mémoire de
  `save` n'est alors qu'un état local. À vérifier avec le service d'achat.
- **Seuil de 6 s.** Valeur prudente, à valider contre les limites DataStore réelles et le délai de réponse de
  `ProcessReceipt`.
- **À tester en Studio** : un flush sur profil modifié écrit bien le DataStore ; deux flushs rapprochés attendent
  sans dépasser ~16 s ; un DataStore coupé donne `false` sans erreur ; un départ du joueur pendant l'attente donne
  `false` proprement.
