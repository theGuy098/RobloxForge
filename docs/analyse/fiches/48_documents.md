# Fiche 48 : documents (lot 48)

Statut : terminée pour PLAN_DIRECTEUR.md (lecture complète). Lecture détaillée des autres fichiers non faite, voir fin de fiche. Lecture de `docs/refonte/PLAN_DIRECTEUR.md` (1514 lignes, 133,6 Ko) par tranches.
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
- L751 : 315 répliques anglaises sont des salutations ; 3 à 5 voix par nouveau rôle, outil `tools/audio/gen_npc_voices.py` (son, L751).

### Marque, voies, classes (L755-807)
- Fonctions de la marque L759-767 : menu en rond autour de la main (L761), secrets par température froid à brûlant, jamais de flèche ni de distance (L762), regard par voie (L763), progression sur trois axes (L764), mort : elle s'éteint puis se rallume (L765), gant ou main nue (L767).
- Six dessins aux niveaux 1, 20, 60, 100, 150, 200, plus un éclat gagné par chapitre (L769).
- Trois voies : Forge, Pacte, Vie, selon la classe équipée (L772-779). Un secret demande trois voies au même endroit (L781).
- 15 classes de lancement avec leurs évolutions au niveau 100 (L787-801) : Forge (épéiste, pyromancien, forgeron, mineur, rempart), Pacte (assassin, lancier, marchand, tailleur, danseur_de_lames), Vie (archer, clerc, alchimiste, éclaireur, mage_d_archives). Évolution assassin « Main invisible » vole les quêtes rares (L792, voir L859).
- Première classe après 1 à 2 h (L803). Changement libre en ville, maîtrise gardée, livre équipé jamais perdu (L804). 48 autres classes de `ClassData` en réserve (L805). Trois liens obligatoires par classe (L806).
- Contradiction : L805 dit 48 classes en réserve ; §2 L162 dit 63 classes en réserve. À trancher.

### Progression (L810-833)
- Trois axes : Corps (niveau, 6 stats), Main (classe, métiers, neuf feux), Nom (rang, réputation, factions) (L812-816). `DestinyPage` devient la page de la marque (L818).
- Vitesse L822-826 : heures cumulées niveau 5 à 0,4 h ; 20 à 2,5 h ; 100 à 59 h ; 200 à 237 h. Formule : temps par niveau × 0,56 jusqu'au niveau 20, retour à × 1 au niveau 30 ; réglage dans `simulations/params.json` puis `run_all.py`.
- Toutes les activités donnent la même XP à 10 % près (L829) ; test qui échoue au-delà de 10 %.
- Paliers : niveau 20 quitte la région de départ ; niveaux 100 et 200 = évolution (L832). À partir du niveau 100, on peut perdre un niveau en mourant ; le livre d'évolution n'est jamais perdu (L833).
- Contradiction : L832 et L833 donnent le niveau 100 comme palier d'évolution, cohérent avec L152.

### Secrets et quêtes rares (L837-891)
- Quatre étages de secrets L841-846.
- Budget : 3 par semaine pour 50 joueurs actifs réguliers au maximum ; actif régulier = au moins 3 jours sur 14 ; sous 50, une par semaine (L849, P14).
- Déclenchement : hasard fort et conditions propres à chacun, qui changent chaque semaine (L850). Signal : temps ralenti, son coupé, fenêtre d'or (L851). Une seule chance, temps limité (L852). Rumeur dans l'heure (L853).
- Récompenses L854 : livre de classe 1 sur 20, dont 90 % rare, 9 % épique, 1 % légendaire (P15). Objectif de lancement : deux classes épiques et une légendaire cachées, en plus des 15 (L854).
- Calcul de contrôle L857 : 1 000 joueurs réguliers, 60 quêtes par semaine, 156 livres par an, 1 ou 2 légendaires par an. Plafond : pas plus d'un porteur par classe légendaire pour 1 000 joueurs réguliers (L857).
- Vol de quête rare L859-862 : un essai par voleur et par quête, après 10 minutes (L860).
- Graines à écrire L864 : onze titres, sans secret détaillé.
- Indices L868-875 ; les 8 villes et 4 relais de `NpcData` deviennent les premiers fils.
- Chemin du Revenant L877-886 : 5 % d'XP au lieu de 33 %, 3 % d'usure, trois pouvoirs interdits, prix +40 %. Chiffres à simuler (P16). Le contenu de la quête : secret, voir lignes 878 à 884.
- Technique L889 : `RareQuestData`, `RareQuestService`, budget partagé entre serveurs via `MemoryStore` et `DataStore`, tirage côté serveur, rien envoyé au client avant l'ouverture, journal `AuditLog`.

