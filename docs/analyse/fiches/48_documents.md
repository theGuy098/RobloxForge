# Fiche 48 : documents (lot 48)

Statut : en cours. Lecture de `docs/refonte/PLAN_DIRECTEUR.md` (1514 lignes, 133,6 Ko) par tranches.
Autres fichiers du lot 48 (à lire après le plan) : QUESTIONS_REPONSES.md (255 lignes), REFONTE_CARTE.md (495), RELIEF_VILLES.md (124), REPARTITION_DU_TRAVAIL.md (149), REVEIL.md (27), TERRITOIRES.md (83), TRI_CODE.md (156).

## Résumé du plan directeur (à compléter)

Lecture faite : L1-250.

### Chapitres 0 à 2 (L1-162), non secret
- L5 : le plan vient de 116 réponses du créateur (QUESTIONS_REPONSES.md). Il est écrit pour la session qui a accès à Roblox Studio.
- L3 : but = un MMORPG avec identité, histoire et systèmes qui se répondent.
- §0.2 (L31-66) : 34 propositions P1 à P34 à faire valider par le créateur. Règle : une proposition est appliquée par défaut tant que le créateur ne la change pas.
- §0.3 (L69-78), règles de travail : copie de la place pour travailler ; données avant code (src/shared/data, simulations/params.json, Strings.lua, StringsEn.lua) ; chaque fonction nouvelle derrière un drapeau ServerConfig.features coupé par défaut (L72) ; chaque fonction doit avoir au moins trois liens dans la matrice §22, testés par tests/Liens.spec.lua (L73) ; une capture après chaque étape visible (L74) ; ne rien publier sans autorisation (L70).
- §1 (L84-134) : promesse « Tu vis dans un anime… » ; trois piliers (artisanat, anime, secrets) ; public 13 ans et plus, sans sang ni horreur (L92) ; la marque d'or est le centre de tous les systèmes (L113-125) ; une seule identité visuelle : ivoire et or, l'or ne sert qu'à signaler le sceau (L128). Test d'une bonne idée L131-134 : deux oui sur trois.
- §2 (L140-162), ce qui est remplacé : mort douce remplacée par 33 % d'un niveau d'XP, 10 % d'usure et 20 % d'écus, niveau perdable dès le niveau 100 (L148, réf. P10 L42 : aucune perte avant le niveau 5, pas de perte d'XP en PvP). Monstres : moitié joueurs, moitié monstres, pièces d'artisans meilleures (L150). Quête rare : trois au maximum (L151). Palier tous les 100 niveaux remplacé par un choix d'évolution de classe (L152). Forge : cinq gestes (L154). Livre de classe rare achetable en Robux, très cher (L156). Serveurs « Reflets » (L157, P17). Limite de terrain ±128 000 studs, un seul lieu suffit (L160). Éléments conservés : 63 classes en réserve, 285 espèces, 12 boss, 16 quêtes secondaires, 2 294 matériaux, 645 modèles de décor, trois bâtiments géants (L162).
- Les contradictions à noter : L145 dit « continent de 60 km de large » alors que L160 parle de limite de terrain en studs, à vérifier avec REFONTE_CARTE.md. L148 « 33 % / 10 % / 20 % » contre P10 L42.

### Secret d'auteur (ne pas recopier)
- §3 entier, L166-250 : secret, voir lignes 166-250. Contient la vérité du monde, l'échelle des révélations, la voix.
- Propositions P4, P5, P9, P27, P28 touchent aussi l'histoire : secret, voir lignes 59 à 60 et 37 à 41.

### Ouverture (L254-285), non secret pour les règles
- Durée visée : 4 minutes ; à la fin le joueur sait bouger, courir, esquiver, frapper (L256). Table L258-275, scène à l'écran.
- Règles de fabrication L277-285 : scène jouée dans le vrai village, seulement chez le joueur, les autres sont protégés (`playerInvulnerable`, déjà prévu dans `CinematicData`, L278) ; joueur garde la main sauf trois moments filmés de 15 s au plus (L279) ; compteur partagé entre serveurs via `WorldStateService` (L280), sinon phrase sans nombre ; passage possible seulement si `introSeen` (L281) ; version calme `AccessibilityData` (L282) ; reprise au début si quitté (L283) ; colosse `golem_livre_rose`, `golem_pierre_bleu` ou modèle dédié, couché pour toujours (Colosse tombé, −100, 7 450) (L284) ; le slime Gélatin devient la première créature du lendemain (L285).
- Le choix de la lanterne en L263 (quatre rubans) est obligatoire et sert à la fin (L281). Le texte du compteur L273 est un chiffre affiché : à garder neutre.

### Structure des chapitres (L289-341), gameplay
- Règles communes L314-323 : une région, un donjon, un choix, un feu par chapitre ; une quête d'histoire dure 10 à 25 min et mêle au moins deux gestes ; jamais deux quêtes « tue 10 » à la suite (L317) ; l'histoire ne donne qu'une partie de l'XP, un quart proposé à simuler, le reste vient du monde (L319) ; un choix n'est jamais bien ou mal (L320) ; une branche de la Fêlure se referme à chaque chapitre, 8 branches dans le JSON, clé `fissure` (L321) ; `StoryChapters` gardé, répliques 160 caractères max, nouveaux types d'objectif `choice`, `interact`, `escort`, `clue`, `dungeon`, `project`, identifiants `c0_01` à `c8_12`, anciens `ch1` à `ch8` archivés (L323).
- Tableau chapitres L327-337 : Ch. 0 Val d'Aube niveaux 1 à 20, donjon La Cave qui respire, 0 à 2 h 30 ; Ch. 1 Marches Sylvestres niveaux 20 à 30, Souterrains de la Sylve ; Ch. 2 Côte des Brisants niveaux 30 à 42, Galeries du Phare ; Ch. 3 Basses-Fanges niveaux 42 à 58, Marais des Noyés ; Ch. 4 Steppes d'Ocre niveaux 58 à 75, Kourgane ; Ch. 5 Mer de Sable niveaux 75 à 100, Archives Ensablées, évolution de classe au niveau 100 ; Ch. 6 Couronne Blanche niveaux 100 à 125, Col Gelé ; Ch. 7 Verte Démesure et Terres de Braise niveaux 125 à 165, Temple-Colosse et Faille d'Ardent ; Ch. 8 Confins Brisés niveaux 165 à 200, Enclume Fendue et crypte, évolution du niveau 200 (L329-337). Heures cumulées : 2 h 30 au niveau 20, 237 h au chapitre 8 (L339).
- Contradiction : L334 et L337 placent l'évolution de classe au niveau 100 et 200, alors que L152 parle d'un choix d'évolution remplaçant le palier de 100. À confirmer.

### Chapitres : contenu et quêtes (L341-500)
- Ouverture du prologue, quêtes `c0_01` à `c0_10` (L346-355) : premier donjon La Cave qui respire, premier choix le Dormeur (tuer ou laisser partir, L357). Le reste des révélations L354, L358 : secret, voir lignes 354 et 358.
- Ch. 1 (L365-374) : la Tour s'ouvre à la quête `c1_01` (L365). Feu 2, Hautépine, Maëlis (L368). Donjon Souterrains de la Sylve (L370). Choix de la cachette (L374). Lignes 370 et 372 : secret, voir lignes 370 à 374.
- Ch. 2 (L379-390) : les passeurs s'ouvrent à `c2_02` (L382). Feu 3 Dagur (L383). Donjon Galeries du Phare (L386). Choix du phare (L390). Lignes 386 à 391 : secret, voir lignes 386 à 391.
- Ch. 3 (L396-407) : feu 4 à Croquevase, haute alchimie (L400). Faction de l'ombre proposée (L402). Donjon Marais des Noyés (L403). Lignes 401, 403, 405, 407 : secret, voir lignes 401 à 407.
- Ch. 4 (L413-424) : feu 5, Selvent, Khane Ouldane (L415). Donjon Kourgane (L419). Choix du serment (L423) : l'eau reste dans les deux cas. Lignes 418 et 423-424 : secret, voir lignes 418 à 424.
- Ch. 5 (L429-441) : feu 6 et gravure (L433). Donjon Archives Ensablées (L436). Registre des porteurs (L437, L440) : secret, voir lignes 437 à 440. Choix de la clé L441 : rendre l'eau, la laisser, ou tenter le canal, grand chantier commun, cher et long, possible avec bonne réputation dans les deux villes.
- Ch. 6 (L448-458) : donjon Col Gelé (L449). Pèlerinage et choix L457 : secret, voir lignes 450 à 458.
- Ch. 7 (L465-477) : donjon Temple-Colosse (L468) et Faille d'Ardent (L470). Feu 8, Brasillon (L469). Chef-d'œuvre L471-476 : secret, voir lignes 466 à 477.
- Ch. 8 (L484-497) : donjon Enclume Fendue (L489), neuvième feu. Prison de 34 cellules (L496), crypte (L497). Le reste du chapitre 8 et la fin : secret, voir lignes 466 à 500.
- Tableau des feux L298-308 : neuf bains de trempe, des lieux et des maîtres, dont le feu 9 est impossible à apprendre, « personne ». Mécanique utile : chaque feu est une technique de forge utilisable (L310), enseignable à un apprenti joueur (§17). Page de carnet drôle, obtenue par amitié avec chaque maître (L312, §18.4). Feu 1 à 9 : la liste des lieux est non secrète, le fait qu'Ysaline les a faits est secret (voir ligne 296).
- Contradictions : L296 et L312 donnent sept feux pour Ysaline, à rapprocher de L306 où Haldren enseigne le septième ; à garder secret.

### Fin de l'histoire et mémoire des choix (L479-537)
- Ch. 8 (L503-517) : fin, secret, voir lignes 503 à 537 (choix du sort de Séverin et des marques, dernière scène). Ne pas recopier.
- Mémoire des choix L521-533 : onze drapeaux de profil (`lanterne`, `dormeur`, `cachette`, `phare`, `oreille`, `serment`, `eau`, `pelerinage`, `lame`, `severin`, `marques`) rangés dans `storyFlags` du profil (§24.2). Les conditions `flag:<nom>` de `DialogueTrees` les lisent déjà (L535).
- Règle : le monde commun ne change pas selon le choix d'un seul joueur ; seuls événements et chantiers changent le monde pour tous (L536, cf. P19 L51).
- Choix final le plus fréquent = histoire officielle du continent 2 (L537, P26).

### Factions et devises (L541-584)
- Trois factions publiques et trois cachées (L543-552) : Guilde des Enclumes (voie Forge, Auréval), Lames d'Azur (Pacte, Tour), Veilleurs d'Aube (Vie) ; cachées Murmurants (Vie), Sans-Sceau (Pacte), Passeurs (Forge). Les Compagnies Libres rejoignent les Lames d'Azur (L554).
- L559-565 : on rejoint une publique au chapitre 1, une cachée au chapitre 3 ; départ possible avec délai et perte de rang ; cinq rangs par faction (L560) ; jauge de soupçon cachée 0 à 100 (L561) ; mission double une fois par semaine (L562) ; démasqué à 100 : procès, amende, rang perdu (L563) ; un joueur de la voie Pacte peut démasquer un autre joueur contre une prime (L564). Données : `FactionData.lua` à créer, `Reputation` étendu, champ `factions` (L565).
- Devises 1 à 6 non secrètes (L570-575). La 7e et la façon de l'ouvrir sont secret, voir lignes 576 à 582. Fausse piste L584 : secret, voir ligne 584.
- Contradiction : L568 dit « Les six se lisent » ; P7 (L39) annonce les devises 4 à 7 ; à corriger, la liste en compte 7.

### Villes (L588-631)
- Tableau L593-608 : treize villes, chacune avec un maître, une matière et un événement annuel (Auréval, Val d'Aube, Brèchemoulin, Hautépine, Port-de-Mareval, Anse-aux-Mouettes, Croquevase, Selvent, Cantelame, Vigile-sur-Neige, Feuillancre, Cruxmont, Brasillon, Dernier-Feu : quatorze lignes). Les matières en italique sont à créer ; si une matière équivalente existe dans les 2 294, on garde l'existante (L610).
- Regard de départ sur les marqués L614-626. La réputation (`ReputationData`, prête) change quatre choses : salutations, prix, quêtes, ce qu'on laisse voir (L628).
- Jour de jeu : 40 minutes réelles, `DayNight`, `cycleSeconds = 2400` (L631).

### Bâtiments géants (L635-686)
- Tour de la Guilde, île du Lac Miroir (L639). Rangs P11 : bois, fer, bronze, argent, ivoire, azur, or ; étages ouverts L642-650 (Bois 0,1,8 ; Fer 2 ; Bronze 3,4 ; Argent 5,7 ; Ivoire 6,9 ; Azur 10,11 ; Or 12). Contrats : trois actifs au maximum (L653). Étages loués aux guildes, plus d'étages dedans que dehors (L654, P12).
- Grande Bibliothèque, Auréval (L656-671) : usages par salle, quatre façons de trouver un secret (L671).
- Cathédrale (L673-686) : accès par étape ; niveau 125 et plus pour la nef (L681) ; prison de 34 cellules (L682). L685 et L686 : secret, voir lignes 685 à 686 (contiennent des révélations).

### Les 40 grands rôles (L690-750)
- 40 rôles, numérotés 1 à 40, par ville (L696-746). Identifiants existants ou « à créer » (italique). Colonne « ce qu'il cache » : secret, voir lignes 697 à 746.
- L748 : quatre personnes savent ce qui est arrivé à Ysaline ; leurs secrets ne s'ouvrent qu'après `c6_05` (secret, voir ligne 748).
- L749 : 200 seconds rôles, `NpcRoster`, `NpcScheduleData`.
- Correction à faire L750 : retirer les prénoms Ysaline, Séverin, Brune, Odile, Ombeline, Anatole, Gaspard des prénoms tirés au hasard dans `src/shared/data/NpcLines.lua`. Un constat de cette lecture : cette correction touche un fichier de code.

