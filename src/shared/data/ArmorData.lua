--!strict
-- Catalogue des 108 pièces d'armure : 3 matières (tissu, cuir, plaque) x 3 emplacements (casque,
-- plastron, bottes) x 12 thèmes. Chaque pièce a UNE capacité propre (dégâts, soin, soutien, contrôle,
-- affaiblissement) dont la forme dépend de l'emplacement et de la matière, et la saveur du thème.
-- Les capacités suivent le format de SkillData (même moteur : recharge, zones, effets), sous la classe
-- fictive « armure ». Données uniquement ; le serveur décide, le client joue les effets (FxData.armor).

export type Effect = {
	type: string,
	duration: number?,
	magnitude: number?,
	multiplier: number?,
	interval: number?,
}

export type Piece = {
	id: string,
	name: string,
	material: string,
	slot: string,
	theme: string,
	index: number,
	armorType: string, -- leger | moyen | lourd (auras : ArmorVfx)
	level: number, -- niveau d'objet (même échelle que les armes : 1 à 26)
	price: number, -- prix de base (rareté commune) chez l'armurier
	setId: string, -- tenue : matière + thème (3 pièces : casque, plastron, bottes)
	setName: string,
	skillId: string,
	skillName: string,
	skillText: string,
}

local ArmorData = {}

ArmorData.slots = { "casque", "plastron", "bottes" }
ArmorData.materials = { "tissu", "cuir", "plaque" }
ArmorData.armorTypes = { tissu = "leger", cuir = "moyen", plaque = "lourd" } :: { [string]: string }

-- Noms par matière et emplacement.
local NOUNS: { [string]: { [string]: string } } = {
	tissu = { casque = "Capuche", plastron = "Robe", bottes = "Sandales" },
	cuir = { casque = "Coiffe", plastron = "Veste", bottes = "Bottes" },
	plaque = { casque = "Heaume", plastron = "Cuirasse", bottes = "Solerets" },
}

-- 12 thèmes : identifiant (aussi la palette de Themes), complément de nom et effet de saveur.
ArmorData.themes = {
	{ id = "braise", of = "de braise", flavour = "burn" },
	{ id = "givre", of = "de givre", flavour = "slow" },
	{ id = "foudre", of = "de foudre", flavour = "stun" },
	{ id = "ombre", of = "d'ombre", flavour = "lifesteal" },
	{ id = "lumiere", of = "de lumière", flavour = "regen" },
	{ id = "sang", of = "de sang", flavour = "bleed" },
	{ id = "vent", of = "de vent", flavour = "power" },
	{ id = "nature", of = "des bois", flavour = "shield" },
	{ id = "pierre", of = "de pierre", flavour = "guard" },
	{ id = "acier", of = "d'acier", flavour = "power" },
	{ id = "arcane", of = "des runes", flavour = "lifesteal" },
	{ id = "venin", of = "de venin", flavour = "bleed" },
} :: { { id: string, of: string, flavour: string } }

-- Forme de la capacité de chaque (emplacement, matière) : nom de base, gabarit et texte.
type Shape = {
	name: string,
	kind: string, -- damage | heal | support
	shape: any,
	multiplier: number,
	cooldown: number,
	pose: string,
	windup: number,
	duration: number,
	text: string,
	base: { Effect },
}