### Combat, monstres, donjons (L893-939)
- Règles de combat L896-898 : attaques annoncées (geste, son, zone), esquive ou parade ; pas de trio obligatoire ; artisan utile en combat ; règle de région (météo, froid, vase).
- L903 : 104 espèces retenues dans `tools/gen/contenu/especes.json`, les autres en réserve, jamais supprimées. Tableau L907-917 par région, 8 à 10 espèces chacune ; Verte Démesure à recolorer (L914).
- Règle de finition L919 : chaque espèce a six éléments (repaire, heure, proie ou prédateur, comportement, matière achetée, réaction à la règle de sa région).
- Grandes créatures L925-931 : 6 boss de donjon, 2 galerie murée, 2 bibliothèque, 7 boss de monde, bêtes légendaires, quêtes rares et fêtes. Décompte à vérifier : le titre de §13.3 dit 38, le tableau compte environ 40 noms. Ligne 932 : les 12 anciens boss gardés.
- Donjons L935-939 : un par région, lié à son chapitre, privé, 1 à 5 joueurs ; la première fois raconte, ensuite recommence plus dur ; trois difficultés Histoire, Normale, Héroïque ; une salle par donjon ouverte à une seule voie ; pénalité une fois par tentative de groupe. `DungeonGen` (salles : combat, élite, énigme, trésor, repos, boss).
- Contradiction : §2 L150 et §15.1 L990 sur les monstres et les objets à niveau égal : cohérent.

### Mort, PvP, crime (L943-983)
- Tableau L947-954 : mort par monstre ou décor : −33 % d'un niveau d'XP, −10 % usure, rien ne tombe ; mort par joueur : aucune perte d'XP, −10 % usure, 20 % de chance par objet équipé ou porté de tomber (une pile = un objet) (L951). Avant le niveau 5 aucune perte, PvP impossible en région de départ. Du 5 au 99, la barre s'arrête à zéro. Dès le 100, on peut perdre un niveau.
- Ne tombent jamais : livre de classe actif, objets d'histoire, Robux (L956). Objet à 0 % devient brisé, se répare toujours (L957). Retour au dernier feu de repos (L958). `graveSeconds` (L959).
- Zones L963-967 : sûre (villes, région de départ) ; gardée (grandes routes) : agresseur criminel ; sauvage : tout permis, meilleures ressources.
- Garde-fous L971 : pas de perte si l'agresseur a 30 niveaux de plus ; 60 s de protection à l'arrivée ; dix meurtres sur la même personne ne rapportent rien ; déconnexion en combat : corps 20 s.
- Crime L975-983 : suspect, criminel, prison de la cathédrale, travail ou évasion, prime qui baisse en jeu. Lignes 983 : « on voit des choses avant la fin » (secret, voir ligne 983).
- Contradiction : L971 « pas de perte si écart de 30 » ; P31 (L63) dit écart de niveau, sans chiffre. Cohérent.

### Objets et artisanat (L987-1000, en cours)
- L990 : moitié joueurs, moitié monstres ; artisans meilleurs à niveau et rareté égaux, seuls à dépasser +5.
- L992-993 : quatre raretés : commun gris, rare bleu, épique violet, légendaire or vivant.
- L995-999 : 2 294 matériaux, une trentaine à connaître par région, livre de collection (une page par région), recette si page complète.

