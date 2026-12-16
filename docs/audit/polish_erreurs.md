# Audit polish : erreurs de console connues

Date : 2026-12-13. Mode : lecture seule (aucun fichier modifié hormis ce rapport, aucune écriture dans Studio).
Source Studio : instance `68b47552-6fd4-4c92-9f19-db70170b5b17` (Orrevane, placeId 137621574860810), mode Play, datamodels Client et Server.
Source console : `get_console_output` (snapshot du moment, pas un historique complet).

## Écarts avec la brief

- `77028082408668` n'apparaît pas dans la console actuelle. Il est seulement listé comme asset refusé par la modération dans `docs/questions_ouvertes.md:48` (entrée 38).
- La console actuelle montre trois autres identifiants, absents de la brief : `82400187615693`, `110718819673188`, `97567876561072`. Ce sont des messages « Asset content representation is being generated » (traitement en cours côté Roblox, très répétés).
- Pour les PNJ, la console actuelle signale `comptoir_h`, `marchand_riche_h` et `atelier_h`. `noble_h` n'y figure pas.

## Occurrences des identifiants

### rbxassetid://203785492

| Lieu | Occurrence |
|---|---|
| Dépôt `src/`, `world/`, `tools/`, `art/` | Aucune |
| Dépôt `docs/` | `docs/prochaine_session.md:70`, `docs/feuille_de_route.md:235` (à identifier) |
| Studio `script_grep` | Aucune occurrence dans les scripts |
| Console | 3 occurrences : « Asset type does not match requested type » |

Désigne : inconnu. L'identifiant est référencé par une propriété d'instance (SoundId, MeshId, TextureId...), pas par du code. Le message indique que l'asset n'a pas le type attendu par la propriété.

### rbxassetid://77028082408668

| Lieu | Occurrence |
|---|---|
| Dépôt | `docs/questions_ouvertes.md:48` uniquement (signalé par Studio comme refusé par la modération) |
| Studio `script_grep` | Aucune occurrence dans les scripts |
| Console actuelle | Aucune |

