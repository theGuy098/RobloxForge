# Brief commun : 2 000+ matériaux uniques

Objectif du créateur : au moins 2 000 matériaux, trouvables dans les mines, au sol, dans les fermes, les coffres et surtout sur les monstres. **Au moins 3 drops différents par espèce de monstre, 5 par espèce de faune, 7 par boss.** Chaque matériau a un modèle 3D, une image d'inventaire, des stats, une source réaliste, une rareté et un ou plusieurs usages réels.

Lis aussi `docs/regles_de_travail.md` et, pour le ton, `docs/bible_monde.md` § 1. Français correct (accents, élisions : « d'épicéa »), noms inventés sobres, rien qui vienne d'un autre jeu.

## Chaîne
1. **Contenu** (JSON) : `tools/gen/contenu/monstres/<zone>.json`, `tools/gen/contenu/faune.json`, `tools/gen/contenu/existants.json`.
2. **Formes 3D** : `art/blender/materiaux/formes_{organique,mineral,vegetal}.py`, au-dessus de `base.py`.
3. **Intégration** : générateurs Python vers des modules Luau, butin, recettes, interface, tests.
4. **Production** : GLB par paquets et icônes de tous les matériaux, livrés hors du dépôt.

## Format d'un matériau (JSON)
```json
{"id": "drop_gelatin_noyau_trouble", "espece": "gelatin", "nom": "Noyau trouble de gélatin", "famille": "monstre",
 "forme": "noyau", "couleurs": [[96,190,112],[170,230,170],[30,50,36]],
 "params": {"variante": 2, "long": 1.1, "epais": 0.9, "detail": 0.6, "lueur": false},
 "rarete": "rare", "chance": 0.18, "min": 1, "max": 1, "element": "nature",
 "stats": {"durete": 20, "tranchant": 0, "souplesse": 80, "conduction": 45, "vitalite": 60}, "poids": 0.4,
 "description": "Une phrase ou deux, concrètes : à quoi ça ressemble, où on le prélève sur la créature.",
 "usages": ["alchimie", "enchantement"]}
```
- `id` : `drop_<espece>_<objet>` ASCII, unique. `nom` unique dans tout le jeu, 40 caractères au plus.
- `famille` : une famille existante (`cuir`, `fourrure`, `os`, `griffe`, `plume`, `viande`, `trophee`, `essence`, `gemme`, `metal`, `tissu`, `reactif`, `pierre`, `bois`, `herbe`, `minerai`, `poisson`, `monstre`).
- `couleurs` : principale, secondaire, accent (0-255), tirées des couleurs de la créature mais crédibles pour l'objet (un os reste ivoire, teinté).
- `stats` : nature physique de 0 à 100. `usages` : 1 à 3 parmi `forge`, `couture`, `tannerie`, `alchimie`, `cuisine`, `enchantement`, `decoration`, `commerce`.
- `rarete` : `commun`, `rare`, `epique`, `legendaire`. `element` : un des 12 (`feu`, `givre`, `foudre`, `terre`, `eau`, `vent`, `lumiere`, `ombre`, `nature`, `arcane`, `sang`, `poison`) ou `null`.
- Chances. Monstre (3 à 4 objets) : un commun 0,40-0,50 ; un commun ou rare 0,12-0,22 ; un rare ou épique 0,02-0,06. Boss (7 à 8) : 2 à 1,0 ; 2 à 0,45-0,6 ; 2 épiques à 0,12-0,25 ; 1 légendaire à 0,02-0,05. Faune (complément jusqu'à 5 ou 6) : 0,06-0,6 selon l'objet.
- Réalisme : l'objet vient du corps, de l'équipement ou de la nature de cette créature précise (ses `features`, sa silhouette, son nom). Un slime ne lâche pas de cuir, un spectre pas de viande. Varie les formes : pas plus de 12 % d'un fichier avec la même `forme`, pas deux espèces voisines avec le même trio.

## Formes disponibles (`forme`)
**organique** : croc, griffe, dard, corne, ramure, defense, os_long, crane, vertebre, cote, mandibule, pince, carapace, plaque_chitine, ecaille, peau, cuir_roule, fourrure, queue, criniere, plume, aile_membrane, aile_insecte, oeil, coeur, glande, poche_venin, langue, tentacule, oeuf, gelee, noyau, viande, foie, patte, bec, coquillage, perle, soie_bobine, cocon, nageoire, sabot
**mineral** : minerai, lingot, poudre_tas, pierre_bloc, gemme_brute, gemme_taillee, cristal, eclat_rune, fragment_golem, braise, cendre_urne, bobine_fil, rouleau_tissu, haillon, lame_brisee, pointe_lance, insigne, bourse, parchemin, talisman, anneau, chaine, fiole, bocal, masque, lanterne, clef, livre, engrenage, essence_orbe, coeur_elementaire, ectoplasme, larme, couronne_brisee, casque_brise, bouclier_brise, clochette, idole, corde
**vegetal** : buche, planche, bois_enchante, ecorce, racine, branche, herbe_bouquet, fleur, champignon, mousse, graine, baie, fruit_rond, fruit_long, agrume, grappe, noix, gerbe, sac_farine, racine_legume, feuille_legume, courge, gousse, tomate, epis, epice_bol, poisson, crustace, fibre_ballot, laine, feuille, seve_pot, algue, epine, cactus, cire, huile_jarre, nectar, sel_tas, spore

Paramètres (tous facultatifs) : `variante` 1 à 4 (silhouettes nettement différentes de la même forme), `long` 0,6 à 1,6, `epais` 0,6 à 1,5, `detail` 0 à 1 (usure, stries, nombre d'éléments), `lueur` (une partie devient lumineuse).

## Règles pour les formes 3D
- `@forme("nom") def nom(o, p):` avec `o.bm("A", p.c[0], fini, lisse)` puis les outils de `Objet`. 2 à 4 parties, finis de `base.FINIS`, 250 à 1 200 triangles (1 800 maximum). La taille est normalisée automatiquement.
- Vue de trois quarts : la silhouette doit se reconnaître à 64 px sans lire le nom. Présente l'objet debout ou incliné, jamais couché à plat face à la tranche. Pas de primitive nue : ajoute gencive, stries, éclats, nervures, liens, bouchon, gouttes, selon l'objet.
- Style semi-réaliste, propre ; les formes mortes restent sobres, sans gore.
- Les 4 variantes et tous les paramètres doivent se voir. Hasard uniquement par `p.rng` / `p.u`.
- Essai : `sh tools/blender/verrou.sh art/blender/materiaux/essayer.py -- formes_xxx <sortie.png> forme1,forme2` (3 rendus par forme), puis **regarde l'image** avec Read et corrige. Essaie 10 à 12 formes à la fois.

## Règles de travail
Tu écris seulement tes fichiers. Pas de commit, pas de push, pas d'envoi Roblox, pas de sous-agent, rien de téléchargé. Blender uniquement par `verrou.sh` (d'autres agents rendent en même temps). Fichiers temporaires dans `/tmp/claude-0/s/466780341681/scratchpad/materiaux/<ton nom>/`. Le contenu se vérifie avec `python3 tools/gen/verifier_contenu.py` : 0 erreur sur tes fichiers. Le contenu se rédige créature par créature ; un script peut mettre en forme, pas inventer les noms et descriptions par combinaisons de mots. Rapport final : 12 lignes au plus, avec ce qui est vérifié et ce qui ne l'est pas.