### Fabrication et objets (L1001-1036)
- Déroulé en cinq étapes pour forge, couture, alchimie, cuisine (tableau L1004-1010) : choisir, préparer, façonner, fixer, finir. Fourchette de résultat qui se resserre (L1012). Maîtrise ouvre de nouveaux choix (L1013). Animations : gestes réels, version complète la première fois, courte ensuite (L1014).
- Neuf techniques de trempe, une par feu, chacune avec un avantage et un défaut (L1015). Le détail des feux : secret pour les liens avec l'histoire, voir lignes 292 à 310.
- Un objet garde : nom de l'artisan, histoire (12 lignes au plus), nom donné (L1019-1023). Filtre de texte Roblox sur les noms (L1025).
- Règles d'artisanat L1029-1034 : amélioration +1 à +5 toujours réussie ; +6 à +10 est un pari, un échec consomme les matériaux et fêle l'objet sans le détruire ; réparation PNJ 100 % sur commun, 70 % au plus sur rare ou mieux ; artisan joueur 100 % avec fil d'or mat ; fonte rend 30 à 50 % ; acier de mémoire hérite d'une ligne d'histoire (P23). Pari « Tout pour le Tout » (L1034).
- Les chances sont toujours affichées ; aucune ne s'achète en Robux (L1036).
- Contradiction : L1031 dit « +1 à +5 toujours réussi », mais P33 (L65) dit « sûre jusqu'à +5 puis risquée » : cohérent. L1015 et L1031 : pas de contradiction.

### Économie (L1040-1073)
- Principe : une ville produit trois choses bien ; transporter est un métier (L1042-1043).
- Un marché par ville, Halle des Échos à Auréval qui relie tous les serveurs (L1045). Un coffre par ville (L1046). Monture gratuite, risque total ; passeur payé au poids et à la distance (L1047). PNJ marchands 2 à 3 fois plus cher (L1048).
- Prix de référence L1053-1055 : écus par heure cibles 450 à niveau 10, 750 à 30, 1 200 à 60, 1 800 à 100, 2 550 à 150, 3 300 à 200. Simulé via `EconomySim`, `simulation_economie.luau` (L1057).
- Entrées et sorties L1061-1063 : taxe de marché 12 %, 6 % en VIP (L1063, cohérent avec L1258).
- Boutiques louées à la semaine ; loyer impayé : objets au coffre de la ville (L1066). Contrats entre joueurs : argent bloqué jusqu'à livraison, modèles sans texte libre (L1067). Retard : argent rendu, réputation de commerce baisse (L1068).
- L1071-1073 : chaîne de contrôle, huit systèmes liés.
- Contradiction à noter : L1057 demande une simulation avant tout réglage ; le fichier `simulation_economie.luau` n'est pas dans ce lot, à vérifier (non vérifié).

### Vivre ensemble (L1077-1118)
- Groupe de 5 au plus (`SocialConfig.party`, L1080). Maître et apprenti : deux apprentis au plus (L1083), contrat à la Salle des serments (L1083), leurs deux noms sur les objets (L1085).
- Guilde : pas de maison personnelle ; étage à la Tour ; sans guilde, dortoir niveau 8 ou auberge (L1089). Tableau L1091-1098 : aménagement (`HousePlan`, 33 meubles), atelier (`CraftingData`), coffre (`Guild`, `ranks`), grande table (`Cooking`), tableau des projets (à créer), boss de guilde hebdomadaire (`BossScaling`).
- Lieux à tenir L1100-1105 : huit lieux, catégorie `a_tenir` ; bataille à heure annoncée une ou deux fois par semaine ; une guilde tient deux lieux au plus.
- Grands chantiers L1107-1113 : pont, port, route, col, change le monde pour tous les serveurs (P19). Ordre : Pas des Roseaux (détour de 44 km ramené à 26 km, L1110), Pont du Couchant, Canal des deux eaux, refonte de la cloche.
- Gestes quotidiens L1115-1117 : repas à plusieurs donne un bonus plus long ; pêche selon heure, météo, marée.

