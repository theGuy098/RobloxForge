# Fiche lot 58 : divers (tests)

Date : 29 décembre 2026. Périmètre : 47 fichiers du lot 58 (source : `docs/analyse/REGISTRE.csv`, lignes 3580 à 3626, préfixe `58 divers,a lire`). Tous sont au niveau « structure » dans le registre : on a lu les titres (`describe`), les cas (`it`), les `require` et les en-têtes. **Les corps des tests ne sont pas lus.** Aucune commande lancée : pas de test exécuté, donc aucun résultat réel.

Légende : **vu** = ligne lue, cité fichier:ligne ; **supposé** = non prouvé.

## 1. Une ligne par fichier

Tous les fichiers sont dans `tests/`. Tests = TestEZ (`describe` / `it`). « Lune seul » = le test ne tourne que hors Studio.

| Fichier | Ce qu'il protège (d'après ses titres) | État |
|---|---|---|
| `CoherenceEvenements.spec.lua` (317 l.) | Chaque objectif de quête, de tutoriel et chaque succès a un émetteur réel dans le monde local. Récolte de la région de départ. | Partiel : les contrôles de branchement lisent les sources, Lune seul (voir §3) |
| `Consistency.spec.lua` (269 l.) | Données Luau identiques à `simulations/params.json` et à `progression_ref.json` (XP, stats, économie, classes). | Lune seul (`:18-20`, vu) |
| `ContextHelp.spec.lua` (119 l.) | Aides contextuelles : texte tactile et PC, longueur sous 90 car., « affichage unique » par déclencheur. | Studio et Lune |
| `DiagnosticFormat.spec.lua` (292 l.) | Format des lignes de journal, regroupement, lignes d'en-tête, geste de bascule (4 appuis dans un coin 80 × 80). | Studio et Lune |
| `DuckLogic.spec.lua` (124 l.) | Baisse de la musique quand un son passe devant (cible, lissage attaque/relâchement, plancher). | Studio et Lune |
| `ExtraRemotes.spec.lua` (262 l.) | Remotes des modules « extras » : noms uniques, PascalCase, types connus, validateurs des entrées client. | Studio et Lune |
| `Feedback.spec.lua` (281 l.) | Retour joueur : nettoyage, validation (10 à 500 car., pas de lien, 4 catégories), délai 2 min, plafond 10 par jour. | Studio et Lune |
| `Fissure.spec.lua` (75 l.) | Fêlure d'or : même graine, même dessin, reste dans son couloir. | Studio et Lune |
| `Funnel.spec.lua` (496 l.) | Entonnoir d'analyse : étapes, comptage par session, délais, goulot à 35 %, fusion, sérialisation sous 4 Ko. | Studio et Lune |
| `FxSpec.spec.lua` (276 l.) | Effets de combat : vocabulaire, couverture des coups et briques par catégorie, sons par phase. | Studio et Lune |
| `GameClock.spec.lua` (44 l.) | Heure de jeu côté serveur : cycle ou heure fixe, reboucle dans [0, 24[. | Studio et Lune |
| `Gestes.spec.lua` (272 l.) | Gestes d'animaux : brouter, picorer, envol, fuite au galop, alerte du serveur. Données par espèce. | Studio et Lune |
| `IconSheets.spec.lua` (74 l.) | Découpe des planches d'icônes ; chaque consommable a une icône ; 30 grillades. | Studio et Lune |
| `IntegrationEconomie.spec.lua` (791 l.) | Butin, inventaire, hôtel des ventes, transactions, reçus, session expirée, solde négatif réparé. Vrais modules purs. | Studio et Lune |
| `IntegrationMonde.spec.lua` (507 l.) | Jour et nuit, météo et musique sur 48 h, donjons (50 graines), boss mondiaux et événements sur 400 jours, falaises et grottes. Temps injecté. | Studio et Lune |
| `Liens.spec.lua` (208 l.) | Matrice des liens (PD §22.3) : textes dans les deux langues, chaque espèce a une zone, chaque ville est dans une région connue. Seuls les contrôles possibles avec les données actuelles. | Studio et Lune |
| `LocalMapBake.spec.lua` (74 l.) | Relevé du terrain du monde local : précision au dixième, refus d'un relevé mal taillé, altitudes bornées. | Studio et Lune |
| `LocalMapGrid.spec.lua` (63 l.) | Grille de relief : pleine mer par défaut, interpolation, rejet hors grille. | Studio et Lune |
| `ModelLoadPlan.spec.lua` (388 l.) | Plan de chargement des modèles de monstres : budget, plafond de taille, LRU, délai anti-pompage. | Studio et Lune |
| `MortServeur.spec.lua` (410 l.) | Mort côté serveur (vrai DeathService, vrai CombatService, faux serveur) : perte de niveau, objets protégés, retour au dernier lieu sûr, esquive et armure. | Studio et Lune (via `support/FauxServeur`) |
| `Pivots.spec.lua` (56 l.) | Pivot loin du maillage : l'angle est réduit, jamais figé. | Studio et Lune |
| `PlayerMoments.spec.lua` (230 l.) | Six moments joueur (niveau, soin, téléportation, quête, butin rare) : durées, couleurs, réduction des mouvements, textes FR et EN. | Studio et Lune |
| `PosesAmorpheFlottant.spec.lua` (378 l.) | Poses de l'amorphe et du flottant : bonds, mort, M1, charge, valeurs dans les bornes. | Studio et Lune |
| `PosesAmorpheStyles.spec.lua` (568 l.) | Styles, allures et variantes de l'amorphe : au moins 8 gestes distincts, boucles raccordées, retour au repos. | Studio et Lune |
| `PosesArthropode.spec.lua` (182 l.) | Pattes des crustacés, hexapodes et octopodes : toutes les paires en marche, mort. | Studio et Lune |
| `PosesBipede.spec.lua` (87 l.) | Membres du bipède : pas de NaN, jambes en opposition, course plus ample. | Studio et Lune |
| `PosesCoup.spec.lua` (104 l.) | Calage du coup visuel sur l'impact du serveur pour chaque morphotype. | Studio et Lune |
| `PosesFlottantStyles.spec.lua` (475 l.) | Styles, allures et variantes du flottant : valeurs finies, continuité, boucles. | Studio et Lune |
| `PosesGeneriqueStyles.spec.lua` (441 l.) | Styles du geste générique : valeurs de référence, frappe à 0,65 d, allures. | Studio et Lune |
| `PosesMort.spec.lua` (45 l.) | Mort des corps larges et bas (le crabe se retourne, ne passe pas sous le sol). | Studio et Lune |
| `PosesPersonnalite.spec.lua` (185 l.) | Personnalité : gelée qui rebondit, colosse lent puis lourd, rongeur nerveux, volant qui frappe de la queue. | Studio et Lune |
| `PosesQuadrupedeStyles.spec.lua` (491 l.) | Styles, allures et variantes du quadrupède. | Studio et Lune |
| `PosesSerpentiforme.spec.lua` (232 l.) | Poses du serpentiforme : 12 animations, continuité, onde du corps, mort enroulée. | Studio et Lune |
| `PosesVolantGenerique.spec.lua` (567 l.) | Continuité et raccord des boucles du volant et du générique ; `Poses.compute` et `Poses.choisir`. | Studio et Lune |
| `PosesVolantStyles.spec.lua` (654 l.) | Styles, allures et variantes du volant. | Studio et Lune |
| `ProfilV11.spec.lua` (363 l.) | Profil version 11 : migration sans perte, bornes, réparation, taille max 4 Mo. | Studio et Lune |
| `RemotesAudit.spec.lua` (251 l.) | Remotes des services récents (groupes, chat, tutoriel, quêtes, montures, maison) : déclarés une fois, bornes des entrées. | Studio et Lune |
| `RemotesCroises.spec.lua` (205 l.) | Remotes cités par le client (`RemoteClient.listen / fire / invoke`) comparés à ceux déclarés. | Lune seul (`:71-73`, vu) |
| `SafeGround.spec.lua` (125 l.) | Point d'arrivée sûr : sol plat, refus du vide, de l'eau, des pentes, des murs, des plafonds bas, des toits. | Studio et Lune |
| `SafeInsets.spec.lua` (86 l.) | Marges d'écran (encoche) : calcul, zones absentes, marge négative ramenée à zéro. | Studio et Lune |
| `StylesAnimParams.spec.lua` (67 l.) | Style et allure arrivent jusqu'aux poses, y compris pour les créatures rares. | Studio et Lune |
| `Teinte.spec.lua` (62 l.) | Teinte des monstres : ne change jamais la teinte, pas de noir trop bas, pâle non saturé. | Studio et Lune |
| `TutorielEtChapitre.spec.lua` (183 l.) | Tutoriel complet puis premier chapitre, déroulés avec les évènements que les services émettent. | Studio et Lune |
| `VieStatique.spec.lua` (154 l.) | Animation de la vie statique d'un monstre : recul au coup, pas de respiration sur un flottant. | Studio et Lune |
| `support/EmpreinteVal.lua` (43 l.) | Aide : empreinte du terrain du Val d'Aube (hauteur, eau, biome, rive, route par colonne). Pas un test. | Aide, lue en en-tête |
| `support/FauxServeur.lua` (631 l.) | Aide : petit serveur Roblox pour Lune. Charge les vrais services de `src/server/services` par leur nom (`:495`, vu), horloge fictive, faux objets. | Aide, lue en structure |
| `support/Loader.lua` (15 l.) | Aide : charge un module `logic` ou `data` dans Studio (`require` de l'arbre partagé) ou dans Lune (chemin relatif). | Aide, lue en entier |

## 2. Ce que les tests protègent vraiment

- **Données contre simulation** : `Consistency.spec.lua` compare les chiffres Luau aux fichiers `simulations/params.json` (présent, vu) et `simulations/reference/progression_ref.json` (présent, vu). C'est le seul test qui relie le jeu aux simulations Python.
- **Branchement des évènements** : `CoherenceEvenements.spec.lua:67-112` et `:194-215` disent que le tutoriel, les quêtes et les succès ont un émetteur réel. Sous Lune seulement, il lit le texte des sources.
- **Registre des succès** : `CoherenceEvenements.spec.lua:217-280` vérifie que chaque métrique de succès est soit branchée (`wired`), soit listée dans `NOT_WIRED` (:222-247, vu). Il protège le registre, pas le branchement lui-même.
- **Sécurité des entrées** : `Feedback`, `ExtraRemotes`, `RemotesAudit`, `ProfilV11` testent les bornes et les refus (texte trop long, lien, valeur hors bornes, profil abîmé).
- **Logique de jeu pure** : économie (`IntegrationEconomie`), monde (`IntegrationMonde`), mort (`MortServeur`, avec vrai DeathService et CombatService), chargement des modèles (`ModelLoadPlan`).
- **Animations** : beaucoup de tests de poses (`Poses*`, `Gestes`, `VieStatique`) vérifient surtout des valeurs finies, des boucles qui se raccordent et l'absence de saut entre deux images. Ils ne disent rien de la qualité visuelle.

## 3. Tests qui ne vérifient rien ou visent un module disparu

- **Vide dans Studio** : `Consistency.spec.lua:18-20` fait `return` si `game ~= nil`. Toute la suite est vide dans Studio. Elle ne tourne que sous Lune (en-tête `:6`, vu). C'est voulu, mais il faut le savoir.
- **Vide dans Studio, sans le dire** : `CoherenceEvenements.spec.lua:34-40` : `readSource` renvoie `nil` dans Studio. Les appels aux lignes `:78`, `:92`, `:113`, `:210`, `:310` sont alors ignorés, car `:211` ne teste que `if source ~= nil`. Dans Studio, les contrôles de branchement passent sans rien vérifier (vu, sans exécution).
- **Vide dans Studio, comme `Consistency`** : `RemotesCroises.spec.lua:71-73` fait `return` si `game ~= nil`. Toute la suite ne tourne que sous Lune (`readTree` `:38-40`, vu). Ce test est le seul qui croise le client et le serveur ; dans Studio, aucun contrôle.
- **Module disparu : aucun trouvé**. Tous les `Loader.load` et `require` du lot pointent vers des fichiers présents (vérifié par Glob sur `src/shared/logic`, `src/shared/data`, `src/shared/logic/monstres`, `simulations/`). Les modules de `IntegrationMonde` (`DayNight`, `Weather`, `DungeonGen`, `CavePlan`, etc.) sont tous là.

## 4. Bugs vus (fichier:ligne)

Pas de bug de logique prouvé dans les 47 fichiers : les corps des tests n'ont pas été lus. Les points ci-dessous sont des défauts de test, vus en structure.

1. `CoherenceEvenements.spec.lua:34-40` et `:211-213` : garde-fou qui fait passer le test à vide dans Studio (voir §3).
2. `CoherenceEvenements.spec.lua:222-247` : liste `NOT_WIRED` écrite à la main. Une métrique listée ici reste invisible au test de branchement. Son commentaire (`:220-221`) dit que la liste doit être tenue à jour, mais rien ne le force.
3. `CoherenceEvenements.spec.lua:262` : `places_discovered` est marqué « branché » par `NpcService` (commentaire vu). Le test ne vérifie pas ce branchement (il ne lit que la liste `wired`, `:248-263`). Non prouvé.
4. `Consistency.spec.lua:18-20` : suite entière inactive hors Lune (voir §3). Si personne ne lance Lune, plus aucun contrôle des chiffres.
5. `RemotesCroises.spec.lua:71-73` : suite entière inactive hors Lune. Les remotes croisés client-serveur ne sont jamais vérifiés dans Studio.

## 5. Non lu et non prouvé

- **Corps des tests** : aucun `it` n'a été lu en entier. Un test peut avoir un `expect` faux, un `expect` absent ou une boucle vide. Ce n'est pas prouvé ici.
- **Exécution** : aucun test n'a été lancé (règle du lot : pas de commande). Aucun taux de réussite n'est connu.
- **Liste `describe`/`it` incomplète** : `Gestes.spec.lua` (272 l.), `CoherenceEvenements` et `Liens.spec.lua` ont été lus au niveau des titres ; les dernières lignes et les tests imbriqués de `Liens`, `RemotesCroises` et `IntegrationEconomie` (au-delà de `:724`) ne sont pas lus.
- **`support/FauxServeur.lua`** : lu en structure seulement (titres et `require`). Ses 631 lignes ne sont pas lues. Non prouvé qu'il charge bien tous les services de la liste.
- **Corps de `Consistency`** : non lu en entier, donc les contrôles numériques ne sont pas vérifiés.
- **Ce qui n'est pas dans ce lot** : les modules testés (`src/shared/logic/*`) ne sont pas relus ici, sauf leur existence.
