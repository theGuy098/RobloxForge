# Fiche 46 : documents (lot à lire)

Lu en entier : les 54 documents du registre (`docs/analyse/REGISTRE.csv`, lignes 1434 à 1487). Aucun saut. Aucune commande lancée. Aucune donnée personnelle recopiée.

Légende : **valable** = encore vrai à ce jour ; **dépassé** = remplacé par un document plus récent (nommé) ; **contredit** = un autre document dit le contraire (nommé). Les lignes citées sont celles des fichiers lus.

## 1. Un document par ligne

### Documents de décision et d'analyse (6)

| Document | Sujet | État |
|---|---|---|
| `docs/qcm_decisions.md` | Réponses du créateur du 23 déc. 2026 | valable, sauf réponse 6 annulée par la 9 (l.24 et l.27) |
| `docs/questions_ouvertes.md` | Tableau de questions ouvertes | en partie dépassé : beaucoup de lignes « tranchée » ; la plupart « en attente » restent ouvertes |
| `docs/pvp_optionnel.md` | Règles PvP pures, non branchées | valable (l.3 : service non branché) |
| `docs/quadrupedes_decoupage.md` | Découpe de `quadrupedes.glb` en 9 fichiers | valable ; envoi jamais lancé (l.71) |
| `docs/quadrupedes_integration.md` | Chargeur des quadrupèdes, non branché | valable (l.32 à 34) |
| `docs/quetes_integration.md` | Tutoriel et quête principale, branchements à faire | valable ; ses événements client restent absents (l.105 à 109) |

### Rapports d'agents, série D (4)

| Document | Sujet | État |
|---|---|---|
| `rapports_agents/D1_butin.md` | Butin 150+, plafond x4 | **dépassé** par D6 (plafond x15, D6 l.3) |
| `rapports_agents/D2_simulateur.md` | Boss de référence corrigé à facteur 2,20 | valable ; contredit W10_T6 sur le nombre d'anomalies (voir §4) |
| `rapports_agents/D5_economie.md` | Puits de rareté, frais de craft | valable, rien branché (l.24 à 66) ; cible 60 à 70 % non atteinte (l.81) |
| `rapports_agents/D6_butin_releve.md` | Plafond butin x15 | valable, **remplace D1** ; drapeau `lootTuning` reste `false` |

### Rapports d'agents, série W10 (7)

| Document | Sujet | État |
|---|---|---|
| `W10_T1_tuto.md` | Serveur du tutoriel et quête | valable ; branchements à faire (l.36 à 59) |
| `W10_T2_recompenses.md` | Récompense quotidienne, succès, réputation | valable ; non branché ; titres non sauvegardés (l.49) |
| `W10_T3_monetisation.md` | Achats et passe de saison | en partie dépassé : `flush` existe maintenant (W10_T7) ; **contredit** par W15_T1 sur l'annulation (voir §4) |
| `W10_T4_corrections.md` | Filtre de mots interdits, canal système | valable, sans branchement |
| `W10_T5_cine.md` | Cinématiques côté client, drapeau | valable ; drapeau `cinematics` à poser (l.29 à 37) |
| `W10_T6_equilibrage.md` | Table de correction des PV | valable ; bug 2 (boss de référence) **dépassé** par D2 (l.61 à 63) |
| `W10_T7_flush.md` | `DataService.flush` | valable ; réponse à W10_T3 l.100 |

### Rapports d'agents, série W11 (5)

| Document | Sujet | État |
|---|---|---|
| `W11_T1_notify.md` | Hub `GameEvents` | valable ; `level` non émis (l.64 à 66) |
| `W11_T2_ecrans.md` | Réglages et écran de chargement | valable ; doublon avec `SettingsPage` (l.86) ; taille du texte sans effet (l.82) |
| `W11_T3_ui_quetes.md` | Journal, succès, popup quotidien | en partie dépassé : W12_T2 et W13_T5 corrigent les limites (l.45, l.46) |
| `W11_T4_dialogue.md` | Dialogues à embranchements | valable ; deux systèmes coexistent (l.109) |
| `W11_T5_anticheat.md` | Plafond de vitesse, admin sans identifiant | valable ; liste admin vide (l.6) ; seuil réel = 2 × plafond (l.28) |

