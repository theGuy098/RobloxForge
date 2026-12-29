# Fiche lot 47 : rapports d'agents et documents

Lot : 46 documents lus (registre, `docs/analyse/REGISTRE.csv`, lignes 1488 à 1534 ; `INVENTAIRE_MODELES.json` exclu, non ouvert). Lecture : `entier` pour les documents qui commandent, `structure` pour les rapports. En cas de conflit, `docs/refonte/` gagne.

## 1. Un ligne par document

Légende : VALIDE = encore vrai. DÉPASSÉ = remplacé. CONTREDIT = un autre document dit le contraire.

### docs/refonte/ (entier, sauf indication)
- `FEUILLE_DE_ROUTE.md` (entier) : ordre du travail, jalons 1 à 8. VALIDE (23-24 déc.). Contredit en partie par `LUMIERE.md` (voir §5).
- `INTERFACE_MOBILE.md` (entier) : règles d'interface sur téléphone et contrôle des chevauchements. VALIDE. Règle de 44 px reprise par `W1_T2`, qui ne l'applique pas au bouton d'attaque en 640x360 (58 px, mais 64 px visés par `W1_T2` lui-même).
- `INVENTAIRE_MODELES.md` (structure) : inventaire par note A/B/C, 27 décembre. VALIDE comme photographie. Chiffres monstres (A 60, non noté 508) ne correspondent pas aux groupes de `.claude/reprise/10_SEUIL_DE_QUALITE.md` §5 (38 / 60 / 127 / 210) : à réconcilier.
- `LUMIERE.md` (entier) : règles de lumière, saturation 1,18. VALIDE. Contredit par `FEUILLE_DE_ROUTE.md` 1.7 (« saturation +15 % »).
- `docs/references_visuelles.md` (structure) : notes de l'autre jeu du 9 décembre, ambiance et interface. Partiellement DÉPASSÉ : il vise « cuir et parchemin » (bruns, crème, rouge), contredit par `LUMIERE.md` et `INTERFACE_MOBILE` (« ivoire et or »).
- `docs/recompenses_integration.md` (structure) : branchement des récompenses W10_T2. Non câblé (dit lui-même). VALIDE comme plan. Voir doublon §5.

### Rapports W1 (structure)
- `W1_T1_persistance` : réparation de profil (`DataHealth`), `Transaction` pur. VALIDE. Non branché (`Transaction` sans appelant ; `DataHealth.inspect` hors prod). Texte d'expulsion proposé, non appliqué.
- `W1_T2_tactile` : disposition tactile (`TouchLayout`, `TouchController`). VALIDE. Décision non prise : `CombatHud.lua` crée déjà des boutons tactiles, double action possible. Garde absente de la disposition.
- `W1_T3_securite` : anti-triche (`AntiCheat`), `AdminPolicy` par UserId. Partiellement DÉPASSÉ : `AdminPolicy` pas branché ; `MapAdmin.isAdmin` par nom reste actif.
- `W1_T4_qualite_mobile` : préréglages qualité, budgets de Parts. VALIDE. Branchements (QualityController, VegetationController...) non faits. Budget de Parts non branché.
- `W1_T5_telemetrie` : journal d'erreurs, écran de chargement, récompense quotidienne (`DailyReward`). VALIDE. Branchements non faits. Doublon possible avec `W10_T2` (voir §5).

### Rapports W19 (structure)
- `W19_T4_audit_3d` : script lecture seule `tools/assets/audit_3d.py` sur 1 620 GLB. VALIDE. Périmètre `art/export` seulement (armures non couvertes). Doublons et orphelins non corrigés.
- `W19_T5_carte_plan` : contrôle de cohérence des zones, 27 tests. VALIDE. Non corrigé : nom du continent « Valdrenne » (`ContinentData`) contre « Orrevane » ailleurs ; `MapLayout.lua` dit être remplacé alors que trois modules l'utilisent.

