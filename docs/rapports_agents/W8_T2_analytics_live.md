# Rapport W8_T2_analytics_live : rétention et entonnoirs, notes de patch, retours joueurs, crédits (suggestions #101, #103, #105, #99)

## 1. Fichiers créés (aucun fichier existant modifié)

- `src/shared/logic/Funnel.lua` (pur)
- `tests/Funnel.spec.lua`
- `src/shared/logic/PatchNotes.lua` (pur)
- `src/shared/data/PatchNotesData.lua` (données, une version 0.1.0)
- `tests/PatchNotes.spec.lua`
- `src/shared/logic/Feedback.lua` (pur)
- `tests/Feedback.spec.lua`
- `docs/mentions_legales.md`
- `docs/live_ops.md`
- `docs/rapports_agents/W8_T2_analytics_live.md` (ce fichier)

Fichier généré par la commande de vérification, hors liste : `sourcemap.json` à la racine (créé par `rojo sourcemap`, à ignorer ou supprimer selon la politique du dépôt).

## 2. Comportement

**Funnel** (entonnoir de rétention, sans donnée personnelle)
- `Funnel.new(steps)` valide l'ordre des étapes ; `Funnel.defaultSteps(n)` produit la liste par défaut (`joined`, `characterCreated`, `tutorialStep:1..n`, `firstKill`, `firstCraft`, `level5`, `level10`, `reachedAureval`, `day2Return`). `n` est fourni par l'appelant (`#TutorialData.steps`), ce qui garde le module pur.
- `funnel:record(sessionKey, step, now)` compte une étape une seule fois par session, dans n'importe quel ordre. La clé est une chaîne opaque fournie par l'appelant ; la longueur est bornée à 64 caractères.
- Délais : histogramme par tranches (≤ 1 min, ≤ 5 min, ≤ 15 min, ≤ 1 h, ≤ 4 h, ≤ 1 jour, > 1 jour). Chaque paire d'étapes consécutives est comptée une seule fois ; un délai négatif est ignoré.
- Mémoire : 5 000 sessions au plus (`Funnel.MAX_SESSIONS`), éviction FIFO.
- `Funnel.summarize(agg)` donne par étape : nombre, taux de passage (plafonné à 100 %), tranche médiane.
- `Funnel.report(agg)` donne des lignes en français ; un goulot est signalé quand la chute dépasse 35 %.
- `Funnel.merge(a, b)` additionne deux agrégats (refusé si les étapes diffèrent) ; `Funnel.serialize` / `Funnel.deserialize` produisent une forme texte `F1|…` (un entonnoir de 22 étapes reste sous 4 Ko, vérifié par test).

**PatchNotes**
- Versions `M.m.p` comparées nombre par nombre (`0.10.0` > `0.9.2`).
- `latest(data)`, `unseen(data, derniereVue)` (plus récente en premier ; toutes les entrées si aucune version vue), `validate(data)`, `format(entry, maxLignesParSection)`.
- Version initiale `0.1.0 — Première version jouable (test fermé)`, datée 2026-12-09 (date de la première entrée du journal) : 19 nouveautés, 2 corrections, 4 lignes d'équilibrage. Chaque ligne correspond à un système ou à une décision présents dans `docs/journal.md` ou `docs/rapports_agents/`.