### Quêtes, guidage, habitants (L1121-1145)
- Quatre sortes de quêtes L1125-1130 : petites histoires (3 à 6 étapes), contrats de guilde (5 à 15 min), quêtes de métier, enquêtes (dès le chapitre 3).
- 16 quêtes secondaires de `SideQuestData` réécrites (L1132). Règle des trois (L1134).
- Guidage L1137 : la carte entoure une zone ; la flèche n'existe que la première heure ; aide désactivée par défaut.
- Routine des PNJ (`NpcSchedule`, L1140). Mémoire des événements réels via `GameEvents` et `WorldStateService` (L1141).
- Amitié L1145 : cinq paliers, données `FriendshipData` (à créer), pour les 40 grands rôles seulement. Contenu des secrets d'amitié : secret, voir lignes 1145 et 697 à 746.

### Grands moments (L1149-1165)
- Quatre événements L1153-1158 : Fêlure s'ouvre 3 fois par semaine ; ville attaquée 1 fois par semaine, échec = forge, coffre ou marché fermés 3 jours (L1156) ; boss de monde annoncé la veille (`WorldBossSchedule`) ; fêtes de saison (`SeasonEventData`).
- Un seul résultat pour tous les serveurs, la ville tient si 60 % des serveurs tiennent (L1162, P34).
- Salle des Chroniques (L1165).
- L1160 : anniversaire du ciel brisé, les lanternes s'affichent : secret partiel, voir ligne 1160.
- Contradiction à noter : L1157 « une des 38 créatures » ; comptage §13.3 à vérifier.

### Style, interface, son, textes (L1169-1246)
- Règles de style L1173-1179 : matières réalistes ; ivoire partout, or seulement pour le sceau ; filets en or mat ; une fêlure par écran ; merveilles perdues.
- Palette L1181-1197 : ivoire 244,237,222 ; texte 43,33,24 ; seuil de lisibilité 4,5 ; valeurs à mettre dans `Theme.lua` ; aucune page n'écrit une couleur en direct (L1197). Rareté reconnue aussi par la forme du cadre (daltonisme).
- Deux familles de fenêtres L1199-1201 : livre d'ivoire ; fenêtre d'or, plus de trois par soirée = trop.
- Gestes d'ouverture L1204-1217 : onze interfaces avec leur page de code (`MainMenu`, `Minimap`, `InventoryPage`, `QuestJournalPage`, `CharacterPage`, `DestinyPage`, `ClassesPage`, `ForgePage`, `WorkshopPage`, `MarketPage`, `ShopPage`, contrats à créer, `SettingsPage`).
- Version longue 0,9 s au plus ; courte 0,2 s, en combat, en mouvements réduits, et automatiquement dès la troisième ouverture rapprochée (L1219). Le geste ne bloque jamais (L1220).
- À l'écran L1224 : cibles tactiles de 44 pixels minimum.
- Son L1227-1242 : un thème par région, sur la même petite mélodie de cinq notes (chanson de Tilda, L1227) ; tableau par région L1231-1240 ; silence comme instrument (L1242). Le fait que la mélodie se complète à la fin : secret, voir ligne 1227.
- Textes L1245 : français et anglais dès la sortie ; `Strings.lua` et `StringsEn.lua` ; une façon de parler par personnage ; anglais réécrit.
- Contradiction : L1245 demande Strings.lua et StringsEn.lua, cohérent avec L70 et L71.

