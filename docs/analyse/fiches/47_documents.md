# Fiche lot 47 : rapports d'agents et documents

Lot : 46 documents lus (registre `docs/analyse/REGISTRE.csv`, lignes 1488 à 1534). `INVENTAIRE_MODELES.json` exclu, non ouvert. Lecture : `entier` pour les documents qui commandent, `structure` pour les rapports. En cas de conflit, `docs/refonte/` gagne.

Légende : VALIDE = encore vrai comme description. DÉPASSÉ = remplacé. CONTREDIT = un autre document dit le contraire. « Non branché » = le rapport lui-même dit que rien n'appelle le module (vérifié par ses propres lignes de branchement, pas par recherche dans le code).

## 1. Une ligne par document

### docs/refonte/ et docs/
- `refonte/FEUILLE_DE_ROUTE.md` (entier) : ordre du travail, jalons 1 à 8, états FAIT / EN COURS / À FAIRE. VALIDE (23-24 déc.). Contredit par `LUMIERE.md` sur la saturation (§5).
- `refonte/INTERFACE_MOBILE.md` (entier) : règles d'interface sur téléphone, contrôle des chevauchements, 9 tailles d'écran. VALIDE. Sa règle de 44 px est tenue par `W1_T2`. Le bouton d'attaque tombe à 58 px en 640x360 dans `W1_T2` (rapport §5, ligne 66) : écart avec son propre seuil de 64 px, pas avec ce document.
- `refonte/INVENTAIRE_MODELES.md` (structure) : inventaire A/B/C du 27 décembre. VALIDE comme photographie. Ses comptes monstres (A 60, non noté 508) ne correspondent pas aux groupes de `.claude/reprise/10_SEUIL_DE_QUALITE.md` §5 (38 / 60 / 127 / 210). À réconcilier.
- `refonte/LUMIERE.md` (entier) : règles de lumière, saturation 1,18 validée sur téléphone le 23 décembre. VALIDE. Défauts connus listés (eau du couchant trop rouge, eau de l'aube tachetée, sol trop sombre à 17 h 48, lueurs trop grosses).
- `references_visuelles.md` (structure) : notes d'un autre jeu, vidéos du 9 décembre. DÉPASSÉ en partie : vise « cuir et parchemin » ; `LUMIERE.md` et `INTERFACE_MOBILE` disent « ivoire et or ».
- `recompenses_integration.md` (structure) : branchement de `W10_T2` (récompense quotidienne, succès, réputation). Non câblé selon lui-même. VALIDE comme plan. Doublon avec `W1_T5` (§5).

### Rapports W1 (structure)
- `W1_T1_persistance` : réparation de profil (`DataHealth`), `Transaction` pur. VALIDE. Non branché (`Transaction` sans appelant ; `DataHealth.inspect` hors prod, rapport §4).
- `W1_T2_tactile` : disposition tactile (`TouchLayout`, `TouchController`). VALIDE. Décision (a)/(b) avec `CombatHud` non prise (rapport §3). Pas de garde dans la disposition.
- `W1_T3_securite` : anti-triche (`AntiCheat`), `AdminPolicy` par UserId, audit des 60 remotes. VALIDE comme logique. `AdminPolicy` non branché : l'admin reste décidé par `MapAdmin` (rapport §3, point 2).
- `W1_T4_qualite_mobile` : préréglages qualité, budgets de Parts. VALIDE. Branchements (`QualityController`, `VegetationController`, `NpcIdleController`, `VfxPlayer`) écrits dans le rapport mais non faits. Budget de Parts non branché (§3 f).
- `W1_T5_telemetrie` : journal d'erreurs, écran de chargement, récompense quotidienne (`DailyReward.lua`). VALIDE. Branchements non faits. Doublon avec `W10_T2` (§5).

### Rapports W2 (structure)
- `W2_T1_equilibrage` : simulation de combat `BalanceSim`, 91 espèces plus faibles que la référence de 10 niveaux plus bas. VALIDE comme rapport. Aucune donnée modifiée.
- `W2_T2_game_feel` : retours de frappe `HitFeel`, chiffres `DamageNumbers`. VALIDE. Non branché (contrôleur inerte).
- `W2_T3_statuts` : `StatusEffects`, `DeathPenalty`, `Durability`. VALIDE mais DOUBLON : `Skills.lua` a déjà `Skills.Effects` (stun, slow, burn, bleed, shield, regen, guard), le rapport le dit (§5).
- `W2_T4_tutoriel` : tutoriel 14 étapes, `MainQuest` (8 quêtes, niveaux 1 à 24), `QuestJournal`. VALIDE. Non branché.
- `W2_T5_audio_ui` : `AudioMix`, `Accessibility`, page Réglages. VALIDE. Non branché.

### Rapports W3 (structure)
- `W3_T1_monstres_modeles` : chargeur de 297 monstres par 9 zones (`MonsterModelLoader`). VALIDE. Sans effet tant que `MonsterVisuals` n'est pas modifié.
- `W3_T2_economie_echanges` : `Auction`, `TradeSession`, `EconomySim`. VALIDE. Non branché.
- `W3_T3_boss` : `BossPhases` (12 boss), `Telegraph`, `BossScaling`. VALIDE. Non branché (rapport §5, « rien n'est branché »).
- `W3_T4_social` : `Party`, `Guild`, `ChatChannels`. VALIDE. Non branché. Doublon avec `W9_T3` (§5).
- `W3_T5_monde_cycle` : `DayNight`, `Weather`, `DangerZones`, `AtmosphereController`. VALIDE. Non branché.

### Rapports W4 et W5 (structure)
- `W4_T1_succes_classements` : 294 succès, classements, réputation. VALIDE comme logique pure. Non branché.
- `W4_T2_metiers_enchant` : enchantements, cuisine, maîtrise. VALIDE. Non branché.
- `W4_T3_falaises_grottes` : `CliffWall`, `CaveAmbience`. VALIDE. Non branché.
- `W4_T4_monetisation` : reçus d'achat, passe de saison, droits. VALIDE comme logique. Non branché.
- `W5_T1_donjons` : donjons, boss mondiaux, événements saisonniers. VALIDE. Non branché.
- `W5_T2_butin` : pitié, partage, audit des coffres. VALIDE. Non branché.
- `W5_T3_gameplay_misc` : verrouillage, montures, planeur, admin. VALIDE. Non branché. Bloquant pour montures et planeur (§2).
- `W5_T4_localisation` : traduction EN, `Locale`, 399 + 69 clés. VALIDE. Partiellement branché par `W9_T2`.
- `W5_T5_quadrupedes` : découpe de `rigs/quadrupedes.glb` (60,3 Mo, 85 espèces) en 9 fichiers. VALIDE. Envoi non lancé.

### Rapports W6 (structure)
- `W6_T1_pnj_vie` : dialogues à embranchements (10 PNJ), emplois du temps, journal de lore. VALIDE. Non branché. Rôles incompatibles entre `NpcData` et `NpcSchedule` (§5).
- `W6_T2_personnage` : création de personnage, comparaison d'équipement, fiche, mannequin, spectateur. VALIDE. Non branché. Signale un bug existant (§2).
- `W6_T3_audio_assets` : musique par région, pas, préchargement, `verify_assets.py`. VALIDE. Non branché ; `verify_assets --offline` dit « 0 anomalie » (contredit par `W9_T5`, §5).
- `W6_T4_maison` : maison personnelle, coffre (`Storage`), points d'intérêt (`PoiExtra`). VALIDE. Non branché.

### Rapports W7 et W8 (structure)
- `W7_T1_diagnostic_mobile` : surcouche de diagnostic (`DiagnosticController`, `DiagnosticOverlay`), test de fumée Studio. VALIDE. Non branché. Test de fumée non exécuté (Studio).
- `W8_T1_cinematiques` : lecteur de cinématiques (`CameraPath`, `CinematicPlan`, 16 cinématiques). VALIDE. Non branché. Épithètes de boss écrites pour l'occasion (§5).
- `W8_T2_analytics_live` : entonnoir (`Funnel`), notes de patch (`PatchNotes`), retours (`Feedback`), mentions légales, `live_ops.md`. VALIDE. Non branché. Pas de filtre TextService : la collecte ne doit pas être activée (§5).
- `W8_T3_histoire` : six chapitres, 48 quêtes (`StoryChapters`, `StoryProgress`). VALIDE. Non branché. Trou de niveau 24 à 55 (§2).
- `W8_T4_integration_sim` : cinq specs d'intégration, 108 tests. VALIDE. Quatre bugs notés, aucun corrigé (§2).

### Rapports W9 (structure)
- `W9_T1_profil` : schéma du profil v7 (14 champs), `DataSchema.LIMITS`. VALIDE. Modifie `DataSchema.lua`. Une seule migration non branchée côté services.
- `W9_T2_locale` : routage FR/EN dans `Strings.lua`, `LanguageController`. VALIDE. Partiellement branché (`init.client.lua` à faire). `MarketStrings` non routé.
- `W9_T3_social` : `SocialFlow`, `PartyService`, `ChatService` (filtre TextService), contrôleur. VALIDE. Non branché (lignes d'init données).
- `W9_T4_boss` : `BossTelegraphPlan`, service de phases, rendu des zones. VALIDE. Drapeau `bossTelegraph` à `false`, attaques non frappées (§5).
- `W9_T5_quadrupedes` : identifiants des 85 quadrupèdes dans `MonsterModelIds.lua`. VALIDE. Chargement nulle part (volontaire). Régression de `verify_assets.py` (§2).

### Rapports W19 (structure)
- `W19_T4_audit_3d` : `tools/assets/audit_3d.py`, lecture seule, 1 620 GLB. VALIDE. Périmètre `art/export` seulement.
- `W19_T5_carte_plan` : contrôle de cohérence des zones, 27 tests, 0 anomalie. VALIDE. Non corrigé : « Valdrenne » (§2).

## 2. Défauts signalés, peut-être jamais corrigés

- **Sécurité, admin** : `MapAdmin.isAdmin` décide par nom ; `AdminPolicy` (par UserId) n'est pas branché (`W1_T3` §3, point 2 et §5).
- **Achats** : `DataService.flush` n'existe pas. Un achat peut être accordé puis perdu si le serveur tombe (`W4_T4` §5.1). Bloquant avant toute vente.
- **Anti-triche** : plafond global de 26 studs/s (×1,25). Loup 35,2, lézard 38,4, planeur 40 seraient ramenés en arrière. Il faut un plafond par joueur (`W5_T3` §5).
- **Combat, double action** : `CombatHud` et `TouchController` actifs ensemble = action jouée deux fois (`W1_T2` §3). `CombatController` appelle encore `VfxPlayer.shake` (lignes 394-398, 665, 719) et `AnimPlayer.freeze` : double secousse et double arrêt avec `HitFeel` (`W2_T2` §4).
- **Événement `hits`** : pas de `maxHp` ni `killed` (`CombatActionService`, lignes 205-217) : tout coup non critique est classé léger (`W2_T2` §4, point 3).
- **Doublon de statuts** : `StatusEffects` contre `Skills.Effects` (`Skills.lua`), déjà signalé par `W2_T3` §5.
- **Bug existant d'affichage** : `src/client/ui/ItemDetail.lua` ligne 194 passe le niveau d'objet à la place du numéro de modèle (`W6_T2` §5).
- **Son en double** : `SfxController` applique déjà `VolumeMusique` ; `AudioMixController` routerait le même son (`W2_T5` §3-5). `MusicController` et `SfxData.music` jouent deux musiques en même temps si les deux démarrent (`W6_T3` §3.3).
- **Volume musique** : groupe `Music` × 0,25 : une piste à 0,28 sort à 0,07 (`W6_T3` §5).
- **Contraste** : `Theme.lua` sous le seuil de 4,5 : parchemin 2,44, réussite 3,36, crème sur réussite 4,02 (`W2_T5` §5). Non corrigé.
- **Format français** : `%` isolé dans `hud_error_cap_reached` (« 60 % atteint ») et `forge_failure_lose` (`W5_T4` §5, rappelé par `W9_T2` §5). Non corrigé.
- **Chat et système** : `ChatChannels.reaches` (ligne 203) : le canal « system » n'atteint personne (`W8_T4`, bug 4).
- **Garde de nom de guilde** : `Guild.lua` lignes 147 et 166 : « Badminton Club » refusé (sous-chaîne « admin ») (`W8_T4`, bug 3).
- **Équilibrage** : `BalanceSim.lua` lignes 321, 359, 380 : boss non dangereux à DPS élevé, 91 espèces trop faibles (`W8_T4`, bugs 1-2). Données actuelles uniquement. Arme forgée qui ne suit pas le niveau (facteur 0,34 au niveau 199, `W2_T1` §5).
- **Boss** : durées d'annonce des fiches (0,55 à 0,70 s) sous le minimum tactile (`W3_T3` §5). Fiches `docs/monstres/boss/*.md` à corriger.
- **Test de fumée** : aucun module ne porte `-- validate()`, donc il ne valide rien (`W7_T1` §5).
- **Zone affichée** : `DiagnosticController` lit le premier `TextLabel` de `ZoneTitle` : fragile (`W7_T1` §5).
- **Tutoriel** : touche M ouvre le marché (`Hud.lua`), pas la carte (`W2_T4` §5). `deliver` ne débite pas l'inventaire.
- **Outil d'assets** : `tools/assets/verify_assets.py` ligne 65, motif `RE_LUA_MONSTRE` capture aussi les 85 quadrupèdes : « Anomalies : 85 » au lieu de 0 (`W9_T5` §3). Pire : `docs/assets_registre.md` a été réécrit et son ancien contenu n'est plus récupérable (`W9_T5` §3).
- **Monde** : `W19_T5` signale `MapLayout.lua` « remplacé » alors que trois modules l'utilisent ; `ContinentData` dit « Valdrenne ».
- **Matériaux de monstres** : `W5_T2` §4 : monstres de niveau 150 et plus à 0,05 matériau, catalogue max niveau 8.
- **Pitié de butin** : `LootPity` config (légendaire 150) très sous les 14 000 kills actuels (`W5_T2` §3a).
- **Trou de progression** : le prologue finit au niveau 24, le chapitre 1 de l'histoire commence au niveau 55 (`W8_T3` §5). Décision de conception la plus importante.
- **Rôles PNJ** : `NpcData` (habitant, donneur, marchand, passeur) et `NpcSchedule` (forgeron, marchand, garde, aubergiste, villageois, fermier) ne se correspondent pas (`W6_T1` §3e).

## 3. Règles chiffrées utiles
- Cibles tactiles 44 px minimum, écart 8 px ; gros bouton 64 à 88 px (`INTERFACE_MOBILE` §3 ; `W1_T2`).
- Neuf tailles d'écran de 640x360 à 1920x1080 (`INTERFACE_MOBILE` §Contrôle).
- Saturation monde 1,18, ne plus augmenter ; aucune surface blanche au-dessus de 92 % de luminance (`LUMIERE` §Règles).
- Qualité : seuils 24 i/s mobile, 40 i/s PC, marge 12 ; un cran de changement au plus toutes les 20 s (`W1_T4`).
- Anti-triche : 26 studs/s, téléportation 34 studs, vol 2,5 s, retour arrière à 3, expulsion à 8 (`W1_T3`).
- Modèles : A = note 8 et plus ; B = 6 à 7,5 ; C = 5,5 et moins (`INVENTAIRE_MODELES.md`).
- Arbres A : 12 essences v3 seulement, à Val d'Aube et Marches Sylvestres (`INVENTAIRE_MODELES.md` §1).
- Chiffres de rétention : alerte à 35 % de chute entre deux étapes (`W8_T2`).
- Journal d'erreurs : 20 nouveaux messages par minute, 300 et 800 caractères (`W1_T5`).
- Feedback : 1 retour toutes les 2 minutes, 10 par jour (`W8_T2`).
- Succès : 294, 834 paliers, 22 cachés (`W4_T1`).
- Profil v7 : moins de 8 Ko par défaut, moins de 64 Ko au maximum (`W9_T1`).
- Réparation : pas de remise à zéro d'un acquis, réglage corrigé (`W9_T1` §2).

## 4. Travaux promis, jamais faits (à vérifier dans le code, pas lu ici)
- `FEUILLE_DE_ROUTE` 1.10 : textes FR/EN par clés, À FAIRE. Partiellement entamé par `W5_T4` et `W9_T2`.
- `FEUILLE_DE_ROUTE` 2.15 : Brèchemoulin, À FAIRE ; `INVENTAIRE` §2 : 28 bâtiments de Brèchemoulin non posés.
- `INVENTAIRE` §5 : 224 modèles A non posés, non cités ; kits de la Bibliothèque, Tour de la Guilde, Cathédrale à poser.
- `W1_T5` : réclamation quotidienne et champ `dailyReward` (`W9_T1` le déclare, service non écrit).
- `W1_T3` : grâce de téléportation dans `MapTeleportService` et `NpcService`.
- `W1_T1` : texte d'expulsion dans `ServerConfig.lua`.
- `W4_T4` : `docs/conformite_roblox.md`, règles exactes à vérifier. `DataService.flush` à créer.
- `W8_T1` : épithètes des boss à valider.
- `W8_T2` : filtre TextService des retours.
- `W9_T4` : compétences de boss sans frappe.
- `W5_T5` : envoi de 9 fichiers quadrupèdes non lancé.
- `W6_T3` : 17 pistes et 36 sons de pas à fournir par le créateur.

## 5. Contradictions (docs/refonte/ gagne)
- Saturation : `LUMIERE.md` (1,18, « ne plus augmenter ») contre `FEUILLE_DE_ROUTE.md` 1.7 (« +15 % »). Retenir 1,18.
- Palette : `references_visuelles.md` (cuir, parchemin, rouge) contre `LUMIERE.md` et `INTERFACE_MOBILE.md` (ivoire et or). Retenir ivoire et or.
- Taxes de l'hôtel des ventes : `W3_T2` (2 % et 5 %) contre `docs/economie.md` §6 (12 % et 2,5 %), cité par `W3_T2` §5.
- Récompense quotidienne : `W1_T5` crée `DailyReward.lua` (série, un cran de moins) ; `recompenses_integration.md` dit le réutiliser sans modification (règle UTC). Deux modules. À trancher.
- Profil : `W4_T4` demande d'ajouter `monetisation` à `PlayerDefaults.lua` ; `W9_T1` ne modifie pas ce fichier et met les défauts dans `DataSchema.extensionDefaults`.
- Strings : `W5_T4` dit ne pas toucher `Strings.lua` ; `W9_T2` le modifie.
- Quadrupèdes : `W3_T1` dit 74 espèces à découper ; `W5_T5` et `W9_T5` disent 85 couvertes (11 déjà découpées en double).
- Vérification d'assets : `W6_T3` dit « 0 anomalie » ; `W9_T5` dit « 85 anomalies » avec le même script.
- Admin : `AdminPolicy` (UserId) contre `MapAdmin` (nom), tous deux décrits dans `W1_T3`.
- Social : `Party.lua` et `Guild.lua` (`W3_T4`) contre `SocialFlow.lua` (`W9_T3`) : deux gestions de groupe. DOUBLON à trancher.
- Monstres : `INVENTAIRE_MODELES.md` (60 A, 508 non notés) contre `10_SEUIL` §5 (38 / 60 / 127 / 210).
- Temps d'annonce : `W3_T3` (0,6 s ou 0,9 s, +0,25 s tactile) contre `W9_T4` (plancher 0,9 s, Telegraph 1,15 s pour un lourd tactile).
- Météo et régions : `W3_T5` et `W19_T5` disent « Valdrenne » ; `biomes.lua` (42 entrées) décrit Orrevane (`W3_T5` §5).
- Quêtes : `W2_T4` `MainQuest` (prologue 1 à 24) et `W8_T3` `StoryChapters` (dès 55) : deux suites, trou de 31 niveaux.
