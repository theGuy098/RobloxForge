--!strict
-- Palette de l'interface (plan directeur, §20.2) : les seules couleurs écrites en chiffres de tout src/client/ui.
-- Données pures (triplets RVB de 0 à 255), sans service Roblox : tests/Palette.spec.lua calcule les contrastes et
-- tools/apercus/ dessine les écrans avec les mêmes valeurs. Theme.lua les transforme en Color3.
--
-- Deux familles :
--   * `day`   : le livre d'ivoire, tout ce que le joueur possède ;
--   * `night` : ce qui se pose sur le monde ou sur un voile sombre (barres, bandeaux, menu en rond).
-- Règle : l'or vivant veut dire « le sceau est passé par ici ». Il est réservé à la marque, à la voix, aux secrets et
-- aux légendaires. Les filets sont en or mat, et ne servent jamais à écrire.

export type Rgb = { number }

local Palette = {}

-- Contraste minimal d'un texte lisible (WCAG 2.x, texte normal).
Palette.MIN_CONTRAST = 4.5

Palette.day = {
	paper = { 244, 237, 222 }, -- la page
	paperDeep = { 233, 223, 203 }, -- en-tête, ligne de liste, barre vide
	ink = { 43, 33, 24 }, -- texte
	inkSoft = { 104, 88, 70 }, -- texte doux
	onDark = { 251, 247, 238 }, -- texte posé sur un bouton ou une couleur d'usage
	wood = { 96, 68, 45 }, -- bouton, bordure
	woodDeep = { 72, 50, 33 }, -- bouton appuyé, onglet choisi
	trim = { 201, 162, 75 }, -- filet d'or mat : décor seulement
	good = { 62, 104, 58 },
	bad = { 158, 52, 42 },
	warn = { 150, 78, 30 }, -- alerte cuivre
	select = { 255, 253, 247 }, -- halo d'un élément choisi : décor seulement
}

Palette.night = {
	paper = { 28, 23, 19 },
	paperDeep = { 46, 38, 31 },
	ink = { 251, 247, 238 },
	inkSoft = { 190, 186, 178 },
	onDark = { 251, 247, 238 },
	wood = { 72, 56, 42 },
	woodDeep = { 58, 44, 33 },
	trim = { 201, 162, 75 },
	good = { 150, 206, 130 },
	bad = { 240, 132, 116 },
	warn = { 232, 170, 104 },
	select = { 255, 253, 247 },
	shade = { 0, 0, 0 }, -- voile de recharge, fondu au noir
}

-- Or vivant : du sombre au clair, pour les dégradés qui bougent.
Palette.gold = {
	core = { 240, 190, 72 },
	light = { 255, 236, 168 },
	deep = { 196, 132, 34 },
	halo = { 255, 214, 120 },
	mask = { 255, 255, 255 }, -- blanc neutre : laisse passer les couleurs d'un dégradé
	ink = { 43, 33, 24 }, -- le seul texte permis sur l'or vivant
}

-- Rareté : une couleur par fond, et une forme de cadre pour les joueurs daltoniens.
--   simple : un trait ; double : deux traits ; gemmes : un losange à chaque coin ; felure : or vivant fêlé.
Palette.rarity = {
	commun = { day = { 98, 98, 98 }, night = { 190, 186, 178 }, shape = "simple" },
	rare = { day = { 38, 92, 168 }, night = { 122, 176, 240 }, shape = "double" },
	epique = { day = { 122, 60, 172 }, night = { 198, 150, 240 }, shape = "gemmes" },
	-- Sur ivoire, l'or n'est pas lisible : or brûlé pour un mot, encre sur or vivant pour une étiquette.
	legendaire = { day = { 134, 88, 8 }, night = { 240, 190, 72 }, shape = "felure" },
} :: { [string]: { day: Rgb, night: Rgb, shape: string } }
Palette.rarityOrder = { "commun", "rare", "epique", "legendaire" }

