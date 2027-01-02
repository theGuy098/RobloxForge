--!strict
-- Son vivant (drapeau `sonVivant`), partie pure : les moments qui étaient muets, la priorité entre les sons et les
-- volumes par catégorie. Les recettes n'emploient que des sons déjà vérifiés de SfxData.sounds (des remplaçants :
-- liste de ce qui reste à fabriquer dans docs/reprise/branchement/son_vivant.md). Aucun appel Roblox.

local SonVivant = {}

export type Part = {
	sound: string,
	volume: number,
	pitch: number?,
	delay: number?,
	length: number?,
}
export type Moment = { parts: { Part }, priority: number, cooldown: number }

-- La voix et l'annonce de danger passent devant ; le décor cède le premier.
SonVivant.priority = { ambient = 1, other = 2, own = 3, danger = 4, voice = 5 }

-- Nombre de sons à la fois, boucles, musique et voix comprises (les pas n'en sont pas).
SonVivant.maxSounds = { mobile = 12, pc = 24 }
-- Sons brefs toujours possibles, même quand les boucles prennent de la place.
SonVivant.MIN_SHORT = 4
-- Volume du reste pendant une voix ou une annonce de danger.
SonVivant.DUCK = 0.45
-- Durée d'une annonce de danger, et d'une voix dont la durée n'est pas connue (secondes).
SonVivant.dangerSeconds = 1.5
SonVivant.voiceSeconds = 3

local function moment(priority: number, cooldown: number, parts: { Part }): Moment
	return { parts = parts, priority = priority, cooldown = cooldown }
end

local own, danger = SonVivant.priority.own, SonVivant.priority.danger

SonVivant.moments = {
	boss_annonce = moment(danger, 0.8, {
		{ sound = "notify", volume = 0.5, pitch = 0.7 },
		{ sound = "thud", volume = 0.4, pitch = 0.6, delay = 0.12 },
	}),
	boss_phase = moment(danger, 2, { { sound = "roar", volume = 0.5, pitch = 0.8, length = 2 } }),
	monture_appel = moment(own, 0.5, {
		{ sound = "whoosh", volume = 0.4, pitch = 0.8 },
		{ sound = "thud", volume = 0.3, pitch = 0.9, delay = 0.25 },
	}),
	monture_descente = moment(own, 0.5, { { sound = "thud", volume = 0.3, pitch = 1.15 } }),
	quete_finie = moment(own, 1, { { sound = "stinger", volume = 0.45 } }),
	quete_rare = moment(own, 2, { { sound = "aura", volume = 0.45, pitch = 0.9 } }),
	monde_alerte = moment(own, 5, { { sound = "notify", volume = 0.4, pitch = 0.85 } }),
	monde_boss = moment(danger, 5, { { sound = "roar", volume = 0.45, pitch = 0.6, length = 3 } }),
	monde_fin = moment(own, 5, { { sound = "victory", volume = 0.4 } }),
	faction_rejointe = moment(own, 2, { { sound = "stinger", volume = 0.45, pitch = 0.9 } }),
	rang_gagne = moment(own, 2, { { sound = "victory", volume = 0.45, pitch = 1.1 } }),
	recompense = moment(own, 2, { { sound = "coins", volume = 0.35, length = 1.5 } }),
	recharge = moment(own, 0.4, { { sound = "snap", volume = 0.25, pitch = 0.6 } }),
	tonnerre = moment(
		SonVivant.priority.other,
		8,
		{ { sound = "thud", volume = 0.35, pitch = 0.35 } }
	),
} :: { [string]: Moment }

-- Nos fichiers (art/export/audio), joués à la place des sons Roblox dès qu'ils sont envoyés.
SonVivant.files = {
	boss_annonce = "son_boss_annonce",
	boss_phase = "son_boss_phase",
	monde_boss = "son_boss_monde",
	monture_appel = "son_monture_appel",
	quete_finie = "son_quete_finie",
	quete_rare = "son_quete_rare",
	faction_rejointe = "son_faction_rejointe",
	rang_gagne = "son_rang_gagne",
	recompense = "son_recompense",
	recharge = "son_recharge",
	tonnerre = "son_tonnerre",
} :: { [string]: string }

-- Couches d'ambiance (AmbianceRegionsData) qui ont leur fichier.
SonVivant.layerFiles = {
	pluie = "son_pluie",
	chouette = "son_chouette",
	clapotis = "son_clapotis",
} :: { [string]: string }

-- Échos de grotte (CaveAmbienceData) : sans fichier envoyé, ils restent muets comme avant.
SonVivant.echoes = {
	cave_drip = "son_goutte_echo",
	cave_echo_stone = "son_echo_pierre",
	cave_wind_low = "son_vent_grave",
} :: { [string]: string }

-- Secondes entre deux coups de tonnerre pendant un orage.
SonVivant.thunder = { min = 12, max = 35 }
-- Vitesse au sol (studs/s) à partir de laquelle la monture fait entendre ses sabots.
SonVivant.gallopSpeed = 20

-- Partie à jouer depuis un fichier : nil tant qu'il n'est pas envoyé. `assetOf` : AudioAssets.asset.
function SonVivant.filePart(file: string?, assetOf: (string) -> string?, volume: number?): any
	local asset = if file then assetOf(file) else nil
	if file == nil or asset == nil then
		return nil
	end
	return { sound = file, asset = asset, volume = volume or 0.6, length = 3.6 }
end

-- Récompense du jour prise depuis le dernier état reçu. Renvoie aussi le jour à retenir.
function SonVivant.claimed(previous: number?, payload: any): (boolean, number?)
	local day = if type(payload) == "table" then payload.lastClaimDay else nil
	if type(day) ~= "number" then
		return false, previous
	end
	return previous ~= nil and day > previous, day
end

-- Nombre de sons brefs permis quand `busy` boucles, musiques et voix jouent déjà.
function SonVivant.shortLimit(mobile: boolean, busy: number): number
	local max = if mobile then SonVivant.maxSounds.mobile else SonVivant.maxSounds.pc
	return math.max(SonVivant.MIN_SHORT, max - math.max(busy, 0))
end

-- Décide d'un son bref de priorité `priority` parmi ceux qui jouent (priorités, du plus ancien au plus récent).
-- Renvoie (accepté, rang à couper ou nil). Plein : on coupe le plus ancien des moins importants, s'il l'est
-- strictement moins. Le décor ne prend jamais plus d'un tiers des places.
function SonVivant.admit(playing: { number }, priority: number, limit: number): (boolean, number?)
	if priority <= SonVivant.priority.ambient then
		local ambient = 0
		for _, other in playing do
			if other <= SonVivant.priority.ambient then
				ambient += 1
			end
		end
		if ambient >= limit // 3 then
			return false, nil
		end
	end
	if #playing < limit then
		return true, nil
	end
	local victim: number? = nil
	for index, other in playing do
		if other < priority and (victim == nil or other < playing[victim]) then
			victim = index
		end
	end
	return victim ~= nil, victim
end

-- Facteur d'une catégorie d'après les réglages du joueur : 1 avec les réglages d'origine. La musique et les effets
-- ont déjà leur réglage (VolumeMusique, VolumeEffets) : il ne leur reste que le volume général.
function SonVivant.factor(category: string, master: any, own_: any): number
	local function level(value: any): number
		if type(value) ~= "number" or value ~= value then
			return 1
		end
		return math.clamp(value, 0, 1)
	end
	if category == "ambience" or category == "ui" or category == "voices" then
		return level(master) * level(own_)
	end
	return level(master)
end

-- Quêtes terminées d'une vue QuestState (journal compacté).
function SonVivant.questsDone(view: any): number?
	local journal = if type(view) == "table" then view.journal else nil
	if type(journal) ~= "table" then
		return nil
	end
	local count = 0
	for _, entry in journal do
		if type(entry) == "table" and entry.status == "done" then
			count += 1
		end
	end
	return count
end

local WORLD: { [string]: string } =
	{ alerte = "monde_alerte", apparition = "monde_boss", mort = "monde_fin" }

-- Moment à jouer quand le boss de monde change de phase ; le premier état reçu est muet.
function SonVivant.worldMoment(before: string?, phase: any): string?
	if before == nil or before == phase or type(phase) ~= "string" then
		return nil
	end
	return WORLD[phase]
end

return SonVivant
