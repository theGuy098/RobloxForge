--!strict
-- Noms anglais des familles générées (matières, plats, potions) : morceaux réguliers (matière, forme, provenance)
-- tirés de tools/gen/gen_materials.py et gen_recipes.py. Clé : le mot français en minuscules.

local mots: { [string]: string } = {}
local function ajouter(liste: string)
	for francais, anglais in string.gmatch(liste, "%s*([^=|]+)=([^|]+)|") do
		mots[francais :: string] = (string.gsub(anglais :: string, "%s+$", ""))
	end
end

-- Arbres, métaux, pierres, gemmes.
ajouter(
	[[chêne=Oak|frêne=Ash|bouleau=Birch|épicéa=Spruce|saule=Willow|orme=Elm|hêtre=Beech|if=Yew|cèdre=Cedar|
noyer=Walnut|érable=Maple|pin=Pine|peuplier=Poplar|tilleul=Linden|mélèze=Larch|charme=Hornbeam|]]
)
ajouter(
	[[fer=Iron|cuivre=Copper|étain=Tin|zinc=Zinc|plomb=Lead|bronze=Bronze|argent=Silver|nickel=Nickel|
cobalt=Cobalt|or=Gold|titane=Titanium|platine=Platinum|mithril=Mithril|orichalque=Orichalcum|adamantite=Adamantite|
obsidienne=Obsidian|astralium=Astralium|sang-de-dragon=Dragonblood|acier=Steel|acier trempé=Tempered Steel|
laiton=Brass|électrum=Electrum|acier noir=Black Steel|acier runique=Runic Steel|alliage d'aube=Dawn Alloy|
alliage de braise=Ember Alloy|]]
)
ajouter(
	[[granit=Granite|marbre=Marble|ardoise=Slate|calcaire=Limestone|basalte=Basalt|grès=Sandstone|schiste=Schist|
quartz=Quartz|silex=Flint|obsidienne noire=Black Obsidian|pierre-ponce=Pumice|tuf=Tuff|porphyre=Porphyry|
gneiss=Gneiss|albâtre=Alabaster|pierre de lune=Moonstone|pierre de lave=Lava Stone|pierre de sel=Salt Stone|
pierre de brume=Mist Stone|pierre runique=Runestone|]]
)
ajouter(
	[[améthyste=Amethyst|rubis=Ruby|saphir=Sapphire|émeraude=Emerald|topaze=Topaz|opale=Opal|jade=Jade|
grenat=Garnet|onyx=Onyx|turquoise=Turquoise|lapis-lazuli=Lapis Lazuli|citrine=Citrine|péridot=Peridot|
diamant=Diamond|aigue-marine=Aquamarine|œil-de-tigre=Tiger's Eye|corail=Coral|ambre=Amber|perle=Pearl|
cristal de roche=Rock Crystal|cristal de givre=Frost Crystal|cristal de braise=Ember Crystal|
cristal d'ombre=Shadow Crystal|cristal de foudre=Storm Crystal|]]
)
-- Herbes, fleurs, champignons.
ajouter(
	[[sauge=Sage|menthe=Mint|thym=Thyme|romarin=Rosemary|camomille=Chamomile|valériane=Valerian|achillée=Yarrow|
plantain=Plantain|ortie=Nettle|millepertuis=St. John's Wort|consoude=Comfrey|bardane=Burdock|gentiane=Gentian|
arnica=Arnica|lavande=Lavender|mélisse=Lemon Balm|verveine=Verbena|reine-des-prés=Meadowsweet|pissenlit=Dandelion|
trèfle=Clover|fougère=Fern|ail des ours=Wild Garlic|belladone=Nightshade|digitale=Foxglove|aconit=Wolfsbane|
mandragore=Mandrake|lotus=Lotus|sang-de-dragon (herbe)=Dragonblood Herb|mousse luisante=Glowing Moss|
lichen des cimes=Peak Lichen|]]
)
ajouter(
	[[rose sauvage=Wild Rose|coquelicot=Poppy|bleuet=Cornflower|lys=Lily|orchidée=Orchid|iris=Iris|
tournesol=Sunflower|pensée=Pansy|primevère=Primrose|violette=Violet|jonquille=Daffodil|pivoine=Peony|
chardon=Thistle|edelweiss=Edelweiss|fleur de sel=Salt Bloom|fleur de givre=Frost Flower|fleur de cendre=Ash Flower|
fleur de brume=Mist Flower|fleur lunaire=Moonflower|fleur des sables=Sand Flower|]]
)
ajouter([[cèpe=Porcini|girolle=Girolle|morille=Morel|truffe=Truffle|chanterelle=Chanterelle|
amanite tue-mouches=Fly Agaric|pied-de-mouton=Hedgehog Mushroom|trompette de la mort=Black Trumpet|
champignon luisant=Glowing Mushroom|champignon des cavernes=Cave Mushroom|bolet pourpre=Purple Bolete|
oreille de brume=Mist Ear|champignon de cendre=Ash Mushroom|mycélium ancien=Ancient Mycelium|lycoperdon=Puffball|
coulemelle=Parasol Mushroom|pleurote=Oyster Mushroom|vesse-de-loup=Giant Puffball|russule=Russula|
champignon cristallin=Crystal Mushroom|]])
-- Cultures et fibres.
ajouter(
	[[blé=Wheat|orge=Barley|avoine=Oat|seigle=Rye|maïs=Corn|riz=Rice|millet=Millet|sarrasin=Buckwheat|
épeautre=Spelt|sorgho=Sorghum|coton=Cotton|lin=Linen|chanvre=Hemp|laine de mouton=Sheep Wool|
laine de chèvre=Goat Wool|soie sauvage=Wild Silk|soie d'araignée=Spider Silk|jute=Jute|ramie=Ramie|
laine d'yack=Yak Wool|fibre de brume=Mist Fiber|fibre d'astral=Astral Fiber|]]
)
ajouter(
	[[carotte=Carrot|navet=Turnip|poireau=Leek|oignon=Onion|ail=Garlic|chou=Cabbage|betterave=Beetroot|
radis=Radish|courge=Squash|potiron=Pumpkin|pomme de terre=Potato|panais=Parsnip|céleri=Celery|haricot=Bean|
pois=Pea|lentille=Lentil|fève=Fava Bean|aubergine=Eggplant|poivron=Bell Pepper|tomate=Tomato|
concombre=Cucumber|épinard=Spinach|laitue=Lettuce|artichaut=Artichoke|asperge=Asparagus|fenouil=Fennel|
topinambour=Jerusalem Artichoke|patate douce=Sweet Potato|salsifis=Salsify|rutabaga=Rutabaga|]]
)
ajouter(
	[[pomme=Apple|poire=Pear|prune=Plum|cerise=Cherry|pêche=Peach|abricot=Apricot|raisin=Grape|figue=Fig|
datte=Date|orange=Orange|citron=Lemon|grenade=Pomegranate|mûre=Blackberry|framboise=Raspberry|
myrtille=Blueberry|fraise=Strawberry|groseille=Redcurrant|cassis=Blackcurrant|noix=Walnut|noisette=Hazelnut|
châtaigne=Chestnut|amande=Almond|baie de genièvre=Juniper Berry|baie de sureau=Elderberry|églantine=Rosehip|
mirabelle=Mirabelle Plum|coing=Quince|melon=Melon|pastèque=Watermelon|kaki=Persimmon|]]
)
ajouter(
	[[sel gris=Grey Salt|poivre noir=Black Pepper|cannelle=Cinnamon|clou de girofle=Clove|safran=Saffron|
muscade=Nutmeg|gingembre=Ginger|piment=Chili|paprika=Paprika|curcuma=Turmeric|vanille=Vanilla|
cardamome=Cardamom|anis étoilé=Star Anise|coriandre=Coriander|cumin=Cumin|moutarde=Mustard|sel rose=Pink Salt|
sel de roche=Rock Salt|sucre brun=Brown Sugar|sucre de canne=Cane Sugar|miel sauvage=Wild Honey|
miel de montagne=Mountain Honey|sirop d'érable=Maple Syrup|vinaigre=Vinegar|huile d'olive=Olive Oil|
huile de noix=Walnut Oil|beurre=Butter|crème=Cream|lait=Milk|œufs=Eggs|fromage frais=Fresh Cheese|
fromage affiné=Aged Cheese|]]
)
-- Animaux, trophées, poissons, réactifs.
ajouter(
	[[sanglier=Boar|cerf=Stag|biche=Doe|lapin=Rabbit|lièvre=Hare|renard roux=Red Fox|loup gris=Grey Wolf|
ours brun=Brown Bear|blaireau=Badger|chèvre sauvage=Wild Goat|mouflon=Mouflon|bouquetin=Ibex|daim=Fallow Deer|
élan=Elk|bison=Bison|aurochs=Aurochs|mouton sauvage=Wild Sheep|cheval sauvage=Wild Horse|écureuil=Squirrel|
belette=Weasel|hérisson=Hedgehog|putois=Polecat|lynx=Lynx|puma=Puma|faisan=Pheasant|perdrix=Partridge|
canard colvert=Mallard|oie sauvage=Wild Goose|corbeau=Raven|buse=Buzzard|faucon=Falcon|aigle=Eagle|hibou=Owl|
pigeon ramier=Wood Pigeon|héron cendré=Grey Heron|mouette=Seagull|dinde sauvage=Wild Turkey|grue=Crane|
vautour=Vulture|cigogne=Stork|]]
)
ajouter([[bois de cerf=Deer Antler|corne de bouquetin=Ibex Horn|corne de bison=Bison Horn|
défense de sanglier=Boar Tusk|ramure d'élan=Elk Antlers|crinière de cheval=Horse Mane|queue de renard=Fox Tail|
œuf de faisan=Pheasant Egg|œuf d'aigle=Eagle Egg|foie gras sauvage=Wild Foie Gras|graisse animale=Animal Fat|
moelle=Marrow|nerf de cerf=Deer Sinew|tendon d'ours=Bear Tendon|vessie de sanglier=Boar Bladder|
sang frais=Fresh Blood|boyau=Gut|suif=Tallow|plume de paon=Peacock Feather|
plume de faucon dorée=Golden Falcon Feather|]])
ajouter(
	[[gardon=Roach|carpe=Carp|brochet=Pike|truite=Trout|saumon=Salmon|perche=Perch|anguille=Eel|sardine=Sardine|
hareng=Herring|maquereau=Mackerel|thon=Tuna|morue=Cod|bar=Sea Bass|dorade=Sea Bream|sole=Sole|raie=Ray|
esturgeon=Sturgeon|silure=Catfish|tanche=Tench|lamproie=Lamprey|crabe=Crab|homard=Lobster|crevette=Shrimp|
moule=Mussel|huître=Oyster|calmar=Squid|poulpe=Octopus|méduse=Jellyfish|algue=Seaweed|perle d'huître=Oyster Pearl|]]
)
ajouter(
	[[acide=Acid|alcool pur=Pure Alcohol|sel de mercure=Mercury Salt|soufre=Sulfur|salpêtre=Saltpeter|
charbon actif=Activated Charcoal|cire d'abeille=Beeswax|résine de pin=Pine Resin|résine d'ambre=Amber Resin|
sève d'érable=Maple Sap|sève rouge=Red Sap|latex=Latex|goudron=Tar|huile de lin=Linseed Oil|
huile de poisson=Fish Oil|colle d'os=Bone Glue|gomme arabique=Gum Arabic|sable fin=Fine Sand|verre brut=Raw Glass|
argile=Clay|kaolin=Kaolin|cendre fine=Fine Ash|tourbe=Peat|guano=Guano|ocre=Ochre|indigo=Indigo|
garance=Madder|gaude=Weld Dye|pastel=Woad|cochenille=Cochineal|]]
)
-- Matières de monstres (« Nom (grade) »).
ajouter(
	[[gelée verte=Green Jelly|gelée acide=Acid Jelly|noyau gélatineux=Gelatinous Core|mucus=Mucus|
gelée de givre=Frost Jelly|gelée ardente=Burning Jelly|perle visqueuse=Slimy Pearl|carapace=Carapace|
pince de crabe=Crab Claw|écaille chitineuse=Chitin Scale|mandibule=Mandible|antenne=Antenna|
plaque de coquille=Shell Plate|chitine polie=Polished Chitin|éclat de golem=Golem Shard|cœur de pierre=Stone Heart|
noyau runique=Runic Core|poussière de roche=Rock Dust|mousse minérale=Mineral Moss|cristal de golem=Golem Crystal|
fragment d'ancien=Ancient Fragment|haillon=Rag|lame ébréchée=Chipped Blade|insigne de bandit=Bandit Badge|
bourse trouée=Torn Purse|parchemin froissé=Crumpled Parchment|talisman usé=Worn Talisman|fiole vide=Empty Vial|
bague terne=Dull Ring|écaille de serpent=Snake Scale|venin=Venom|croc venimeux=Venomous Fang|
peau de serpent=Snakeskin|œuf de serpent=Snake Egg|mue de serpent=Shed Snakeskin|glande à venin=Venom Gland|
ectoplasme=Ectoplasm|voile spectral=Spectral Veil|essence d'âme=Soul Essence|larme de fantôme=Ghost Tear|
brume figée=Frozen Mist|chaîne fantôme=Phantom Chain|poussière d'ombre=Shadow Dust|aile membraneuse=Membrane Wing|
plume vive=Bright Feather|duvet=Down|griffe de rapace=Raptor Talon|œil de chauve-souris=Bat Eye|
poussière d'aile=Wing Dust|bec acéré=Sharp Beak|griffe=Claw|croc=Fang|poil rêche=Coarse Hair|bave=Drool|
peau tannable=Raw Hide|os de bête=Beast Bone|queue touffue=Bushy Tail|œil de bête=Beast Eye|]]
)
ajouter(
	[[feu=Fire|givre=Frost|foudre=Lightning|terre=Earth|eau=Water|vent=Wind|lumière=Light|ombre=Shadow|
nature=Nature|arcane=Arcane|sang=Blood|poison=Poison|]]
)

-- Noms corrigés par les fiches (MaterialStats).
ajouter(
	[[pierre ponce=Pumice|fer affiné=Refined Iron|lin fin=Fine Linen|laine de yack=Yak Wool|
fibre astrale=Astral Fiber|herbe sang-de-dragon=Dragonblood Herb|plume dorée de faucon=Golden Falcon Feather|]]
)

-- Provenance (devant le nom en anglais) et variante enchantée de chaque région.
local REGIONS = {
	{ "des rives", "Riverside" },
	{ "des salines", "Salt Flat" },
	{ "de la sylve grise", "Greywood" },
	{ "des brumes", "Mist" },
	{ "du col noir", "Blackpass" },
	{ "des sables runiques", "Runesand" },
	{ "de la couronne blanche", "Whitecrown" },
	{ "des cendres vives", "Living Ash" },
	{ "de l'antique couronne", "Old Crown" },
}
local ENCHANTES = {
	marin = "Sea-Touched",
	["cristallisé"] = "Crystallized",
	murmurant = "Whispering",
	spectral = "Spectral",
	["givré"] = "Frosted",
	runique = "Runic",
	lumineux = "Luminous",
	ardent = "Blazing",
	ancestral = "Ancestral",
}
local GRADES = {
	commun = "common",
	commune = "common",
	ancienne = "ancient",
	robuste = "sturdy",
	rare = "rare",
	ancien = "ancient",
}
local ESSENCES = { mineure = "Minor", pure = "Pure", majeure = "Major", ancienne = "Ancient" }

local function minuscules(texte: string): string
	local bas = string.lower(texte)
	local majuscules: { [string]: string } =
		{ ["É"] = "é", ["Œ"] = "œ", ["È"] = "è", ["Â"] = "â" }
	for haut, petit in majuscules do
		bas = string.gsub(bas, haut, petit)
	end
	return bas
end

local function mot(francais: string): string?
	return mots[minuscules(francais)]
end

-- « pomme des rives » -> « Riverside Apple » ; un mot sans provenance passe tel quel.
local function provenant(francais: string): string?
	for _, region in REGIONS do
		local suffixe = " " .. region[1]
		if string.sub(francais, -#suffixe) == suffixe then
			local anglais = mot(string.sub(francais, 1, -#suffixe - 1))
			return if anglais then region[2] .. " " .. anglais else nil
		end
	end
	return mot(francais)
end

-- Formes « <préfixe> X » -> « X <suite> ».
local FORMES = {
	{ "minerai de ", "Ore" },
	{ "minerai d'", "Ore" },
	{ "lingot de ", "Ingot" },
	{ "lingot d'", "Ingot" },
	{ "poudre de ", "Powder" },
	{ "poudre d'", "Powder" },
	{ "bloc de ", "Block" },
	{ "bloc d'", "Block" },
	{ "farine de ", "Flour" },
	{ "farine d'", "Flour" },
	{ "fil de ", "Thread" },
	{ "fil d'", "Thread" },
	{ "tissu de ", "Cloth" },
	{ "tissu d'", "Cloth" },
	{ "viande de ", "Meat" },
	{ "viande d'", "Meat" },
	{ "peau de ", "Hide" },
	{ "peau d'", "Hide" },
	{ "cuir de ", "Leather" },
	{ "cuir d'", "Leather" },
	{ "fourrure de ", "Fur" },
	{ "fourrure d'", "Fur" },
	{ "os de ", "Bone" },
	{ "os d'", "Bone" },
	{ "croc de ", "Fang" },
	{ "croc d'", "Fang" },
	{ "plume de ", "Feather" },
	{ "plume d'", "Feather" },
	{ "griffe de ", "Claw" },
	{ "griffe d'", "Claw" },
	{ "bec de ", "Beak" },
	{ "bec d'", "Beak" },
	{ "potion de ", "Potion" },
	{ "potion d'", "Potion" },
	{ "soupe de ", "Soup" },
	{ "soupe d'", "Soup" },
	{ "brochette de ", "Skewer" },
	{ "brochette d'", "Skewer" },
	{ "tarte : ", "Tart" },
}
-- Formes « <préfixe> X » -> « <devant> X ».
local DEVANT = {
	{ "rôti de ", "Roast" },
	{ "rôti d'", "Roast" },
	{ "poêlée de ", "Sauteed" },
	{ "poêlée d'", "Sauteed" },
}

local function reste(texte: string, prefixe: string): string?
	if string.sub(texte, 1, #prefixe) == prefixe then
		return string.sub(texte, #prefixe + 1)
	end
	return nil
end

-- Nom anglais d'une matière, d'un plat ou d'une potion générés ; nil si le nom n'est pas de ces familles.
local function traduire(francais: string): string?
	local bas = minuscules(francais)
	-- Les mots simples et les trophées (« Bois de cerf ») passent avant les formes.
	if mots[bas] then
		return mots[bas]
	end
	local base, grade = string.match(bas, "^(.-) %((%a+)%)$")
	if base and GRADES[grade] then
		local anglais = mots[base]
		return if anglais then `{anglais} ({GRADES[grade]})` else nil
	end
	local force, element = string.match(bas, "^essence (%S+) de (.+)$")
	if not force then
		force, element = string.match(bas, "^essence (%S+) d'(.+)$")
	end
	if force and ESSENCES[force :: string] and mots[element :: string] then
		return `{ESSENCES[force :: string]} {mots[element :: string]} Essence`
	end
	local coeur = reste(bas, "cœur élémentaire de ") or reste(bas, "cœur élémentaire d'")
	if coeur and mots[coeur] then
		return mots[coeur] .. " Elemental Core"
	end
	local oiseau = string.match(bas, "^os d'oiseau %((.+)%)$")
	if oiseau and mots[oiseau] then
		return `Bird Bone ({mots[oiseau]})`
	end
	for _, forme in
		{
			{ "bois de ", "Wood" },
			{ "bois d'", "Wood" },
			{ "planche de ", "Plank" },
			{ "planche d'", "Plank" },
		}
	do
		local suite = reste(bas, forme[1])
		if suite then
			for variante, anglais in ENCHANTES :: { [string]: string } do
				local suffixe = " " .. variante
				if string.sub(suite, -#suffixe) == suffixe then
					local arbre = mots[string.sub(suite, 1, -#suffixe - 1)]
					return if arbre then `{anglais} {arbre} {forme[2]}` else nil
				end
			end
			local arbre = provenant(suite)
			return if arbre then `{arbre} {forme[2]}` else nil
		end
	end
	for _, forme in FORMES do
		local suite = reste(bas, forme[1])
		if suite then
			local anglais = provenant(suite)
			return if anglais then `{anglais} {forme[2]}` else nil
		end
	end
	for _, forme in DEVANT do
		local suite = reste(bas, forme[1])
		if suite then
			local anglais = provenant(suite)
			return if anglais then `{forme[2]} {anglais}` else nil
		end
	end
	for _, forme in
		{
			{ " grillée", "Grilled" },
			{ " grillé", "Grilled" },
			{ " brute", "Raw" },
			{ " brut", "Raw" },
			{ " taillée", "Cut" },
			{ " taillé", "Cut" },
		}
	do
		if string.sub(bas, -#forme[1]) == forme[1] then
			local anglais = mot(string.sub(bas, 1, -#forme[1] - 1))
			return if anglais then `{forme[2]} {anglais}` else nil
		end
	end
	return provenant(bas)
end

return { traduire = traduire }
