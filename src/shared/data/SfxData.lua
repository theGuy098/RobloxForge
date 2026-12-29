--!strict
-- Bruitages, ambiances et musiques : sons, recettes ("cues") et règles pures (aucun appel Roblox).
--
-- Provenance, vérifiée le 2026-12-10 :
--  * "rbxassetid://" : MarketplaceService:GetProductInfo renvoie un audio (AssetTypeId 3) dont le
--    créateur est le compte officiel « Roblox » (UserId 1). `name` est le nom publié de l'asset.
--  * "rbxasset://sounds/" : fichier présent dans content/sounds de l'installation Roblox.
-- N'ajouter aucun son sans la même vérification.
-- Le catalogue officiel n'a ni crépitement de feu ni grillons : le feu de camp est fait de petits
-- claquements graves et rapprochés, la nuit d'un vent lent sans oiseaux.
-- Les pas sont laissés aux sons de personnage de Roblox.

export type Sound = { asset: string, name: string, creator: string }
export type Part = {
	sound: string,
	volume: number,
	pitch: number?,
	delay: number?,
	-- Coupe le son après ce nombre de secondes.
	length: number?,
}
export type Cue = { Part }

local function roblox(id: number, name: string): Sound
	return { asset = `rbxassetid://{id}`, name = name, creator = "Roblox" }
end

local function builtin(file: string): Sound
	return { asset = `rbxasset://sounds/{file}`, name = file, creator = "Roblox (intégré)" }
end

local sounds: { [string]: Sound } = {
	slash = roblox(12222216, "swordslash.wav"),
	lunge = roblox(12222208, "swordlunge.wav"),
	unsheath = roblox(12222225, "unsheath.wav"),
	swoosh = roblox(12222200, "swoosh.wav"),
	hit = roblox(12222046, "hit.wav"),
	sling = roblox(12222103, "Rubber band sling shot.wav"),
	rubber = roblox(12222106, "Rubber band.wav"),
	rocket = roblox(12222132, "Shoulder fired rocket.wav"),
	rocketWhoosh = roblox(12222095, "Rocket whoosh 01.wav"),
	collide = roblox(12221984, "collide.wav"),
	glass = roblox(12222005, "glassbreak.wav"),
	lightning = roblox(12222019, "HalloweenLightning.wav"),
	splat = roblox(12222152, "splat.wav"),
	snap = roblox(12222140, "snap.wav"),
	groan = roblox(12222242, "uuhhh.wav"),
	victory = roblox(12222253, "victory.wav"),
	ping = roblox(12221990, "electronicpingshort.wav"),
	flash = roblox(12221996, "flashbulb.wav"),
	cannon = roblox(3149249837, "Cannon_Explode"),
	roar = roblox(9120031442, "Thunder With Lion Roar Searing Blast Growl 3 (SFX)"),
	caw = roblox(96100733, "Craw5"),
	water = roblox(103840356233584, "Water_Plants_01"),
	coins = roblox(127645268874265, "CoinTransfer_01"),
	click = roblox(15675032796, "Roblox_UI_Small_Click"),
	paper = roblox(15675037413, "Roblox_UI_Paper_Swipe"),
	close = roblox(15675081158, "Roblox_UI_Cute_Goodbye"),
	stinger = roblox(15675043410, "Roblox_UI_Tonal_Stinger"),
	whoosh = roblox(15675024286, "Roblox_UI_Whoosh_01"),
	aura = roblox(17208327798, "Roblox GUI - Aura"),
	equip = roblox(17208323435, "Roblox GUI - Equip"),
	notify = roblox(17208361335, "Roblox GUI - Notification High"),
	drip = roblox(75232856473344, "WellWater_DrippyLoop_01"),
	bird1 = roblox(79205036324023, "BirdHello_01"),
	bird2 = roblox(99631809815420, "BirdHello_02"),
	bird3 = roblox(106557401612525, "BirdHello_03"),
	wind = roblox(15675021174, "Roblox_UI_Loop_Air_Whooshes"),
	door = roblox(365551881, "SlidingDoor"),
	cupboard = roblox(365551423, "CupboardOpenClose"),
	musicMenu = roblox(15675069601, "Roblox_UI_Loop_Calm_Music"),
	musicExplore = roblox(130053244401794, "TutorialMusic_01"),
	explosion = builtin("impact_explosion_03.mp3"),
	thud = builtin("action_jump_land.mp3"),
	ouch = builtin("ouch.ogg"),
}

