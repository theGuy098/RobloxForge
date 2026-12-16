# Classes et livres (phase 5)

Source des chiffres : `simulations/params.json` (section `classes`) ; code : `src/shared/data/ClassData.lua`, `src/shared/logic/Classes.lua`, `src/shared/logic/Books.lua`, `src/server/services/ClassService.lua`. Le test `Consistency.spec` empêche toute divergence.

## Règles
- 63 classes : 30 communes, 20 rares, 10 épiques, 3 légendaires. Tirage de rareté 99 / 0,6 / 0,3 / 0,1 %, classe uniforme dans la rareté (tests : 2 millions de tirages, tolérance 0,05 point ; simulation de 10 millions dans `sim_classes.py`).
- Une classe est un **livre** : objet unique à identifiant (GUID généré par le serveur), état `free` ou `equipped`.
- Un joueur ne possède **qu'un exemplaire** par classe (refus `already_owned`, rien n'est débité).
- Une seule classe équipée ; changer libère l'ancien livre (aucun livre détruit). Délai de 10 minutes entre deux changements ; le premier choix est libre.
- Les classes **communes** s'achètent 300 Écus auprès du bibliothécaire de la ville (le serveur vérifie la distance). Les autres ne se vendent jamais : quêtes, coffres de donjon, boss.
- Un livre équipé ne peut ni se vendre ni s'échanger (`Books.take` le refuse) ; la revente arrive en phase 8.
- Quête de rareté (stub) : `DebugRollBook` (tirage 99/0,6/0,3/0,1 %) et `DebugGrantNonCommon` (60/30/10 %), Studio uniquement. Budget prévu en phase 9 : 1 quête par semaine pour 50 joueurs actifs, 1 % de chance de livre.
- Barème par rareté (nombres de compétences, bonus de stats) : voir `design_systemes.md` §4.2. Les compétences elles-mêmes arrivent en phase 6.
- Le bonus de stats de la classe s'ajoute en multiplicateur (par exemple +5 % de Force pour un Épéiste) dans `ProgressionService`.

## Profil v2
`classId`, `classChangedAt`, `books[bookId] = { classId, state }`. Validation : pas de doublon de classe, un livre équipé exactement quand une classe est active, classe connue.

## Catalogue (noms provisoires, question 29)

### Communes (30)

| Id | Nom | Domaine | Catégorie d'arme | Stats |
|---|---|---|---|---|
| epeiste | Épéiste | combat | epees | Force, Agilite |
| hacheur | Hacheur | combat | haches | Force, Endurance |
| lancier | Lancier | combat | lances | Force, Concentration |
| assassin | Assassin | combat | dagues | Agilite, Concentration |
| archer | Archer | combat | arcs | Agilite, Concentration |
| arbaletrier | Arbalétrier | combat | arbaletes | Concentration, Force |
| pyromancien | Pyromancien | combat | baton_feu | Intelligence, Esprit |
| cryomancien | Cryomancien | combat | baton_givre | Intelligence, Concentration |
| clerc | Clerc | combat | baton_lumiere | Esprit, Endurance |
| occultiste | Occultiste | combat | baton_damne | Intelligence, Esprit |
| massier | Massier | combat | masses | Force, Endurance |
| fleautier | Fléautier | combat | fleaux | Force, Agilite |
| rempart | Rempart | hybride | - | Endurance, Force |
| eclaireur | Éclaireur | hybride | - | Agilite, Concentration |
| lame_sorciere | Lame-sorcière | hybride | - | Force, Intelligence |
| barde_de_guerre | Barde de guerre | hybride | - | Esprit, Concentration |
| duelliste | Duelliste | hybride | - | Agilite, Force |
| chasseur_de_primes | Chasseur de primes | hybride | - | Concentration, Agilite |
| forgeron | Forgeron | metier | - | Force, Concentration |
| tailleur | Tailleur | metier | - | Agilite, Concentration |
| tanneur | Tanneur | metier | - | Endurance, Agilite |
| alchimiste | Alchimiste | metier | - | Intelligence, Concentration |
| soigneur | Soigneur | metier | - | Esprit, Intelligence |
| marchand | Marchand | metier | - | Esprit, Concentration |
| mineur | Mineur | metier | - | Force, Endurance |
| bucheron | Bûcheron | metier | - | Force, Endurance |
| pecheur | Pêcheur | metier | - | Agilite, Esprit |
| cuisinier | Cuisinier | metier | - | Esprit, Endurance |
| enchanteur | Enchanteur | metier | - | Intelligence, Esprit |
| eleveur | Éleveur | metier | - | Esprit, Endurance |

