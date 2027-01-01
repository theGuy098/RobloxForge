# Monstres : première génération retirée

**Drapeau** : aucun (décision du créateur). La règle vaut partout sauf profil `ancien`. **Aucune ligne à ajouter dans les fichiers réservés.**

**Règle** : `data/monstres/retires.lua` (210 espèces de `premiere_generation.lua`, 203 reviennent quand leur modèle est dans `prets`, 7 jamais).
Verrous : `Spawning` (tirage et boss), `MonsterService.newBody` (dernier filet), `ReperesMonstresService`, `DungeonLocalHost.foes` (l'ennemi est compté abattu, la salle avance), `MonsterModelService` (plus aucun GLB de zone ni quadrupède). Les vieux gabarits restés dans la place partent au démarrage dans `ServerStorage.MonstresPremiereGeneration` (rien n'est enregistré).
`DungeonGen` (aucun appelant dans le jeu) n'est pas filtré.

**Quêtes qui visent une espèce absente** (`StoryChapters`) ; la quête reste bloquée tant que le modèle n'est pas prêt :

| Étape | Espèce | Remplaçant |
|---|---|---|
| ch1_q8 | mere_des_noyes | mere_des_bourbiers (prévu) |
| ch3_q8 | archiviste_desseche | momie_archiviste (prévu) |
| ch4_q8 | gardien_du_col_glace | roi_givre (prévu) |
| ch8_q8 | cerf_blanc_des_brumes | cerf_lunaire (prévu) |
| ch2_q8 | contremaitre_de_fer | contremaitre_pilon (modèle fait le 29/12, à envoyer) |
| ch5_q8 | cendrier_premier | golem_fournaise (modèle fait le 29/12, à envoyer) |
| ch6_q7 | statue_veilleuse | statue_lanciere (modèle fait le 29/12, à envoyer) |
| ch6_q8 | souvenir_du_premier_forgeron | forgeron_spectral (modèle fait le 29/12, à envoyer) |

Aussi : boss mondial `cerf_blanc_des_brumes` annoncé par `WorldEventFlow` ; boss de la grotte du plateau (souvenir) absent ; Souterrains de la Sylve presque vides (drapeau `dungeons` éteint). Les boss du continent se limitent à vieux_crabe_roi et meunier_fendu.

**Val d'Aube (PC)**
1. `faucon_des_digues` : `lot_e_01` jamais envoyé, il n'a pas de modèle.
2. `herisson_des_digues`, `corbeau_des_moulins` : `lot_c_02` envoyé (109757664748458, `model_ids.json`) mais `MonsterModelIdsV2.lua` et `installer_monstres_v2.luau` disent 0 : relancer `art/blender/monstres_v2/generer_donnees.py`.
3. Lancer l'installateur v2 ; le journal d'audit `monstres_val_ready` liste les espèces `sansModele`.
Chiffres (épéiste, niveau égal) : tués en 4,2 à 6,2 s, mort en 32 à 54 s sans se défendre. `BalanceTuningApply` retiré du Val (il ajoutait 20 % de vie au mulot, 17 % au hérisson, 8 % au faucon).

**Inscrire le bestiaire (PC)** : envoyer les GLB, écrire `art/export/bestiaire/assets_ids.json` (`{"id":"numéro"}`), puis `lune run tools/lune/inscrire_bestiaire`. Dans Studio : `require(...logic.monstres.InstallateurBestiaire).installerTout()`. Après contrôle : `lune run tools/lune/inscrire_bestiaire --prets id1,id2`, relancer l'installateur.
Reste côté client (`MonsterVisuals.create`) : animer avec `model:GetAttribute("Morphotype") or def.morphotype`, sinon un nouveau modèle garde les poses de l'ancienne espèce. Styles et effets d'Atelier non repris.

**Tests** : `MonstresRetires ReperesMonstresService Bestiary BossMondeServeur DemarrageEssai`.
**Non testé** : tout Studio (installateurs, rangement des gabarits, donjons), butin obtenu seulement d'espèces retirées.
