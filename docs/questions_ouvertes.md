# Questions ouvertes

| # | Question | Proposition | Statut |
|---|---|---|---|
| 1 | Forge GUI : outil SFX/VFX introuvable sous ce nom. Quel outil est visé ? | Rester sur VFX Editor + Effect Designer Suite (gratuits) | en attente |
| 2 | Effect Designer Suite : pas de source automatisable. | Installation manuelle depuis le Creator Store | en attente |
| 3 | Serveur MCP Studio incompatible (protocole 2026-07-28). | Mettre à jour Studio / client, sinon travailler via Rojo seul | en attente |
| 4 | Dépôt de travail : `Documents\RobloxForge` convient-il ? | Conserver, `git init` en phase 0 | en attente |
| 5 | Échelle du continent principal. | **Tranchée par le créateur** : carte immense (50 à 90 km), chargée autour du joueur ; retenu 60 km. Reste un prototype de précision des coordonnées en phase 10. | tranchée |
| 8 | Relais de caravane (voyage rapide entre villes) et montures ×4 pour limiter 3 h 45 de marche. | **Tranchée le 23/12** : pas de téléportation libre. Monture gratuite mais risquée, ou passeur payé selon le poids porté (réponse 47). | tranchée |
| 9 | Monstres normaux : XP et un peu d'argent, sans loot d'objets (loot = boss, coffres, marchés). | **Remplacée le 23/12** : les monstres ordinaires laissent parfois de l'équipement, moins bon que celui des forgerons (réponse 69). | tranchée |
| 6 | Noms propres du monde (Orrevane, Valdrenne, Éclats, Cercles, Sceaux, factions, villes). | **Tranchée le 23/12** : Orrevane est le nom officiel (réponse 9). Les noms nouveaux sont la proposition P6 du plan directeur. | tranchée sauf P6 |
| 10 | Système de combat : rig R6 ou R15 (document `docs/animations/systeme_animations_combat.md`, §4). | R15, déjà utilisé en jeu. **Appliqué le 13/12** sur ta demande d'enchaîner sans t'attendre ; à confirmer. | appliqué, à confirmer |
| 11 | Intensité des VFX : niveau anime des références ou version atténuée (style semi-réaliste). | **Appliquée atténuée le 13/12** ; à juger en jouant. | appliqué, à confirmer |
| 12 | Réglage fin des timings des combos (§16) après test en jeu. | Valeurs du document appliquées (données dans `shared/data/combat`) ; dis-moi ce qui te paraît lent ou rapide. | à tester |
| 13 | Insérer une phase « Combat, animations et VFX » dans le plan (après la phase 6). | Accepter (document §11). | en attente |
| 14 | Effets de gameplay des finishers (ralentissement, projection, brûlure). | Chiffres dans le module d'équilibrage, à définir. | en attente |
| 15 | Publication des animations : lots manuels ou Open Cloud. | **Plus nécessaire à ce jour** : les animations sont jouées par le code (aucun asset à publier). | à confirmer |
| 7 | Découpage des 5 continents (déblocage aux niveaux 200/400/600/800). | Conserver ; fiches détaillées en phase 10. | en attente |
| 10 | Temps de progression (61 h niveau 100, 240 h niveau 200, 561 h niveau 300). | **Tranchée** : conservé, plateau de 4 h par niveau au-delà de 300. | tranchée |
| 11 | Builds extrêmes. | **Tranchée** : plafond de 60 % des points par stat (×3,91 au niveau 300). | tranchée |
| 12 | Stats supplémentaires et effets selon classe et activité. | **Tranchée** : 6 stats (ajout de Concentration), effets par activité et affinité de classe (design_systemes §2). Cases et plafonds à calibrer en phases 4 et 7. | tranchée |
| 13 | Livres de classe : libre / équipé, un exemplaire par classe et par joueur, cooldown 10 min. | **Validé** par le créateur. | tranchée |
| 14 | Composition des 30 communes : 12 combat, 6 hybrides, 12 métiers. | **Validé** ; noms en phase 5. | tranchée |
| 15 | Barème de puissance des classes par rareté. | **Validé** (design_systemes §4.2). | tranchée |
| 16 | Taxes de marché. | **Tranchée** : vente 12 %, annonce 2,5 % ; VIP : 6 % et 1 %. Durée 48 h. Réattribution 2 h de farm. | tranchée |
| 17 | Échec de forge : choix entre objet à -40 % de stats ou perte de 40 % des matériaux. | **Validé**. | tranchée |
| 18 | Taux de classe uniforme dans chaque rareté. | **Validé**. | tranchée |
| 19 | PvP, guildes : toujours non décidés. | **Tranchée le 23/12** : zones, crime, prison, guerres de guildes (réponses 77 à 86, plan directeur §14 et §17). | tranchée |
| 20 | Au-delà du niveau 300, l'avantage d'un build spécialisé continue de croître (×9,69 au niveau 500). | Atténuer c ou rendre le plafond dégressif, à tester en phase 4. | en attente |
| 21 | VIP mensuel : Roblox facture un abonnement via « Subscriptions » (un Game Pass est un achat unique). | Utiliser un abonnement Roblox ; prix à fixer en phase 12. | en attente |
| 22 | Maîtrise de catégorie et spécialisation d'arme (1 à 100) : courbes 40 h / 60 h, puissance x1,8 au maximum. | Proposé et simulé ; à valider. | en attente |
| 23 | Niveaux au-delà de 100 (« éveil » jusqu'à 120, comme un palier d'élite) ? | À décider avant la phase 6. | en attente |
| 24 | Maîtrise des armures : même principe que pour les armes ? | Proposition : oui, par famille et par pièce. | en attente |
| 25 | Génération 3D : Studio MCP officiel. | **Résolue le 2026-12-09** : connecté après mise à jour ; 40 outils disponibles (génération de mesh, texture, scène, animation, capture d'écran…). | tranchée |
| 26 | Droits et coût des outils de génération IA de Studio (generate_mesh, etc.). | À vérifier dans les conditions Roblox avant usage en production. | en attente |
| 27 | Compétences actives et passives des 63 classes : seuls leurs nombres sont fixés (phase 5). Le contenu (noms, effets) se définit en phase 6. | À valider avec les capacités d'arme de la section 7b. | en attente |
| 28 | Prix des livres rares, épiques et légendaires à la revente (phase 8) : aucun prix plancher. | À trancher avec le marché. | en attente |
| 29 | Les 30 classes communes et les 33 non communes portent des noms provisoires (originaux, sans nom Overgeared). | Relire la liste dans docs/classes.md. | en attente |
| 30 | Style visuel de la zone de départ : jour ensoleillé (références 2 et 3) ou sombre (référence 1) ? | Proposition : selon la région (plaines claires, cendres sombres). | en attente |
| 31 | Points de départ : 10 par stat offerts (60 au total), plafond de 60 % calculé avec eux. | **Validé par le joueur** (2026-12-09) ; avantage x4,29 au niveau 300. | tranchée |
| 32 | Effets des classes de commerce : taux de réduction de taxe, capacité de stockage de transport (par ville / par continent). | À chiffrer en phase 8 avec une simulation d'économie. | en attente |
| 33 | Animations jouées par le code (`AnimPlayer` écrit les articulations) au lieu d'assets `Animation` publiés : le test « chaque animation a un `assetId` » (§14) ne s'applique pas. | Garder ce fonctionnement (rien à publier, retouche immédiate, miroir automatique). | à confirmer |
| 34 | Corde d'arc, chaîne et boule du fléau, levier d'arbalète ne bougent pas (§16.1, règle 9) : ces pièces sont fusionnées dans les meshes importés. | Les séparer dans Blender puis réimporter les modèles : envoi d'assets sur ton compte, il me faut ton accord. | en attente |
| 35 | Les effets utilisent les particules intégrées au moteur et des pièces générées par code. Textures peintes dédiées et sons dédiés non produits (§12.2). | Textures générées puis importées avec ton accord ; sons à choisir. | en attente |
| 36 | Le document parle de 312 armes, le catalogue en compte 324 (312 variantes et 12 armes de départ). | Les 324 ont un profil et un ultime. | à confirmer |
| 37 | Les deux vidéos de référence n'ont pas été reçues (`docs/animations/references.md`). | Les déposer dans `docs/animations/videos/` pour la comparaison image par image. | en attente |
| 38 | Studio signale des assets refusés par la modération (77028082408668, 100068524130453, 98888451078555, 72043579554008, 115946010400108, 97853102957862, et d'autres). Aucune instance de la place ne les référence (contrôle en Play). | Les chercher dans le Creator Dashboard ; probablement des assets d'avatar ou de plugin. | à vérifier |
| 39 | Disposition tactile des boutons de combat non vérifiée : le mode Play en simulation d'appareil est resté bloqué. | Tester sur ton téléphone, ou relancer Studio puis le simulateur. | à tester |
| 40 | AnimationController plutôt que Humanoid pour les monstres (section 5.3) ? | Aucun des deux n'est nécessaire aujourd'hui : les monstres sont des Parts ancrés, habillés côté client, sans Humanoid, et leur animation passe par le code (comme la question 33). Si l'on passe à des modèles articulés (Motor6D et Bone), un AnimationController avec un Animator suffit, sans Humanoid. Décision après la reprise du premier morphotype. | en attente |
| 41 | Seuil de niveau exact des attaques personnalisées (section 10) ? | 100. Premier palier de progression (61 h, question 10), et première zone au-delà : les Fosses du Col vont de 80 à 109. Le seuil s'applique au niveau du monstre, pas à la zone. 30 espèces sur 54 sont concernées (détail dans docs/monstres/attaques_personnalisees.md). Lien avec la question 23 (éveil). | en attente |
| 42 | Résistance aux contrôles des boss et des élites (section 7.4) ? | Boss : la durée d'un contrôle est divisée par 2 à chaque contrôle reçu moins de 8 s après le précédent ; après le troisième contrôle enchaîné, immunité jusqu'à 8 s sans contrôle. Élites : même règle, à confirmer. | en attente |
| 43 | Effets de contrôle exacts et leurs valeurs (section 7.4) ? | Étourdissement : aucune attaque, 1,0 s. Gel : aucune attaque, animations figées, 1,5 s. Ralentissement : cadence et animation ×0,6, 2,0 s. Brûlure : dégâts chaque seconde ; interrompt une préparation au plus une fois par seconde, 3,0 s. Durées de départ, à régler dans le module d'équilibrage. | en attente |
| 44 | Morphotypes supplémentaires si l'inventaire en révèle (section 2.2) ? | Aucun nécessaire : les 54 espèces du Bestiaire entrent dans les morphotypes existants. Cas limites : tortue de fange (quadrupède à carapace), cloporte de minerai (crustacé), scolopendre (serpentiforme à pattes), tique des neiges (octopode). À confirmer par l'inventaire. | en attente |
| 45 | Monstres à remodéliser parce qu'ils n'ont pas de membres utilisables (section 5.3) ? | Aucun sans membres. En revanche, les maillages groupés par couleur doivent être découpés par articulation puis réimportés. Cela demande un envoi d'assets sur ton compte, à autoriser. À confirmer par l'inventaire (section 2). | en attente |
| 46 | Refonte de la carte (doc 05, section 2) : échelle et découpage du continent (option A lieux séparés, B échelle réduite, C mixte). | **Tranchée le 23/12** : carte dessinée de 60 km de large, dans un seul lieu. `docs/carte/rapport_echelle.md` se trompait d'unité (±32 000 cases de 4 studs). Voir `plan_directeur/REFONTE_CARTE.md`. | tranchée |
| 47 | Nature du repère géant central de la refonte (arbre colossal, tour ancienne, autre). | **Tranchée le 23/12** : la Fêlure, une fissure d'or dans le ciel (réponse 48). L'arbre colossal est gardé pour un autre continent. | tranchée |
| 48 | Plage de niveaux exacte du continent principal (doc 05 propose 1 à 200). | Niveaux 1 à 200 appliqués par région dans `plan_directeur/REFONTE_CARTE.md` §6. | appliqué, à confirmer |
| 49 | Multiplicateur de puissance des slimes de biome par rapport aux autres monstres de la zone. | À chiffrer avec le module d'équilibrage ; départ proposé : 0,35. | en attente |
| 50 | Noms définitifs des régions de la refonte (provisoires dans le doc 05). | **Appliqué le 23/12** : dix régions nommées, table de passage des anciennes aux nouvelles dans `plan_directeur/REFONTE_CARTE.md` §9.3. | appliqué, à confirmer |
| 51 | Propositions P1 à P34 du plan directeur. | Appliquées par défaut ; liste dans `plan_directeur/PLAN_DIRECTEUR.md` §0.2. | en attente |
