# Essayer les nouveautés dans Studio

Rien de tout cela n'a encore été vu dans Studio. Avance **un groupe à la fois**, dans l'ordre.

## Comment faire
1. Toujours avec le profil d'essai `tranche` (sauvegarde des joueurs à part). Ne publie rien pendant les essais.
2. Dis à Claude : « ajoute le groupe 1 au profil tranche et envoie le code ».
3. Lance Play, regarde 2 minutes, fais une capture de ce qui cloche.
4. Si ça va, garde le groupe et passe au suivant.

**Si ça rate** (pour tous les groupes) : arrête Play, puis dis à Claude « retire le groupe N du profil tranche ».
Envoie la capture et les lignes rouges de la fenêtre **Output** (`[RobloxForge] ...`).

**Accès aux API** (Game Settings, Security) : avec `tranche`, tout s'écrit à part du vrai jeu (sauvegarde, guildes,
comptoirs, quêtes rares, monde commun, classements) : le nom de chaque magasin finit par `_tranche`.
**Seulement avec `tranche`** : tout autre profil (`val_daube`...) écrit dans les vraies données.

## Groupe 0 : `tranche` telle quelle
- Avant : rien de neuf. Voir : tu arrives au Val d'Aube, la ligne « profil « tranche » : ... 0 en erreur » dans Output.
- Ne passe au groupe 1 que si ce socle marche.

## Groupe 1 : pages du menu
Drapeaux : `pageCompetences`, `pageBoss`, `rewards`
- Avant : rien.
- Voir : dans le menu rond, « Compétences », « Boss » et « Succès » (touche U). Chaque page s'ouvre et se ferme.
- Risque : faible. Menu trop chargé sur téléphone.
- Note : un boss de donjon ne compte pas encore dans la page Boss.

## Groupe 2 : habitants, ambiance, petits objets
Drapeaux : `pnjVivants`, `ambianceRegions`, `petitsObjets3d`
- Avant : village posé. Pour les petits objets : modèles du sac et du héron **à envoyer**, outils (`ObjetsTenus`),
  gisements (`ServerStorage._MobilierPremium`). Sans modèle, on garde la forme simple.
- Voir : les habitants font des gestes complets ; la lumière change d'une région à l'autre ; avec les modèles,
  vrai outil en main et sac au dos.
- Risque : téléphone qui ralentit ; outil à l'envers ; sons muets tant qu'ils ne sont pas envoyés.

## Groupe 3 : écran de mort
Drapeau : `ecranMort` (a besoin de `death`, déjà dans tranche)
- Avant : rien. Voir : laisse un monstre te tuer ; un écran résume la mort, puis tu repars.
- Risque : rester bloqué sur l'écran.

## Groupe 4 : récolte et pêche au loin
Drapeaux : `recolteRegions` (a besoin de `recolte`), `pecheRegions` (a besoin de `peche`), déjà dans tranche
- Avant : les villes de ces régions posées, et un moyen d'y aller (passeur).
- Voir : près d'une ville lointaine, quatre gisements ; en pêchant, d'autres poissons.
- Risque : gisements enterrés ou flottants, eau absente. Au Val d'Aube, rien ne change.

## Groupe 5 : guildes
Drapeaux : `contratsRegions` (a besoin de `guilde`), `guildeJoueurs`, `etageGuilde` (a besoin de `guildeJoueurs`)
- Avant : rien.
- Voir : « Ma guilde » dans le menu : créer une guilde ; à la Tour, l'ascenseur de l'étage de guilde.
  Les contrats hors du Val ne se voient qu'avec un haut niveau.
- Risque : ascenseur mal placé. Sans accès aux API, erreurs.

## Groupe 6 : commerce entre joueurs
Drapeaux : `boutiquesLouees`, `contratsJoueurs`
- Avant : rien. `coffres` (déjà dans tranche) n'est pas obligatoire.
- Voir : près du coffre d'une ville, les comptoirs à louer et le tableau des commandes.
- Risque : écus ou objets perdus. Essaie avec peu, à deux joueurs. En Studio, les commandes sont oubliées après
  Stop ; les comptoirs, eux, sont gardés (à part du vrai jeu).

## Groupe 7 : histoire longue
Drapeaux : `presenceRecit`, `chapitre4` (tous deux ont besoin de `story`, déjà là), `quetesRares`
- Avant : rien.
- Voir en 2 minutes : presque rien, sauf des personnages absents tant que l'histoire n'y est pas arrivée.
  Les chapitres 4 à 8 ne se voient qu'après les trois premiers. Les quêtes rares sont tirées rarement,
  et jamais si Studio n'a pas l'accès aux API.
- Risque : un personnage nécessaire qui n'apparaît pas, histoire bloquée.

## Groupe 8 : donjons et grands boss
Drapeaux : `donjonsChapitres`, `donjonsFin` (a besoin de `dungeons`), `bossPhasesNouveaux` (a besoin de
`bossTelegraph`) ; les deux sont déjà dans tranche
- Avant : idéalement les modèles des boss.
- Voir : huit donjons de plus, chacun à son entrée (loin du Val). Les boss à phases sont rares dans le monde :
  pas en 2 minutes.
- Risque : salle vide ou sans sol, boss trop dur.

## Groupe 9 : dangers et Fêlure
Drapeaux : `hazards`, `rifts`
- Avant : rien.
- Voir : les dangers (froid, chaleur...) sont **hors du Val d'Aube**. La Fêlure ne s'ouvre que quelques fois par
  semaine, annoncée 30 minutes avant : ne rien voir est normal.
- Risque : dégâts inattendus.

## Groupe 10 : le monde commun
Drapeaux : `worldState`, puis `chantiers` et `cityAttacks` (sans `worldState`, ces deux-là ne démarrent pas)
- Avant : accès aux API activé (lis l'avertissement en haut de page).
- Voir : un chantier avec une invite pour donner des matières. Une ville n'est attaquée qu'une fois par semaine,
  entre 15 h et 21 h UTC.
- Risque : l'état du monde est commun à tous les serveurs d'essai : un don à un chantier y reste d'un essai à l'autre.

## Groupe 11 : justice (en dernier, à deux joueurs)
Drapeaux : `pvp` (a besoin de `death`), `crime`, `prison`, `gardes`
- Les quatre ensemble : `gardes` n'arrête personne sans `crime` et `prison` ; `crime` sans `pvp` ne rend personne
  criminel ; `prison` sans `gardes` n'a pas de geôle construite.
- Avant : rien. Voir : « Mode attaque » et « Justice » dans le menu, des gardes en ville ; attaque l'autre joueur,
  puis fais-toi attraper.
- Risque : le plus élevé. Joueur coincé en prison, combat là où il devrait être interdit.

## À ne pas allumer pour l'instant
- `mounts` : aucune monture ne peut être débloquée (rien n'écrit la liste dans la sauvegarde). Il ne resterait
  que des touches clavier (M, G), rien sur téléphone, et G sert déjà à la compétence ultime.
- `courrier`, `confortLecture`, `animCompetences`, `animAttaques` : le code les lit mais ils ne sont pas déclarés
  dans `ServerConfig`. Les mettre dans un profil arrêterait le démarrage.
