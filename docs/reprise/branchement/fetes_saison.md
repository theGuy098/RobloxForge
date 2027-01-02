# Fêtes de saison (drapeau `fetesSaison`, éteint)

Éteint : `FetesService.start` ne fait rien, aucun champ écrit, ni décor, ni tenue, ni bonus. Lignes du pilote : faites
(`Carnet` est déjà déclaré ; `FetesAction` est dedans). **Rien de plus à brancher pour cette deuxième passe.**

Fichiers : `logic/{Fetes,FetesVie}`, `data/{FetesData,FetesVieData}`, `services/{FetesService,FetesPlace}`,
`ui/pages/FetesPage`, `ui/FeteBulles` ; lignes sous drapeau dans `ProgressionService`, `LootService`, `ShopService`,
`RepasService`.

## Ce que fait une fête
- Activités (chasse, récolte, repas) : 60 écus chacune, 150 pour tout finir, une fois par an, plus la tenue offerte.
- Décor sur le repère de la halle de chaque ville (`ServicesVilleData` : coffre), posé seulement si un joueur est à
  moins de 700 studs, retiré au-delà de 900 ou à la fin ; 10 objets au plus, sans collision. Modèles du dépôt
  (`ReplicatedStorage.CarteVisuals`) ; absents, des blocs de même taille. Particules légères, lanternes et braseros.
- Habitants : une bulle locale toutes les 14 s près d'une place décorée.
- Marchand sur la place : écharpes, capes, chapeaux, lanternes (120 ou 180 écus), apparence seulement, sans Robux ni
  hasard. Achat à l'étal pendant la fête ; porter et retirer depuis la page, à tout moment.
- Moment commun de 10 minutes, deux fois par jour (40 écus, une fois par jour) : banquet (moisson), feu (cendres,
  solstice), course à cinq balises (brumes), chasse en groupe (gobelins : but 8, +4 par chasseur de plus ; grande
  chasse). Tous marchent seul. Heures UTC dans `FetesVieData`, montrées à l'heure du joueur.

## `SeasonEventData` : ce qui tient
- XP : ajoutée à l'XP des monstres. Butin : chance de matière générique augmentée. Prix : remise chez les marchands
  PNJ (qui ne rachètent rien, donc pas de revente) et à l'étal de fête. Plafond commun de 40 %.
- Les six cosmétiques : faits, en pièces simples soudées au personnage. Les décors : remplacés par `FetesVieData`.
- Pas faits : les « quêtes » nommées (moisson_gerbes...), remplacées par les activités ; butin d'équipement et des
  coffres non augmenté ; aucun son de fête.

## À savoir
Deux fêtes se chevauchent (moisson et marché des brumes, 30 août au 5 septembre) : le décor est celui de la première,
les moments des deux se tiennent sur la place. Tous les chiffres sont inventés.

## À regarder dans Studio (rien vu)
Places : le repère est celui de la halle, le décor peut toucher un bâtiment (une pièce dont le sol s'écarte de plus de
8 studs est sautée). Tailles des modèles, marchand (silhouette de deux blocs), tenues sur R15, bulles, balises.

## Tests
`lune run tools/lune/run_tests Fetes` et `Decouvertes` (services compris) ; page :
`lune run tools/interface/controler_carnet tout tout`.