**Feedback**
- `Feedback.normalize` (espaces, caractères de contrôle), `Feedback.validate` (catégorie parmi bug / idée / équilibrage / autre ; 10 à 500 caractères après nettoyage ; liens refusés : `http`, `www.`, `.com` ; UTF-8 invalide refusé).
- `Feedback.canSubmit(state, now)` : 1 retour toutes les 2 minutes, 10 par jour UTC ; une horloge qui recule est refusée. `Feedback.recordSubmission(state, now)` renvoie le nouvel état (sans modifier l'ancien).
- `Feedback.attachContext(submission, ctx)` ne copie que la liste blanche : version, zone, niveau, préréglage graphique, fps (arrondis). Aucun nom ni UserId n'est copié, même fourni.

**Documents**
- `docs/mentions_legales.md` : crédits (voix de synthèse ElevenLabs, effets sonores et modèles produits par le projet, outils listés dans `rokit.toml` et `tools/`), liste de contrôle des licences à compléter par le créateur, texte type pour la page de l'expérience. Aucun nom de personne ni de société n'est inventé.
- `docs/live_ops.md` : cadence proposée, procédure privé → amis → public, notes de patch, événements, collecte des retours, indicateurs liés au Funnel.

## 3. Lignes de branchement à faire par l'orchestrateur

Aucune ligne n'est nécessaire dans les fichiers protégés : les trois modules sont purs et ne sont appelés par aucun service. Le branchement réel (collecte, stockage, affichage) relève d'une tâche séparée, décrite ci-dessous.

Tâche suivante recommandée (hors de ce périmètre) :
- Un service serveur de mesure (par exemple `FunnelService`) qui appelle `Funnel.new(Funnel.defaultSteps(#TutorialData.steps))`, `record` aux événements du jeu, et sauvegarde `Funnel.serialize` dans un DataStore dédié (clé = jour UTC, lecture et écriture dans un `pcall`).
- Un service de retours qui applique `TextService:FilterStringAsync` avec l'UserId de l'auteur AVANT tout stockage, puis `Feedback.validate`, `Feedback.canSubmit` et `Feedback.attachContext`.
- Un remote à déclarer dans `src/shared/data/RemoteDefinitions.lua` pour l'envoi d'un retour (non fait, car ce fichier est hors liste).

## 4. Résultats des commandes

- `lune run tools/lune/run_tests Funnel` : **53 passés, 0 échoué**
- `lune run tools/lune/run_tests PatchNotes` : **37 passés, 0 échoué**
- `lune run tools/lune/run_tests Feedback` : **34 passés, 0 échoué**
- Total : **124 tests**, tous verts (minimums demandés : 25 / 20 / 20).
- `stylua` : formaté. `selene` : 0 erreur, 0 avertissement sur mes fichiers.
- `luau-lsp analyze` : aucune erreur de type dans mes fichiers source. Les seuls messages restants sont `UnknownGlobal` pour `describe`, `it` et `expect` dans les specs, comme pour toutes les specs existantes (73 messages identiques sur `tests/DailyReward.spec.lua`).

## 5. Limites, points fragiles, à valider

- **Rien n'est testé en Studio.** Les modules sont purs ; aucun appel Roblox, aucun DataStore, aucun TextService n'est exercé.
- **Filtrage TextService non implémenté** : obligatoire côté serveur avant tout stockage ou affichage d'un retour (voir `docs/live_ops.md` §4). Sans lui, ne pas activer la collecte.
- **Filtre des liens** : règle de forme (`http`, `www.`, `.com`), pas un filtre complet ; un lien écrit autrement passe.
- **Funnel, éviction** : une session évincée qui revient est recomptée (limite documentée dans le module et testée).
- **Funnel, médiane** : donnée par tranche (borne haute de la tranche qui contient la médiane), pas à la seconde.
- **Funnel, ordre des étapes** : non imposé ; un taux de passage est plafonné à 100 % et peut masquer un ordre inhabituel.
- **Notes de patch** : contenu établi à partir des titres et du journal, pas d'un essai en jeu. À relire par le créateur avant publication. Les systèmes de monétisation (reçus, passe de saison) ne figurent pas dans la version 0.1.0, faute de confirmation qu'ils sont jouables.
- **Équilibrage affiché** (taxes, plateau de 4 h, plafond de 60 %) : chiffres validés dans le journal, pas encore vérifiés dans le jeu ; à corriger si les données changent.
- **Mentions légales** : liste de contrôle à compléter par le créateur (polices, sons, modèles tiers, conditions ElevenLabs, licences des outils). Rien n'est confirmé.
- Seuils (35 %, 5 000 sessions, 2 min, 10 par jour, 64 caractères de clé) : valeurs de départ, à réviser avec les premières données réelles.
