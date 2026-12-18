# Rapport W17_T1_cablage_statique : test statique du câblage

Documentation : `docs/verification_cablage.md`.

## 1. Fichiers

Créés :
- `tools/lune/check_wiring.luau` : analyse (fonctions pures + lecture disque), CLI `--rapport`
- `tests/WiringStatic.spec.lua` : 17 tests (6 sur le dépôt réel, 11 sur entrées fabriquées)
- `docs/verification_cablage.md`
- `docs/rapports_agents/W17_T1_cablage_statique.md` (ce fichier)

Aucun fichier existant n'a été modifié. Aucun fichier de la liste interdite n'a été touché.

## 2. Comportement

`check_wiring.luau` lit `src/server/init.server.lua`, `src/client/init.client.lua`, `ServerConfig.lua`, `RemoteDefinitionsExtra.lua`, `data/remotes/` et tout `src/`, puis applique les règles a à e décrites dans `docs/verification_cablage.md`. Il renvoie `{ problems, counts }`. Lancé avec `--rapport`, il affiche le bilan et sort avec le code 1 s'il y a une anomalie. Sans cet argument, il ne fait que se charger, ce qui permet au spec de le réutiliser.

`WiringStatic.spec.lua` ne tourne que sous Lune (il retourne tout de suite sous Studio). Il se compose de deux blocs :
- le dépôt réel : compteurs plausibles, et zéro anomalie pour chaque règle ;
- des entrées fabriquées : chaque règle doit détecter sa faute (require absent, remote sans builder, builder orphelin, drapeau inconnu, clé collée, fichier vide, drapeau mal lu) et ne pas signaler les cas légitimes (alphabet base64, sous-dossier résolu, `loader().start()`, `FooBar.start` quand on cherche `Foo`).

`run_tests` découvre le spec automatiquement : aucune ligne à brancher dans un fichier d'orchestration.

## 3. Lignes de branchement

Aucune. Le test est autonome et n'exige aucune modification de `init.server.lua`, `init.client.lua`, `RemoteDefinitions*.lua` ni `ServerConfig.lua`.

## 4. Résultats

- `lune run tools/lune/run_tests WiringStatic` : **17 passés, 0 échoué**.
- `lune run tools/lune/check_wiring --rapport` sur le dépôt réel : 98 require(script), 12 remotes, 37 drapeaux, 92 démarrages, 535 fichiers src, **aucune anomalie** (code 1 absent, sortie 0).
- Test de mutation sur une copie de travail (hors dépôt) : les six fautes injectées sont toutes signalées, une par règle a, b, c, d et e (deux occurrences pour e). Fautes injectées : require vers un service inexistant ; drapeau `fantome` ; builder `Social` retiré de la liste ; fichier vide ; clé de 44 caractères ; fonction `PartyService.start` renommée.
- `stylua tools/lune/check_wiring.luau tests/WiringStatic.spec.lua` : formaté.
- `selene` sur les deux fichiers : 0 erreur, 0 avertissement.
- `luau-lsp analyze` : 0 erreur dans `check_wiring.luau`. Pour `WiringStatic.spec.lua`, il ne reste que des `UnknownGlobal` sur `describe`, `it` et `expect`. Les specs existantes (`FeatureFlags.spec.lua`, par exemple) produisent exactement les mêmes avertissements : les définitions de `tools/luau/globalTypes.d.luau` ne déclarent pas les globales TestEZ. Ce n'est pas propre à ce fichier et je n'ai pas modifié les définitions partagées.

## 5. Limites et points fragiles

- Analyse textuelle : un `require` dynamique ou un drapeau construit par concaténation n'est pas vu. Le motif `require(script.X.Y)` doit être écrit tel quel, ce qui est déjà la convention du dépôt.
- Règle e heuristique : un identifiant de plus de 40 caractères mêlant chiffres et casse sera signalé. La liste blanche se limite aux alphabets base64 en clair ; un faux positif se règle en ajoutant un marqueur à `ALPHABET_MARKERS` dans `check_wiring.luau`, après vérification.
- Règle d : un homonyme de service dans deux dossiers (`server/` et `client/`) déclenche une anomalie, volontairement.
- Rien ici ne valide le comportement en jeu. Les chemins, drapeaux et `start` sont cohérents, mais les services restent à valider en Studio.
- Le test de mutation a été fait sur une copie hors dépôt ; le dépôt n'a jamais été altéré pour le vérifier.