### Rares (20)

| Id | Nom | Domaine | Catégorie d'arme | Stats |
|---|---|---|---|---|
| maitre_d_armes | Maître d'armes | combat | - | Force, Agilite |
| garde_lige | Garde-lige | combat | - | Endurance, Force |
| veilleur_de_breche | Veilleur de brèche | combat | - | Endurance, Concentration |
| lame_de_la_couronne | Lame de la Couronne | combat | - | Force, Concentration |
| briseur_de_siege | Briseur de siège | combat | - | Force, Endurance |
| tireur_d_elite | Tireur d'élite | combat | - | Concentration, Agilite |
| danseur_de_lames | Danseur de lames | combat | - | Agilite, Force |
| piqueur_des_marches | Piqueur des Marches | combat | - | Agilite, Concentration |
| mage_d_archives | Mage d'archives | combat | - | Intelligence, Esprit |
| flamme_liee | Flamme liée | combat | - | Intelligence, Force |
| sentinelle_de_givre | Sentinelle de givre | combat | - | Intelligence, Endurance |
| oracle_d_aube | Oracle d'aube | combat | - | Esprit, Intelligence |
| pretre_guerrier | Prêtre-guerrier | combat | - | Esprit, Force |
| chasseur_d_ombres | Chasseur d'ombres | combat | - | Agilite, Intelligence |
| hache_des_cairns | Hache des Cairns | combat | - | Force, Endurance |
| fleau_des_ruines | Fléau des ruines | combat | - | Force, Agilite |
| arbaletrier_royal | Arbalétrier royal | combat | - | Concentration, Force |
| duelliste_de_la_cour | Duelliste de la Cour | combat | - | Agilite, Concentration |
| sceau_brise | Sceau brisé | combat | - | Esprit, Endurance |
| garde_des_archives | Garde des Archives | combat | - | Endurance, Esprit |

### Épiques (10)

| Id | Nom | Domaine | Catégorie d'arme | Stats |
|---|---|---|---|---|
| champion_de_la_couronne | Champion de la Couronne | combat | - | Force, Endurance, Agilite |
| archimage_des_eclats | Archimage des Éclats | combat | - | Intelligence, Esprit, Concentration |
| seigneur_des_lames | Seigneur des lames | combat | - | Force, Agilite, Concentration |
| colosse_des_marches | Colosse des Marches | combat | - | Endurance, Force, Esprit |
| ombre_des_archives | Ombre des Archives | combat | - | Agilite, Intelligence, Concentration |
| herault_de_l_aube | Héraut de l'Aube | combat | - | Esprit, Endurance, Intelligence |
| briseur_de_sceaux | Briseur de Sceaux | combat | - | Force, Intelligence, Concentration |
| veilleur_eternel | Veilleur éternel | combat | - | Endurance, Esprit, Concentration |
| tempete_d_acier | Tempête d'acier | combat | - | Agilite, Force, Endurance |
| prophete_des_cendres | Prophète des Cendres | combat | - | Intelligence, Esprit, Endurance |

### Légendaires (3)

| Id | Nom | Domaine | Catégorie d'arme | Stats |
|---|---|---|---|---|
| forgeur_des_sceaux | Forgeur des Sceaux | tout | - | Force, Intelligence, Concentration |
| tisseur_de_pactes | Tisseur de Pactes | tout | - | Esprit, Concentration, Agilite |
| porteur_de_vie | Porteur de Vie | tout | - | Esprit, Endurance, Intelligence |