-- Remplissage des jauges : le texte `night.ink` se lit dessus, qu'elles soient pleines ou vides.
Palette.gauge = {
	health = { 190, 54, 46 },
	energy = { 44, 108, 178 },
	xp = { 138, 100, 38 },
	boss = { 176, 46, 40 },
}

-- Destin : quartiers de la roue des bonus.
Palette.destiny = {
	degats = { 176, 74, 48 },
	defense = { 58, 106, 160 },
	xp = { 74, 122, 64 },
	ecus = { 158, 112, 40 },
}

-- Capacités d'armure : contour selon la matière portée (sur fond de nuit).
Palette.armorSkill = {
	tissu = { 170, 154, 250 },
	cuir = { 140, 206, 140 },
	plaque = { 222, 178, 112 },
}

-- Parade réussie, annonce brève.
Palette.parry = { 190, 232, 255 }

-- Carte : papier ancien, plus foncé que les pages pour que les lieux ressortent.
Palette.map = {
	paper = { 205, 186, 148 },
	ink = { 58, 40, 26 },
	place = { 247, 240, 222 },
	capital = { 176, 128, 48 },
}

-- Vitrine d'un modèle 3D (arme, armure) : fond et lumière neutres.
Palette.showcase = {
	back = { 74, 60, 46 },
	ambient = { 170, 165, 160 },
	light = { 255, 255, 255 },
}

-- Écran titre : ciel de braise, avant que l'ivoire n'arrive.
Palette.title = {
	cream = { 244, 233, 208 },
	ember = { 255, 176, 84 },
	grey = { 168, 156, 148 },
	shadow = { 24, 12, 10 },
	veil = { 10, 5, 8 },
	gradient = { { 255, 248, 224 }, { 246, 208, 134 }, { 196, 108, 52 } },
}

-- Outil de diagnostic (F9) : réservé au développement, volontairement neutre.
Palette.diagnostic = {
	back = { 12, 10, 8 },
	field = { 28, 24, 20 },
	header = { 255, 240, 205 },
	empty = { 200, 210, 220 },
}

-- Pastilles des matériaux sans image : la couleur dit la matière, les deux lettres disent la famille.
Palette.family = {
	bois = { 150, 108, 66 },
	planche = { 190, 150, 96 },
	bois_enchante = { 110, 170, 150 },
	minerai = { 130, 128, 140 },
	metal = { 170, 176, 190 },
	poudre = { 200, 190, 160 },
	pierre = { 140, 140, 130 },
	gemme = { 110, 190, 220 },
	herbe = { 110, 170, 80 },
	fleur = { 230, 130, 170 },
	champignon = { 190, 120, 90 },
	cereale = { 226, 196, 100 },
	fibre = { 196, 186, 140 },
	tissu = { 180, 160, 210 },
	legume = { 150, 190, 90 },
	fruit = { 220, 110, 90 },
	condiment = { 210, 150, 70 },
	viande = { 200, 100, 100 },
	cuir = { 150, 100, 64 },
	fourrure = { 176, 150, 124 },
	os = { 226, 220, 200 },
	griffe = { 210, 205, 190 },
	plume = { 120, 170, 210 },
	trophee = { 230, 190, 80 },
	poisson = { 100, 170, 200 },
	monstre = { 150, 110, 170 },
	essence = { 150, 220, 230 },
	reactif = { 120, 200, 150 },
	defaut = { 190, 190, 180 },
	arme = { 190, 200, 215 },
	consommable = { 150, 210, 170 },
	armure_tissu = { 190, 175, 140 },
	armure_cuir = { 146, 104, 70 },
	armure_plaque = { 150, 158, 172 },
	lettre = { 34, 22, 12 },
} :: { [string]: Rgb }