### Argent réel (L1249-1260, en cours)
- Ce qui se vend L1253-1260 : apparence seulement pour tenues et étage ; passe de saison gratuite pour tout ce qui sert au jeu ; VIP taxe 12 vers 6 %, aucun avantage en combat ; livre de classe rare environ 1 999 Robux, jamais épique ni légendaire, choisi, lié au joueur, obtenable aussi en jouant (P21).
- Contradiction à noter : L1259 vend un livre rare « 1 999 Robux », alors que L156 et P15 et R114 parlent de « très cher » et de livre rare lié au joueur. Cohérent, mais le prix est un chiffre à confirmer.
- L1261 : montures plus rapides plafonnées à la meilleure monture obtenue en jeu. L1263 : la classe vendue doit être différente, pas plus forte ; contredit `docs/monetisation_ethique.md`, qui dit « aucune classe à vendre » (L1263 le reconnaît).
- L1266-1267 : ne se vend jamais : écus, matériaux, réparations, chances, protections, quêtes rares, infos secrets. `PolicyService` vérifié avant toute vente (L1267).
- L1271 : questionnaire de contenu, compte vérifié, 16 ans et plus d'abord. À relire sur la doc Roblox au moment de publier (L1270).
- L1272 : jusqu'à 10 amis d'âge proche peuvent essayer avant publication (P25).
- L1275 : roue de phrases traduites, contrats à modèles, filtre `TextService` sur tout nom choisi.

### Matrice des liens et test (L1279-1326)
- Tableau L1285-1308 : 22 systèmes, chacun avec ce qu'il reçoit, ce qu'il donne, lieu et chapitre.
- Trois boucles L1311-1313 ; un système qui n'entre dans aucune est de trop (L1315).
- Test `tests/Liens.spec.lua` (à créer, L1317-1326) : huit vérifications, dont trois liens minimum par système via `SystemLinks` (à créer, L1325). Aucune de ces vérifications n'existe encore dans le dépôt, à vérifier par lecture de `tests/`. Non vérifié dans ce lot.

### Deux premières heures (L1330-1352)
- Tableau minute par minute L1334-1346 : de 0 à 4 min l'ouverture ; 4 à 12 la main bandée ; 12 à 25 première arme nommée ; 25 à 35 repas ; 35 à 47 trois toits ; 47 à 62 la charrette de Nell ; 62 à 70 première nuit et secret personnel ; 70 à 95 la cave et le Dormeur ; 95 à 110 première classe ; 110 à 125 Auréval au coucher ; 125 à 150 les portes.
- Critères L1349-1352 : aucune minute vide ; aucun texte de plus de 160 caractères ; aucun panneau plein écran ; le joueur donne un nom, mange avec quelqu'un, change le village, trouve un secret, fait un choix. Vérifié par le créateur en jouant.

### Architecture technique (L1354-1446)
- État du code relevé le 23 décembre 2026, sans lancement dans Studio (L1356).
- Bugs bloquants relevés par le plan (L1360-1371), à vérifier par le lot code :
  1. Prologue impossible à finir : personne n'émet `reach` ni `deliver` ; monstre émis sans espèce. `GameEventMap.lua`, `WorldService.lua:563` (L1362).
  2. `talk` peut-être pas émis (L1363), `NpcService.lua:353`, `:694`, à vérifier en jeu.
  3. Dialogues : seul `giveXp` marche ; objets et réputation perdus ; conditions `flag`, `quest`, `reputation` ne voient rien ; aucune fenêtre d'arbre (L1364). `DialogueService.lua:73-105`, `DialogueFlow.lua`.
  4. `StoryChapters` et `StoryProgress` non utilisés par aucun service ; pas d'embranchement (L1365).
  5. La mort n'a aucun prix : `DeathService` jamais démarré, même avec le drapeau. `init.server.lua` (L1366).
  6. Un joueur ne peut pas blesser un autre : `CombatService` (L1367).
  7. Donjons, boss de monde, phases : données sans combat réel (`DungeonData`, `WorldEventService`, `BossPhaseService`) (L1368).
  8. Objet équipé mis en vente possible (lu, non reproduit) : `MarketLedger.lua:35` (L1369).
  9. Boss réapparaissent en 6 s ; seul le dernier coup récompensé : `WorldData.lua:18`, `WorldService.lua:550` (L1370).
  10. Esquive sans effet sur attaques de base, armure sans effet : `MonsterService.lua:401`, `CombatService.lua:182` (L1371). Contraire à R65.