## 2. Défauts signalés, peut-être jamais corrigés
- `W19_T4` : 104 pièces `archi_a` absentes de l'inventaire ; doublons `Buisson_genet_01/02`, `cotes_geantes` (§ rapport, section 4). Non appliqué (lecture seule).
- `W19_T5` : « Valdrenne » / « Orrevane » ; `MapLayout.lua` encore utilisé. Non appliqué.
- `W1_T3` : `MapAdmin` identifie l'admin par nom. `AdminPolicy` n'est pas branché : l'admin est donc encore décidé par le nom. Risque de sécurité.
- `W1_T2` : `CombatHud` et `TouchController` tous deux actifs = action jouée deux fois. Décision (a)/(b) non prise.
- `W1_T1` : `ProfileStore` renvoie nil à la fois si le DataStore est injoignable et si le verrou est tenu ailleurs ; le message d'expulsion ne distingue pas les deux.
- `INVENTAIRE_MODELES.md` : 224 modèles A non posés, non cités dans le code de pose (section 5).

## 3. Règles chiffrées utiles
- Cibles tactiles : 44 px minimum, écart 8 px (`INTERFACE_MOBILE` §3). Gros bouton 64 à 88 px (`W1_T2`).
- Tailles d'écran à tester : 640x360 à 1920x1080, 9 tailles (`INTERFACE_MOBILE` §Contrôle).
- Saturation monde : 1,18, ne plus augmenter (`LUMIERE` §Règles).
- Aucune surface blanche au-dessus de 92 % de luminance (`LUMIERE`).
- Seuils de qualité : 24 i/s mobile, 40 i/s PC, marge 12 (`W1_T4`).
- Anti-triche : vitesse 26 studs/s, téléportation 34 studs, vol 2,5 s, snapback à 3, kick à 8 (`W1_T3`).
- Aucune réclamation de récompense deux fois par jour UTC (`recompenses_integration`).
- Modèles A : note 8 et plus ; B : 6 à 7,5 ; C : 5,5 et moins (`INVENTAIRE_MODELES.md`).
- Arbres A : 12 essences v3 seulement (Val d'Aube et Marches Sylvestres).
- Limite de 20 nouveaux messages d'erreur par minute (`W1_T5`).

## 4. Travaux promis, jamais faits (à vérifier dans le code, pas lu ici)
- `FEUILLE_DE_ROUTE` 1.10 : textes FR/EN par clés, À FAIRE.
- `FEUILLE_DE_ROUTE` 2.15 : Brèchemoulin, À FAIRE ; `INVENTAIRE` §2 : 28 bâtiments de Brèchemoulin non posés.
- `W1_T5` : réclamation quotidienne (`ClaimDailyReward`) et champ `dailyReward` à ajouter au profil : non faits.
- `W1_T3` : grâce de téléportation dans `MapTeleportService` et `NpcService` : non faits.
- `W1_T1` : texte d'expulsion dans `ServerConfig.lua` : non fait.
- `INVENTAIRE` : 224 modèles A à poser ; kits de la Bibliothèque, Tour de la Guilde, Cathédrale à poser.

## 5. Contradictions (docs/refonte/ gagne)
- Saturation : `LUMIERE.md` (1,18, « ne plus augmenter ») contre `FEUILLE_DE_ROUTE.md` 1.7 (« +15 % »). Retenir 1,18.
- Palette : `references_visuelles.md` (cuir, parchemin, rouge) contre `LUMIERE.md` et `INTERFACE_MOBILE.md` (ivoire et or). Retenir ivoire et or, `refonte` gagne.
- Récompense quotidienne : `W1_T5` crée `DailyReward.lua` (série, un cran de moins) ; `recompenses_integration.md` dit « réutilisé sans modification ». Deux modules, deux règles (série contre UTC). À trancher.
- Admin : `AdminPolicy` (UserId) contre `MapAdmin` (nom), tous deux décrits dans `W1_T3`.
- Monstres : `INVENTAIRE_MODELES.md` (60 A, 508 non notés) contre `10_SEUIL` (38 / 60 / 127 / 210).
