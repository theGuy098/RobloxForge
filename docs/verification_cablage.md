# Vérification statique du câblage

Les deux points d'entrée, `src/server/init.server.lua` et `src/client/init.client.lua`, ne tournent que dans Roblox : aucun test Lune ne les exécute. Une faute de chemin, un remote déclaré sans builder, un drapeau absent de `ServerConfig.features` ou un service sans `start` ne se verrait qu'en Studio. Cette vérification les détecte sous Lune, par lecture des fichiers du dépôt.

## Lancer la vérification

Depuis la racine du dépôt :

```
lune run tools/lune/check_wiring --rapport
```

Le rapport donne le nombre de contrôles effectués, puis la liste des anomalies, chacune préfixée par la lettre de sa règle. Code de sortie 1 s'il y en a au moins une.

Le test `tests/WiringStatic.spec.lua` fait la même analyse et s'exécute avec la suite habituelle :

```
lune run tools/lune/run_tests WiringStatic
```

## Règles

| Lettre | Contrôle | Message type |
|---|---|---|
| a | Chaque `require(script.X.Y)` des deux points d'entrée pointe vers `src/<côté>/X/Y.lua`, qui existe. | `require(script.services.Foo) : src/server/services/Foo.lua absent` |
| b | Chaque `require("./remotes/Y")` de `RemoteDefinitionsExtra.lua` correspond à `src/shared/data/remotes/Y.lua`, et chaque fichier de ce dossier est référencé. | `builder jamais référencé dans RemoteDefinitionsExtra` |
| c | Chaque drapeau passé à `startFeature` ou `startOptional`, ou lu via `features.X`, existe dans `ServerConfig.features`. | `drapeau « X » absent de ServerConfig.features` |
| d | Chaque module démarré (`startFeature`, `startOptional`, ou `X.start(` dans un point d'entrée) est défini par un fichier unique de `server/` ou `client/`, qui contient `function X.start`. | `ne définit pas « function X.start »` |
| e | Aucun fichier `.lua` de `src/` n'est vide, et aucun ne contient un jeton de 40 caractères ou plus mêlant chiffres, majuscules et minuscules. Les alphabets base64 écrits en clair sont exclus. | `jeton de N caractères ressemblant à une clé ou un secret` |

La règle e ne cite jamais le jeton lui-même : seuls le fichier, la ligne et la longueur sont affichés, pour ne pas recopier un secret dans un rapport.

## Limites

- Les règles portent sur le texte, pas sur la sémantique Luau. Un `require` conditionnel ou construit dynamiquement n'est pas suivi. Le motif `require(script.X.Y)` doit apparaître tel quel.
- La règle d considère un module démarré comme trouvé s'il existe exactement un fichier de ce nom sous `src/server/` ou `src/client/`. Un homonyme dans un autre dossier provoque une anomalie, volontairement.
- La règle e est heuristique. Un identifiant de plus de 40 caractères mêlant chiffres et casse le déclenche ; il faut alors le renommer ou ajouter son motif à la liste blanche de `tools/lune/check_wiring.luau`.
- La vérification ne prouve pas que les services fonctionnent : elle prouve seulement que les chemins, les drapeaux et les `start` sont cohérents. Le comportement reste à valider en Studio.