- Profil : schéma en version 10 (`DataSchema.lua:134`), `docs/profil_joueur.md` dit 9 (L1374). Champs v11 L1376-1386. Piège : perte de niveau doit retirer 3 points de stats (L1389). Migration testée sur versions 1, 5, 9, 10 ; trois tests attendent « 10 » (L1391).
- Trois niveaux de réalité L1395-1403 : « à moi », « à ce serveur », « à tous » (`WorldStateService`, à créer). `MessagingService` non utilisé (L1401).
- Modules à créer L1407-1423 : quatorze modules listés.
- Faits de jeu à ajouter à `GameEvents` L1425 ; une trentaine de succès attendent des faits.
- Drapeaux L1429-1440 : phases 1 à 10 ; `death`, `trade`, `settingsScreen` sans démarrage écrit ; `mounts` attend un champ ; `music` allumé mais 17 pistes sans son (L1439).
- Règles L1443 : le serveur décide, transactions, aucun secret côté client, filtre des noms, aucune clé dans un fichier.
- Langues L1446 : 539 textes en deux langues ; dialogues, quêtes, PNJ, succès, monstres, matériaux en français seulement.
- Contradiction : L1415 `DungeonService` impose 3 joueurs aujourd'hui, contre 1 à 5 en L935.

### Ordre des travaux (L1450-1470)
- Phases 0 à 10 (L1454-1466). Chaque phase finit par tests verts, captures, essai du créateur, journal à jour, et on ne commence pas la suivante sans accord (L1452).
- Règle : une région est finie avec ville, donjon, chapitre, espèces, règle, musique, secrets, deux langues (L1469). À ne pas faire L1470.
- Tests avec vrais joueurs après la fin du continent (L1468).

### Risques (L1476-1487)
- Dix risques avec signes et réponses. Chiffres : moins de 30 images par seconde (L1479). Mesure des abandons après mort via `Funnel` (L1481).

### Lexique (L1491-1509)
- Noms français et anglais. Les noms propres ne se traduisent pas (L1507). Note L1509 sur « Primate » : pas de conséquence de code.
- L1513 : phrase de synthèse, secret, voir ligne 1513.

## Autres documents du lot 48 (structure seulement, à compléter)