-- Objets tenus pendant un geste d'ouverture (HeldObjects) : matières du monde, vues de près.
Palette.object = {
	parchment = { 232, 217, 184 },
	parchmentEdge = { 206, 184, 142 },
	parchmentInk = { 96, 70, 46 },
	page = { 244, 237, 222 },
	pageEdge = { 220, 206, 176 },
	wood = { 112, 74, 44 },
	woodDark = { 74, 47, 28 },
	leather = { 124, 78, 46 },
	leatherDark = { 84, 52, 31 },
	leatherRed = { 122, 48, 40 },
	leatherBlue = { 46, 62, 92 },
	brass = { 178, 142, 78 },
	iron = { 118, 122, 130 },
	ironHot = { 255, 150, 72 },
	cloth = { 168, 96, 62 },
	clothFold = { 140, 78, 50 },
	rope = { 188, 164, 118 },
	wax = { 150, 38, 34 },
	mark = { 255, 214, 120 },
	markCore = { 255, 244, 206 },
	beer = { 214, 150, 62 },
	foam = { 250, 244, 230 },
	heart = { 206, 84, 92 },
} :: { [string]: Rgb }

-- Couples (texte, fond) réellement affichés : chacun doit atteindre MIN_CONTRAST. Un écran qui pose un texte sur un
-- nouveau fond ajoute son couple ici.
Palette.pairs = {
	{ "day.ink", "day.paper" },
	{ "day.ink", "day.paperDeep" },
	{ "day.inkSoft", "day.paper" },
	{ "day.inkSoft", "day.paperDeep" },
	{ "day.good", "day.paper" },
	{ "day.good", "day.paperDeep" },
	{ "day.bad", "day.paper" },
	{ "day.bad", "day.paperDeep" },
	{ "day.warn", "day.paper" },
	{ "day.warn", "day.paperDeep" },
	{ "day.wood", "day.paper" },
	{ "day.wood", "day.paperDeep" },
	{ "day.onDark", "day.wood" },
	{ "day.onDark", "day.woodDeep" },
	{ "day.onDark", "day.good" },
	{ "day.onDark", "day.bad" },
	{ "day.onDark", "day.warn" },
	{ "day.onDark", "day.inkSoft" },
	{ "night.ink", "night.paper" },
	{ "night.ink", "night.paperDeep" },
	{ "night.ink", "night.wood" },
	{ "night.inkSoft", "night.paper" },
	{ "night.inkSoft", "night.paperDeep" },
	{ "night.good", "night.paper" },
	{ "night.good", "night.paperDeep" },
	{ "night.bad", "night.paper" },
	{ "night.bad", "night.paperDeep" },
	{ "night.warn", "night.paper" },
	{ "night.warn", "night.paperDeep" },
	{ "night.warn", "night.wood" },
	{ "gold.ink", "gold.core" },
	{ "gold.ink", "gold.light" },
	{ "gold.core", "night.paper" },
	{ "gold.light", "night.paper" },
	{ "night.ink", "gauge.health" },
	{ "night.ink", "gauge.energy" },
	{ "night.ink", "gauge.xp" },
	{ "night.ink", "gauge.boss" },
	{ "parry", "night.paper" },
	{ "map.ink", "map.paper" },
	{ "map.ink", "map.place" },
	{ "title.cream", "title.shadow" },
	{ "title.ember", "title.shadow" },
	{ "title.grey", "title.shadow" },
	{ "diagnostic.header", "diagnostic.back" },
	{ "diagnostic.empty", "diagnostic.back" },
	{ "diagnostic.header", "diagnostic.field" },
}

-- Valeur d'un nom « groupe.usage » (ou d'une couleur seule comme « parry »).
function Palette.find(path: string): Rgb?
	local node: any = Palette
	for part in string.gmatch(path, "[^%.]+") do
		if type(node) ~= "table" then
			return nil
		end
		node = node[part]
	end
	return if type(node) == "table" and type(node[1]) == "number" then node else nil
end

local function channel(value: number): number
	local c = value / 255
	return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
end

-- Luminance relative (WCAG 2.x), de 0 à 1.
function Palette.luminance(color: Rgb): number
	return 0.2126 * channel(color[1]) + 0.7152 * channel(color[2]) + 0.0722 * channel(color[3])
end

-- Rapport de contraste entre deux couleurs, de 1 à 21.
function Palette.contrast(a: Rgb, b: Rgb): number
	local la, lb = Palette.luminance(a), Palette.luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

return Palette
