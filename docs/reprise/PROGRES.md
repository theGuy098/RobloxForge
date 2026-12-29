# Progression de la session Studio

**Ce fichier est le seul suivi.** Il est sur GitHub ; toute session le met à jour et le pousse.

Prochaine action exacte :
- **PC** (29 décembre, 6 h 55) :
  1. Fiches 01 à 36 et 38 à 40 écrites. Lots 37, 41 à 49, 57 et 58 en lecture. Ensuite : contrôle du pilote (`docs/analyse/fiches/00_controle_pilote.md`), puis lots 50 à 56.
  2. GitHub marche sur ce PC. Une seule pull request pour tout : la 2, tenue par le nuage, qui reprend la branche `reprise/session-studio`.
  3. MCP de Studio **pas activé** : l'accord plein écran demandé à 6 h 45 est resté sans réponse. Le redemander seulement quand le créateur écrit. Rien ne peut être importé avant.
  4. Copie de sécurité : `place/Orrevane_2026-12-29_0120.rbxl` (35,5 Mo, sur le PC seulement), jamais rouverte pour contrôle.
  5. Lecteurs : Haiku 5.5, Sonnet 5.6 au maximum (demande du créateur).
  6. À montrer au créateur : `MapAdmin.lua:10` contient un nom de compte en dur dans un dépôt public.
- **Nuage** : porte 1 de l'analyse (documents qui commandent, `docs/analyse/JEU.md`), puis la vague 1 de `08_PLAN.md`.

## Décisions du créateur, nuit du 28 au 29 décembre 2026 (elles passent avant le kit)
- Ne pas attendre Studio : code et modèles 3D se fabriquent **dans le nuage**, pas sur son PC (très faible). Studio importe quand tout est prêt.
- Une quinzaine de sous-agents : Haiku 5.5 pour lire ; Sonnet 5.6 pour textes, interfaces et systèmes ; Opus 5.6 pour la 3D et l'animation.
- Atelier est indisponible jusqu'au samedi 2 janvier à 20 h : **on fabrique soi-même** les modèles 3D nécessaires.
- Relances automatiques à 1 h 41, 6 h 41, 11 h 41, 16 h 41 et 21 h 41 (heure de Paris).
- Tout le jeu est sur GitHub à tout moment : chaque modification est poussée tout de suite, sur une branche avec **pull request** vers `phase-0/setup`. C'est le créateur qui fusionne. Branche du PC : `reprise/session-studio`.
- Computer use permis pour Studio, ses autorisations et son paramétrage. Le PC reste allumé, le créateur est absent (nuit, puis avion).

## 1. Installation
- [x] `01_CONTEXTE.md` et `02_REGLES.md` lus
- [x] Diagnostic lu
- [x] Ancien dossier examiné (ou absent) : absent des emplacements habituels
- [x] Outils installés, dépôt prêt, kit rangé
- [x] Studio ouvert sur Orrevane, créateur connecté
- [ ] MCP activé, session rouverte dans le dossier du projet
- [ ] Contrôle en lecture réussi, capture montrée
- [ ] Copie de sécurité de la place
- [ ] Branche d'Atelier fusionnée et poussée, message envoyé

## 2. Analyse (`07_ANALYSE.md`)
- [ ] Documents qui commandent, lus en entier
- [x] Lots 01, 02, 03 : fiches écrites
- [ ] `SYSTEMES.csv` contrôlé
- [ ] `docs/analyse/JEU.md`, première version, résumée au créateur (**porte 1**)
- [x] Interface 19 à 22 : fiches écrites, contrôle du pilote à finir (19, 21, 22)
- [x] Monstres 10 à 14 · combat 04 à 09 : fiches écrites, contrôle à finir
- [x] Objets 15 à 18 : fiches écrites, contrôle à finir
- [ ] Le reste sauf 50 à 56 (**porte 3**, avant la première version)
- [ ] Lots 50 à 56

## 3. Niveau des fronts (0 rien, 1 lu, 2 branché, 3 vu dans Studio, 4 bon sur téléphone, 5 fini pour la tranche)
| carte | interface | combat | monstres | animations | progression | objets | histoire | son |
|---|---|---|---|---|---|---|---|---|
| 3 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |

Le prochain agent va au plus bas.

## 4. Jeu (`08_PLAN.md`)
- [ ] Retours du créateur sur la onzième version
- [ ] Profil `tranche` et copie d'essai
- [ ] Première génération de monstres retirée, avec son test
- [ ] A. Barres vivantes
- [ ] B. Marque et carte
- [ ] C. Un monstre, un combat
- [ ] D. Niveaux et arbre
- [ ] E. Forger et s'équiper
- [ ] F. Premier boss
- [ ] G. Les deux premières heures

## 5. Carte (`05_CARTE.md`)
- [ ] Quatre essais (plantes, buisson, arbre, maison) et réponse à Atelier
- [ ] Mareval, finitions
- [ ] Brèchemoulin
- [ ] Enceinte d'Auréval
- [ ] Hautépine
- [ ] La suite, dans l'ordre du fichier

## Accords du créateur (date, mot pour mot)
- 28/12/2026 : installer Studio, computer use, activer le MCP de Studio.
- 28/12/2026 : autant de sous-agents que possible, sur la carte et sur tout le reste en même temps, même si la limite se vide.
- 28/12/2026 : retirer du jeu les monstres de la première génération.
- 28/12/2026 : petits assets 3D rapides permis à Studio ; le gros va à Atelier.

## Notes
| Date | Fait | Mesure ou capture | Prochaine action |
|---|---|---|---|
| 28/12/2026 | Git, Python 3.11, numpy, Rokit et ses outils, Studio installés ; clone allégé au commit `1f9634e` ; kit rangé. L'installateur de Rokit avait enregistré le PATH utilisateur en REG_SZ (winget introuvable) : format ExpandString rétabli | PC faible : Celeron N3060, 3,9 Go de mémoire, 0,6 à 0,7 libre. Test FeatureFlags 16/16 en 6 s | connexion à Studio |
