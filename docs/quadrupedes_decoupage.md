# Découpe de `quadrupedes.glb` en fichiers envoyables

Suite de `docs/monstres_modeles.md` (section 3). Le fichier `art/export/rigs/quadrupedes.glb` (60 Mo) est refusé
par l'API d'upload des modèles. Cette découpe produit des GLB de moins de 8 Mo, sans rien envoyer à Roblox.

## 1. Constat (lecture de l'en-tête GLB, sans Blender)

- GLB 2.0, un seul tampon binaire de 58 364 496 octets, généré par Blender 5.3 (export glTF).
- 2 974 nœuds, 2 889 maillages, 388 matériaux, 6 581 accesseurs et vues de tampon.
- **85 nœuds racines de scène**, un par espèce, nommés `Monstre_<id>`. Ce sont les 85 entrées de `art/export/rigs.json`.
  Chaque racine porte une `translation` (placement côte à côte dans le GLB) et des enfants.
- Regroupement par espèce : un sous-arbre complet par racine. Les nœuds sont nommés
  `Monstre_<id>__<Articulation>__<rôle>` (articulation au sens de `squelettes.lua` : `Tete`, `Colonne`, `PatteAvG`…).
  Les nœuds intermédiaires d'articulation portent la même hiérarchie que l'original.
- **Aucun** `skin`, **aucune** animation, **aucune** texture (`images` et `textures` absents). Le squelette est donc
  uniquement la hiérarchie de nœuds. Aucun matériau n'est partagé entre deux espèces (388 matériaux, un par pièce).
- Taille des espèces (octets de vues de tampon) : de 613 476 (`bouquetin_ferreux`) à 952 908 (`limier_de_marbre`).
  Aucune espèce ne dépasse 8 Mo : la réduction de textures ou le décimage prévus en secours ne sont pas nécessaires.

## 2. Méthode

Script : `tools/monstres/split_quadrupedes.py` (bibliothèque standard uniquement, lancé avec `python3 -I`).

1. Lecture de la source en lecture seule. Refus de tout ce que la découpe ne sait pas recopier fidèlement
   (skin, caméra, morphing, texture, accesseur sparse) : aucune espèce du fichier n'est concernée.
