# Armures : utiliser les maillages .glb (chemin MeshPart)

Ce guide explique comment faire apparaître les maillages premium des armures (`art/armor/glb/*.glb`) sur le personnage, à la place des petites pièces (Parts) dessinées par le code. Il est écrit pour une première utilisation de Roblox Studio.

## 1. Comprendre en deux minutes

- Par défaut, le jeu construit chaque armure avec des **Parts** (pavés, cylindres, sphères) définis dans `src/shared/data/ArmorLooks.lua`. Rien ne change tant que tu ne fais pas les étapes ci-dessous.
- Si Studio contient un **dossier de maillages** pour une pièce, le jeu prend ce dossier à la place des Parts. C'est le **chemin MeshPart**. Le code est dans `src/shared/logic/ArmorBuilder.lua`, la logique pure dans `src/shared/logic/ArmorMeshPlan.lua`.
- Le dossier doit être dans **ReplicatedStorage**, et il ne vit que dans Studio : il n'est pas dans le dépôt, Rojo ne le touche pas (Rojo ne gère que `ReplicatedStorage.Shared`).

## 2. Structure attendue dans Studio

```
ReplicatedStorage
└── ArmorVisuals                     (Folder)
    └── armure_tissu_casque_01       (Model ou Folder : le nom est l'id exact de la pièce)
        ├── armure_tissu_casque_01__Head__main        (MeshPart)
        ├── armure_tissu_casque_01__Head__trim        (MeshPart)
        ├── armure_tissu_casque_01__UpperTorso__cloth (MeshPart)
        └── ...
```

### Nommage des MeshPart

Chaque MeshPart se nomme : **`<id>__<Os>__<rôle>`** (deux tirets bas de chaque côté de `Os` et de `rôle`).

- `<id>` : l'identifiant exact de la pièce, par exemple `armure_tissu_casque_01` (il doit aussi être le nom du modèle parent).
- `<Os>` : un des 15 os R15 : `Head`, `UpperTorso`, `LowerTorso`, `LeftUpperArm`, `LeftLowerArm`, `LeftHand`, `RightUpperArm`, `RightLowerArm`, `RightHand`, `LeftUpperLeg`, `LeftLowerLeg`, `LeftFoot`, `RightUpperLeg`, `RightLowerLeg`, `RightFoot`. Respecte les majuscules.
- `<rôle>` : `main`, `trim`, `glow`, `dark`, `cloth`, `gold` ou `metal`.

Règles :
- **Un seul MeshPart par couple (os, rôle)**. Un second MeshPart identique est ignoré (et signalé dans le code de test).
- Un MeshPart au nom inconnu est ignoré, sans erreur.
- Si aucun MeshPart n'est valide pour une pièce, le jeu reprend les Parts d'origine pour cette pièce.

## 3. Importer les .glb dans Studio

1. Ouvre le lieu dans Studio.
2. Menu **Fichier > Importer 3D** (« Import 3D »). Si le libellé diffère selon la version, cherche « Importer 3D ».
3. Choisis un fichier de `art/armor/glb/`, par exemple `armure_tissu_casque_01.glb`.
4. Studio crée un modèle. Déplace-le dans `ReplicatedStorage.ArmorVisuals`, sous un Model portant le nom exact de la pièce.
5. Renomme chaque MeshPart selon la convention de la section 2.
6. Répète pour les autres pièces (108 fichiers au total, un par pièce).

**Note :** les .glb sont découpés **par os et par rôle** (`tools/armor/blender_export.py`) : chaque maillage s'appelle `<id>__<Os>__<rôle>`. Si Roblox renomme les MeshPart à l'import ou range les pièces dans des sous-modèles, la pièce garde ses Parts d'origine et un avertissement le signale (non vérifié dans Studio).

## 4. Où doit se trouver le pivot de chaque MeshPart

Le code place chaque MeshPart sur **le centre de son os** : le pivot du MeshPart doit donc être au centre de l'os R15 correspondant, dans la pose de départ du personnage (ce que donne l'import si le .glb est modélisé sur le mannequin R15 standard).

- Pour vérifier, sélectionne le MeshPart puis regarde son pivot (outil **Pivot** de la barre d'outils) : il doit être au centre de l'os.
- Si la pièce est décalée d'un petit écart constant, ajoute un attribut **`Decalage`** (type Vector3, en studs à l'échelle 1) sur le MeshPart. Exemple : `(0, 0.2, 0)` monte la pièce de 0,2 stud dans le repère de l'os.