### Rapports d'agents, série W12 (6)

| Document | Sujet | État |
|---|---|---|
| `W12_T1_hud.md` | Branchement menu et pages | valable ; textes en dur levés par W12_T6 (l.39 dépassé) |
| `W12_T2_etat_quetes.md` | Envoi du journal et de la progression | valable ; corrige W11_T3 l.45-46 |
| `W12_T3_guide_studio.md` | Guide de validation Studio, index des docs | valable ; l.19 signale une contradiction sur `quests` (voir §4) |
| `W12_T4_smoke.md` | Test de fumée des drapeaux | valable ; `smoke_test` jamais exécuté dans Studio (l.53) |
| `W12_T5_loot.md` | Table de butin 150+ | **dépassé** en partie : bornes [1 ; 4] (l.17) remplacées par D6 ; pitié non branchée (l.33) reste ouverte |
| `W12_T6_textes.md` | Traduction des écrans | valable ; textes du viewmodel restaient en français (l.46), traités par W13_T5 |

### Rapports d'agents, série W13 (5)

| Document | Sujet | État |
|---|---|---|
| `W13_T1_audio.md` | Pas, préchargement, musique | valable, inerte : aucun son `step_*` (l.112) ; **conflit musique** non tranché (l.122 à 123) |
| `W13_T2_montures.md` | Montures et planeur | valable ; touche G en conflit (voir §4) ; `MovementController` écrase la vitesse (l.60) |
| `W13_T3_fiche.md` | Fiche du personnage | valable ; bug `ItemDetail.lua` l.194 corrigé pour l'armure seulement (W14_T2 l.33) ; vie de référence absente (l.96 à 98) |
| `W13_T4_maison.md` | Maison et coffre, profil v8 | valable ; **bloquant** : `Storage.lua` l.9 (l.85 à 88) ; profil passé en v9 par W16_T2 |
| `W13_T5_pages.md` | Pages Quêtes et Succès complètes | valable ; corrige W11_T3 et W12_T6 sur les textes du viewmodel |

### Rapports d'agents, série W14 (4)

| Document | Sujet | État |
|---|---|---|
| `W14_T1_audit.md` | Audit sécurité des nouveaux services | valable ; C1, M1, M2, M3, M6 corrigés (W15_T1) ; M4 et M5 ouverts (W15_T1 l.20-21) |
| `W14_T1_mannequin.md` | Mannequin et mode spectateur | valable, drapeau `training` à `false` ; caméra non livrée (l.87) ; pas de consentement hors groupe (l.89) |
| `W14_T2_fiche_menu.md` | Fiche branchée au menu, touche P | valable ; corrige W6_T2 pour les armes (l.33 à 34) ; touche P, pas G (l.38) |
| `W14_T3_notes.md` | Notes de patch, retours joueurs | valable ; écarts 300/500 caractères et 1 min/2 min ouverts (l.79 à 82) |

### Rapports d'agents, série W15 (4)

| Document | Sujet | État |
|---|---|---|
| `W15_T1_corrections_audit.md` | Corrections de l'audit W14_T1 | en partie dépassé : C1 persisté par W16_T2 ; **contredit** par W10_T3 sur l'annulation (voir §4) |
| `W15_T2_loot_flag.md` | Butin derrière drapeau | valable ; drapeau `false` (l.3) |
| `W15_T6_tuto_ui.md` | Bandeau d'indice | valable ; clés ajoutées par W16_T1 : « clés manquantes » est dépassé |
| `W15_T7_evenements.md` | Boss mondial et saisons | valable ; `recordKill` branché par W16_T3 ; planning des boss non validé (l.76) |

### Rapports d'agents, série W16 (5)