2. Pour chaque racine, parcours du sous-arbre ; collecte des maillages, matériaux, accesseurs et vues utilisés.
3. Regroupement glouton (premier ajustement, espèces les plus lourdes d'abord). La taille de chaque candidat est
   mesurée exactement (JSON et binaire) avant de l'accepter. Plafond : 7 500 000 octets par fichier.
4. Écriture : les octets des vues de tampon sont recopiés à l'identique, les index sont renumérotés, les noms de
   nœuds, de maillages et de matériaux sont conservés. Chaque vue garde le même reste modulo 4 que dans la source,
   donc l'alignement absolu de chaque accesseur est inchangé.
5. Relecture de chaque fichier écrit, à partir des seuls octets : nœuds (nom, transformation, maillage, enfants),
   maillages (attributs, index, matériau), matériaux (JSON identique), accesseurs (champs `min`/`max`/`count`
   identiques et octets identiques), taille inférieure au plafond.

**Choix technique :** la consigne préférait Blender headless. La recopie pure Python a été retenue parce que le
fichier source n'a ni skin ni texture : Blender aurait réécrit l'export (repère, quantification, matériaux par
défaut) sans gain. Blender a en revanche servi de **vérification indépendante** (section 4).

Exécution : `python3 tools/monstres/split_quadrupedes.py` (environ 3 s). Sortie : `art/export/rigs/quadrupedes_split/`.

## 3. Fichiers produits

Source : 60 345 360 octets, 85 espèces, 2 974 nœuds. Total des 9 fichiers : 61 051 124 octets (le surcoût vient
des en-têtes JSON répétés dans chaque fichier, environ 0,3 à 0,5 Mo chacun). Liste complète et tailles :
`art/export/rigs/quadrupedes_split/manifest.json`.

| Fichier | Octets | Mo | Espèces | Nœuds | Espèces contenues |
|---|---:|---:|---:|---:|---|
| quadrupedes_01.glb | 6919340 | 6.92 | 8 | 276 | limier_de_marbre, lemur_des_marecages, fennec_de_glace, panthere_des_chenes, cerf_des_tombes, mulot_meunier, rat_des_cales, lezard_du_magma |
| quadrupedes_02.glb | 7026192 | 7.03 | 9 | 317 | mangouste_des_neiges, chat_des_marees, lemur_des_eboulis, pangolin_enchante, herisson_des_digues, pangolin_des_forges, chacal_des_brumes, cerf_du_phare, grenouille_des_neiges |
| quadrupedes_03.glb | 6951716 | 6.95 | 9 | 317 | tapir_des_digues, chat_incandescent, cerf_blanc_des_brumes, chacal_vitreux, lezard_des_mosaiques, lynx_des_congeres, buffle_des_canyons, crapaud_cristallin, singe_des_recifs |
| quadrupedes_04.glb | 7429428 | 7.43 | 10 | 349 | chacal_des_fougeres, rat_des_glaciers, loutre_incandescente, loup_des_cimes, lion_de_braise, mouflon_des_dunes, rainette_cristalline, chevre_egaree, marmotte_blanche, antilope_de_l_ergs |
| quadrupedes_05.glb | 7232540 | 7.23 | 10 | 357 | loup_gris, cerf_spectre, loup_blanc, mangouste_salee, antilope_solaire, lionne_de_la_couronne, grenouille_alpine, ours_des_igloos, renard_flamboyant, loup_rose |
| quadrupedes_06.glb | 6976400 | 6.98 | 10 | 346 | chevre_royale, mouflon_des_bassins, blaireau_scintillant, tapir_des_crateres, sanglier_cuirasse, tortue_des_catacombes, gazelle_des_colonnes, antilope_des_chenes, taureau_des_mosaiques, ours_brumeux |
| quadrupedes_07.glb | 7301052 | 7.30 | 11 | 372 | rainette_perlee, mouflon_cristallin, salamandre, tamanoir_des_marees, taureau_des_racines, pangolin_des_gorges, marmotte_des_arenes, marmotte_des_ruines, cerf_des_nenuphars, ours_de_l_ecume, rat_des_pics |
| quadrupedes_08.glb | 6915208 | 6.92 | 11 | 393 | lion_de_cristal, renard_des_mosaiques, renard_luisant, lezard_des_canyons, rainette_du_phare, tamanoir_alpin, antilope_des_neiges, yack_blanc, singe_runique, antilope_des_tourbieres, ours_des_fougeres |
| quadrupedes_09.glb | 4299248 | 4.30 | 7 | 247 | lemur_des_tourbieres, tamanoir_des_tombes, tapir_fantomatique, tigre_du_magma, yack_moussu, crapaud_des_cendres, bouquetin_ferreux |

Espèces écartées : aucune. Les 85 espèces sont couvertes une fois et une seule.

## 4. Vérification

- **Relecture interne** (script, octets seuls) : réussie pour les 9 fichiers.
- **Ré-import Blender 5.3 headless** (`tools/blender_headless/runbl.py`, script de contrôle hors dépôt) :
  chacun des 9 fichiers s'ouvre. Union des fichiers : 2 889 maillages, 85 nœuds racines, 814 666 triangles et
  2 367 907 sommets, tous identiques à la source (noms de maillages et de racines compris).
- Non vérifié : l'import par le 3D Importer de Studio, `InsertService:LoadAsset`, et le nom des nœuds après
  import Roblox (Roblox peut renommer ou encapsuler les nœuds).

## 5. Envoi (non lancé)

Script : `tools/assets/upload_quadrupedes.py`, calqué sur `tools/assets/upload.py`. Il lit `manifest.json`,
refuse tout fichier de 10 Mo ou plus, renvoie les fichiers en erreur 429 avec attente croissante, écrit
`art/export/quadrupedes_model_ids.json` après chaque envoi réussi (écriture atomique), et ne renvoie jamais un
fichier déjà présent dans ce JSON. La clé et l'identifiant ne viennent que de `ROBLOX_API_KEY` et `ROBLOX_CREATOR_ID`.

Vérification sans réseau : `python3 -I tools/assets/upload_quadrupedes.py --liste` (plan, tailles, état).
Test simulé (API factice, sorties redirigées hors dépôt) : 429 réessayé, erreur 500 signalée puis reprise sans
renvoyer les 8 fichiers déjà envoyés.

Format du JSON produit : `{ "quadrupedes_01.glb": "rbxassetid://<n>", ... }`. Il est distinct de
`art/export/monstres_model_ids.json` (une entrée par zone) : `tools/monstres/gen_model_ids.py` ne le lit pas.

## 6. Ce que l'orchestrateur doit faire ensuite

1. Lancer l'envoi avec la clé dans l'environnement :
   `ROBLOX_API_KEY=... ROBLOX_CREATOR_ID=... python3 tools/assets/upload_quadrupedes.py` (ajouter `--group` si l'asset
   appartient à un groupe). Relancer tant que la sortie signale des fichiers « à relancer ».
2. Généraliser `tools/monstres/gen_model_ids.py` (ou écrire un générateur à côté) pour lire
   `art/export/quadrupedes_model_ids.json` et `manifest.json`, et produire les identifiants par espèce
   (`Monstre_<id>` -> fichier, nœud racine). Ce générateur doit prendre en compte les nœuds racines des 85 espèces.
3. Brancher le chargement des quadrupèdes riggés : `docs/monstres_modeles.md` section 4 (aucune ligne de branchement
   n'a été écrite par cette tâche).
4. Décider du sort des 11 espèces déjà découpées dans `art/export/monstres_quadrupedes/` : cette découpe les couvre
   aussi (même noms de racines). Une seule source doit être retenue.

## 7. Limites

- Les GLB ne contiennent que la géométrie et la hiérarchie. Les poses (`shared/logic/monstres/Poses`) ne s'appliquent
  pas tant qu'il n'y a pas de skin ; la découpe n'en crée pas.
- Les 9 fichiers n'ont pas été importés dans Studio. Le nom des nœuds après import Roblox n'est pas garanti.
- Les modèles chargés sont statiques tant que le branchement du point 6.3 n'est pas fait.
