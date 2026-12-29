# Le seuil de qualité

Règle du créateur, 28 décembre 2026 : « il faut vraiment pas se prendre la tête, il faut aller au plus simple sans produire un résultat qui est cheap ». Il y a un seuil à partir duquel c'est beau et solide. **On se place juste au-dessus, puis on passe à la suite.** Ni en dessous, ni mille fois au-dessus.

## 1. La méthode, pour tout
1. **Chercher d'abord** ce qui existe : modèle, système, texte, plan. Prendre le plus réussi, pas le plus détaillé.
2. **Écrire le critère de fin en une phrase** avant de commencer. Pas de critère, pas de travail.
3. **Première version complète**, simple, du début à la fin.
4. **Une passe de correction** sur ce qui se voit ou ce qui casse.
5. Au-dessus du seuil : **on livre et on s'arrête.** Une troisième passe demande un défaut nommé, visible sur téléphone à distance de jeu, ou un vrai bug. « On pourrait encore améliorer » n'en est pas un.
6. Toujours sous le seuil après trois passes : on arrête, on change de méthode ou on demande à Atelier. On ne s'acharne pas.

**Ce qui ne se simplifie jamais** : sauvegarde, argent, objets en double, triche, lisibilité sur téléphone, fluidité.

## 2. Signes que tu en fais trop
- Un réglage, une option ou une couche que personne n'a demandés.
- Un système général pour un seul cas.
- Un détail qu'on ne voit pas à 15 studs sur un téléphone.
- Une deuxième version « plus propre » d'un module qui marche.
- Un rapport ou un document plus long que le travail.
- Corriger au passage ce qui n'est pas dans ta consigne.

## 3. Le seuil, par domaine
| Domaine | Au-dessus du seuil | Trop |
|---|---|---|
| **Monstre** | silhouette reconnaissable d'un coup d'œil, visage expressif, une idée forte, couleurs accordées, volumes taillés | nombre de tours sans fin, détails invisibles, plus de 25 à 30 pièces pour un monstre simple |
| **Bâtiment, décor** | niveau des villes déjà posées, solide, portes libres | intérieur complet là où personne n'entre |
| **Animation** | trois à cinq poses claires : préparation, frappe, retour. On sent le poids | chaque doigt animé, une animation par monstre quand un moteur partagé suffit |
| **Interface** | se comprend en une seconde, 44 px au doigt, aucun chevauchement, une ouverture courte et belle | chaque page avec son propre style |
| **Système de jeu** | marche du début à la fin, testé, chiffres dans les données | cas imaginaires, réglages pour plus tard |
| **Texte, quête** | court, dans le ton, français et anglais | trois variantes de chaque phrase |
| **Son** | un son net par action | mixage fin avant que le jeu soit jouable |

## 4. La 3D : qui fait quoi
**Atelier fait presque tout.** Studio ne fabrique que de petites choses rapides, quand leur absence bloque.

| Studio, avec `petit-asset` (Sonnet 5.6) | Atelier, sur demande |
|---|---|
| une texture, une icône, un dégradé | tout monstre, personnage, monture |
| un petit objet simple : fiole, clé, panneau, parchemin, caillou | toute arme, armure, bâtiment, arbre |
| une variante de couleur ou de taille | tout lot de plus de trois modèles |
| au plus 800 triangles, 3 matières, deux essais | tout ce qui dépasse ces limites |

**Une demande à Atelier ne bloque jamais** : une ligne dans `DEMANDES_3D.md`, un message, un emplacement libre, tâche suivante. Écris dans la demande le niveau voulu : « niveau des 38, environ 3 000 triangles, pas plus ».
Blender n'est pas installé d'office. Une texture ou une icône n'en a pas besoin. Pour un petit objet : `winget install BlenderFoundation.Blender`, puis `bash tools/verrou_blender.sh`.

## 5. Les monstres : quatre groupes
Liste complète, une ligne par espèce, dans `docs/analyse/MONSTRES.csv`. Triangles mesurés dans les fichiers.

| Groupe | Nombre | Triangles | Décision |
|---|---|---|---|
| **Première génération** (`art/export/monstres`, `quadrupedes_split`) | 210 espèces encore utilisées | très variable | **retirés du jeu** |
| **Les 38** (`art/export/rigs_fiches`) | 38 | 1 000 à 3 200, souvent 3 000 | **la référence de détail** pour tout nouveau monstre. Leurs **animations sont à refaire** |
| **Intermédiaires** (`art/export/monstres_v2`) | 60 | 1 500 à 5 000 | provisoires : le créateur n'a pas encore tranché. Aucun travail dessus |
| **Nouveaux d'Atelier** (`art/export/bestiaire`) | 127 | 3 200 à 14 500 | **excellents, gardés tels quels**. Une autre session s'en occupe : ne pas les modéliser, retoucher ni simplifier. Studio les installe, c'est tout |

« Très détaillé » est réservé à ces 127-là : ne prends pas leur niveau pour modèle.

**Retirer** veut dire : ne plus les faire apparaître ni les charger, dans aucun profil. Les fichiers et les **identifiants d'espèces restent** : quêtes, butin et sauvegardes s'en servent.
- 199 des 210 ont un nouveau modèle prévu (`src/shared/data/monstres/remplacements.lua`). L'espèce revient quand il est installé et inscrit dans `prets`. Cela remplace l'ancienne règle qui gardait l'ancien modèle en attendant.
- 11 n'ont aucun remplaçant : `araignee_de_bruine`, `cendrier_premier`, `cerf_spectre`, `contremaitre_de_fer`, `esprit_des_falaises`, `perroquet_des_dunes`, `pie_des_marees`, `singe_des_recifs`, `souvenir_du_premier_forgeron`, `statue_veilleuse`, `wyrm_de_la_faille`. `cendrier_premier` et `souvenir_du_premier_forgeron` sont des boss de l'histoire : demande à Atelier, niveau des 38. Les autres : seulement si une quête en a besoin.
- Mieux vaut peu d'espèces belles qu'une région pleine de monstres ratés.
- Un test vérifie qu'aucune espèce retirée ne peut apparaître.

**Animations** : huit familles de poses partagées (`src/shared/logic/monstres/poses`). Les améliorer une fois profite à tous. Commence par la mort, la marche et l'attaque des quadrupèdes et des bipèdes. La liste des défauts connus est dans `docs/monstres/INSTALLER_LES_MONSTRES.md`.
