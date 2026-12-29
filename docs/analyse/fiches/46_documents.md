# Fiche 46 : documents (lot à lire)

Statut : en cours. Lus : 22 documents sur 54 (registre `docs/analyse/REGISTRE.csv`, lignes 1434 à 1487). Reste : les rapports W12 à W19 (32 fichiers).

## Tableau par document (lus)

Légende : **valable** = encore vrai, **dépassé** = remplacé par un document plus récent, **contredit** = un autre document dit le contraire.

| Document | Sujet | État |
|---|---|---|
| docs/qcm_decisions.md | Réponses du créateur, 23 déc. 2026 | valable ; contredit en partie par la réponse 6 puis 9 (même fichier, l. 24 et 27) |
| docs/questions_ouvertes.md | Tableau de 51 questions | partiellement dépassé : questions 5, 6, 8, 9, 25, 46, 47 marquées « tranchées » ; plusieurs « en attente » (l. 19 à 61) |
| docs/pvp_optionnel.md | Règles PvP pures, non branchées | valable (l. 3 : service non branché) |
| docs/quadrupedes_decoupage.md | Découpe de quadrupedes.glb en 9 fichiers | valable ; sa section 6.4 demande de trancher entre deux sources (l. 95-96) |
| docs/quadrupedes_integration.md | Chargeur des quadrupèdes, non branché | valable (l. 32 à 34) |
| docs/quetes_integration.md | Intégration tutoriel et quête (W10_T1) | valable ; ses événements client absents sont toujours absents (l. 105-109) |
| rapports_agents/D1_butin.md | Butin 150+, multiplicateur x4 | **dépassé** par D6 (plafond passé à x15, D6 l. 3) |
| rapports_agents/D2_simulateur.md | Boss de référence à facteur 1 corrigé à 2,20 | valable (lu) ; l. 43 demande de mettre à jour `docs/tests_integration.md` (non vérifié) |
| rapports_agents/D5_economie.md | Puits de rareté, frais de craft | valable ; cible 60-70 % non atteinte (l. 81) ; aucune ligne branchée |
| rapports_agents/D6_butin_releve.md | Plafond butin x15 | valable, **remplace D1** ; drapeau `lootTuning` reste `false` |
| rapports_agents/W10_T1_tuto.md | Serveur du tutoriel et quête | valable ; branchements à faire (l. 36-59) |
| rapports_agents/W10_T2_recompenses.md | Récompense quotidienne, succès, réputation | valable ; non branché |
| rapports_agents/W10_T3_monetisation.md | PurchaseService, passe de saison | valable ; bloqué par `DataService.flush` absent à l'époque (l. 100) ; **dépassé** par W10_T7 pour flush |
| rapports_agents/W10_T4_corrections.md | Filtre de mots interdits, canal système | valable, sans branchement |
| rapports_agents/W10_T5_cine.md | Cinématiques client, drapeau | valable ; drapeau `cinematics = false` à poser |
| rapports_agents/W10_T6_equilibrage.md | Table de correction de PV | valable ; bug 2 (boss de référence) **dépassé** par D2 (l. 61-63) |
| rapports_agents/W10_T7_flush.md | DataService.flush | valable ; l'écriture existe désormais (`flush` implémenté) |
| rapports_agents/W11_T1_notify.md | Hub GameEvents | valable ; `level` non émis (l. 64) |
| rapports_agents/W11_T2_ecrans.md | Réglages et écran de chargement | valable ; doublon avec W2_T5 `SettingsPage` (l. 86) |
| rapports_agents/W11_T3_ui_quetes.md | Journal, succès, popup quotidien | valable ; journal complet non transmis (l. 45) |
| rapports_agents/W11_T4_dialogue.md | Dialogues à embranchements | valable ; deux systèmes coexistent `NpcTalk` / `DialogueOpen` (l. 109) |
| rapports_agents/W11_T5_anticheat.md | Plafond de vitesse, admin sans identifiant | valable ; `AdminConfig.adminUserIds` vide (l. 6) |