## 5. Échelle du personnage

Le code lit l'échelle du personnage (`Model:GetScale()`) au moment où il équipe l'armure, et multiplie taille et décalage. Si tu modifies l'échelle après avoir équipé la pièce, Roblox l'applique à toutes les parties du modèle, MeshParts compris.

Limite : seule l'échelle globale est prise en compte. Les curseurs de proportions du corps (largeur, profondeur, hauteur des membres) ne sont pas traités par ce code.

## 6. Vérifier que ça marche

1. **Tests hors Studio** (depuis la racine du dépôt) : `lune run tools/lune/run_tests ArmorMesh` doit afficher 0 échec. Ces tests vérifient le nommage, les doublons et l'échelle.
2. **Dans Studio** : lance le jeu (Play), équipe une pièce importée, puis ouvre l'Explorer.
3. Dans le personnage, le dossier `Armor_<emplacement>` (par exemple `Armor_casque`) doit contenir des **ArmorPart** : ce sont tes MeshPart clonés, chacun avec un **WeldConstraint** vers son os.
4. Il ne doit **pas** y avoir de Parts de primitives dans ce dossier pour la pièce importée (si elles sont là, c'est que le patron n'a pas été trouvé : relis les noms).
5. Regarde la fenêtre **Output** : aucune erreur liée à `ArmorBuilder` ou `ArmorMeshPlan`.

## 7. Dépannage rapide

| Symptôme | Cause probable |
|---|---|
| Les Parts d'origine restent visibles | Nom du modèle parent différent de l'id, ou MeshPart mal nommé |
| Une seule pièce grosse au centre du corps | Pivot pas au centre de l'os ; corriger le pivot ou l'attribut `Decalage` |
| Un MeshPart n'apparaît pas | Nom avec une faute de frappe (os ou rôle inconnu), ou doublon de (os, rôle) |
| La pièce flotte à côté du corps | L'échelle du personnage a changé entre la pose et l'import ; revérifie le pivot |

## 8. Limites connues

- Les .glb actuels sont découpés par os et par rôle (voir section 3) : le chemin MeshPart est prêt, mais pas encore utilisé pour les 108 pièces.
- Le rôle (`main`, `trim`, …) sert au nommage et à la vérification ; le code ne recolore pas le MeshPart, il garde ses matériaux importés.
- Aucune interaction avec les textures des Parts (`ArmorTextures`) : elles ne s'appliquent qu'au chemin Parts.

## 9. Chargement automatique par identifiants

Une fois les 108 maillages uploadés sur Roblox (`tools/assets/upload.py armormodels`), l'import manuel dans Studio n'est plus nécessaire. Le serveur charge lui-même les modèles au démarrage :

1. `tools/armor/gen_model_ids.py` lit `art/armor/model_ids.json` (identifiant de pièce → `rbxassetid://<n>`) et écrit `src/shared/data/ArmorModelIds.lua`. À relancer dès que le JSON change.
2. `src/server/services/ArmorModelService.lua` crée `ReplicatedStorage.ArmorVisuals` s'il manque, puis charge chaque pièce absente du dossier avec `InsertService:LoadAsset`. Quatre chargements au plus en même temps, jusqu'à trois nouvelles tentatives espacées de 2 s. Un modèle sans MeshPart nommé `<id>__<Os>__<rôle>` est rejeté, avec un avertissement dans la console ; la pièce garde alors ses Parts d'origine.
3. Le modèle reçu est renommé à l'identifiant de la pièce et rangé dans `ArmorVisuals`. Le client voit ce dossier une fois le serveur prêt, et `ArmorBuilder` l'utilise sans autre réglage.
4. Une ligne de bilan est affichée à la fin : nombre de pièces chargées, en échec, et déjà présentes.

La logique pure (liste des identifiants, pièces à charger, validation des noms) est dans `src/shared/logic/ArmorModelLoader.lua`, testée par `lune run tools/lune/run_tests ArmorModelLoader`.

Limites honnêtes :
- `InsertService:LoadAsset` ne charge que les assets appartenant au créateur du jeu ou publics. Un asset privé d'un autre compte échoue.
- Rien de cela n'a été vérifié dans Studio : le chargement réel, les noms des MeshPart après import et l'échelle restent à tester en jeu.
- Si les noms des MeshPart issus du .glb ne suivent pas la convention, la pièce reste sur ses Parts d'origine : c'est le cas à surveiller en premier (voir la section 7).