local function p(
	sound: string,
	volume: number,
	pitch: number?,
	delay: number?,
	length: number?
): Part
	return { sound = sound, volume = volume, pitch = pitch, delay = delay, length = length }
end

-- Coups d'armes, par catégorie de WeaponCatalog.
local weapons: { [string]: Cue } = {
	epees = { p("slash", 0.6) },
	haches = { p("slash", 0.7, 0.72), p("thud", 0.35, 0.8, 0.08) },
	lances = { p("lunge", 0.6, 1.05) },
	dagues = { p("slash", 0.45, 1.4) },
	arcs = { p("sling", 0.6, 1.15) },
	arbaletes = { p("rubber", 0.6, 0.8), p("snap", 0.4, 0.9) },
	batons_feu = { p("rocket", 0.35, 1.2, nil, 0.9) },
	batons_givre = { p("glass", 0.3, 1.5, nil, 0.8) },
	batons_lumiere = { p("flash", 0.4, 1.2), p("ping", 0.25, 1.4) },
	batons_damnes = { p("swoosh", 0.5, 0.6), p("groan", 0.15, 0.5) },
	masses = { p("swoosh", 0.5, 0.7), p("collide", 0.55, 0.7, 0.1) },
	fleaux = { p("swoosh", 0.55, 0.85), p("collide", 0.45, 1.1, 0.12) },
}

local impact: Cue = { p("hit", 0.45, 1, 0.1) }
local critical: Cue = { p("hit", 0.7, 0.75, 0.08), p("ping", 0.45, 1.7, 0.1) }

-- Compétences, par famille.
local skills: { [string]: Cue } = {
	feu = { p("rocket", 0.45, 0.8, nil, 1.1), p("explosion", 0.3, 1.2, 0.25, 1.2) },
	givre = { p("glass", 0.45, 1.25, nil, 1.2), p("whoosh", 0.4, 1.4) },
	foudre = { p("lightning", 0.4, 1.2, nil, 1.3) },
	soin = { p("aura", 0.55, 1.15), p("water", 0.25, 1.3, 0.1, 1) },
	choc = { p("swoosh", 0.45, 0.6), p("explosion", 0.4, 0.75, 0.3, 1) },
	tranche = { p("unsheath", 0.45, 1.15), p("slash", 0.6, 0.9, 0.12) },
	tir = { p("sling", 0.65, 0.95), p("whoosh", 0.35, 1.3, 0.1) },
	ombre = { p("rocketWhoosh", 0.3, 0.55, nil, 1), p("groan", 0.2, 0.45, 0.1) },
	magie = { p("flash", 0.4, 0.85), p("aura", 0.35, 1.4, 0.08) },
	renfort = { p("equip", 0.55, 0.9), p("aura", 0.3, 0.8, 0.12) },
}

local monsters: { [string]: Cue } = {
	attack = { p("swoosh", 0.4, 0.65), p("splat", 0.3, 0.8, 0.12) },
	death = { p("splat", 0.55, 0.7), p("groan", 0.2, 0.7, 0.05) },
	bossAttack = { p("roar", 0.35, 1.3, nil, 1), p("thud", 0.55, 0.6, 0.2) },
	bossSpecial = { p("roar", 0.7, 0.9, nil, 3), p("explosion", 0.4, 0.6, 0.5, 1.5) },
	bossDeath = { p("roar", 0.6, 0.65, nil, 3.5), p("cannon", 0.35, 0.7, 0.4, 2.5) },
}

-- Cris propres à quelques monstres, ajoutés à leur attaque.
local voices: { [string]: Part } = {
	mouette_charognarde = p("caw", 0.4, 1.35),
	vautour_des_ruines = p("caw", 0.45, 0.8),
	chouette_grise = p("caw", 0.35, 0.65),
}

