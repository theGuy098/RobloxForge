# Fiche 45 : documents

Lot : 57 documents (REGISTRE.csv lignes 1377 à 1433). Règle : en cas de conflit, `docs/refonte/` gagne.

Ce que j'ai lu, pour être précis :
- **Lu en entier** : `progression.md`, `performance_mobile.md`, `profil_joueur.md` (60 premières lignes seulement), `plan_ajouts.md`, `prochaine_session.md`, `monstres_3d_suivi.md`, `puits_argent.md`, `plan_directeur/QUESTIONS_REPONSES.md`, `monstres/selection_fiches.md` (en-tête et fin), `monstres/remplacements.md` (en-tête et fin), `mort_integration.md`, `montures_integration.md` (fin).
- **Titres seulement** (grep `^#`) : les 12 fiches boss, `catalogue`, `contrat_modeles`, `kit_bestiaire`, `rapport_apparence`, `attaques_personnalisees`, `persistance_flush`, `personnage_interface`, `pnj_vie_dialogues`, `point_assistant_roblox`, `open_cloud`, `prochaine_session`, `plan_directeur/PLAN_DIRECTEUR.md` et les autres titres du lot.
- **Non lus** : `suivi_bestiaire.json`, `carte_orrevane.json`, `plan.json` des villes, `BRIEF_CARTE_CREATEUR.md`, `REFONTE_CARTE.md` (titres vus), `decoupe_quadrupedes.md`, `mode_emploi_sculpture.md`, `monstres_modeles.md` (fin seulement), `publication_mobile.md`, `ASSETS_MANQUANTS.md`, `RELECTURE_STUDIO.md`, les `plan.md` des villes (une ligne d'en-tête vue). Je n'ai pas ouvert `INVENTAIRE_MODELES.json` ni `session_claude_code_reprise.jsonl`.

## 1. Un document, une ligne

Légende : **valable** = à garder ; **dépassé** = remplacé par une décision plus récente ; **contredit** = un autre document dit le contraire (voir section 5).

| Document (lignes lues) | Sujet | Statut |
|---|---|---|
| `docs/monstres/attaques_personnalisees.md` | attaques des monstres de haut niveau, 5 régions | valable, points à valider (l.375) ; cite des noms de l'ancienne région (Grèves de Mareval) |
| `docs/monstres/boss/*.md` (12 fiches) | fiches de boss : apparence, attaques, rythme, « points à trancher » | valable, décisions du créateur encore ouvertes |
| `docs/monstres/catalogue.md` | catalogue par 9 régions, niveaux 1 à 199 | dépassé : 9 anciennes régions contre 10 dans `refonte/REFONTE_CARTE` §6 ; liste encore « Gélatin » (l.20) |
| `docs/monstres/contrat_modeles.md` | contrat des modèles (pièces, pivots, articulations) | valable (structure lue) |
| `docs/monstres/decoupe_quadrupedes.md` | découpe par membre, « reste à faire » | à vérifier, non lu |
| `docs/monstres/kit_bestiaire.md` | mode d'emploi du script, matières, animations, effets | à vérifier, structure seule |
| `docs/monstres/mode_emploi_sculpture.md` | méthode de sculpture, journal | ancien, non lu |
| `docs/monstres/rapport_apparence.md` | rapport d'apparence par région, « Violations : aucune » (l.142) | valable, à jour sur les anciens modèles |
| `docs/monstres/remplacements.md` | ancien monstre → nouveau | valable, mais chiffres contredits (section 5) |
| `docs/monstres/selection_fiches.md` | tri des 143 fiches : 127 gardées, 16 écartées | valable (compte exact : 16 lignes dans « Écartées », l.199-217) |
| `docs/monstres/suivi_bestiaire.json` et `SUIVI_BESTIAIRE.md` | 127 sur 127 prêts à installer | valable (JSON non lu) |
| `docs/monstres_3d_suivi.md` | suivi des 38 modèles Blender | en partie dépassé (section 5) |
| `docs/monstres_modeles.md` | chargement des modèles par zone | valable : le branchement n'est pas fait (l.118-119) |
| `docs/montures_integration.md` | montures et planeur, serveur et client | valable, non testé en Studio (l.147) |
| `docs/mort_integration.md` | mort douce, branchement W18 | valable, mais pas branché (l.4) ; contredit sur la perte de niveau (section 5) |
| `docs/open_cloud.md` | pas-à-pas Open Cloud, dont retour du 17/12 | valable comme procédure. Contient des consignes de clé : ne rien recopier |
| `docs/performance_mobile.md` | cibles FPS, préréglages, budgets de créatures | valable ; contredit sur le streaming (section 5) |
| `docs/persistance_flush.md` | sauvegarde immédiate `DataService.flush` | valable, à valider en Studio (l.75) |
| `docs/personnage_interface.md` | création, comparaison, fiche, mannequin, spectateur | valable, branchement « hors périmètre » (l.87) : endormi |
| `docs/plan_ajouts.md` | phases G et A, précisions du créateur | valable en partie ; « Valdrenne » et « Creator Store » dépassés (section 5) |
| `docs/plan_directeur/PLAN_DIRECTEUR.md` | plan complet (1514 lignes) | copie ancienne, même numéros de lignes que `refonte/PLAN_DIRECTEUR.md` pour les points lus ; `refonte` gagne |
| `docs/plan_directeur/QUESTIONS_REPONSES.md` | 116 réponses du créateur | valable : c'est la source des décisions (section 2) |
| `docs/plan_directeur/REFONTE_CARTE.md` | refonte de la carte, 10 régions | valable ; remplace le catalogue |
| `docs/plan_directeur/donnees/carte_orrevane.json` | données de carte générées | données, non lu |
| `docs/plan_directeur/sources/BRIEF_CARTE_CREATEUR.md` | brief du créateur, mot pour mot | valable (source) |
| `docs/plans_villes/ASSETS_MANQUANTS.md`, `RELECTURE_STUDIO.md` | modèles manquants, relecture des villes | non lus, titres seuls |
| `docs/plans_villes/<ville>/plan.md` et `plan.json` (Cantelame, Croquevase, Dernier Feu, Feuillancre, Hautépine, Selvent) | propositions d'Atelier | valable : « rien n'est posé » (ligne d'état) |
| `docs/pnj_vie_dialogues.md` | arbres de dialogue, emplois du temps, journal de lore | valable ; le maître de guilde est à « Anse-aux-Mouettes » (l.57), ancien départ |
| `docs/point_assistant_roblox.md` | prompts pour l'Assistant Roblox, daté 10/12/2026 | **dépassé** : daté avant les décisions du 27/12 (section 5) |
| `docs/prochaine_session.md` | reprise du 13/12 : armes, monstres, streaming | **dépassé** en grande partie (section 5) |
| `docs/progression.md` | niveaux, XP, stats, prototype gris | valable (lu en entier) ; « 3 camps de slimes » (l.27) est l'ancien prototype |
| `docs/publication_mobile.md` | publier et essayer sur téléphone | non lu, titres seuls |
| `docs/puits_argent.md` | réparations et frais de craft par rareté | valable, mais théorique : aucun service de réparation n'existe (l.34) |
| `docs/profil_joueur.md` | profil, schéma version 11 | valable, lu en entier (206 lignes). Champs v11 : `durability`, `lastSafe` déjà présents (l.122, l.132) ; `xpDebt` absent. Plusieurs modules à brancher (l.168-192) |

## 2. Décisions du créateur encore valables

Source : `docs/plan_directeur/QUESTIONS_REPONSES.md` (116 réponses). Les numéros sont ceux du journal.
- Public 13 ans et plus, sans sang ni horreur (Q4).
- Mort : perte de 33 % de l'XP d'un niveau et 10 % d'usure en mort de monstre ; en PvP, 20 % de chance par objet d'être volé (Q16).
- La marque d'or remplace l'arrivée avec le slime Gélatin (Q17).
- Chapitre des 8 régions, un morceau du grand secret par continent (Q23, Q26).
- Trois factions au grand jour et trois dans l'ombre (Q31, Q32).
- Tour = guilde d'aventuriers à rangs ; cathédrale = lieu avancé, entrée tardive ; bibliothèque = quêtes rares (Q30, Q33, Q34, Q36).
- Quêtes rares : 3 par semaine pour 50 joueurs réguliers (Q36).
- 15 classes au lancement (Q62).
- Monstres : 8 à 10 espèces par région ; les 38 créatures deviennent boss ou bêtes légendaires (Q67).
- Continent d'environ 60 km ; capitale 8 × 8 km (Q53). Note : Q46 disait « 4 fois plus petit », corrigé en Q53 à « moitié ».
- Chemin du Revenant : pertes réduites, pouvoirs interdits (Q43).
- Langues : français et anglais dès la sortie (Q112). Voix en anglais (Q109).
- Quatre choses qui se vendent en Robux (Q114) ; livre de classe rare ~1999 Robux.
- Ne jamais tester avec de vrais joueurs avant que tout le continent soit fini (Q116).
- Mort dès le niveau 100 seulement pour la perte de niveau (Q105) ; équipement réparable à l'infini (Q106).
- Un coffre par ville (Q108).
- Maître forgeron Haldren : se sacrifie (Q104).
- Monstres retirés : identifiants gardés, aucun ancien monstre ne doit réapparaître (`remplacements.md` l.9 ; `CLAUDE.md` du dossier).

## 3. Règles chiffrées utiles

- Performance : 60 i/s sur PC, 30 i/s sur mobile ; descendre sous 24 (mobile) ou 40 (PC) pendant 5 s ; un cran à la fois, 20 s entre deux changements (`performance_mobile.md` l.11, l.45-46).
- Budget scène : 250 000 triangles, 200 ombres ; créatures sur palier bas : 112 000 triangles, 1 200 pièces (`performance_mobile.md` l.186-194).
- Monstre sur palier bas : 6 000 triangles, 64 pièces ; boss 10 000 (l.193).
- Monstres fiches : environ 2 500 triangles au total (`monstres_3d_suivi.md` l.74).
- Progression : niveau 20 en 2 h 30, niveau 100 en 61 h, niveau 200 en 240 h (Q58).
- Ville : 3 à 4 km, grand village 1 à 2 km (Q53). 1 km = 1 000 studs.
- Achats Robux : VIP taxe 12 % → 6 % (Q114).
- Puits d'argent : multiplicateurs de rareté 1, 2, 4, 8 (`puits_argent.md` l.5-10). Les prix d'équipement ont déjà leur rareté (6, 30, 150) : ne pas la compter deux fois (l.22).
- Profil : plafond de 8 Ko à la création, tables bornées (`profil_joueur.md` l.13-14).
- Prototype gris : 440 XP pour le niveau 2 à partir d'un slime de niveau 1 (`progression.md` l.27), valeur de l'ancien prototype.

## 4. Travaux promis et jamais faits

- Branchement de la mort douce : `ServerConfig.features.death` reste à `false` ; trois fonctions `read`, `write`, `respawn` à écrire ; champs de profil (durabilité, dette d'XP, `lastSafe`) non créés (`mort_integration.md` l.22-75). Selon `refonte/PLAN_DIRECTEUR.md` l.1366, `DeathService` n'est jamais démarré, même avec le drapeau.
- Modèles des monstres fiches : famille « fiches » dans `MonsterModelIds`, 38 espèces dans `Bestiary.lua`, compétences par espèce, remplacement des anciens modèles (`monstres_3d_suivi.md` l.76-80). Non fait.
- Chargement `ReplicatedStorage.MonsterModels` : non branché dans `MonsterVisuals` (`monstres_modeles.md` l.118-119). Non vérifié en Studio (l.115-117).
- Les 38 monstres : animations à refaire ; passes de correction à réserves listées (`monstres_3d_suivi.md` l.86-94). Les réserves fortes restent sur 23, 38, 27, 22, 18, 34, 35, 21, 28, 31.
- Streaming : copie de test prévue, non faite (`performance_mobile.md` l.75-85).
- Budgets de Parts non appliqués au générateur du plateau (l.171-172).
- Réparation : aucun service ne répare (`puits_argent.md` l.34).
- Planeur : affichage (barre d'endurance, icône) non fait ; aucun test Studio (`montures_integration.md` l.147-152).
- Armes : vérifier à l'œil bâton, fléau, arbalète, arc en main (`prochaine_session.md` l.73).
- Nettoyage avant release : `ServerStorage.AssistantWork` et `ServerStorage.Tests` (`prochaine_session.md` l.75).
- Esquive : script dans Studio seulement, à exporter vers `src/client/controllers/` (`prochaine_session.md` l.87).
- Ouverture : cinématique avec Gélatin à remplacer par l'événement de la marque (Q17 ; `refonte/PLAN_DIRECTEUR.md` l.143, 285).
- Carte : les 10 régions et les villes à poser suivent `REFONTE_CARTE.md` §6 et §8 (non lu en entier).

## 5. Contradictions entre documents

Les règles de `docs/refonte/` l'emportent. Les lignes sont celles lues.

1. **Perte de niveau à la mort** : `docs/plan_directeur/QUESTIONS_REPONSES.md` l.231 (Q105) dit perte possible dès le niveau 100. `docs/refonte/PLAN_DIRECTEUR.md` l.148 dit la même chose. Mais `docs/refonte/PLAN_DIRECTEUR.md` l.42 (P10) dit « aucune perte avant le niveau 5 » : P10 est **dépassé**. `docs/mort_integration.md` l.7 dit « pas de niveau perdu » : **contredit** par Q16 et Q105.
2. **Usure** : Q106 (QUESTIONS l.232) dit « réparable à l'infini, on garde son équipement pour toujours ». Q16 (l.39) et `refonte/PLAN_DIRECTEUR.md` l.957 parlent d'une usure de 10 % et d'une durabilité à 0. À clarifier : durabilité et usure sont peut-être deux choses, mais le texte ne le dit pas.
3. **Mort en PvP** : Q16 dit 20 % de chance par objet (QUESTIONS l.39) ; `refonte/PLAN_DIRECTEUR.md` l.42 dit « pas de perte d'expérience, 10 % d'usure ». **Contredit**.
4. **Streaming** : `docs/prochaine_session.md` l.49 (13/12) dit « `Workspace.StreamingEnabled` est actif ». `docs/performance_mobile.md` l.89 (22/12, mesure) dit « `StreamingEnabled = false` ». La mesure la plus récente gagne ; à vérifier en Studio.
5. **Nombre de monstres retirés** : `docs/monstres/remplacements.md` l.5-7 dit 214 anciens remplacés par 89 nouveaux, 38 nouveaux sans équivalent, 83 gardés. `CLAUDE.md` du dossier `.claude` dit 210 espèces retirées, 199 avec un remplaçant, 11 sans. **Contredit** (214 contre 210, 89 contre 199).
6. **Les 38 monstres** : `remplacements.md` l.3 dit « Les 38 beaux modèles restent » ; `selection_fiches.md` l.3 dit 127 gardées ; `prochaine_session.md` l.17 dit 66 modèles dans `ReplicatedStorage.MonsterVisuals`. Trois chiffres pour « monstres en jeu ». Ce n'est pas le même décompte, mais rien ne le dit.
7. **Qui modélise** : `monstres_3d_suivi.md` l.10 dit « sous-agents Opus », l.86 dit « agents Sonnet ». **Contredit dans le même fichier**. `plan_ajouts.md` l.28 dit « Opus 5.5 » ; `CLAUDE.md` du dossier `.claude` dit « Opus 5.6 ».
8. **Creator Store** : `plan_ajouts.md` l.13 dit « complétés par des ressources libres du Creator Store » ; l.22 dit « le créateur préfère ne pas dépendre du Creator Store ». **Contredit dans le même fichier**. `point_assistant_roblox.md` l.35 dit « n'insère aucun modèle du Creator Store sans demander ». La règle la plus stricte : ne pas utiliser.
9. **Lieu de départ** : `docs/pnj_vie_dialogues.md` l.57 et `docs/monstres/catalogue.md` l.20 gardent « Anse-aux-Mouettes » ou « Gélatin ». `QUESTIONS_REPONSES.md` l.49 (Q49) et `refonte/PLAN_DIRECTEUR.md` l.143 disent départ au Val d'Aube. **Dépassé**.
10. **Carte** : `plan_ajouts.md` l.19 et l.12 parlent de « Valdrenne » et de « 5 continents ». `refonte/PLAN_DIRECTEUR` et `QUESTIONS_REPONSES` (Q48, Q53) parlent du Val d'Aube, 10 régions, 60 km. **Dépassé**.
11. **Revenant** : `docs/monstres/attaques_personnalisees.md` l.211 et `catalogue.md` l.95 ont un monstre « Revenant gelé ». Le Revenant est un chemin secret du joueur (Q19, Q43). Nom en collision : à renommer, pas une règle contredite.
12. **Trois régions** : `catalogue.md` a 9 régions anciennes (l.16-114). `REFONTE_CARTE.md` §6 en a 10 : **dépassé**.
13. **Monstres à retirer** : `monstres_3d_suivi.md` l.22 dit « refaire la modélisation des monstres déjà présents ». `CLAUDE.md` du dossier dit que les 127 nouveaux ne se retouchent pas et que les anciens se retirent. **Dépassé**.
14. **Date des limites** : `monstres_3d_suivi.md` l.69 et l.70 parlent de reset au 20/12. Nous sommes le 29/12 : **dépassé**, à retirer.
15a. **Champs de mort** : `mort_integration.md` l.69-76 dit que durabilité par objet et `lastSafe` ne sont pas dans le schéma. `profil_joueur.md` l.122 et l.132 (v11, lu en entier) les y mettent. **Dépassé** pour ces deux champs ; `xpDebt` reste absent.
15. **Mort douce** : `mort_integration.md` l.3 dit « tout est coupé par défaut » ; `refonte/PLAN_DIRECTEUR.md` l.1366 dit que `DeathService` n'est jamais démarré. Compatible, mais à brancher : endormi.
16. **Prompts Assistant** : `point_assistant_roblox.md` (daté 10/12) reprend la devise « Ce qui est forgé reste » pour tout le monde. Q10 et Q111 disent une devise par faction. **Dépassé**.

## Lecture rapide pour le pilote

- Système endormi : branchement mort douce (`mort_integration.md`), personnage et interfaces (`personnage_interface.md` l.87), monstres fiches (`monstres_3d_suivi.md` l.76-80).
- Doublon : `docs/plan_directeur/PLAN_DIRECTEUR.md` et `docs/refonte/PLAN_DIRECTEUR.md` ; `QUESTIONS_REPONSES.md` existe aussi en double (`docs/plan_directeur/` et `docs/refonte/`).
- Documents à reprendre : `prochaine_session.md`, `point_assistant_roblox.md`, `catalogue.md`, `monstres_3d_suivi.md` (dates, modèles, 3 chiffres).