Désigne : inconnu (probablement un asset d'avatar ou de plugin, selon la note existante). Aucune instance de la place ne le référence d'après `questions_ouvertes.md`, à vérifier en Play.

## npc_mesh_missing (comptoir_h, noble_h, marchand_riche_h, atelier_h)

Chaîne de cause, vérifiée dans le code :

1. Émission : `src/server/services/NpcAssembler.lua:193-199`. La fonction `missing(id)` appelle `AuditLog.record("npc_mesh_missing", { module = id }, "warn")`, une seule fois par id (table `reported`). Elle est appelée lignes 214 (dossier de pièces introuvable) et 230 (aucune pièce « Foot » dans la tenue).
2. Choix du module : `src/shared/logic/NpcComposer.lua:138-139` choisit la tenue (`outfit`) parmi `modules.outfits` selon le métier et le sexe. Les ids viennent de `src/shared/data/NpcModules.lua` : `comptoir_h` ligne 321 (métiers épicier, quincaillier, aubergiste, poissonnier), `marchand_riche_h` ligne 332, `atelier_h` ligne 308, `noble_h` ligne 395 (`jobs = {}`, donc utilisé seulement en repli `civilOutfits`).
3. Maillage attendu : `ServerStorage.Assets.Pnj.outfits.<id>`, avec des MeshParts nommés `<id>__<Membre R15>__<slot>` (`NpcAssembler.lua:61-104`). Le dossier `Pnj` est cherché dans `ServerStorage.Assets`.
4. Constat Studio : `ServerStorage.Assets` ne contient que `Kit` et `Boutiques`. Une recherche par mots-clés (`Pnj`, `outfits`, `comptoir`, `noble`, `atelier`, `marchand`) ne renvoie rien sous `ServerStorage`.
5. Export Blender : `art/export/pnj_modules.json` contient bien les pièces de `comptoir_h` (ligne 1136, 51 objets) et d'autres ids (`atelier_h`, `marchand_riche_h`, `noble_h`). Le fichier `art/export/pnj/noble_homme.glb` est un autre PNJ (`noble_homme`), pas `noble_h`.
6. Cause : les modules PNJ exportés ne sont pas importés dans Studio, et le script de rangement vers `ServerStorage.Assets.Pnj` n'existe pas encore. Le repo le signale : `docs/feuille_de_route.md:232`, `docs/journal.md:148`, `docs/point_assistant_roblox.md:225`.

Conséquence : le PNJ prend le repli `NpcOutfit` (peau et vêtements de base). Le jeu reste fonctionnel, mais le message reste en console et le PNJ n'a pas sa tenue.

## Tableau des erreurs (classées par facilité)

| # | Erreur | Cause probable | Correction proposée | Risque | Facilité |
|---|---|---|---|---|---|
| 1 | `npc_mesh_missing` (comptoir_h, marchand_riche_h, atelier_h, noble_h) | Modules PNJ exportés (`art/export/pnj_modules.json`) mais non importés dans `ServerStorage.Assets.Pnj.outfits`. Pas de script de rangement (cf. `tools/studio/organize_kit.luau` pour le kit). | Importer les GLB des modules PNJ dans Studio, puis écrire `tools/studio/organize_pnj.luau` sur le modèle de `organize_kit.luau` : déplacer chaque pièce vers `ServerStorage.Assets.Pnj.outfits.<id>` en gardant le nom `<id>__<Membre>__<slot>`. Vérifier le pied (`Foot`) et la portée (`MAX_REACH` = 12). Solution provisoire : retirer de `NpcModules.lua` les tenues sans maillage, mais cela change le contenu. | Moyen : il faut des noms exacts et des pivots corrects, sinon le PNJ reste en repli ou se déforme. | Moyenne (import + script). Le plus gros de l'effort est l'import. |
| 2 | `ContentId: rbxassetid://203785492` : « Asset type does not match requested type » | Une propriété d'instance (Sound, Decal, MeshPart) pointe vers un asset d'un autre type. Source inconnue : rien dans le dépôt ni dans les scripts Studio. | Inconnu. Pistes : contrôler les `Sound.SoundId` et `MeshPart.MeshId` de `ServerStorage.Assets.Kit`, `Boutiques` et les PNJ importés avec `inspect_instance` (lecture seule). Une fois l'instance trouvée : remplacer l'id par un asset du bon type ou vider la propriété. | Faible à moyen : un son muet ou une texture absente si on vide la propriété à tort. | Moyenne, une fois l'instance trouvée. |
| 3 | `ContentId: rbxassetid://77028082408668` (modération) | Asset refusé par la modération, référencé par une instance ou un module non trouvé. Entrée 38 de `docs/questions_ouvertes.md`. | Inconnu. Lancer une recherche en Play (lecture seule) sur les propriétés des instances, puis retirer la référence. Vérifier aussi le Creator Dashboard. | Faible si l'instance est trouvée. Un asset chargé à distance (module, plugin) peut passer inaperçu. | Difficile (localisation). |
| 4 | « Asset content representation is being generated » (82400187615693, 110718819673188, 97567876561072) | Assets récemment envoyés dont Roblox n'a pas fini le traitement. Ce n'est pas une erreur de code. | Aucune correction de code. Relancer une session Studio après quelques minutes et vérifier que le message disparaît. Si persistance, réimporter les assets. | Nul. | Très facile. |
| 5 (bruit) | `[robloxstudio-mcp] /ready failed ... ConnectFail` | Outil de connexion Studio (MCP), pas le jeu. | Aucune. À ignorer pour la release. | Nul. | Très facile. |

## Ordre de traitement recommandé

1. Item 4 : attendre et revérifier (aucune action).
2. Item 1 : import des modules PNJ et script de rangement. C'est la vraie source de `npc_mesh_missing`.
3. Item 2 : localiser l'instance qui pointe vers `203785492` (lecture seule), puis corriger.
4. Item 3 : localiser l'instance qui pointe vers `77028082408668`, puis corriger.

## Points inconnus

- Instance source de `203785492` : inconnue.
- Instance source de `77028082408668` : inconnue (aucune dans le dépôt, aucune dans les scripts).
- Présence de `noble_h` dans la console : absente au moment du relevé. Elle n'apparaît que si la tenue `noble_h` est tirée en repli.