-- Armure d'un joueur : "hit", "block", "break" (voir VfxRules.armorEvent).
local armor: { [string]: Cue } = {
	hit = { p("hit", 0.5, 0.85), p("ouch", 0.35, 1) },
	block = { p("collide", 0.6, 1.25) },
	["break"] = { p("glass", 0.6, 0.9, nil, 1.5), p("thud", 0.4, 0.8) },
}

-- Capacités d'armure : socle par emplacement, couche par thème (ordre de ArmorData.themes).
local ARMOR_SKILL_BASE: { [string]: Cue } = {
	casque = { p("flash", 0.4, 1.1), p("whoosh", 0.3, 1.3, 0.05) },
	plastron = { p("aura", 0.45, 1), p("ping", 0.25, 1.4, 0.1) },
	bottes = { p("explosion", 0.35, 0.8, nil, 1.2), p("thud", 0.6, 0.6) },
}
local ARMOR_SKILL_THEME: { Part } = {
	p("rocket", 0.4, 0.8, nil, 1.1),
	p("glass", 0.45, 1.25),
	p("lightning", 0.45, 1),
	p("groan", 0.45, 0.7),
	p("ping", 0.45, 1.2),
	p("slash", 0.45, 0.9),
	p("whoosh", 0.45, 1.1),
	p("equip", 0.45, 1),
	p("thud", 0.5, 0.9),
	p("collide", 0.45, 1.2),
	p("flash", 0.45, 0.8),
	p("splat", 0.45, 1),
}

-- Combat piloté par les données : frappes, impacts, défense, et couche propre à chaque thème.
local combat: { [string]: Cue } = {
	swingLight = { p("swoosh", 0.3, 1.3) },
	swingHeavy = { p("lunge", 0.45, 0.78), p("swoosh", 0.3, 0.65) },
	slashLight = { p("slash", 0.5, 1.15) },
	slashHeavy = { p("slash", 0.65, 0.78), p("swoosh", 0.35, 0.6) },
	shoot = { p("sling", 0.55, 1.2) },
	shootHeavy = { p("sling", 0.65, 0.85), p("whoosh", 0.35, 1.2) },
	bolt = { p("rubber", 0.55, 0.85), p("snap", 0.4, 0.9) },
	cast = { p("flash", 0.3, 1.2) },
	castHeavy = { p("flash", 0.4, 0.8), p("aura", 0.35, 0.9) },
	hit = { p("hit", 0.5, 1.05) },
	hitHeavy = { p("hit", 0.65, 0.75), p("collide", 0.35, 0.7) },
	critical = { p("hit", 0.7, 0.75), p("ping", 0.35, 1.7) },
	quake = { p("explosion", 0.35, 0.8, nil, 1.2), p("thud", 0.6, 0.6) },
	reload = { p("snap", 0.3, 1.4), p("cupboard", 0.25, 1.5, 0.12, 0.6) },
	charge = { p("aura", 0.3, 1.3) },
	dodge = { p("swoosh", 0.35, 0.95) },
	guard = { p("unsheath", 0.3, 1.3) },
	block = { p("collide", 0.55, 1.35) },
	parry = { p("collide", 0.6, 1.7), p("ping", 0.5, 1.2) },
	draw = { p("unsheath", 0.4, 1) },
	feu = { p("rocket", 0.18, 1.5, nil, 0.6) },
	glace = { p("glass", 0.16, 1.6, nil, 0.6) },
	sacre = { p("ping", 0.16, 1.5) },
	sombre = { p("swoosh", 0.3, 0.45) },
	foudre = { p("lightning", 0.18, 1.5, nil, 0.7) },
	vent = { p("whoosh", 0.22, 1.35) },
	bois = { p("snap", 0.25, 0.75) },
	pierre = { p("thud", 0.3, 1.1) },
	-- Thèmes « acier » : choc métallique net, puis tintement (était vide, donc muet).
	metal = { p("collide", 0.5, 1.45), p("ping", 0.3, 1.6, 0.05) },
}

local ui: { [string]: Cue } = {
	click = { p("click", 0.5) },
	open = { p("paper", 0.55) },
	close = { p("close", 0.35) },
	reward = { p("coins", 0.55, 1, nil, 2) },
	level = { p("victory", 0.6), p("stinger", 0.5, 1, 0.35) },
	notice = { p("notify", 0.4) },
}