| Document | Sujet | État |
|---|---|---|
| `W16_T1_cablage.md` | Câblage derrière drapeaux | valable ; les docs de W15_T6 et W15_T7 disent encore « clés manquantes » (l.58 à 59) |
| `W16_T2_dialogue_profil.md` | Récompenses de dialogue dans le profil v9 | valable, remplace la mémoire de W15_T1 ; **bloquant** : `giveItem` et `reputation` (l.76 à 79) |
| `W16_T3_boss_mondial.md` | Mort d'un boss relayée | valable ; identifiants de boss à vérifier (l.51) |
| `W16_T4_modeles_monstres.md` | Chargement à la demande des modèles | valable, drapeau absent ; rien ne se charge sans `definirActivite` (l.58) |
| `W16_T5_admin.md` | Console d'administration | valable, inactive sans identifiants (l.17) ; `/heal` sans contrôle de combat (l.62) ; `/give` sans plafond cumulé (l.63) |

### Rapports d'agents, série W17 (3)

| Document | Sujet | État |
|---|---|---|
| `W17_T1_cablage_statique.md` | Test statique du câblage | valable ; aucune anomalie sur le dépôt à la date du rapport (l.32) |
| `W17_T2_echanges.md` | Échanges entre joueurs | valable ; **bloquant** : `applyOps` n'existe pas (l.53) ; gel non branché (l.55) |
| `W17_T3_classements.md` | Classements hebdomadaires | valable, drapeau à `false` (l.19) ; pas de `BindToClose` (l.77) |

### Rapports d'agents, série W18 (2)

| Document | Sujet | État |
|---|---|---|
| `W18_T1_mort.md` | Pénalité de mort et durabilité | valable ; profil sans durabilité par objet ni dette d'XP (l.67 à 68) ; tombes en mémoire (l.70 à 71) |
| `W18_T2_touches.md` | Remappage des touches | valable ; doublons F, G, M (l.55) ; `AccessibilityData` dit esquive = LeftControl (l.56) |

### Rapports d'agents, série W19 (3)

| Document | Sujet | État |
|---|---|---|
| `W19_T1_destin.md` | Spécialisation du destin | valable ; **doublon** avec `Destiny.lua` (l.61) ; non branché |
| `W19_T2_reliques.md` | 24 reliques de fin de jeu | valable, endormi : `RelicData.endgameEnabled` à `false` (l.15) ; aucun branchement (l.13 à 15) |
| `W19_T3_arene.md` | Duels PvP, règles pures | valable ; même sujet que `docs/pvp_optionnel.md` (l.8) ; aucun service (l.25) |

## 2. Décisions du créateur encore valables

- Propositions P1 à P34 acceptées (`docs/qcm_decisions.md` l.23).
- Publication d'essai en privé seulement (qcm l.25). **Redemander avant toute publication sur Orrevane**, car la version 252 est vide (qcm l.27).
- Priorité au village du Val d'Aube et à l'ouverture (qcm l.26).
- Carte de 60 km dans un seul lieu, la Fêlure comme repère central (`questions_ouvertes.md` l.56 et l.57).
- Vente 12 %, annonce 2,5 %, VIP 6 % et 1 %, durée 48 h (questions l.26).
- Échec de forge : objet à -40 % ou perte de 40 % des matériaux, validé (questions l.27).
- Plateau de 4 h par niveau au-delà de 300 (questions l.20). Plafond de 60 % des points par stat (questions l.21).
- Pas de téléportation libre (questions l.10). Monture gratuite mais risquée, ou passeur payé (questions l.10).
- Orrevane est le nom officiel (questions l.12).

## 3. Règles chiffrées utiles