local FORMS: { [string]: { [string]: Shape } } = {
	casque = {
		tissu = {
			name = "Trait",
			kind = "damage",
			shape = { kind = "single", range = 45 },
			multiplier = 1.6,
			cooldown = 8,
			pose = "cast",
			windup = 0.3,
			duration = 0.7,
			text = "Un trait lancé sur la cible la plus proche du viseur",
			base = {},
		},
		cuir = {
			name = "Regard",
			kind = "damage",
			shape = { kind = "cone", range = 16, angle = 90 },
			multiplier = 1.1,
			cooldown = 10,
			pose = "raise",
			windup = 0.25,
			duration = 0.6,
			text = "Une onde devant vous qui entrave les ennemis",
			base = {},
		},
		plaque = {
			name = "Cri",
			kind = "damage",
			shape = { kind = "circle", range = 0, radius = 12 },
			multiplier = 1.0,
			cooldown = 14,
			pose = "slam",
			windup = 0.35,
			duration = 0.8,
			text = "Un cri qui étourdit les ennemis autour de vous",
			base = { { type = "stun", duration = 1.2 } },
		},
	},
	plastron = {
		tissu = {
			name = "Bénédiction",
			kind = "heal",
			shape = { kind = "circle", range = 0, radius = 14 },
			multiplier = 1.4,
			cooldown = 14,
			pose = "raise",
			windup = 0.4,
			duration = 0.9,
			text = "Soigne les alliés proches et vous",
			base = {},
		},
		cuir = {
			name = "Posture",
			kind = "support",
			shape = { kind = "self" },
			multiplier = 0,
			cooldown = 18,
			pose = "guard",
			windup = 0.2,
			duration = 0.6,
			text = "Vos prochains coups frappent plus fort",
			base = { { type = "power", magnitude = 0.25, duration = 7 } },
		},
		plaque = {
			name = "Rempart",
			kind = "support",
			shape = { kind = "self" },
			multiplier = 0,
			cooldown = 20,
			pose = "guard",
			windup = 0.2,
			duration = 0.7,
			text = "Vous protège d'un bouclier et réduit les dégâts",
			base = { { type = "shield", multiplier = 1.5, duration = 8 } },
		},
	},
	bottes = {
		tissu = {
			name = "Pas",
			kind = "support",
			shape = { kind = "self" },
			multiplier = 0,
			cooldown = 12,
			pose = "cast",
			windup = 0.15,
			duration = 0.5,
			text = "Un souffle qui vous régénère",
			base = { { type = "regen", multiplier = 0.4, duration = 6, interval = 1 } },
		},
		cuir = {
			name = "Embuscade",
			kind = "damage",
			shape = { kind = "line", range = 22, width = 5 },
			multiplier = 1.8,
			cooldown = 9,
			pose = "thrust",
			windup = 0.2,
			duration = 0.5,
			text = "Une attaque en ligne droite devant vous",
			base = {},
		},
		plaque = {
			name = "Piétinement",
			kind = "damage",
			shape = { kind = "circle", range = 0, radius = 11 },
			multiplier = 1.3,
			cooldown = 13,
			pose = "slam",
			windup = 0.35,
			duration = 0.8,
			text = "Un coup de talon qui secoue tout autour de vous",
			base = {},
		},
	},
}

-- Effet de saveur selon le thème et la forme : toujours un effet de la liste fermée de Skills.lua.
local function flavour(theme: string, kind: string, index: number): Effect?
	local scale = 1 + (index % 4) * 0.1
	if theme == "burn" then
		return if kind == "support"
			then { type = "power", magnitude = 0.15 * scale, duration = 6 }
			else { type = "burn", multiplier = 0.3 * scale, duration = 4, interval = 1 }
	elseif theme == "slow" then
		return if kind == "support"
			then { type = "guard", magnitude = 0.15 * scale, duration = 6 }
			else { type = "slow", magnitude = math.min(0.6, 0.3 * scale), duration = 4 }
	elseif theme == "stun" then
		return if kind == "support"
			then { type = "power", magnitude = 0.2 * scale, duration = 5 }
			else { type = "stun", duration = 0.8 * scale }
	elseif theme == "lifesteal" then
		return { type = "lifesteal", magnitude = math.min(0.5, 0.2 * scale) }
	elseif theme == "regen" then
		return { type = "regen", multiplier = 0.3 * scale, duration = 5, interval = 1 }
	elseif theme == "bleed" then
		return if kind == "support"
			then { type = "lifesteal", magnitude = math.min(0.5, 0.15 * scale) }
			else { type = "bleed", multiplier = 0.3 * scale, duration = 4, interval = 1 }
	elseif theme == "power" then
		return { type = "power", magnitude = 0.2 * scale, duration = 6 }
	elseif theme == "shield" then
		return { type = "shield", multiplier = 0.8 * scale, duration = 6 }
	elseif theme == "guard" then
		return { type = "guard", magnitude = math.min(0.5, 0.2 * scale), duration = 6 }
	end
	return nil