-- Boucles d'ambiance et leur volume plein.
local loops: { [string]: Part } = {
	vent = p("wind", 0.12, 0.6),
	eau = p("drip", 0.5, 1),
}

-- Sons ponctuels d'ambiance, tirés au hasard toutes les `min` à `max` secondes.
local scatter: { [string]: { min: number, max: number, parts: { Part } } } = {
	oiseaux = {
		min = 4,
		max = 11,
		parts = { p("bird1", 0.3), p("bird2", 0.3), p("bird3", 0.3) },
	},
	ville = {
		min = 7,
		max = 16,
		parts = {
			p("door", 0.12, 0.8),
			p("cupboard", 0.1, 0.9, nil, 2),
			p("coins", 0.08, 1.1, nil, 1.5),
		},
	},
	feu = {
		min = 0.08,
		max = 0.45,
		parts = { p("snap", 0.18, 0.45), p("snap", 0.1, 0.7), p("snap", 0.14, 0.58) },
	},
}

local music: { [string]: Part } = {
	menu = p("musicMenu", 0.45),
	exploration = p("musicExplore", 0.28),
}

local SfxData = {
	sounds = sounds,
	weapons = weapons,
	impact = impact,
	critical = critical,
	skills = skills,
	monsters = monsters,
	voices = voices,
	armor = armor,
	combat = combat,
	ui = ui,
	loops = loops,
	scatter = scatter,
	music = music,
	defaults = { VolumeMusique = 0.5, VolumeEffets = 0.8 },
	limits = {
		pc = { maxVoices = 20, maxDistance = 120 },
		mobile = { maxVoices = 12, maxDistance = 90 },
		-- Voix réservées en plus aux sons du joueur local et de l'interface.
		ownBonus = 6,
		-- Délai minimal entre deux déclenchements du même son.
		minInterval = 0.05,
	},
	pitchSpread = 0.06,
	fadeSeconds = 2.5,
	-- Hameaux du monde construit, en plus des villes de ContinentData.
	hamlets = {
		{ x = -636, z = 58495, radius = 190 },
		{ x = -9, z = 58049, radius = 110 },
	},
	fireRange = 45,
	waterRange = 60,
}

-- Réglage du menu : nombre entre 0 et 1, sinon la valeur par défaut.
function SfxData.volume(value: any, default: number): number
	if type(value) ~= "number" or value ~= value then
		return default
	end
	return math.clamp(value, 0, 1)
end

-- Variation légère de hauteur ; `random` est entre 0 et 1.
function SfxData.pitch(base: number, spread: number, random: number): number
	return base * (1 + spread * (random * 2 - 1))
end

-- `ambient` : son d'ambiance, qui ne prend jamais plus de la moitié des voix.
function SfxData.canPlay(
	mobile: boolean,
	distance: number,
	active: number,
	own: boolean,
	ambient: boolean?
): boolean
	local limit = if mobile then SfxData.limits.mobile else SfxData.limits.pc
	if own then
		return active < limit.maxVoices + SfxData.limits.ownBonus
	end
	local allowed = if ambient then limit.maxVoices // 2 else limit.maxVoices
	return distance <= limit.maxDistance and active < allowed
end

-- Avance d'un pas de fondu de `current` vers `target`.
function SfxData.fade(current: number, target: number, dt: number, seconds: number): number
	local step = dt / math.max(seconds, 0.01)
	if current < target then
		return math.min(target, current + step)
	end
	return math.max(target, current - step)
end

local CLASS_FAMILY: { [string]: string } = {
	pyromancien = "feu",
	flamme_liee = "feu",
	prophete_des_cendres = "feu",
	cryomancien = "givre",
	sentinelle_de_givre = "givre",
	archimage_des_eclats = "givre",
	tempete_d_acier = "foudre",
	occultiste = "ombre",
	chasseur_d_ombres = "ombre",
	ombre_des_archives = "ombre",
}

local MAGIC_STATS: { [string]: boolean } = { Intelligence = true, Esprit = true }

