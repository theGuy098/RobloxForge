# Suggestions pour une version finale jouable, premium et qualitative

Priorités : **P0** = indispensable pour qu'un joueur extérieur puisse jouer, **P1** = fait la différence « premium », **P2** = polissage et durée de vie, **P3** = ambitions long terme.
Effort : S (< 1 jour), M (quelques jours), L (une à deux semaines), XL (plus). Tout est à valider dans Studio : rien n'a encore été joué en vrai.

## A. Publication, tests réels et fiabilité (P0)

1. **Première publication privée** (Creator Hub → expérience en « Privé » ou « Amis ») et test sur téléphone ; c'est la porte d'entrée de tout le reste. [S]
2. **Passe « ça démarre »** : lancer en Play, lire la sortie, corriger toute erreur/avertissement au démarrage (services, remotes, modules nouveaux : CaveService, PlateauService, ArmorModelService, NpcVoiceController). [M]
3. **Banc de test automatique en Studio** (le dossier `ServerStorage.Tests` existe déjà) : lancer la suite Lune dans Studio avant chaque publication. [M]
4. **Journal d'erreurs distant** (télémétrie : script d'erreur → stockage de 50 dernières erreurs par session, résumé quotidien). [M]
5. **Budget de performance par appareil** : cibles 60 fps PC, 30 fps mobile bas de gamme ; relever la mémoire, le nombre de Parts et d'instances par zone. [M]
6. **StreamingEnabled** réglé et vérifié (rayon, `StreamingIntegrityMode`) : le monde est très grand (≈ 100 000 studs), sans streaming le mobile plantera. [M]
7. **Test de charge multi-joueurs** (10, 30, 50 joueurs) : réseau (remotes), IA des monstres, génération du terrain. [M]
8. **Sauvegarde fiable** : version du schéma des données, migration, copie de secours avant écriture, verrou de session (empêcher deux serveurs d'écrire le même joueur), reprise après échec DataStore. [L]
9. **Anti-duplication d'objets** : transactions atomiques (UpdateAsync), journal d'échanges, vérification serveur de tout transfert d'inventaire/argent. [M]
10. **Validation serveur de toutes les actions** (déjà largement faite) : audit systématique de chaque RemoteEvent/Function (type, portée, cadence). [M]
11. **Anti-triche** : vitesse, téléportation, dégâts, cadence de compétences ; bannissements temporaires ; liste d'administrateurs sans nom codé en dur dans le client. [M]
12. **Mode « hors ligne/erreur »** : message clair si DataStore indisponible, jamais de perte silencieuse. [S]

## B. Mobile (P0 – votre cible de test)

13. **Contrôles tactiles dédiés** : joystick, boutons de compétences grands, zone de visée, double-tap pour esquive ; tailles ≥ 44 px, zones sûres (encoche, coins arrondis). [M]
14. **Interface adaptative** : barre basse compacte, inventaire en grille tactile, panneaux plein écran sur petit écran, texte lisible (≥ 14 pt). [M]
15. **Mode économie** : qualité graphique auto (ombres, distance de vue, densité de végétation du plateau, particules), option manuelle. [M]
16. **Plafonds mobiles** : forêt dense du plateau et rochers de falaise bornés en nombre de Parts ; réduire la portée de chargement sur mobile. [M]
17. **Sons** : coupure/atténuation à la mise en arrière-plan, réglages musique/effets/voix séparés. [S]
18. **Reprise après coupure réseau/appel** : reconnexion gracieuse, pas de perte de combat/état. [M]
19. **Batterie et chauffe** : plafonner les fps à 30 en option, éviter les boucles Heartbeat inutiles (animations des PNJ, légers). [M]
20. **Tutoriel tactile** spécifique (gestes, visée, menus). [M]

## C. Première heure de jeu (onboarding, rétention) (P0/P1)

21. **Création de personnage** soignée (apparence, classe, nom) avec aperçu 3D. [L]
22. **Tutoriel guidé** (déplacement, M1, compétences, récolte, première forge, première quête) en 10–15 minutes avec récompenses. [L]
23. **Quête principale de départ** liée à Aureval et au plateau central ; objectifs clairs, marqueurs sur la carte. [L]
24. **Aides contextuelles** (bulles d'aide à la première occurrence de chaque système : forge, marché, destin, coffres). [M]
25. **Journal de quêtes** consolidé avec suivi à l'écran, quêtes quotidiennes/hebdomadaires. [M]
26. **Récompenses de connexion** (série quotidienne douce, pas de punition). [S]
27. **Mode « essai » des classes** (mannequin d'entraînement avec dégâts affichés). [M]
28. **Écran de chargement** avec astuces, progression du chargement des assets. [S]

## D. Combat et animations (P1)

29. **Passe d'équilibrage** : TTK (temps pour tuer) par niveau, tableur de dégâts/vie/défense, simulation automatique (Lune) des 300 monstres et des 12 boss. [L]
30. **Animations réelles** : les poses de monstres/armures sont procédurales ; enregistrer ou importer des animations de qualité pour M1, esquive, mort, apparition, boss. [XL]
31. **Retours de frappe (« game feel »)** : hit-stop, tremblement de caméra léger, flashs, sons d'impact par matériau, nombres de dégâts lisibles. [M]
32. **Télégraphie des attaques de boss** : zones au sol (déjà en place) + sons d'alerte + fenêtre d'esquive équitable ; tests de lisibilité sur mobile. [M]
33. **Verrouillage de cible** (lock-on) et assistance de visée mobile. [M]
34. **Statuts** (brûlure, gel, poison, saignement, étourdissement) : icônes, durées, immunités de boss, résistances d'armure. [M]
35. **Combo/cancel/endurance** : lisibilité de la barre d'énergie, coût des compétences. [M]
36. **Mort et respawn** : pénalité douce (durabilité, pas de perte de butin), points de réapparition, « tombe » récupérable. [M]
37. **Mode spectateur/mort** : regarder un allié, relancer rapidement. [S]
38. **Boss multi-phases** avec dialogues, enrages, adds, mécaniques de groupe ; mise à l'échelle selon le nombre de joueurs. [L]
39. **Mini-boss et événements** dans les grottes du plateau (chambre centrale déjà prévue). [M]
40. **Combat à distance/magie** : trajectoires, projectiles pooling, obstacles. [M]

## E. Monde, carte et exploration (P1)

41. **Valider visuellement le plateau en Studio** : falaise (pente 0,4 : peut paraître une rampe, envisager des parois verticales via des meshes de roche), rampes, grottes carvées (alignement des entrées avec la falaise réelle). [M]
42. **Parois de falaise en meshes/Parts de roche** par-dessus le terrain voxel pour un vrai relief vertical (le champ de hauteurs ne peut pas). [L]
43. **Éclairage des grottes** (ambiance, brume, cristaux, sons d'écho) et **occlusion** pour éviter de rendre tout le plateau dessous. [M]
44. **Carte du monde** complète (zones découvertes, points d'intérêt, voyage rapide), minimap fiable (la version Studio « Minimap » est à reprendre dans le dépôt, voir `docs/sync_studio.md`). [M]
45. **Cycle jour/nuit et météo** par région (neige au Col Noir, brume de la Brume Noire, tempêtes de sable, cendres), impact sur la jouabilité. [L]
46. **Faune et oiseaux animés** (déjà généré en données) : intégrer visuellement, comportements, chasses. [M]
47. **Points d'intérêt** : ruines, camps de monstres, tours, trésors cachés, énigmes, donjons. [L]
48. **Voyage** : montures (chevaux, créatures), bateaux/ponts, téléporteurs, passeurs (existants) avec coût. [L]
49. **Verticalité** : grimpe, planeur, câbles dans les falaises. [M]
50. **Zones de danger et niveaux recommandés** lisibles (couleur, nom, avertissements). [S]
51. **Optimisation du terrain** : génération par chunks asynchrone, cache, réduction de résolution lointaine (voxel de 4 studs partout est coûteux). [L]

## F. Villes, PNJ, histoire (P1)

52. **Voix des PNJ** : envoyer les 219 répliques restantes (quota Roblox réinitialisé le 18/12/2026 16:16 UTC), puis ajouter 3 à 10 répliques par rôle et des phrases d'ambiance de villageois (marché, fêtes, pluie). [M]
53. **Voix de personnages clés** (quêtes principales) avec jeu d'acteur plus long et sous-titres. [L]
54. **Dialogues à embranchements** avec conséquences (réputation de ville, accès à des boutiques). [L]
55. **Réputation par faction/ville** : remises, quêtes exclusives, tenues. [M]
56. **Cycles de vie des PNJ** (dormir la nuit, marché le jour, patrouilles de gardes) : déjà un début (marche/idle), étendre. [M]
57. **Histoire du monde** (bible existante) : ouvrir l'intrigue principale en 5–6 chapitres jouables, un par région. [XL]
58. **Journal de lore** (livres trouvables, objets à histoire, bestiaire illustré). [M]
59. **Cinématiques légères** (caméra scriptée) pour les boss et les entrées de ville. [M]
60. **Localisation** FR/EN complète (les voix sont en anglais, le texte en français : choisir une langue de référence ou proposer les deux avec sous-titres). [L]

## G. Artisanat, économie, systèmes MMO (P1)

61. **Équilibrer l'économie** (1306 matériaux, 502 recettes, prix, puits d'argent : réparations, taxes, enchères). Simulation de l'économie sur 30 jours de jeu. [L]
62. **Marché joueur / hôtel des ventes** (le marché PNJ existe) avec taxes, historique de prix, limites anti-abus. [L]
63. **Échanges entre joueurs** sécurisés (double confirmation, journal). [M]
64. **Durabilité et réparation** des équipements, coût, forgerons. [M]
65. **Maîtrise de forge** (qualité aléatoire pondérée, étoiles, enchantements, gemmes, runes). [L]
66. **Armures à compétences uniques** (en attente dans les tâches) : logique, animations, effets, sons ; équilibrage par classe. [L]
67. **Métiers de récolte** (mine, bûcheronnage, herboristerie, pêche, chasse) : arbres de compétence, outils, rendements, rareté. [L]
68. **Cuisine/alchimie** : consommables, buffs, cooldowns, durée. [M]
69. **Maison/atelier personnel** (instance privée, décoration, coffres, mannequins d'armure). [XL]
70. **Guildes** : création, hall, coffre commun, quêtes de guilde, chat. [XL]
71. **Groupes (parties)** : invitation, partage de butin, XP partagée, marqueurs. [L]
72. **Chat** : filtres Roblox, canaux (local, groupe, guilde), émotes, signalement. [M]
73. **Butin** : tables de drops, rareté lisible (bordures déjà faites), butin de boss partagé, garantie de pitié, coffres 4 raretés (en cours). [M]
74. **Panneau du destin** (spécialisation par équipement et activité) : finir et équilibrer. [L]

## H. Contenu à haut niveau (P2)

75. **Donjons instanciés** (3–5 joueurs) avec salles, énigmes, boss, coffres, difficulté (normal/héroïque). [XL]
76. **Boss mondiaux** à horaires, avec annonce globale et classement. [L]
77. **Raids/événements saisonniers** (fêtes d'Aureval, invasions). [L]
78. **Système de défis** (hauts faits/succès) avec titres, cosmétiques. [M]
79. **Classements** (récolte, kills de boss, artisanat) avec DataStore ordonné et rafraîchissement raisonnable. [M]
80. **Mode PvP optionnel** (duels, arènes) isolé du PvE, équilibrage séparé. [XL]
81. **Mode endgame** (reliques, paliers de progression, « new game plus »). [L]

## I. Interface et direction artistique (P1)

82. **Cohérence visuelle de l'UI** (palette, polices, icônes, animations de transition) avec une bible UI. [M]
83. **Icônes d'objets** uniques (le système ItemIcon existe) : 1306 matériaux + équipements : générer/curater des icônes de qualité. [XL]
84. **Infobulles riches** (comparaison d'équipement avec l'objet porté, statistiques colorées, ensemble). [M]
85. **Accessibilité** : daltonisme, taille de texte, réduction de mouvement, sous-titres, remappage des touches. [M]
86. **Tableau de bord du personnage** (statistiques, résistances, ensembles). [M]
87. **Modèle 3D des armures** : valider les 108 pièces en jeu (échelle, noms de MeshParts après import, alignement os par os), retouches de matériaux. [L]
88. **Monstres 3D** : valider en jeu (échelle, rigs, silhouette), brancher les GLB de zone (déjà envoyés) via un chargeur comme celui des armures, découper `quadrupedes.glb` par espèce (60 Mo trop gros). [XL]
89. **Qualité des modèles** : le rendu est « indé soigné » ; viser un second passage artistique humain ou un modeleur (mains, visages, quadrupèdes), textures peintes plutôt que couleurs unies. [XL]
90. **Effets visuels** cohérents (VFX d'armes déjà faits) : budget particules, qualité basse/haute. [M]
91. **Direction audio** : musique par région (boucles, transitions), ambiances (vent, grottes, ville), bruits de pas par matériau, mixage. [L]
92. **Doublage des boss/annonces** (ElevenLabs, voix de narrateur). [M]

## J. Monétisation éthique et conformité (P1)

93. **Principe** : jamais de pay-to-win pur ; vendre confort et cosmétique.
94. **Game passes** : emplacements d'inventaire supplémentaires, onglet de boutique, bannière de guilde. [M]
95. **Cosmétiques** : teintures d'armure, auras, tenues, montures, effets de pas. [L]
96. **Passe de saison** (progression gratuite + premium) : récompenses cosmétiques, quêtes de saison. [L]
97. **Transparence des probabilités** si des coffres payants existent (obligatoire sur Roblox) ; privilégier la vente directe. [S]
98. **Conformité Roblox** : classification d'âge, politique sur l'argent réel, contenu des voix (déjà anodin), signalement, chat modéré, descriptions d'expérience conformes. [M]
99. **Mentions légales** (crédits des voix générées par IA, licences). [S]
100. **Boutique premium dans le jeu** (Robux) : prix, anti-erreur d'achat, reçu de traitement (ProcessReceipt) idempotent. [M]

## K. Opérations (live-ops) et croissance (P2)

101. **Mises à jour sans coupure** (publication par étapes, versions, notes de patch dans le jeu). [M]
102. **Événements limités** (calendrier). [M]
103. **Télémétrie de rétention** : niveau atteint, abandons, temps passé par zone, goulots de quête. [M]
104. **Pages de présentation** : icône, miniatures, vidéo, description, serveurs privés. [M]
105. **Communauté** : Discord, formulaire de retours, boîte à idées dans le jeu. [S]
106. **Outils d'administration** : commandes de modération, téléportation admin sécurisée par UserId (pas par nom codé en dur), journal des actions. [M]
107. **Sauvegardes d'infrastructure** : export régulier de la place, Git (déjà), versions Roblox. [S]
108. **Documentation interne à jour** (journal, bible, glossaire). [S]

## L. Qualité de code et outillage (P2)

109. **Lint/format en CI** (stylua, selene, luau-lsp, tests Lune) à chaque poussée. [M]
110. **Type-check strict** sur tout `src/` (corriger les erreurs existantes de `monstres/poses/Quadrupede.lua`). [M]
111. **Réduire les gros fichiers** (NpcData ~500 lignes, NpcVoices généré, SfxData…) par modules ; garder les générateurs. [M]
112. **Tests d'intégration en Studio** (simulation d'un joueur qui joue 10 minutes). [L]
113. **Profil de mémoire/instances** par zone (Script Profiler, MicroProfiler). [M]
114. **Chargement d'assets** : préchargement (ContentProvider) des sons/modèles critiques, repli propre si un asset est modéré/indisponible. [M]
115. **Gestion des assets envoyés** : table d'identifiants versionnée, script de vérification (assets modérés, introuvables). [M]
116. **Dépôt allégé** : `art/export/rigs/quadrupedes.glb` (57 Mo) dépasse la recommandation GitHub ; passer à Git LFS ou découper. [S]

## M. Ordre de réalisation conseillé

1. Publier en privé, tester sur téléphone, corriger les erreurs de démarrage et la performance (A, B).
2. Boucle de jeu centrale solide : tutoriel, premiers combats, forge, quête principale (C, D, G).
3. Monde : valider le plateau, la carte, le cycle jour/nuit (E).
4. Contenu et social : guildes, groupes, donjons, marché (G, H).
5. Finition premium : UI, audio, voix, modèles 3D, animations (F, I).
6. Monétisation éthique et live-ops (J, K).

## N. Ce que seul toi peux faire

- Créer/gérer l'expérience Roblox, publier, inviter des testeurs, jouer sur téléphone et me remonter les erreurs de la sortie.
- Décider de la direction artistique finale, de la monétisation et des langues.
- Importer/valider dans Studio ce qui ne peut pas l'être en ligne de commande (rendu réel, sensations, performance réelle).
