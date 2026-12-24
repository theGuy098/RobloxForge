--!strict
-- Apparence détaillée d'un PNJ : couleurs, visage, coiffure, vêtements et accessoires de métier,
-- décrits sous forme de pièces à poser sur le corps. Logique pure et déterministe (selon
-- l'identifiant) ; la construction est faite par server/services/NpcOutfit.lua.
--
-- Repère d'une pièce : relatif au centre du membre `limb`, en studs pour un corps de référence
-- (NpcLook.reference), face avant vers -Z. Formes : "block", "wedge", "ball" (ellipsoïde) et
-- "post" (cylindre vertical, taille { diamètre, hauteur, diamètre }).

local NpcLook = {}

export type Color = { number }
export type Part = {
	limb: string,
	shape: string,
	size: { number },
	pos: { number },
	rot: { number }?,
	color: Color,
	material: string,
}
-- Visage et tenue imposés à un personnage écrit à la main (habitants nommés du Val d'Aube, shared/data/NpcValDAube).
-- Chaque champ absent reste tiré de l'identifiant. Couleurs : { r, g, b }. `extras` : détails en plus, tous posés.
export type Signature = {
	skin: Color?,
	hair: Color?,
	eye: Color?,
	cloth: Color?,
	legs: Color?,
	accent: Color?,
	hairStyle: string?,
	beard: string?,
	headwear: string?,
	garment: string?,
	cape: boolean?,
	extras: { string }?,
}
export type Input = {
	id: string,
	role: string,
	name: string,
	title: string?,
	female: boolean?,
	-- Lieu d'habitation : donne la palette de la ville (NpcLook.cityPalettes).
	place: string?,
	look: { cloth: Color, legs: Color, body: number },
	signature: Signature?,
}
export type Look = {
	trade: string,
	female: boolean,
	hairStyle: string,
	beard: string,
	headwear: string,
	garment: string,
	cape: boolean,
	-- Détails en plus : "lunettes", "echarpe", "gilet", "boucles_oreilles".
	extras: { string },
	skin: Color,
	hair: Color,
	cloth: Color,
	-- Couleur de chaque membre du corps.
	limbs: { [string]: Color },
	parts: { Part },
}

NpcLook.maxParts = 35
-- Les FACE_PARTS premières pièces de chaque tête sont le visage (yeux, sourcils, nez, bouche : addFace) ; ce qui suit
-- (cheveux, barbe, couvre-chef, lunettes) ne doit jamais les recouvrir sauf les lunettes (tests/NpcLook.spec.lua).
NpcLook.facePartCount = 8

NpcLook.reference = {
	Head = { 1.2, 1.2, 1.2 },
	UpperTorso = { 2, 1.6, 1 },
	LowerTorso = { 2, 0.4, 1 },
	LeftUpperArm = { 1, 1.17, 1 },
	RightUpperArm = { 1, 1.17, 1 },
	LeftLowerArm = { 1, 1.05, 1 },
	RightLowerArm = { 1, 1.05, 1 },
	LeftHand = { 1, 0.3, 1 },
	RightHand = { 1, 0.3, 1 },
	LeftUpperLeg = { 1, 1.22, 1 },
	RightUpperLeg = { 1, 1.22, 1 },
	LeftLowerLeg = { 1, 1.19, 1 },
	RightLowerLeg = { 1, 1.19, 1 },
	LeftFoot = { 1, 0.3, 1 },
	RightFoot = { 1, 0.3, 1 },
} :: { [string]: { number } }

local SKINS: { Color } = {
	{ 241, 206, 178 },
	{ 232, 190, 158 },
	{ 218, 170, 134 },
	{ 198, 148, 110 },
	{ 175, 124, 88 },
	{ 146, 98, 68 },
	{ 114, 76, 54 },
	{ 86, 58, 44 },
	{ 250, 220, 198 },
	{ 208, 158, 118 },
	{ 160, 112, 84 },
	{ 98, 66, 50 },
}

local HAIRS: { Color } = {
	{ 28, 22, 20 },
	{ 54, 36, 26 },
	{ 86, 54, 34 },
	{ 122, 78, 42 },
	{ 128, 54, 30 },
	{ 172, 90, 40 },
	{ 196, 154, 92 },
	{ 218, 190, 128 },
	{ 132, 128, 124 },
	{ 206, 202, 194 },
	{ 44, 30, 28 },
	{ 104, 62, 38 },
	{ 150, 112, 70 },
	{ 190, 112, 58 },
	{ 236, 212, 150 },
	{ 96, 40, 30 },
}

local EYES: { Color } = {
	{ 58, 38, 24 },
	{ 40, 28, 20 },
	{ 52, 88, 120 },
	{ 66, 96, 58 },
	{ 96, 112, 124 },
	{ 122, 82, 34 },
}

local LEATHERS: { Color } =
	{ { 92, 60, 38 }, { 64, 42, 30 }, { 118, 82, 50 }, { 46, 38, 34 }, { 104, 70, 56 } }

local ACCENTS: { Color } = {
	{ 168, 52, 48 },
	{ 52, 88, 132 },
	{ 68, 112, 70 },
	{ 190, 148, 62 },
	{ 112, 70, 120 },
	{ 206, 196, 170 },
	{ 74, 70, 68 },
	{ 156, 94, 52 },
}

-- Palette de chaque ville : `base` teinte l'étoffe, `accents` remplace la couleur d'accent (ceinture, col, bonnet).
-- Lisible de loin : la mer pour les ports, la farine et la suie pour Brèchemoulin, le givre pour Vigile-sur-Neige.
type CityPalette = { base: Color, accents: { Color } }
local CITY_PALETTES: { [string]: CityPalette } = {
	anse_aux_mouettes = {
		base = { 92, 128, 150 },
		accents = { { 226, 226, 214 }, { 52, 98, 128 }, { 188, 120, 70 } },
	},
	port_de_mareval = {
		base = { 64, 118, 118 },
		accents = { { 196, 170, 120 }, { 150, 70, 52 }, { 224, 222, 206 } },
	},
	brechemoulin_depart = {
		base = { 176, 158, 126 },
		accents = { { 232, 222, 196 }, { 96, 96, 104 }, { 200, 108, 52 } },
	},
	brechemoulin = {
		base = { 176, 158, 126 },
		accents = { { 232, 222, 196 }, { 96, 96, 104 }, { 200, 108, 52 } },
	},
	hautepine = {
		base = { 86, 116, 72 },
		accents = { { 60, 96, 58 }, { 128, 92, 54 }, { 180, 150, 90 } },
	},
	croquevase = {
		base = { 96, 100, 70 },
		accents = { { 112, 70, 120 }, { 120, 130, 70 }, { 70, 84, 72 } },
	},
	cruxmont = {
		base = { 104, 104, 112 },
		accents = { { 74, 70, 68 }, { 190, 148, 62 }, { 150, 80, 50 } },
	},
	aureval = {
		base = { 188, 176, 150 },
		accents = { { 190, 148, 62 }, { 120, 40, 52 }, { 238, 234, 220 } },
	},
	cantelame = {
		base = { 200, 160, 98 },
		accents = { { 52, 70, 130 }, { 214, 150, 52 }, { 150, 52, 60 } },
	},
	brasillon = {
		base = { 110, 62, 52 },
		accents = { { 196, 70, 40 }, { 56, 52, 52 }, { 214, 150, 60 } },
	},
	vigile_sur_neige = {
		base = { 170, 184, 200 },
		accents = { { 238, 240, 244 }, { 70, 100, 150 }, { 128, 124, 120 } },
	},
}
-- Part des PNJ d'une ville qui portent ses couleurs, en pour cent, et poids de la teinte sur l'étoffe.
local CITY_ACCENT_PERCENT = 70
local CITY_CLOTH_WEIGHT = 0.3

local LINEN: Color = { 222, 212, 190 }
local WHITE: Color = { 238, 236, 228 }
local WOOD: Color = { 118, 82, 50 }
local IRON: Color = { 128, 132, 138 }
local DARK_IRON: Color = { 76, 78, 84 }
local BRASS: Color = { 196, 160, 78 }
local STRAW: Color = { 206, 176, 104 }
local PAPER: Color = { 224, 208, 170 }
local BREAD: Color = { 186, 128, 66 }
local GLOW: Color = { 255, 196, 90 }

-- Métier affiché (masculin, féminin, ou premier mot du nom des personnages écrits à la main).
local TRADES: { [string]: { string } } = {
	boulanger = { "Boulanger", "Boulangère", "Meunier", "Meunière", "Cantinier" },
	lavandier = { "Lavandier", "Lavandière" },
	charpentier = { "Charpentier", "Charpentière", "Bûcheron", "Docker", "Dockeuse" },
	potier = { "Potier", "Potière" },
	berger = { "Berger", "Bergère" },
	pecheur = { "Pêcheur", "Pêcheuse", "Batelière", "Rameur", "Perchiste" },
	scribe = { "Scribe", "Archiviste", "Grande", "Greffier", "Greffière", "Bibliothécaire" },
	tisserand = { "Tisserand", "Tisserande" },
	porteur_eau = { "Porteur d'eau", "Porteuse d'eau", "Saunier" },
	lanternier = { "Allumeur de lanternes", "Allumeuse de lanternes" },
	macon = { "Maçon", "Maçonne" },
	conteur = { "Conteur", "Conteuse", "Mère" },
	palefrenier = { "Palefrenier", "Palefrenière", "Muletier" },
	cordonnier = { "Cordonnier", "Cordonnière" },
	jardinier = { "Jardinier", "Jardinière", "Paysan", "Paysanne" },
	veilleur = { "Veilleur de nuit", "Veilleuse de nuit", "Veilleur", "Cendrier" },
	tonnelier = { "Tonnelier", "Tonnelière" },
	ramoneur = { "Ramoneur", "Ramoneuse" },
	vannier = { "Vannier", "Vannière" },
	couturier = { "Couturier", "Couturière" },
	fossoyeur = { "Fossoyeur", "Fossoyeuse" },
	crieur = { "Crieur public", "Crieuse publique" },
	epicier = { "Épicier", "Épicière", "Boutiquière", "Roulotte", "Maître", "Négociant" },
	herboriste = { "Herboriste" },
	quincaillier = { "Quincaillier", "Quincaillière", "Marchand", "Marchande", "Revendeuse" },
	apothicaire = { "Apothicaire" },
	fourreur = { "Fourreur", "Fourreuse" },
	drapier = { "Drapier", "Drapière" },
	poissonnier = { "Poissonnier", "Poissonnière", "Vivandier" },
	colporteur = { "Colporteur", "Colporteuse" },
	aubergiste = { "Aubergiste" },
	chandelier = { "Chandelier", "Chandelière" },
	garde = { "Garde", "Sentinelle", "Sergent", "Maréchale" },
	chasseur = { "Chasseur", "Chasseuse", "Pisteuse" },
	-- Le titre entier prime sur son premier mot : « Maître » seul est un marchand des Halles.
	intendant = { "Intendant", "Intendante", "Maître de guilde" },
	guerisseur = { "Guérisseur", "Guérisseuse" },
	cartographe = { "Cartographe" },
	contremaitre = { "Contremaître", "Contremaîtresse", "Chef", "Cantonnière" },
	forgeron = {
		"Forgeron",
		"Forgeronne",
		"Artisan",
		"Artisane",
		"Forge-maître",
		"Haut",
		"Fondeuse",
	},
	voyageur = {
		"Charretière",
		"Guide",
		"Caravanier",
		"Convoyeur",
		"Traîneau",
		"Postillon",
		"Passeur",
		"Cocher",
		"Éclaireur",
		"Maîtresse",
		"Capitaine",
	},
}

local tradeByTitle: { [string]: string } = {}
for trade, titles in TRADES do
	for _, title in titles do
		tradeByTitle[title] = trade
	end
end

-- Personnages écrits à la main : leur genre ne figure pas dans les données.
local AUTHORED_FEMALE: { [string]: boolean } = {}
for _, name in
	{
		"Meunière Jorna",
		"Charretière Nell",
		"Chasseuse Rédan",
		"Mère Corvane",
		"Apothicaire Ysmé",
		"Fondeuse Oda",
		"Intendante Moire",
		"Grande Archiviste Verane",
		"Maîtresse de poste Ilda",
		"Archiviste Mina",
		"Épicière Daria",
		"Revendeuse Cyra",
		"Guérisseuse Lunne",
		"Maréchale Thessa",
		"Traîneau Sivi",
		"Cantonnière Vessa",
		"Lavandière Oriane",
		"Boutiquière Ama",
		"Pisteuse Alvine",
		"Batelière Isaure",
		"Marchande Oreline",
		"Artisane Brann",
		"Pêcheuse Wenna",
		"Tilda la Pêcheuse",
		"Greffière Maëlle",
		"Artisane Soline",
		"Meunière Aude",
		"Bibliothécaire Odile",
	}
do
	AUTHORED_FEMALE[name] = true
end

function NpcLook.isFemale(npc: Input): boolean
	if npc.female ~= nil then
		return npc.female
	end
	return AUTHORED_FEMALE[npc.name] == true
end

function NpcLook.tradeOf(npc: Input): string
	local title = npc.title or npc.name
	local trade = tradeByTitle[title]
	if trade == nil then
		trade = tradeByTitle[string.match(title, "^(%S+)") or ""]
	end
	if npc.role == "passeur" then
		return "voyageur"
	end
	return trade or "habitant"
end

local function randomFor(key: string): (number) -> number
	local h = 5381
	for i = 1, #key do
		h = (h * 33 + string.byte(key, i)) % 2147483647
	end
	local state = h % 2147483646 + 1
	local function step(): number
		state = (state * 48271) % 2147483647
		return state
	end
	for _ = 1, 4 do
		step()
	end
	return function(count: number): number
		return 1 + math.floor(step() / 2147483647 * count)
	end
end

local function shade(color: Color, factor: number): Color
	return {
		math.clamp(math.floor(color[1] * factor), 0, 255),
		math.clamp(math.floor(color[2] * factor), 0, 255),
		math.clamp(math.floor(color[3] * factor), 0, 255),
	}
end

type Add = (
	limb: string,
	shape: string,
	size: { number },
	pos: { number },
	color: Color,
	material: string?,
	rot: { number }?
) -> ()

local function addFace(
	add: Add,
	skin: Color,
	hair: Color,
	eye: Color,
	female: boolean,
	mood: number,
	random: (number) -> number
)
	-- Traits propres à chacun : écart et taille des yeux, nez, largeur de bouche.
	local gap = 0.9 + random(5) * 0.04
	local eyes = 0.82 + random(4) * 0.09
	local nose = 0.7 + random(6) * 0.12
	local mouth = 0.82 + random(4) * 0.09
	local brow = shade(hair, 0.75)
	-- Sourcils : droits, relevés ou froncés.
	local tilt = if mood == 1 then 0 elseif mood == 2 then 10 else -10
	for _, side in { -1, 1 } do
		add(
			"Head",
			"ball",
			{ 0.2 * eyes, 0.15 * eyes, 0.08 },
			{ side * 0.21 * gap, 0.08, -0.555 },
			WHITE
		)
		add(
			"Head",
			"ball",
			{ 0.1 * eyes, 0.12 * eyes, 0.05 },
			{ side * 0.2 * gap, 0.075, -0.595 },
			eye
		)
		add(
			"Head",
			"block",
			{ 0.25, if female then 0.035 else 0.065, 0.06 },
			{ side * 0.215 * gap, 0.215, -0.575 },
			brow,
			nil,
			{ 0, 0, side * tilt }
		)
	end
	add(
		"Head",
		"ball",
		{ 0.14 * nose, 0.22 * (0.4 + nose * 0.6), 0.18 * nose },
		{ 0, -0.07, -0.59 },
		shade(skin, 0.93)
	)
	local lips = if female
		then { math.floor(skin[1] * 0.86), math.floor(skin[2] * 0.55), math.floor(skin[3] * 0.55) }
		else shade(skin, 0.6)
	add(
		"Head",
		"ball",
		{ (if mood == 2 then 0.3 else 0.23) * mouth, if female then 0.085 else 0.06, 0.07 },
		{ 0, -0.28, -0.565 },
		lips
	)
end

local function addBeard(add: Add, style: string, color: Color)
	local function moustache()
		for _, side in { -1, 1 } do
			add(
				"Head",
				"ball",
				{ 0.27, 0.1, 0.12 },
				{ side * 0.12, -0.21, -0.6 },
				color,
				"Fabric",
				{ 0, 0, side * -16 }
			)
		end
	end
	if style == "moustache" then
		moustache()
	elseif style == "bouc" then
		moustache()
		add("Head", "ball", { 0.3, 0.32, 0.22 }, { 0, -0.48, -0.5 }, color, "Fabric")
	elseif style == "courte" then
		moustache()
		add("Head", "ball", { 1.06, 0.46, 0.9 }, { 0, -0.47, -0.16 }, color, "Fabric")
	elseif style == "fournie" then
		moustache()
		add("Head", "ball", { 1.2, 0.62, 0.95 }, { 0, -0.52, -0.17 }, color, "Fabric")
		add("Head", "ball", { 0.7, 0.6, 0.4 }, { 0, -0.68, -0.4 }, color, "Fabric")
	elseif style == "longue" then
		moustache()
		add("Head", "ball", { 1.12, 0.55, 0.9 }, { 0, -0.5, -0.17 }, color, "Fabric")
		add("Head", "ball", { 0.55, 1.05, 0.3 }, { 0, -0.95, -0.53 }, color, "Fabric")
	end
end

local function addHair(add: Add, style: string, color: Color, covered: boolean, ribbon: Color)
	local function lock(
		shape: string,
		size: { number },
		pos: { number },
		rot: { number }?,
		tint: Color?
	)
		add("Head", shape, size, pos, tint or color, "Fabric", rot)
	end
	if style == "chauve" then
		return
	end
	if style == "couronne" then
		lock("ball", { 1.3, 0.42, 0.9 }, { 0, -0.02, 0.24 })
		return
	end
	-- Sous un couvre-chef, seules les mèches qui dépassent sont posées.
	if not covered then
		lock("ball", { 1.34, 0.66, 1.34 }, { 0, 0.45, 0.07 })
	end
	lock("ball", { 1.3, 1, 0.75 }, { 0, 0.08, 0.28 })
	if style == "court" then
		if not covered then
			lock("ball", { 0.9, 0.28, 0.45 }, { 0.15, 0.54, -0.38 }, { 0, 0, -12 })
		end
	elseif style == "long" then
		lock("ball", { 1.3, 1.5, 0.6 }, { 0, -0.42, 0.42 })
		for _, side in { -1, 1 } do
			lock("ball", { 0.34, 1.2, 0.62 }, { side * 0.58, -0.26, 0.04 })
		end
	elseif style == "carre" then
		for _, side in { -1, 1 } do
			lock("ball", { 0.38, 0.86, 0.85 }, { side * 0.57, -0.1, 0.08 })
		end
		lock("ball", { 1.34, 0.62, 0.7 }, { 0, -0.22, 0.32 })
	elseif style == "chignon" then
		lock("ball", { 0.62, 0.58, 0.58 }, { 0, 0.34, 0.72 })
		lock("post", { 0.38, 0.1, 0.38 }, { 0, 0.34, 0.52 }, { 90, 0, 0 }, ribbon)
	elseif style == "couettes" then
		for _, side in { -1, 1 } do
			lock("ball", { 0.24, 0.24, 0.24 }, { side * 0.68, 0.1, 0.2 }, nil, ribbon)
			lock("ball", { 0.34, 0.85, 0.36 }, { side * 0.8, -0.34, 0.2 }, { 0, 0, side * 14 })
		end
	elseif style == "crete" and not covered then
		for i = -1, 1 do
			lock("ball", { 0.26, 0.5, 0.5 }, { 0, 0.82 - math.abs(i) * 0.08, i * 0.36 })
		end
	elseif style == "queue" then
		lock("ball", { 0.3, 0.22, 0.3 }, { 0, 0.18, 0.68 }, nil, ribbon)
		lock("ball", { 0.4, 1.15, 0.38 }, { 0, -0.32, 0.84 }, { -18, 0, 0 })
	elseif style == "tresse" then
		for i = 0, 2 do
			lock(
				"ball",
				{ 0.4 - i * 0.05, 0.46, 0.36 },
				{ 0.34, -0.36 - i * 0.36, 0.56 - i * 0.06 }
			)
		end
		lock("ball", { 0.2, 0.16, 0.2 }, { 0.34, -1.36, 0.42 }, nil, ribbon)
	elseif style == "boucles" then
		for _, side in { -1, 1 } do
			lock("ball", { 0.55, 0.55, 0.55 }, { side * 0.52, 0.16, 0.18 })
			lock("ball", { 0.48, 0.48, 0.48 }, { side * 0.46, -0.24, 0.34 })
		end
		if not covered then
			lock("ball", { 0.55, 0.45, 0.55 }, { 0.12, 0.68, -0.12 })
		end
	elseif style == "herisse" and not covered then
		for i = -1, 1 do
			lock("wedge", { 0.32, 0.4, 0.55 }, { i * 0.34, 0.76, -0.05 }, { 0, 180, i * -18 })
		end
	end
end

local function addHeadwear(add: Add, kind: string, color: Color, band: Color)
	local function piece(
		shape: string,
		size: { number },
		pos: { number },
		tint: Color,
		material: string?,
		rot: { number }?
	)
		add("Head", shape, size, pos, tint, material or "Fabric", rot)
	end
	if kind == "chapeau" then
		piece("post", { 2.05, 0.09, 2.05 }, { 0, 0.5, 0 }, color)
		piece("post", { 1.22, 0.42, 1.22 }, { 0, 0.73, 0 }, color)
		piece("ball", { 1.2, 0.42, 1.2 }, { 0, 0.93, 0 }, color)
		piece("post", { 1.27, 0.13, 1.27 }, { 0, 0.61, 0 }, band)
	elseif kind == "paille" then
		piece("post", { 2.3, 0.08, 2.3 }, { 0, 0.5, 0 }, STRAW)
		piece("ball", { 1.3, 0.85, 1.3 }, { 0, 0.62, 0 }, STRAW)
		piece("post", { 1.31, 0.12, 1.31 }, { 0, 0.6, 0 }, band)
	elseif kind == "bonnet" then
		piece("ball", { 1.38, 0.85, 1.38 }, { 0, 0.52, 0.06 }, color)
		piece("post", { 1.32, 0.16, 1.32 }, { 0, 0.44, 0.05 }, band)
		piece("ball", { 0.32, 0.32, 0.32 }, { 0, 0.98, 0.14 }, band)
	elseif kind == "beret" then
		piece("ball", { 1.65, 0.42, 1.6 }, { 0.14, 0.64, 0.05 }, color, nil, { 0, 0, -10 })
		piece("post", { 1.28, 0.13, 1.28 }, { 0, 0.51, 0.03 }, band)
		piece("ball", { 0.14, 0.95, 0.24 }, { 0.62, 0.92, 0.15 }, band, nil, { 25, 0, -30 })
	elseif kind == "fichu" then
		piece("ball", { 1.4, 0.8, 1.4 }, { 0, 0.44, 0.1 }, color)
		piece("ball", { 0.55, 0.5, 0.35 }, { 0, 0.02, 0.72 }, color)
	elseif kind == "toque" then
		piece("post", { 1.12, 0.5, 1.12 }, { 0, 0.72, 0 }, WHITE)
		piece("ball", { 1.5, 0.66, 1.5 }, { 0, 1.07, 0 }, WHITE)
	elseif kind == "haut_de_forme" then
		piece("post", { 1.7, 0.09, 1.7 }, { 0, 0.52, 0 }, { 36, 34, 34 })
		piece("post", { 1.08, 0.85, 1.08 }, { 0, 0.97, 0 }, { 36, 34, 34 })
		piece("post", { 1.12, 0.16, 1.12 }, { 0, 0.66, 0 }, band)
	elseif kind == "capuche" then
		piece("ball", { 1.55, 0.9, 1.55 }, { 0, 0.46, 0.14 }, color)
		piece("ball", { 1.45, 1.4, 0.8 }, { 0, 0.02, 0.42 }, color)
		for _, side in { -1, 1 } do
			piece("ball", { 0.34, 1.3, 1 }, { side * 0.64, -0.02, 0.14 }, color)
		end
		piece("wedge", { 0.6, 0.5, 0.5 }, { 0, 0.5, 0.9 }, color, nil, { 180, 0, 0 })
	elseif kind == "casque" then
		piece("ball", { 1.45, 1.05, 1.45 }, { 0, 0.46, 0.04 }, IRON, "Metal")
		piece("post", { 1.52, 0.14, 1.52 }, { 0, 0.4, 0.04 }, DARK_IRON, "Metal")
		piece("block", { 0.12, 0.42, 0.1 }, { 0, 0.18, -0.67 }, DARK_IRON, "Metal")
		piece("ball", { 0.16, 0.36, 1 }, { 0, 1.02, 0.1 }, band)
	end
end

-- Objets de métier. Les mains pendent le long du corps : les hampes montent depuis la main.
local function addTool(add: Add, trade: string, accent: Color, leather: Color)
	local function right(
		shape: string,
		size: { number },
		pos: { number },
		color: Color,
		material: string?,
		rot: { number }?
	)
		add("RightHand", shape, size, { pos[1] + 0.1, pos[2], pos[3] - 0.3 }, color, material, rot)
	end
	local function left(
		shape: string,
		size: { number },
		pos: { number },
		color: Color,
		material: string?,
		rot: { number }?
	)
		add("LeftHand", shape, size, { pos[1] - 0.2, pos[2], pos[3] - 0.2 }, color, material, rot)
	end
	local function shaft(length: number, center: number)
		right("post", { 0.18, length, 0.18 }, { 0, center, 0 }, WOOD, "Wood")
	end
	local function basket(content: Color)
		left("post", { 0.95, 0.55, 0.95 }, { 0, -0.55, 0 }, STRAW, "WoodPlanks")
		left("post", { 1.05, 0.12, 1.05 }, { 0, -0.28, 0 }, WOOD, "Wood")
		left("block", { 0.08, 0.5, 0.1 }, { 0, -0.1, 0 }, WOOD, "Wood")
		left("ball", { 0.45, 0.35, 0.45 }, { -0.18, -0.24, 0.12 }, content)
		left("ball", { 0.4, 0.32, 0.4 }, { 0.2, -0.24, -0.14 }, shade(content, 0.8))
	end
	local function lantern()
		left("post", { 0.42, 0.08, 0.42 }, { 0, -0.28, 0 }, DARK_IRON, "Metal")
		left("block", { 0.32, 0.42, 0.32 }, { 0, -0.53, 0 }, GLOW, "Neon")
		left("post", { 0.46, 0.1, 0.46 }, { 0, -0.79, 0 }, DARK_IRON, "Metal")
		left("block", { 0.06, 0.2, 0.06 }, { 0, -0.15, 0 }, DARK_IRON, "Metal")
	end
	local function hammer()
		right("post", { 0.16, 1.2, 0.16 }, { 0, -0.1, -0.15 }, WOOD, "Wood", { 70, 0, 0 })
		right("block", { 0.75, 0.4, 0.4 }, { 0, 0.1, -0.7 }, DARK_IRON, "Metal", { 70, 0, 0 })
		right("block", { 0.12, 0.46, 0.46 }, { 0.38, 0.1, -0.7 }, IRON, "Metal", { 70, 0, 0 })
	end
	local function scales()
		right("post", { 0.1, 0.6, 0.1 }, { 0, -0.25, -0.1 }, BRASS, "Metal")
		right("block", { 1.3, 0.08, 0.08 }, { 0, -0.5, -0.1 }, BRASS, "Metal")
		for _, side in { -1, 1 } do
			right("block", { 0.04, 0.45, 0.04 }, { side * 0.6, -0.74, -0.1 }, BRASS, "Metal")
			right("post", { 0.5, 0.07, 0.5 }, { side * 0.6, -0.98, -0.1 }, BRASS, "Metal")
		end
	end
	local function bucket()
		left("post", { 0.8, 0.75, 0.8 }, { 0, -0.65, 0 }, WOOD, "WoodPlanks")
		left("post", { 0.86, 0.1, 0.86 }, { 0, -0.42, 0 }, DARK_IRON, "Metal")
		left("post", { 0.86, 0.1, 0.86 }, { 0, -0.86, 0 }, DARK_IRON, "Metal")
		left("post", { 0.68, 0.04, 0.68 }, { 0, -0.27, 0 }, { 90, 140, 175 }, "SmoothPlastic")
	end
	local function spade()
		shaft(3.4, -0.1)
		right("block", { 0.7, 0.75, 0.1 }, { 0, -2, 0 }, IRON, "Metal")
		right("block", { 0.5, 0.14, 0.14 }, { 0, 1.65, 0 }, WOOD, "Wood")
	end
	local function scroll()
		left("post", { 0.26, 1.05, 0.26 }, { 0, -0.1, -0.15 }, PAPER, "Fabric", { 0, 0, 70 })
		left("post", { 0.3, 0.14, 0.3 }, { 0, -0.1, -0.15 }, accent, "Fabric", { 0, 0, 70 })
	end
	local function book()
		left("block", { 0.75, 0.9, 0.24 }, { 0, -0.15, -0.2 }, accent, "Fabric")
		left("block", { 0.68, 0.8, 0.27 }, { 0.06, -0.15, -0.2 }, PAPER, "SmoothPlastic")
		left("block", { 0.14, 0.14, 0.3 }, { -0.1, -0.15, -0.2 }, BRASS, "Metal")
	end

	if trade == "garde" then
		shaft(6.2, 1.1)
		right("wedge", { 0.1, 0.75, 0.65 }, { 0, 3.8, -0.38 }, IRON, "Metal")
		right("wedge", { 0.1, 0.4, 0.4 }, { 0, 3.8, 0.28 }, DARK_IRON, "Metal", { 0, 180, 0 })
		right("block", { 0.12, 0.9, 0.16 }, { 0, 4.55, 0 }, IRON, "Metal")
		right("post", { 0.28, 0.3, 0.28 }, { 0, 3.3, 0 }, accent, "Fabric")
	elseif trade == "forgeron" or trade == "contremaitre" or trade == "cordonnier" then
		hammer()
	elseif trade == "charpentier" then
		shaft(2, -0.2)
		right("wedge", { 0.16, 0.6, 0.7 }, { 0, 0.55, -0.38 }, IRON, "Metal")
		right("block", { 0.22, 0.4, 0.3 }, { 0, 0.55, 0.08 }, DARK_IRON, "Metal")
	elseif trade == "macon" then
		right("block", { 0.12, 0.5, 0.12 }, { 0, -0.3, 0 }, WOOD, "Wood")
		right("wedge", { 0.55, 0.12, 0.75 }, { 0, -0.6, -0.3 }, IRON, "Metal")
		add("LeftHand", "block", { 0.9, 0.35, 0.45 }, { -0.1, -0.35, 0 }, { 164, 88, 64 }, "Brick")
	elseif trade == "epicier" or trade == "quincaillier" then
		scales()
	elseif trade == "boulanger" then
		basket(BREAD)
		right("ball", { 0.4, 0.4, 1.3 }, { 0, -0.1, -0.2 }, BREAD, "Sand")
	elseif trade == "vannier" then
		basket(STRAW)
	elseif trade == "herboriste" then
		basket({ 86, 140, 62 })
	elseif trade == "jardinier" or trade == "fossoyeur" then
		spade()
	elseif trade == "lavandier" then
		basket(WHITE)
	elseif trade == "porteur_eau" then
		bucket()
	elseif trade == "lanternier" then
		lantern()
		shaft(4.6, 0.4)
		right("ball", { 0.24, 0.34, 0.24 }, { 0, 2.8, 0 }, GLOW, "Neon")
	elseif trade == "veilleur" then
		lantern()
		shaft(4.4, 0.3)
	elseif trade == "voyageur" then
		lantern()
		shaft(4.4, 0.3)
		right("ball", { 0.34, 0.34, 0.34 }, { 0, 2.55, 0 }, WOOD, "Wood")
	elseif trade == "berger" then
		shaft(4.8, 0.5)
		right("block", { 0.18, 0.18, 0.7 }, { 0, 2.9, -0.28 }, WOOD, "Wood")
		right("block", { 0.18, 0.45, 0.18 }, { 0, 2.65, -0.62 }, WOOD, "Wood")
	elseif trade == "guerisseur" or trade == "conteur" then
		shaft(4.6, 0.4)
		right("ball", { 0.45, 0.45, 0.45 }, { 0, 2.85, 0 }, accent, "Glass")
		right("post", { 0.3, 0.14, 0.3 }, { 0, 2.58, 0 }, BRASS, "Metal")
	elseif trade == "pecheur" then
		right("post", { 0.1, 5.4, 0.1 }, { 0, 1.5, -0.5 }, WOOD, "Wood", { -14, 0, 0 })
		right("block", { 0.03, 2.2, 0.03 }, { 0, 3.05, -1.15 }, WHITE, "SmoothPlastic")
		left("ball", { 0.28, 1, 0.45 }, { 0, -0.7, 0 }, { 130, 160, 170 }, "Metal")
		left("wedge", { 0.1, 0.35, 0.35 }, { 0, -1.28, 0 }, { 110, 138, 150 }, "Metal")
	elseif trade == "poissonnier" then
		left("ball", { 0.35, 1.15, 0.52 }, { 0, -0.75, 0 }, { 138, 166, 176 }, "Metal")
		left("wedge", { 0.1, 0.4, 0.4 }, { 0, -1.42, 0 }, { 112, 138, 150 }, "Metal")
		right("block", { 0.08, 0.7, 0.3 }, { 0, -0.55, 0 }, IRON, "Metal")
	elseif trade == "scribe" then
		book()
		right("ball", { 0.1, 0.95, 0.26 }, { 0, 0.2, 0 }, WHITE, "Fabric", { 25, 0, 0 })
	elseif trade == "intendant" then
		scroll()
		right("post", { 0.12, 0.4, 0.12 }, { 0, -0.2, 0 }, BRASS, "Metal")
		right("block", { 0.34, 0.3, 0.06 }, { 0, -0.5, 0 }, BRASS, "Metal")
	elseif trade == "cartographe" then
		scroll()
		add(
			"UpperTorso",
			"post",
			{ 0.38, 2, 0.38 },
			{ 0.2, 0.15, 0.72 },
			leather,
			"Leather",
			{ 0, 0, -35 }
		)
	elseif trade == "crieur" then
		scroll()
		right("post", { 0.14, 0.4, 0.14 }, { 0, -0.2, 0 }, WOOD, "Wood")
		right("ball", { 0.55, 0.55, 0.55 }, { 0, -0.55, 0 }, BRASS, "Metal")
		right("post", { 0.66, 0.1, 0.66 }, { 0, -0.75, 0 }, BRASS, "Metal")
	elseif trade == "chasseur" then
		for _, half in { -1, 1 } do
			right(
				"post",
				{ 0.14, 1.75, 0.14 },
				{ 0, half * 0.8, -0.15 },
				WOOD,
				"Wood",
				{ half * -18, 0, 0 }
			)
		end
		right("block", { 0.03, 3.2, 0.03 }, { 0, 0, 0.13 }, WHITE, "SmoothPlastic")
		add(
			"UpperTorso",
			"post",
			{ 0.55, 1.6, 0.55 },
			{ 0.4, 0.15, 0.75 },
			leather,
			"Leather",
			{ 0, 0, -25 }
		)
		for i = -1, 1 do
			add(
				"UpperTorso",
				"block",
				{ 0.1, 0.5, 0.18 },
				{ 0.78 + i * 0.14, 1.05, 0.75 },
				accent,
				"Fabric",
				{ 0, 0, -25 }
			)
		end
	elseif trade == "palefrenier" then
		for i = 0, 2 do
			left(
				"post",
				{ 0.9 - i * 0.07, 0.14, 0.9 - i * 0.07 },
				{ 0, -0.25 - i * 0.15, 0 },
				STRAW
			)
		end
		right("block", { 0.4, 0.2, 0.8 }, { 0, -0.2, -0.1 }, WOOD, "Wood")
		right("block", { 0.36, 0.2, 0.72 }, { 0, -0.38, -0.1 }, STRAW, "Fabric")
	elseif trade == "tonnelier" then
		left("post", { 0.95, 1.15, 0.95 }, { -0.1, -0.45, 0 }, WOOD, "WoodPlanks")
		for i = -1, 1 do
			left("post", { 1.02, 0.1, 1.02 }, { -0.1, -0.45 + i * 0.42, 0 }, DARK_IRON, "Metal")
		end
		hammer()
	elseif trade == "ramoneur" then
		shaft(5, 0.8)
		right("ball", { 1, 0.7, 1 }, { 0, 3.5, 0 }, { 40, 38, 36 }, "Fabric")
		for i = 0, 2 do
			left("post", { 0.85, 0.1, 0.85 }, { 0, -0.2 - i * 0.12, 0 }, DARK_IRON, "Metal")
		end
	elseif trade == "couturier" then
		add("UpperTorso", "block", { 0.12, 1.4, 0.06 }, { -0.5, 0.1, -0.62 }, STRAW)
		add("UpperTorso", "block", { 0.12, 1.1, 0.06 }, { 0.5, 0.25, -0.62 }, STRAW)
		for _, side in { -1, 1 } do
			right(
				"block",
				{ 0.08, 0.75, 0.1 },
				{ 0, -0.45, -0.1 },
				IRON,
				"Metal",
				{ 0, 0, side * 16 }
			)
		end
	elseif trade == "potier" then
		left("ball", { 0.95, 0.9, 0.95 }, { 0, -0.5, 0 }, { 172, 94, 62 }, "Slate")
		left("post", { 0.45, 0.35, 0.45 }, { 0, -0.05, 0 }, { 172, 94, 62 }, "Slate")
		left("post", { 0.6, 0.1, 0.6 }, { 0, 0.13, 0 }, { 140, 72, 48 }, "Slate")
	elseif trade == "apothicaire" then
		for _, hand in { right, left } do
			hand("ball", { 0.45, 0.45, 0.45 }, { 0, -0.35, -0.1 }, accent, "Glass")
			hand("post", { 0.18, 0.3, 0.18 }, { 0, -0.05, -0.1 }, WHITE, "Glass")
			hand("post", { 0.22, 0.12, 0.22 }, { 0, 0.14, -0.1 }, WOOD, "Wood")
		end
	elseif trade == "fourreur" then
		left("ball", { 0.5, 1.5, 0.9 }, { -0.1, -0.7, 0 }, { 132, 100, 70 }, "Fabric")
		left("ball", { 0.35, 0.7, 0.4 }, { -0.1, -1.5, 0 }, { 214, 200, 176 }, "Fabric")
	elseif trade == "drapier" then
		left("post", { 0.45, 1.9, 0.45 }, { 0, 0.1, -0.2 }, accent, "Fabric", { 0, 0, 65 })
		left("post", { 0.14, 2.15, 0.14 }, { 0, 0.1, -0.2 }, WOOD, "Wood", { 0, 0, 65 })
	elseif trade == "colporteur" then
		add("UpperTorso", "block", { 1.7, 1.5, 0.8 }, { 0, -0.1, 0.95 }, leather, "Leather")
		add("UpperTorso", "post", { 0.65, 2.1, 0.65 }, { 0, 0.9, 0.95 }, accent, "Fabric", {
			0,
			0,
			90,
		})
		add("UpperTorso", "ball", { 0.55, 0.55, 0.55 }, { 0.95, -0.55, 0.95 }, IRON, "Metal")
		shaft(3.8, 0)
	elseif trade == "aubergiste" then
		right("post", { 0.55, 0.65, 0.55 }, { 0, -0.2, -0.15 }, WOOD, "WoodPlanks")
		right("post", { 0.6, 0.12, 0.6 }, { 0, 0.18, -0.15 }, WHITE, "SmoothPlastic")
		right("block", { 0.1, 0.4, 0.28 }, { 0.34, -0.2, -0.15 }, WOOD, "Wood")
	elseif trade == "chandelier" then
		left("post", { 0.7, 0.1, 0.7 }, { 0, -0.2, -0.1 }, BRASS, "Metal")
		left("post", { 0.2, 0.7, 0.2 }, { 0, 0.18, -0.1 }, PAPER, "SmoothPlastic")
		left("ball", { 0.14, 0.28, 0.14 }, { 0, 0.66, -0.1 }, GLOW, "Neon")
		for i = -1, 1 do
			right("post", { 0.12, 0.8, 0.12 }, { i * 0.16, -0.55, 0 }, PAPER, "SmoothPlastic")
		end
	else
		-- Tisserands et métiers sans objet propre : un panier.
		basket(accent)
	end
end

local APRONS: { [string]: Color } = {
	boulanger = WHITE,
	lavandier = LINEN,
	potier = { 150, 104, 74 },
	cordonnier = { 98, 66, 42 },
	jardinier = { 78, 104, 62 },
	tonnelier = { 112, 78, 48 },
	poissonnier = { 164, 182, 186 },
	aubergiste = LINEN,
	epicier = { 196, 180, 146 },
	quincaillier = { 90, 84, 78 },
	forgeron = { 74, 50, 34 },
	charpentier = { 134, 98, 62 },
	vannier = { 160, 132, 90 },
	chandelier = { 210, 190, 140 },
}

-- Petits détails qui différencient deux personnes au même métier.
local function addExtra(add: Add, kind: string, accent: Color, leather: Color)
	if kind == "lunettes" then
		for _, side in { -1, 1 } do
			add(
				"Head",
				"block",
				{ 0.26, 0.04, 0.04 },
				{ side * 0.21, -0.01, -0.65 },
				BRASS,
				"Metal"
			)
		end
		add("Head", "block", { 0.16, 0.04, 0.04 }, { 0, 0.08, -0.65 }, BRASS, "Metal")
	elseif kind == "boucles_oreilles" then
		for _, side in { -1, 1 } do
			add("Head", "ball", { 0.12, 0.18, 0.12 }, { side * 0.64, -0.24, -0.04 }, BRASS, "Metal")
		end
	elseif kind == "echarpe" then
		add("UpperTorso", "ball", { 1.3, 0.36, 1.25 }, { 0, 0.76, 0 }, accent, "Fabric")
		add("UpperTorso", "block", { 0.34, 0.95, 0.12 }, { 0.3, 0.18, -0.64 }, accent, "Fabric", {
			0,
			0,
			7,
		})
	elseif kind == "gilet" then
		for _, side in { -1, 1 } do
			add(
				"UpperTorso",
				"block",
				{ 0.66, 1.52, 0.08 },
				{ side * 0.66, -0.02, -0.54 },
				leather,
				"Leather"
			)
		end
	end
end

local ROBES: { [string]: boolean } = {
	scribe = true,
	conteur = true,
	apothicaire = true,
	guerisseur = true,
	intendant = true,
	drapier = true,
}

-- Couvre-chef imposé par le métier.
local UNIFORM: { [string]: string } = {
	boulanger = "toque",
	garde = "casque",
	veilleur = "capuche",
	fossoyeur = "capuche",
	ramoneur = "haut_de_forme",
	berger = "paille",
	pecheur = "paille",
	jardinier = "paille",
	lavandier = "fichu",
}

function NpcLook.describe(npc: Input): Look
	local random = randomFor(npc.id .. ":apparence")
	local function pick(list: { any }): any
		return list[random(#list)]
	end

	local trade = NpcLook.tradeOf(npc)
	local female = NpcLook.isFemale(npc)
	local skin: Color = pick(SKINS)
	local hair: Color = pick(HAIRS)
	local eye: Color = pick(EYES)
	local leather: Color = pick(LEATHERS)
	local accent: Color = pick(ACCENTS)
	local cloth = shade(npc.look.cloth, 0.72 + random(8) * 0.075)
	-- Couleurs de la ville : tirage à part, pour ne pas bouger le reste de l'apparence.
	local palette = if npc.place ~= nil then CITY_PALETTES[npc.place] else nil
	local cityRandom = randomFor(npc.id .. ":ville")
	if palette ~= nil and trade ~= "garde" and cityRandom(100) <= CITY_ACCENT_PERCENT then
		accent = palette.accents[cityRandom(#palette.accents)]
		cloth = {
			math.floor(cloth[1] * (1 - CITY_CLOTH_WEIGHT) + palette.base[1] * CITY_CLOTH_WEIGHT),
			math.floor(cloth[2] * (1 - CITY_CLOTH_WEIGHT) + palette.base[2] * CITY_CLOTH_WEIGHT),
			math.floor(cloth[3] * (1 - CITY_CLOTH_WEIGHT) + palette.base[3] * CITY_CLOTH_WEIGHT),
		}
	end
	-- Une personne sur quatre porte une étoffe teinte autrement que le veut son métier.
	if random(4) == 1 and trade ~= "garde" then
		local dye: Color = pick(ACCENTS)
		cloth = {
			math.floor((cloth[1] + dye[1]) / 2),
			math.floor((cloth[2] + dye[2]) / 2),
			math.floor((cloth[3] + dye[3]) / 2),
		}
	end
	local legs = shade(npc.look.legs, 0.75 + random(6) * 0.09)

	local hairStyle: string = pick(if female
		then { "long", "chignon", "queue", "tresse", "carre", "boucles", "couettes" }
		else {
			"court",
			"court",
			"herisse",
			"carre",
			"boucles",
			"queue",
			"long",
			"crete",
			"couronne",
			"chauve",
		})
	local beard: string = if female
		then "aucune"
		else pick({
			"aucune",
			"aucune",
			"aucune",
			"moustache",
			"bouc",
			"courte",
			"fournie",
			"longue",
		})

	local garment = if trade == "garde"
		then "armure"
		elseif ROBES[trade] or (female and random(5) <= 2) then "robe"
		else "tunique"

	local headwear: string = UNIFORM[trade]
		or (
			if trade == "chasseur"
				then pick({ "capuche", "beret" })
				elseif trade == "voyageur" then pick({ "chapeau", "capuche" })
				elseif female then pick({
					"aucun",
					"aucun",
					"aucun",
					"fichu",
					"chapeau",
					"beret",
				})
				else pick({ "aucun", "aucun", "aucun", "chapeau", "beret", "bonnet" })
		)

	local cape = trade == "garde"
		or trade == "voyageur"
		or trade == "veilleur"
		or trade == "chasseur"
		or trade == "fourreur"
		or trade == "intendant"
		or random(10) == 1

	-- Signature écrite à la main : elle passe après tous les tirages, donc le reste de l'apparence ne bouge pas.
	local signature = npc.signature
	if signature ~= nil then
		skin = signature.skin or skin
		hair = signature.hair or hair
		eye = signature.eye or eye
		cloth = signature.cloth or cloth
		legs = signature.legs or legs
		accent = signature.accent or accent
		hairStyle = signature.hairStyle or hairStyle
		beard = if female then "aucune" else signature.beard or beard
		headwear = signature.headwear or headwear
		garment = signature.garment or garment
		if signature.cape ~= nil then
			cape = signature.cape
		end
	end

	local gloves = trade == "garde"
		or trade == "forgeron"
		or trade == "chasseur"
		or trade == "jardinier"
		or trade == "fourreur"
		or random(6) == 1
	local shortSleeves = not gloves
		and garment == "tunique"
		and (trade == "forgeron" or trade == "porteur_eau" or random(3) == 1)

	local shirt = if trade == "garde" then IRON else cloth
	local sleeve = if trade == "garde" then DARK_IRON else shade(cloth, 0.82)
	if random(3) == 1 and trade ~= "garde" then
		sleeve = LINEN
	end
	local hands = if gloves then leather else skin
	local boots = shade(leather, 0.75)
	local forearm = if shortSleeves then skin else sleeve
	local skirtColor = if garment == "robe" then shade(cloth, 0.9) else legs
	local limbs: { [string]: Color } = {
		Head = skin,
		UpperTorso = shirt,
		LowerTorso = shirt,
		LeftUpperArm = sleeve,
		RightUpperArm = sleeve,
		LeftLowerArm = forearm,
		RightLowerArm = forearm,
		LeftHand = hands,
		RightHand = hands,
		LeftUpperLeg = skirtColor,
		RightUpperLeg = skirtColor,
		LeftLowerLeg = if garment == "robe" then skirtColor else boots,
		RightLowerLeg = if garment == "robe" then skirtColor else boots,
		LeftFoot = boots,
		RightFoot = boots,
	}

	-- Les pièces sont posées par ordre d'importance : au-delà du plafond, les dernières sautent.
	local parts: { Part } = {}
	local function add(
		limb: string,
		shape: string,
		size: { number },
		pos: { number },
		color: Color,
		material: string?,
		rot: { number }?
	)
		if #parts < NpcLook.maxParts then
			table.insert(parts, {
				limb = limb,
				shape = shape,
				size = size,
				pos = pos,
				rot = rot,
				color = color,
				material = material or "SmoothPlastic",
			})
		end
	end

	addFace(add, skin, hair, eye, female, random(3), random)
	local covered = headwear ~= "aucun"
	if headwear == "capuche" or headwear == "casque" then
		-- Les cheveux restent cachés, sauf une frange de côté.
		if female then
			for _, side in { -1, 1 } do
				add(
					"Head",
					"ball",
					{ 0.22, 0.9, 0.4 },
					{ side * 0.52, -0.3, -0.24 },
					hair,
					"Fabric"
				)
			end
		end
	else
		addHair(add, hairStyle, hair, covered, accent)
	end
	addBeard(add, beard, hair)
	addHeadwear(add, headwear, if random(2) == 1 then shade(cloth, 0.65) else leather, accent)

	-- Ceinture et boucle.
	local beltColor = if garment == "robe" then accent else leather
	add("LowerTorso", "block", { 2.14, 0.3, 1.14 }, { 0, 0.08, 0 }, beltColor, "Leather")
	add("LowerTorso", "block", { 0.38, 0.38, 0.1 }, { 0, 0.08, -0.6 }, BRASS, "Metal")

	addTool(add, trade, accent, leather)

	if garment == "robe" then
		add("LowerTorso", "block", { 2.12, 1, 1.16 }, { 0, -0.52, 0 }, skirtColor, "Fabric")
		add("LowerTorso", "block", { 2.34, 1.15, 1.34 }, { 0, -1.55, 0 }, skirtColor, "Fabric")
		add("LowerTorso", "block", { 2.4, 0.18, 1.4 }, { 0, -2.12, 0 }, accent, "Fabric")
	else
		-- Basques de la tunique, fendues sur le devant.
		for _, side in { -1, 1 } do
			add(
				"LowerTorso",
				"block",
				{ 1.06, 0.72, 1.14 },
				{ side * 0.55, -0.38, 0 },
				shade(shirt, 0.92),
				if trade == "garde" then "Metal" else "Fabric",
				{ 0, 0, side * 5 }
			)
		end
	end

	local apron = APRONS[trade]
	if apron ~= nil then
		add("UpperTorso", "block", { 1.25, 1.15, 0.1 }, { 0, -0.25, -0.58 }, apron, "Fabric")
		add("LowerTorso", "block", { 1.65, 1.4, 0.1 }, { 0, -0.65, -0.68 }, apron, "Fabric")
		add("UpperTorso", "block", { 0.85, 0.14, 0.1 }, { 0, 0.62, -0.57 }, leather, "Leather")
	end

	if trade == "garde" then
		-- Plastron, tabard aux couleurs de la garde et épaulières.
		add("UpperTorso", "block", { 0.95, 1.5, 0.12 }, { 0, -0.1, -0.56 }, cloth, "Fabric")
		add("UpperTorso", "ball", { 0.42, 0.42, 0.16 }, { 0, 0.15, -0.64 }, BRASS, "Metal")
		for _, side in { -1, 1 } do
			local limb = if side < 0 then "LeftUpperArm" else "RightUpperArm"
			add(limb, "ball", { 1.3, 0.75, 1.3 }, { side * 0.08, 0.45, 0 }, IRON, "Metal")
		end
	elseif apron == nil then
		-- Col à deux pointes.
		local collar = if random(2) == 1 then LINEN else accent
		for _, side in { -1, 1 } do
			add(
				"UpperTorso",
				"block",
				{ 0.62, 0.2, 0.12 },
				{ side * 0.28, 0.66, -0.55 },
				collar,
				"Fabric",
				{ 0, 0, side * 28 }
			)
		end
	end

	-- Un groupe de pièces n'est posé que s'il tient en entier : pas de manche ou de botte seule.
	local function room(count: number): boolean
		return #parts + count <= NpcLook.maxParts
	end

	local extras: { string } = {}
	local function extra(kind: string, count: number, percent: number)
		if random(100) <= percent and room(count) then
			addExtra(add, kind, accent, leather)
			table.insert(extras, kind)
		end
	end
	if signature ~= nil and signature.extras ~= nil then
		for _, kind in signature.extras do
			if room(3) then
				addExtra(add, kind, accent, leather)
				table.insert(extras, kind)
			end
		end
	end
	extra("lunettes", 3, if signature ~= nil then 0 else 14)
	if female then
		extra("boucles_oreilles", 2, if signature ~= nil then 0 else 30)
	end
	if trade ~= "garde" then
		if garment == "tunique" and apron == nil then
			extra("gilet", 2, if signature ~= nil then 0 else 30)
		end
		extra("echarpe", 2, if signature ~= nil then 0 else 22)
	end

	cape = cape and room(3)
	if cape then
		local capeColor = if trade == "fourreur"
			then { 128, 100, 72 }
			elseif trade == "garde" then shade(cloth, 0.8)
			else shade(accent, 0.7)
		add("UpperTorso", "block", { 2.15, 1.7, 0.14 }, { 0, -0.15, 0.62 }, capeColor, "Fabric")
		add(
			"UpperTorso",
			"block",
			{ 2.35, 1.7, 0.14 },
			{ 0, -1.75, 0.76 },
			capeColor,
			"Fabric",
			{ -9, 0, 0 }
		)
		add(
			"UpperTorso",
			"ball",
			{ 2.35, 0.5, 1.4 },
			{ 0, 0.72, 0.08 },
			if trade == "fourreur" then { 214, 200, 176 } else capeColor,
			"Fabric"
		)
	end

	-- Sacoche en bandoulière.
	local satchel = trade == "guerisseur"
		or trade == "herboriste"
		or trade == "voyageur"
		or random(4) == 1
	if satchel and room(3) then
		add("LowerTorso", "block", { 0.38, 0.7, 0.8 }, { -1.2, -0.3, 0 }, leather, "Leather")
		add(
			"LowerTorso",
			"block",
			{ 0.44, 0.3, 0.86 },
			{ -1.2, -0.04, 0 },
			shade(leather, 0.8),
			"Leather"
		)
		add(
			"UpperTorso",
			"block",
			{ 0.18, 2.3, 1.12 },
			{ 0, -0.05, 0 },
			shade(leather, 0.9),
			"Leather",
			{ 0, 0, 48 }
		)
	end

	-- Détails : revers des bottes et des manches.
	if garment ~= "robe" and room(2) then
		for _, limb in { "LeftLowerLeg", "RightLowerLeg" } do
			add(limb, "block", { 1.14, 0.26, 1.14 }, { 0, 0.34, 0 }, leather, "Leather")
		end
	end
	local cuff = if gloves then shade(leather, 1.15) else accent
	if room(2) then
		for _, limb in { "LeftLowerArm", "RightLowerArm" } do
			add(limb, "block", { 1.12, 0.22, 1.12 }, { 0, -0.38, 0 }, cuff, "Fabric")
		end
	end

	return {
		trade = trade,
		female = female,
		hairStyle = hairStyle,
		beard = beard,
		headwear = headwear,
		garment = garment,
		cape = cape,
		extras = extras,
		skin = skin,
		hair = hair,
		cloth = cloth,
		limbs = limbs,
		parts = parts,
	}
end

return NpcLook