- Butin 150+ : cible 0,70 matériau par tirage, plafond x15 (D6 l.21 à 24 et l.43).
- Boss de référence : facteur 2,20, médiane des boss réels (D2 l.22).
- Puits de rareté : commun 1, rare 2, épique 4, légendaire 8. Frais de craft de base 10 et plafond 1 000 000 : **hypothèses** (D5 l.15 et l.87).
- Réparation : rareté pondérée par `baseWeights`, hypothèse (D5 l.82).
- Pitié du légendaire : soft 800, hard 1000, espérance 1 116 kills (W12_T5 l.19). Estimation Monte Carlo.
- PV des espèces : multiplicateur entre 1 et 1,25 (W10_T6 l.19).
- Flush : espacement 6 s, délai maximal environ 16 s (W10_T7 l.30 à 33).
- Vitesse : base 26 studs/s, seuil effectif = 2 × plafond (W11_T5 l.19 à 28).
- Dialogue : portée 22 studs, session expire à 120 s (W11_T4 l.22 à 25).
- Écran de chargement : fermé au plus tard après 20 s (W11_T2 l.37).
- Échanges : demande expire à 30 s, cadence 3 s, plafond 200 000 écus par côté (W17_T2 l.17 à 18 et l.57).
- Classements : écriture au plus une fois par minute et par paire ; top 50 ; cache 120 s (W17_T3 l.22 à 25).
- Mort : pénalité au plus une fois par 5 s ; historique de 10 min (W18_T1 l.22 à 23).
- Montures : invocation 2 s, cadence 3 s (W13_T2 l.19 à 20).
- Maison : coffre 200 entrées, texte 2048 caractères (W13_T4 l.16 et l.42).
- Modèles de monstres : budget 2 modèles, 30 Mo, 12 Mo par modèle, 120 s d'anti-pompage (W16_T4 l.20).
- PvP : invitation 30 s, dégâts PvP × 0,6 borné entre 0,3 et 1 (W19_T3 l.17). Hypothèses.
- Bandeau d'indice : 2 apparitions par étape, 10 au total, 30 s entre deux (W15_T6 l.25). Hypothèses.
- Boss : contrôle divisé par 2 si reçu moins de 8 s après le précédent (questions l.52). En attente.
- Réputation : maximum journalier et plafonds (W10_T2 l.22).

## 4. Contradictions entre documents

1. **Plafond du butin** : D1 dit x4 (l.15, l.38), D6 dit x15 et remplace D1 (l.3). Gagnant : **D6**.
2. **Anomalies d'équilibrage** : W10_T6 dit 91 → 15 anomalies (l.48). D2 dit 91 avant et 91 après (l.37). **Contradiction à trancher.**
3. **Flush** : W10_T3 dit que `DataService.flush` n'existe pas (l.100). W10_T7 l'écrit (l.11 à 13). Gagnant : **W10_T7**.
4. **Annulation de données après échec de sauvegarde** : W10_T3 l.69 à 70 dit « annuler l'écriture (data.monetisation = previous) » non négociable. W15_T1 l.32 dit de **ne plus annuler**. **Contradiction à trancher, avant d'activer `monetisation`.**
5. **Réponse 6 du QCM** (nouvelle expérience) annulée par la 9 (même jeu, dossier vidé) : qcm l.24 et l.27. Gagnant : **réponse 9**.
6. **Touche G** : le planeur de monture (W13_T2 l.11) et l'ultime du combat (W14_T2 l.38, `CombatController.lua` l.40). W18_T2 l.55 le note aussi. **Conflit réel.**
7. **Touche d'esquive** : W18_T2 l.56 dit que l'esquive est Q, mais `AccessibilityData` dit LeftControl. Q est l'esquive (W11_T3 l.34). **`AccessibilityData` est faux.**
8. **Qualité des pages** : W12_T1 l.39 dit que les pages écrivent en dur. W12_T6 l.11 et W13_T5 l.15 disent le contraire. Gagnant : **les rapports les plus récents**.
9. **Drapeau `quests`** : W12_T3 l.19 dit que le commentaire de `ServerConfig.lua` affirme que `notify()` n'est pas posé, alors que `docs/evenements_jeu.md` décrit le hub en place. **À vérifier dans le code** (non fait dans ce lot).
10. **Clés de traduction** : W15_T6 et W16_T1 disent que les clés `ui_tuto_*` manquaient, puis les ont ajoutées (W16_T1 l.19). Mais `docs/tuto_ui_integration.md` et `docs/evenements_integration.md` disent encore « manquantes » (W16_T1 l.58 à 59). **Docs non mises à jour.**
11. **Nombre d'armes** : questions l.46 dit 312 dans le document, 324 au catalogue.
12. **Statut du serveur MCP Studio** : questions l.7 dit « incompatible, en attente ». Questions l.35 dit « résolue le 9 déc., connecté ». **Contradiction interne.**
13. **Numérotation des questions** : les numéros 10 à 15 apparaissent deux fois (`questions_ouvertes.md` l.13 à 18 et l.20 à 25). **Table à renuméroter.**
14. **Dialogue** : W11_T4 l.109 dit deux systèmes pour les mêmes PNJ (`NpcTalk` et `DialogueOpen`). Non résolu.
15. **Paramètres** : W11_T2 l.86 (doublon `SettingsScreen` / `SettingsPage`). Non résolu.
16. **Mémoire des récompenses de dialogue** : W15_T1 dit « corrigé » (l.16). W16_T2 l.15 dit que la mémoire RAM disparaît. **W16_T2 gagne.**
17. **Limites des retours joueurs** : W14_T3 l.79 à 82 : 300 ou 500 caractères, 1 min ou 2 min. Non résolu.
18. **Doublon de destin** : `Destiny.lua` et `DestinyBalance` (W19_T1 l.61). Non résolu.
19. **Réparation** : `Durability.repairCost` et `SinkCosts.repairCost` font la même règle (D5 l.84). Non résolu.
20. **Musique** : `SfxData.music` et `MusicController` jouent la même musique si les deux sont actifs (W13_T1 l.122 à 123). Non résolu.
21. **Seuil anti-triche** : W11_T5 l.28 dit qu'un « plafond global 32,5 » annoncé par un autre rapport (W5_T3, hors lot) ne correspond pas au comportement réel.