-- Famille sonore d'une compétence de SkillData.
function SfxData.skillFamily(skill: any): string
	if skill.kind == "heal" then
		return "soin"
	end
	local effects: { [string]: boolean } = {}
	for _, effect in skill.effects or {} do
		effects[effect.type] = true
	end
	if effects.burn then
		return "feu"
	end
	if skill.kind == "support" then
		return "renfort"
	end
	local byClass = CLASS_FAMILY[skill.classId]
	if byClass then
		return byClass
	end
	local pose = skill.animation and skill.animation.pose
	if pose == "slam" or (pose == "overhead" and effects.stun) then
		return "choc"
	end
	if MAGIC_STATS[skill.stat] then
		return "magie"
	end
	if pose == "shoot" or pose == "aim" or (pose == "cast" and skill.stat ~= "Force") then
		return "tir"
	end
	return "tranche"
end

local function join(first: Cue, second: Cue): Cue
	local result = table.clone(first)
	for _, part in second do
		table.insert(result, part)
	end
	return result
end

-- Recette d'un événement "weapon" (clé "attack_<cat>" ou "critical_<cat>").
function SfxData.weaponCue(key: string, touched: boolean): Cue?
	local kind, category = string.match(key, "^(%a+)_(.+)$")
	local base = category and weapons[category]
	if base == nil then
		return nil
	end
	if kind == "critical" then
		return join(base, critical)
	end
	return if touched then join(base, impact) else base
end

-- Recette d'un événement "monster" (clé "attack_<id>", "death_<id>" ou "special_<id>").
function SfxData.monsterCue(key: string, bosses: { [string]: boolean }): Cue?
	local event, id = string.match(key, "^(%a+)_(.+)$")
	if event == nil or id == nil then
		return nil
	end
	local boss = bosses[id] == true
	if event == "special" then
		return monsters.bossSpecial
	elseif event == "death" then
		return if boss then monsters.bossDeath else monsters.death
	elseif event == "attack" then
		local base = if boss then monsters.bossAttack else monsters.attack
		local voice = voices[id]
		return if voice then join(base, { voice }) else base
	end
	return nil
end

-- Recette d'un événement "armor" (clé "<hit|block|break>_<type>").
function SfxData.armorCue(key: string): Cue?
	local event = string.match(key, "^(%a+)_")
	if event == "skill" then
		-- "skill_armure_<matière>_<emplacement>_<NN>" : socle selon l'emplacement, couche selon le thème.
		local material, slot, number = string.match(key, "^skill_armure_(%a+)_(%a+)_(%d+)$")
		if material == nil then
			return nil
		end
		local base = ARMOR_SKILL_BASE[slot :: string] or ARMOR_SKILL_BASE.casque
		local cue: Cue = table.clone(base)
		table.insert(cue, ARMOR_SKILL_THEME[tonumber(number) or 1] or ARMOR_SKILL_THEME[1])
		if material == "plaque" then
			table.insert(cue, p("thud", 0.5, 0.7, 0.05))
		end
		return cue
	end
	return if event then armor[event] else nil
end

function SfxData.bossIds(bestiary: any): { [string]: boolean }
	local ids: { [string]: boolean } = {}
	for _, zone in bestiary.zones do
		for _, boss in zone.bosses or {} do
			ids[boss.id] = true
		end
	end
	return ids
end

function SfxData.isNight(clockTime: number): boolean
	return clockTime < 6 or clockTime >= 19
end

export type Surroundings = {
	night: boolean,
	town: boolean,
	-- Distance au feu et à l'eau les plus proches ; nil s'il n'y en a pas.
	fire: number?,
	water: number?,
}

local function proximity(distance: number?, range: number): number
	if distance == nil then
		return 0
	end
	-- Plein volume dans le premier tiers de la portée, puis décroissance.
	return math.clamp((range - distance) / (range * 2 / 3), 0, 1)
end

-- Niveau voulu (0..1) de chaque couche d'ambiance.
function SfxData.ambience(around: Surroundings): { [string]: number }
	return {
		vent = if around.town then 0.3 elseif around.night then 1 else 0.6,
		eau = proximity(around.water, SfxData.waterRange),
		oiseaux = if around.night then 0 elseif around.town then 0.35 else 1,
		ville = if around.town then (if around.night then 0.35 else 1) else 0,
		feu = proximity(around.fire, SfxData.fireRange),
	}
end

return SfxData
