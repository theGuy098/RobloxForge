# Glossaire

Termes du jeu et de la méthode. Les noms propres du monde sont originaux (aucun nom d'Overgeared). Mis à jour à chaque phase.

## Monde et serveurs
- **Continent** : grande masse de terre jouable. Le continent principal fait 90 à 150 km de rayon (à valider en phase 1). Un nouveau continent se débloque tous les deux avancements.
- **Serveur** : instance Roblox hébergeant un continent pour une catégorie de joueurs, de taille moyenne (hors événements).
- **Catégorie de joueurs** : groupe de joueurs de puissance comparable, qui partagent un serveur (à la Blox Fruits).
- **Indice de puissance** : valeur cachée par joueur (niveau, équipement, quêtes passées). Évolue selon la réussite de quêtes ou combats difficiles. Sert à l'affectation automatique aux serveurs.
- **Transfert** : passage d'un continent à un autre, par bateau ou navire.
- **Marché inter-serveurs** : marché entre joueurs partagé par tous les serveurs.
- **Monde ouvert / protection débutant** : PvP actif partout, avec protections pour les nouveaux joueurs.

## Progression
- **Niveau** : sans maximum. Courbe douce : ~10 min par niveau au début, ~4 h autour du niveau 300.
- **Point de stat** : 3 par niveau. Stats : Force, Agilité, Intelligence, Endurance, Esprit, Concentration. Plafond de 60 % des points dans une même stat. Chaque stat a des effets selon l'activité et l'affinité de la classe.
- **Gain relatif constant** : un point apporte un gain proportionnel au niveau, donc comparable en relatif à bas et haut niveau.
- **Réattribution** : redistribution payante des points.
- **Avancement** : palier aux niveaux 100, 200, 300, 400… avec buffs de +15 à +30 % sur certaines stats.

## Classes
- **Classe** : colonne vertébrale de la progression. 63 au total : 30 communes, 20 rares, 10 épiques, 3 légendaires.
- **Commune / rare / épique / légendaire** : raretés de classe. Possession visée 99 % / 0,6 % / 0,3 % / 0,1 %.
- **Classe de combat** : toutes les rares et épiques. Les légendaires ajoutent des compétences hors combat (commerce, fabrication, soin, affinité PNJ).
- **Livre de classe** : objet physique unique (identifiant) qui permet d'équiper la classe visée. Revendable sur le marché. Les communes sont achetables sans limite chez les PNJ.
- **Changement de classe** : obtenir le livre de la classe visée puis l'utiliser.
- **Cumul de classes** : reporté, exceptionnel et très encadré.
- **Quête de rareté** : quête rare, épique ou légendaire. Déclenchement par lieu, moment, aléa fort ou combat. Donne surtout du loot, de l'argent ou de l'XP.
- **Anti-farm** : au plus une quête rare générée par semaine pour 50 joueurs actifs.

## Équipement et forge
- **Objet** : possède identifiant unique, niveau, nom, rareté.
- **Catégorie d'arme** : 12 catégories (épées, haches, lances, dagues, arcs, arbalètes, bâtons de feu, de givre, de lumière, damnés, masses, fléaux), 26 armes chacune (annexe A).
- **Capacité commune / ultime / passif** : par arme, 2 capacités communes à la catégorie, 1 ultime propre, 1 passif propre. Auto-attaques communes à la catégorie.
- **Armure** : 3 matières (tissu, cuir, plaque) × 3 emplacements (casque, plastron, bottes) × 12 pièces, chacune avec capacité et passif propres (annexe B).
- **Pas de tiers** : aucune arme ou pièce n'est meilleure par défaut ; seuls niveau et rareté distinguent.
- **Rareté d'objet** : 99 % / 0,8 % / 0,19 % / 0,01 % par défaut, modulée par le niveau de forge et la classe du fabricant.
- **Niveau de forge** : niveau du fabricant. Monte avec les objets réussis, rares, les quêtes et la classe.
- **Niveau d'objet** : dépend des matériaux et du niveau de forge.
- **Échec de forge** : perte d'un pourcentage des matériaux, ou objet à -40 % de stats.
- **Matériau** : composant de fabrication.

## Monde ouvert : zones et monstres
- **Zone de farm** : grande aire (2 à 5 km) de monstres propres à une région. Le niveau recommandé n'est pas écrit, il se lit dans le niveau des monstres.
- **Chargement autour du joueur (streaming)** : seule une zone autour du joueur est chargée ; le reste se charge pendant qu'il se déplace.
- **Boss de zone / de donjon / de monde** : seuls monstres à lâcher du loot (objets).
- **Quête de combat** : par défaut « tue N monstres » ; récompense en argent et XP.
- **Relais de caravane** : voyage rapide proposé entre villes visitées (à valider).

## VIP et monétisation
- **VIP** : abonnement mensuel qui réduit les taxes de marché à 6 % (vente) et 1 % (annonce) ; aucun avantage de puissance.
- **Affinité de classe** : coefficient (0,4 à 1,0) qui module l'effet d'une stat dans une activité.
- **Activité** : combat, forge, artisanat, alchimie, soin, récolte, commerce.

## Monnaie
- **Écu** : monnaie du jeu (nom proposé).
- **Revenu horaire de farm H(n)** : étalon économique ; tous les prix s'expriment en heures de farm.

## Économie et social
- **Taxe de transaction** : prélevée sur les ventes du marché.
- **Annonce** : offre en vente avec durée limitée.
- **Historique des prix / estimation de valeur** : basée sur rareté, niveau et échanges passés.
- **Guilde** : groupe de joueurs (détails à définir).
- **Contenu prioritaire** : donjons, boss de monde, événements mondiaux, exploration.

## Technique
- **Serveur autoritaire** : toute logique de gain est calculée côté serveur ; le client envoie des intentions.
- **Session verrouillée** : un seul serveur écrit les données d'un joueur à la fois (ProfileStore).
- **Remote** : canal client-serveur, déclaré et validé.
- **Simulation Monte Carlo** : tirage de millions d'essais pour valider un taux.
- **MVP** : progression et classes en premier.
- **Maîtrise de catégorie** : niveau (1 à 100) partagé par toutes les armes d'une catégorie ; débloque ses 6 capacités communes.
- **Spécialisation d'arme** : niveau (1 à 100) propre à une arme ; débloque son passif (30) et son ultime (60) et ses bonus.
- **Spécialisation de craft** : niveau (1 à 100) par type d'objet fabriqué ; améliore la qualité de forge.
- **Prototype gris (phase G)** : zone de test faite de cubes, qui sert de terrain de démonstration à chaque phase.
- **Phase A** : production artistique (modèles, monde, effets, animations).