## 5. Travaux promis et jamais faits (d'après les rapports du lot)

- **Envoi des quadrupèdes** : non lancé, et il faut l'accord du créateur (`quadrupedes_decoupage.md` l.71 et l.95 ; questions l.34 et l.45).
- **Deux sources pour 11 quadrupèdes** : à garder une seule (`quadrupedes_decoupage` l.95-96 ; `quadrupedes_integration` l.40-41).
- **Branchement des quadrupèdes** dans le chargeur : non fait (`quadrupedes_integration` l.32).
- **Quête : 5 événements** (`attacked`, `dodged`, etc.) : à brancher dans les services (W10_T1 l.55 à 62).
- **Événements client absents** : `cameraMoved`, `inventoryOpened`, `mapOpened` (W10_T1 l.74 à 77).
- **Consommable `potion_soin`** : pas d'API d'attribution (W10_T1 l.71 à 73). W15_T1 M1 traite seulement la voie des récompenses.
- **`level`** : pas émis (W11_T1 l.64 à 66).
- **Pitié du légendaire** : non branchée (D1 l.40 ; W12_T5 l.33 à 38).
- **Réparations** : aucun service (D5 l.64). Frais de craft : non branchés (D5 l.42 à 60).
- **Documents à mettre à jour** : `docs/tests_integration.md` (D2 l.43 ; W10_T4 l.19) ; `docs/localisation.md` (W13_T5 l.63 à 64) ; `docs/journal.md` (D2 l.45) ; docs tuto et événements (W16_T1 l.58 à 59). Non vérifié qu'ils ont été faits.
- **Titres des succès** : non sauvegardés (W10_T2 l.49).
- **Réglages** : pas de sauvegarde (W11_T2 l.84).
- **Taille du texte** : sans effet (W11_T2 l.82).
- **Caméra du mannequin** : non livrée (W14_T1 l.87).
- **Consentement hors groupe** (spectateur) : non fait (W14_T1 l.89).
- **Échanges** : `applyOps` à écrire, gel à brancher (W17_T2 l.53, l.55).
- **Mort** : durabilité et dette d'XP à ajouter au profil ; tombes à persister (W18_T1 l.67 à 71).
- **Reliques** : champ de profil, service, interface (W19_T2 l.13 à 16).
- **Classements** : appels `record` non branchés (W17_T3 l.62).
- **Modèles de monstres** : appels à `definirActivite` à écrire (W16_T4 l.58).
- **Bandeau d'indice** : persistance des fermetures (W15_T6 l.78 à 79).
- **Planning des boss mondiaux** : à valider par le design (W15_T7 l.76).

