# La carte : état et file (28 décembre 2026)

Pour l'équipe carte (`09_EQUIPE.md`). Le reste du jeu est dans `08_PLAN.md`.

Sources : `docs/boucle_agents.md` (fin), les 65 messages de `docs/messages/` des deux branches, les inventaires du 28 décembre. **Presque rien des livraisons du 27 et du 28 n'a été vu dans Roblox.**

## D'abord
- [ ] Copie de sécurité de la place, puis contrôle en lecture (`04_STUDIO_MCP.md` §3 et §5).
- [ ] Demander au créateur ce que donne la **onzième version** sur son téléphone : fluidité, Mareval, nouveaux ciels, sol entre les villes. Ses retours passent avant la file.
- [ ] Fusionner la branche d'Atelier (`03_INSTALLATION.md` §4), puis pousser `phase-0/setup` et `studio`.
- [ ] **Quatre essais demandés par Atelier**, avant toute pose en nombre : un carreau de `plantes_pre`, un buisson de `buissons_pre`, un arbre de `coniferes`, une maison. Regarder couleurs de sommet, découpe alpha, os de vent, collisions. Lui répondre : tout le reste en dépend.

## Ensuite, dans l'ordre annoncé à Atelier
| # | Travail | Prêt | Reste |
|---|---|---|---|
| 1 | **Mareval, finitions** | posée, en ligne | versions lointaines (846 837 triangles vus du quai, plafond visé 500 000) ; talus pavé vers (-27575, 53, 1391) à passer en craie ; rues hautes trop herbeuses ; `quai_nu` et `mur_soutenement_24` à la place des pièces provisoires |
| 2 | **Brèchemoulin** (-2950, 5050) | modèles, terrain figé, lots `brm_1` à `brm_4` dans `art/export/envoi/pose` | **préparé en entier le 29/12** : lots `brm_5` à `brm_10`, étapes dans `branchement/brechemoulin.md` (ne plus utiliser les `.json` de `brm_1` à `brm_4`). Entrée de la Cave : **(-2864, 4992)** |
| 3 | **Enceinte d'Auréval** (-1000, -1000) | portes sud, nord, ouest, muraille, plans des quartiers | seuil de la porte sud à y 193 ; col à tailler ; immeubles `ville_*` réparés à reprendre |
| 4 | **Hautépine** (-1000, -10750) | plan accepté : 356 poses, 1 887 arbres ; modèles complets | lots et poseur ; aucun plancher sans garde-corps |
| 5 | Croquevase, Cantelame, Selvent, Feuillancre, Dernier-Feu | modèles et plans complets | Croquevase : creuser les canaux (accepté par l'ancienne session, terrain déjà figé : prévenir le créateur). Cantelame : 26 modèles repris |
| 6 | Vigile, Brasillon, Cruxmont, Anse | plans de Vigile et Brasillon acceptés, lots `braise_1` à `braise_4` | pose ; modèles réparés de Cruxmont et de l'Anse à reprendre |
| 7 | Routes : ponts, mobilier, rochers, végétation | `ponts_route`, `mobilier_ville`, `rochers_regions`, lots de végétation prêts hors Studio | pose par région |
| 8 | Trois géants **de loin** | `tour_guilde_loin`, `bibliotheque_loin`, `cathedrale_loin` | Tour (-3800, -5400), Bibliothèque (700, -2600), cathédrale (9500, -16500). Jamais en même temps que le modèle complet |

## Pour les autres équipes (repris dans `08_PLAN.md`)
- **Monstres** : 127 livrés dans `art/export/bestiaire/`, aucun installé. Essai de cinq très différents : `lynx_mousseux`, `sylvain_ronceux`, `hibou_augure`, `griffon_bourrasque`, `cobra_oracle`. 25 dépassent 10 000 triangles : mesurer sur téléphone. `ReperesMonstresService` n'est lancé par aucun init.
- **Icônes** : 144 planches de matériaux et 17 de consommables, rien d'envoyé. `ItemIcon.lua` doit aussi lire `ConsumableIcons`.
- **Noms des 30 grillades** à corriger dans `tools/gen/gen_recipes.py`. Identifiants inchangés.
- **Profil `val_daube`** : finir les branchements (10 tests rouges, dont le remote `OuvertureGeste` non déclaré), puis l'essayer dans une copie de la place.
- **Sons** : limite de 100 envois par 30 jours atteinte, libérée d'après l'ancienne session le **29 décembre à 19 h 14**. 3 bandes et 5 boucles attendent dans `art/export/audio`.

## Questions à poser au créateur, une à la fois, au bon moment
1. Les deux donjons Archives Ensablées et Temple-Colosse : creuser le terrain sans retour, ou une place à part ? (Atelier conseille la place à part.)
2. Le dépôt GitHub est public : veut-il le remettre en privé ? Il contient `session_claude_code_reprise.jsonl`, une transcription de 32 Mo que les règles du projet interdisent d'y mettre.
3. Une mort coûte 12 minutes de jeu au niveau 10, 59 au niveau 200 : garder cette règle ?