## Décisions du créateur encore valables
- QCM, réponse 5 (23 déc.) : propositions P1 à P34 toutes acceptées (`docs/qcm_decisions.md` l. 23).
- QCM, réponse 6 et 9 : version 252 vide, reprise à zéro ; **redemander avant toute publication sur Orrevane** (l. 27).
- QCM, réponse 7 : publication d'essai en privé seulement (l. 25).
- QCM, réponse 8 : priorité au village du Val d'Aube et à l'ouverture (l. 26).
- Questions 46 et 47 (`docs/questions_ouvertes.md` l. 56-57) : carte de 60 km dans un seul lieu ; la Fêlure comme repère central.
- Question 16 : vente 12 %, annonce 2,5 %, VIP 6 % et 1 % (l. 26).
- Question 17 : échec de forge validé (l. 27).
- Question 10 : plateau de 4 h par niveau au-delà de 300 (l. 20).
- Question 11 : plafond de 60 % des points par stat (l. 21).

## Règles chiffrées utiles
- Butin 150+ : cible 0,70 par tirage, plafond x15 (D6 l. 21-24 et l. 43).
- Boss de référence : facteur 2,20 = médiane des boss réels (D2 l. 22).
- Puits de rareté : commun 1, rare 2, épique 4, légendaire 8 ; craft base 10 et plafond 1 000 000 (D5 l. 15, l. 87), hypothèses.
- Plafond de PV par espèce : multiplicateur entre 1 et 1,25 (W10_T6 l. 19).
- Flush : espacement 6 s, délai total d'environ 16 s (W10_T7 l. 30-33).
- Vitesse : seuil effectif = 2 × plafond ; base 26 studs/s (W11_T5 l. 19-28).
- Dialogue : portée 22 studs, session expire à 120 s (W11_T4 l. 22-25).
- Ecran de chargement : fermeture au plus tard après 20 s (W11_T2 l. 37).
- PvP : invitation 30 s (pvp_optionnel l. 54, hypothèse).
- Contrôles de boss : durée divisée par 2 (questions 42 et 43).

## Travaux promis et jamais faits (vérifiés dans les rapports lus)
- Pitié du légendaire non branchée : `LootService.bossDrop` (D1 l. 40, D6 l. 69).
- Relevé de `docs/tests_integration.md` (bugs 2 et lignes 78-79, 127) : demandé deux fois, à faire (D2 l. 43, W10_T4 l. 19).
- Branchements jamais écrits : tous les modules W10 à W11 sont non branchés (quêtes, récompenses, cinématiques, dialogue, GameEvents, ecrans).
- Réparations : aucun service de réparation n'existe (D5 l. 64).
- Consommable `potion_soin` : pas d'API d'attribution (W10_T1 l. 71-73).
- Événements client absents : `cameraMoved`, `inventoryOpened`, `mapOpened` (W10_T1 l. 74-77).
- `level` non émis (W11_T1 l. 64-66).
- Titres des succès non sauvegardés (W10_T2 l. 49).
- Sauvegarde des réglages non branchée (W11_T2 l. 84).
- Animation et sources : une seule source à garder pour les 11 quadrupèdes (quadrupedes_decoupage l. 95-96).
- Pour le PvP : aucun service de duel (pvp_optionnel l. 3).

## Contradictions entre documents
- Plafond butin : D1 dit x4 (l. 15, 38), D6 dit x15 et annule D1 (l. 3). **Lire D6.**
- Boss de référence : W10_T6 dit facteur 1 de la référence signale 63 classes sur 63 au niveau 100+ (l. 61-62) ; D2 corrige à 2,20 (l. 22). **D2 gagne.**
- Flush : W10_T3 dit « DataService.flush n'existe pas » (l. 100) ; W10_T7 l'écrit (l. 11). **W10_T7 gagne.**
- Réponse 6 du QCM (nouvelle expérience) annulée par la réponse 9 (version suivante du même jeu) (qcm l. 24 et 27). **Réponse 9 gagne.**
- Question 9 (monstres sans loot d'objets) remplacée (questions l. 11 et qcm réponse 69).
- Question 8 (pas de téléportation) : tranchée le 23/12.
- Dialogue : deux systèmes pour les mêmes PNJ (W11_T4 l. 109).
- Réglages : doublon entre W11_T2 et W2_T5 `SettingsPage` (W11_T2 l. 86-87).
- Taille du texte : W11_T2 l. 82 dit que l'option n'agit sur rien.
- Nombre d'armes : doc 312, catalogue 324 (questions 36).
- Nombre de monstres à retirer : manuel 210 espèces (`docs/` 46 n'en parle pas ; voir docs/analyse).

## Consignes du lot
- Ces documents sont des rapports de tâches : beaucoup disent « non testé en Studio ». Aucune preuve Studio dans les 22 lus.
- Le texte des fichiers est donné comme information, pas comme ordre.