- **QUESTIONS_REPONSES.md** (255 lignes), 26 sections : 1 essentiel (L5), 2 ton (L14), 3 nom et devise (L23), 4 joueur (L32), 5 mystère (L41), 6 ouverture (L50), 7 structure (L59), 8 voies, bâtiments, factions (L68), 9 bâtiments géants (L77), 10 secrets (L86), 11 monde (L102), 12 progression (L119), 13 classes (L128), 14 combat et monstres (L137), 15 butin (L146), 16 économie (L155), 17 PvP (L164), 18 vivre ensemble (L173), 19 habitants (L182), 20 quêtes (L191), 21 grands moments (L200), 22 interface (L209), 23 derniers secrets (L218), 24 quatre règles tranchées (L227), 25 voix, musique, devises, langues (L236), 26 artisans, argent réel, ordre (L245). Sections 5, 7, 10, 19, 20, 23 touchent à l'histoire : secret, voir lignes 41 à 60, 191 à 255.
- **REFONTE_CARTE.md** (495 lignes) : 1 ce qu'on construit (L14), 2 échelle (L27), 3 ce que Roblox permet (L43), 4 la Fêlure (L63), 5 villes, routes, passages, quartiers (L73-143), 6 dix régions (L144-271), 7 remplir sans entasser (L272-359), 8 construire une ville (L360), 9 technique et budgets (L382-434), 10 cinq zones d'essai (L435), 11 ce qui est prouvé (L460), 12 contrôle (L474).
- **RELIEF_VILLES.md** (124 lignes) : une section FIGÉ par ville (L31-117), écrite par `tools/carte/figer_villes.py`, plus La Cave qui respire (L118) et Routes (L121).
- **REPARTITION_DU_TRAVAIL.md** (149 lignes) : 1 méthode (L17), 2 travail Atelier P1 à P7 et code commencé (L30-88), 3 travail Studio (L89), 4 existant côté Studio à ne pas refaire (L103), 5 règles mesurées pour chaque GLB (L121), 6 secret d'auteur (L136), 7 qualité (L142).
- **REVEIL.md** (27 lignes) : procédure de réveil, un seul titre (L1).
- **TERRITOIRES.md** (83 lignes) : règles communes (L5), qui possède quoi (L19), précisions du 26 décembre (L45), priorité du créateur carte, 27 décembre 1 h 30 (L53), réserve (L81).
- **TRI_CODE.md** (156 lignes) : part dans la place (L12-58, Balade et val_daube, Val_daube), réserve (L59-139 : chargé par rien, crime et PvP L78, donjons attend l'agent `donjons` L86, outils hors jeu L107, positions attendent WorldPlaces L125, relief L132), remplacé (L140-156 : ancien monde 3 072 studs L142, ancienne histoire L150).

### Contradictions entre le plan et les autres documents du lot
1. Niveaux des régions : PLAN_DIRECTEUR §5.3 (L329-337) ne donne pas les mêmes plages que REFONTE_CARTE §6 : Marches Sylvestres 20-30 contre 15-40 (REFONTE_CARTE L162) ; Côte des Brisants 30-42 contre 20-50 (L174) ; Basses-Fanges 42-58 contre 35-65 (L186) ; Steppes 58-75 contre 45-80 (L198) ; Mer de Sable 75-100 contre 70-105 (L210) ; Couronne Blanche 100-125 contre 90-135 (L222) ; Confins 165-200 contre 160-200 (L258). À trancher.
2. Carte : PLAN L145 dit « continent de 60 km de large », à rapprocher des limites de REFONTE_CARTE §2 (L27-42, non lu en détail ici).
3. Classes en réserve : 48 (L805) contre 63 (L162).
4. Évolution : niveau 100 et 200 (L832, L337) ; P13 et choix d'évolution remplaçant le palier (L152).
5. Profil : schéma v10 dans le code (`DataSchema.lua:134`) contre `docs/profil_joueur.md` qui dit 9 (L1374).
6. Donjons : 1 à 5 joueurs (L935) contre 3 imposés par le code (L1415).
7. Monstres : 104 espèces retenues (L903), 38 créatures (L921) dont le décompte du tableau est à vérifier.
8. Devises : L568 « les six » contre sept (L576, P7 L39).
9. Monétisation : `docs/monetisation_ethique.md` dit « aucune classe à vendre » ; le plan la change (L114 de QUESTIONS_REPONSES non lu ici ; PLAN L156 et L1259-1263) : livre rare à environ 1 999 Robux (L1259).
10. L1371 (esquive et armure sans effet) et L1362 (prologue impossible) : constats du plan, non vérifiés dans le code par cette fiche.

### Éléments de la fiche qui relèvent de la règle « secret »
Les lignes marquées « secret, voir ligne N » dans cette fiche ne sont pas recopiées. Ce sont : §3 entier (L166-250), la 7e devise (L576-582), les chapitres 3 à 8 (L370-497), le sort de Séverin et des marques (L509-517), la fin (L1513 et ce qui touche à l'histoire).

### Fin de la lecture
- PLAN_DIRECTEUR.md : lu en entier, L1 à L1514, en six tranches.
- Autres documents du lot : structure (titres) seulement, comme demandé.
- Non fait : lecture détaillée de REFONTE_CARTE, QUESTIONS_REPONSES, TRI_CODE, REPARTITION, TERRITOIRES. Aucune commande, aucune lecture du code (`src/`), aucun fichier interdit ouvert.