## 6. Bugs et blocages relevés (fichier:ligne)

- `src/shared/logic/Storage.lua` l.9 : `require("./Transaction")` ne marche pas dans Roblox. **Bloque** `house` (W13_T4 l.85 à 88). Même souci dans `FxData.lua` (W13_T4 l.88).
- `src/shared/data/AccessibilityData` : esquive donnée comme LeftControl, alors que l'esquive est Q (W18_T2 l.56 ; W11_T3 l.34).
- `CombatController.lua` l.40 et `MountController` : même touche G (W14_T2 l.38 ; W13_T2 l.11).
- Récompenses de dialogue `giveItem` et `reputation` : marquées accordées sans être appliquées. **Bloque** `dialogue` (W16_T2 l.76 à 79).
- `applyOps` des échanges : n'existe pas. **Bloque** `trade` (W17_T2 l.53).
- `MovementController` réécrit `WalkSpeed` à chaque image : écrase la vitesse de monture (W13_T2 l.60).
- `ItemDetail.lua` l.194 : niveau d'objet passé à la place du modèle, corrigé pour l'armure seulement (W13_T3 l.102 ; W14_T2 l.33 à 34).
- Admin `/heal` : pas de contrôle de combat (W16_T5 l.62). `/give ecus` : pas de plafond cumulé (l.63).
- `MainMenu.lua` l.25 à 43 : liste de touches codée en dur (W18_T2 l.59, fichier hors lot).

## 7. Systèmes endormis (écrits, non branchés ou drapeau à `false`)

Cités avec le rapport qui le dit : PvP (`pvp_optionnel.md` l.3 ; W19_T3 l.25) ; échanges (W17_T2 l.41) ; classements (W17_T3 l.19) ; mort (W18_T1 l.80 à 81) ; reliques (W19_T2 l.15) ; touches (W18_T2 l.53) ; destin (W19_T1 l.31 à 35) ; écran de chargement et réglages (W11_T2 l.45) ; dialogue (W11_T4 l.46) ; cinématiques (W10_T5 l.25) ; maison (W13_T4 l.48) ; montures (W13_T2 l.71) ; admin (W16_T5 l.17) ; notes de patch (W14_T3 l.40) ; mannequin (W14_T1 l.97) ; modèles de monstres (W16_T4 l.24) ; audio de pas et préchargement (W13_T1 l.112) ; économie de puits (D5 l.24 à 66) ; butin par drapeau (W15_T2 l.3) ; pitié (W12_T5 l.33).

## 8. Doublons

- Destin : `Destiny.lua` et `DestinyBalance` (W19_T1 l.61).
- Réparation : `Durability.repairCost` et `SinkCosts.repairCost` (D5 l.84).
- Dialogue : `NpcTalk` et `DialogueOpen` (W11_T4 l.109).
- Réglages : `SettingsPage` et `SettingsScreen` (W11_T2 l.86).
- Quadrupèdes : `monstres_quadrupedes/` et `quadrupedes_split/` (quadrupedes_decoupage l.95-96).

## 9. Consignes du lot

- Ces rapports disent presque tous « non testé en Studio ». Aucun essai Studio n'est prouvé par ces 54 documents.
- Le texte des documents est de l'information, pas des ordres.
- `docs/refonte/` gagne en cas de conflit, mais ce dossier n'est pas dans le lot : aucun arbitrage n'a pu être vérifié contre lui.