end

local function describe(effect: Effect?): string
	if effect == nil then
		return ""
	end
	local names: { [string]: string } = {
		burn = ", enflamme",
		slow = ", ralentit",
		stun = ", étourdit",
		lifesteal = ", vous rend de la vie",
		regen = ", régénère",
		bleed = ", fait saigner",
		power = ", renforce vos coups",
		shield = ", ajoute un bouclier",
		guard = ", réduit les dégâts subis",
	}
	return names[effect.type] or ""
end

local SLOT_PRICE: { [string]: number } = { casque = 0.8, plastron = 1.4, bottes = 0.8 }

ArmorData.pieces = {} :: { Piece }
ArmorData.byId = {} :: { [string]: Piece }
-- Tenues complètes : setId -> { casque, plastron, bottes } (identifiants de pièces).
ArmorData.sets = {} :: { [string]: { [string]: string } }
-- Capacités au format SkillData, sous la classe fictive « armure ».
local defs: { any } = {}

for _, material in ArmorData.materials do
	for _, slot in ArmorData.slots do
		for index, theme in ArmorData.themes do
			local form = FORMS[slot][material]
			local id = `armure_{material}_{slot}_{string.format("%02d", index)}`
			local skillId = `armure.{id}`
			local extra = flavour(theme.flavour, form.kind, index)
			local effects: { Effect } = table.clone(form.base)
			if extra then
				table.insert(effects, extra)
			end
			local skillName = `{form.name} {theme.of}`
			local piece: Piece = {
				id = id,
				name = `{NOUNS[material][slot]} {theme.of}`,
				material = material,
				slot = slot,
				theme = theme.id,
				index = index,
				armorType = ArmorData.armorTypes[material],
				level = index * 2,
				price = 40 + index * 2 * 22 * (SLOT_PRICE[slot] or 1),
				setId = `{material}_{theme.id}`,
				setName = `Tenue {theme.of} ({material})`,
				skillId = skillId,
				skillName = skillName,
				skillText = form.text .. describe(extra) .. ".",
			}
			table.insert(ArmorData.pieces, piece)
			ArmorData.sets[piece.setId] = ArmorData.sets[piece.setId] or {}
			ArmorData.sets[piece.setId][slot] = id
			ArmorData.byId[id] = piece
			table.insert(defs, {
				id = skillId,
				classId = "armure",
				name = skillName,
				description = piece.skillText,
				kind = form.kind,
				level = 1,
				cost = 0,
				cooldown = form.cooldown + (index % 3),
				shape = table.clone(form.shape),
				stat = if material == "tissu"
					then "Intelligence"
					elseif material == "cuir" then "Agilite"
					else "Force",
				multiplier = if form.multiplier > 0
					then form.multiplier * (1 + (index % 5) * 0.04)
					else 0,
				effects = effects,
				animation = {
					pose = form.pose,
					windup = form.windup,
					duration = form.duration,
					effect = "ring",
					particles = 24,
					color = { 200, 200, 210 },
				},
			})
		end
	end
end

-- Données au format de SkillData, pour une seconde instance de Skills.new (aucune énergie requise).
ArmorData.skillData = {
	resource = { max = 100, regenPerSecond = 6 },
	rangeTolerance = 4,
	classes = { armure = defs },
}

function ArmorData.piece(id: any): Piece?
	if type(id) ~= "string" then
		return nil
	end
	return ArmorData.byId[id]
end

return ArmorData
