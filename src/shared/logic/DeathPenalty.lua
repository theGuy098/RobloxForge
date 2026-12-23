--!strict
-- Prix de la mort (logique pure), PD §14.1.
--   * tué par un monstre ou le décor : -33 % d'un niveau d'expérience, -10 % de durabilité sur tout ce qui
--     est équipé ou porté, aucun objet ne tombe ;
--   * tué par un joueur : aucune expérience perdue, chaque objet équipé ou porté a 20 % de chance de tomber
--     (une pile = un objet), -10 % de durabilité sur ce qui reste ;
--   * avant le niveau 5 : aucune perte ; on ne peut perdre un niveau qu'à partir du niveau 100.
-- Il n'y a plus ni écus perdus ni tombe. Le hasard est passé par l'appelant.

local DeathPenalty = {}

export type Config = {
	-- Part d'un niveau d'expérience perdue face à un monstre.
	xpFraction: number,
	-- Points de durabilité (sur 100) perdus par chaque objet équipé ou porté.
	durabilityLoss: number,
	-- Sous ce niveau, mourir ne coûte rien.
	protectedBelowLevel: number,
	-- À partir de ce niveau, la perte d'expérience peut faire perdre un niveau.
	levelLossFromLevel: number,
	-- Chance, par objet ou par pile, de tomber quand un joueur vous tue.
	dropChance: number,
	-- Au-delà de cet écart de niveau en faveur de l'agresseur, la victime ne perd rien.
	maxKillerLevelGap: number,
	-- À partir de ce nombre de morts de la même personne par le même agresseur, rien ne tombe plus.
	repeatKillLimit: number,
}

DeathPenalty.DEFAULT_CONFIG = {
	xpFraction = 0.33,
	durabilityLoss = 10,
	protectedBelowLevel = 5,
	levelLossFromLevel = 100,
	dropChance = 0.20,
	maxKillerLevelGap = 30,
	repeatKillLimit = 10,
} :: Config

-- Causes admises. « monster » et « environment » ont le même prix.
DeathPenalty.CAUSES = { monster = true, environment = true, player = true }

export type Penalty = {
	xpFraction: number,
	durabilityLoss: number,
	canLoseLevel: boolean,
	dropChance: number,
}

export type Context = {
	cause: string,
	-- Seulement pour « player ».
	killerLevel: number?,
	-- Nombre de fois où cet agresseur a déjà tué cette victime.
	previousKills: number?,
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Prix d'une mort au niveau `level`. Renvoie (pénalité, nil) ou (nil, "invalid_input"). Une pénalité nulle
-- (protection) est une vraie réponse.
function DeathPenalty.compute(level: number, context: Context, config: Config?): (Penalty?, string?)
	local cfg = config or DeathPenalty.DEFAULT_CONFIG
	if
		not isFinite(level)
		or level < 1
		or type(context) ~= "table"
		or DeathPenalty.CAUSES[context.cause] ~= true
	then
		return nil, "invalid_input"
	end
	local none: Penalty =
		{ xpFraction = 0, durabilityLoss = 0, canLoseLevel = false, dropChance = 0 }
	if level < cfg.protectedBelowLevel then
		return none, nil
	end
	if context.cause ~= "player" then
		return {
			xpFraction = cfg.xpFraction,
			durabilityLoss = cfg.durabilityLoss,
			canLoseLevel = level >= cfg.levelLossFromLevel,
			dropChance = 0,
		},
			nil
	end
	local killer = context.killerLevel
	if killer ~= nil and isFinite(killer) and killer - level > cfg.maxKillerLevelGap then
		return none, nil
	end
	local chance = cfg.dropChance
	local previous = context.previousKills
	if previous ~= nil and isFinite(previous) and previous >= cfg.repeatKillLimit then
		chance = 0
	end
	return {
		xpFraction = 0,
		durabilityLoss = cfg.durabilityLoss,
		canLoseLevel = false,
		dropChance = chance,
	},
		nil
end

-- Une chose équipée ou portée. Un objet unique ou une pile comptent chacun pour un.
export type Carried = {
	kind: string,
	id: string,
	count: number,
	equipped: boolean?,
	-- Protections (PD [R78]) : objet d'histoire, payé en Robux, livre de classe actif.
	storyItem: boolean?,
	paid: boolean?,
	activeBook: boolean?,
}

function DeathPenalty.isProtected(entry: Carried): boolean
	return entry.storyItem == true or entry.paid == true or entry.activeBook == true
end

-- Tire ce qui tombe quand un joueur vous tue : un tirage par entrée non protégée, dans l'ordre reçu.
function DeathPenalty.rollDrops(
	carried: { Carried },
	chance: number,
	rng: () -> number
): { Carried }
	local dropped: { Carried } = {}
	if not isFinite(chance) or chance <= 0 then
		return dropped
	end
	for _, entry in carried do
		if not DeathPenalty.isProtected(entry) and rng() < chance then
			table.insert(dropped, entry)
		end
	end
	return dropped
end

return DeathPenalty
