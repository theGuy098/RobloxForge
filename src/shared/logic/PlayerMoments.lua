--!strict
-- Moments forts du joueur : quand en déclencher un, et ce qu'il contient (logique pure, aucune API
-- Roblox). Données : data/PlayerMomentsData.lua. Le contrôleur client (PlayerMomentsController)
-- appelle ces fonctions avec ce qu'il observe et pose les émissions du plan rendu.

local Data = require("../data/PlayerMomentsData")

export type Step = Data.Step
export type Plan = {
	duration: number,
	color: { number },
	accent: { number },
	text: string?,
	steps: { Step },
}

local PlayerMoments = {}

PlayerMoments.kinds = { "levelUp", "critical", "heal", "teleport", "questDone", "rareLoot" }

-- Vrai si le niveau a augmenté (jamais au premier état reçu : `previous` est nil alors).
function PlayerMoments.levelGained(previous: number?, current: number?): boolean
	return type(previous) == "number"
		and type(current) == "number"
		and current > previous
		and current - previous <= 50
end

-- Vrai si la vie vient de remonter assez pour être vue : un soin, pas la régénération lente, et
-- jamais à partir de zéro (réapparition).
function PlayerMoments.healed(previous: number, current: number, maximum: number): boolean
	if maximum <= 0 or previous <= 0 then
		return false
	end
	return current - previous >= maximum * Data.HEAL_MIN_FRACTION
end

-- Vrai si le personnage a parcouru en une image une distance de saut (téléportation).
function PlayerMoments.teleported(distance: number): boolean
	return distance >= Data.TELEPORT_JUMP
end

-- Vrai si un message du serveur annonce une quête terminée.
function PlayerMoments.questMessage(message: any): boolean
	return type(message) == "string"
		and string.sub(message, 1, #Data.QUEST_DONE_PREFIX) == Data.QUEST_DONE_PREFIX
end

-- Premier message « quête terminée » d'une liste, ou nil.
function PlayerMoments.findQuestDone(messages: any): string?
	if type(messages) ~= "table" then
		return nil
	end
	for _, message in messages do
		if PlayerMoments.questMessage(message) then
			return message :: string
		end
	end
	return nil
end

-- Rareté la plus haute (épique ou légendaire) d'un butin reçu, ou nil si rien de rare.
function PlayerMoments.rarestLoot(payload: any): string?
	if type(payload) ~= "table" or type(payload.items) ~= "table" then
		return nil
	end
	local best: string? = nil
	local bestRank = 0
	for _, item in payload.items do
		local info = if type(item) == "table" and type(item.rarity) == "string"
			then Data.rarity[item.rarity]
			else nil
		if info ~= nil and info.rank > bestRank then
			best = (item :: any).rarity
			bestRank = info.rank
		end
	end
	return best
end

-- Vrai si le moment peut se rejouer (`last` : dernier déclenchement par moment, en secondes).
function PlayerMoments.ready(last: { [string]: number }, kind: string, now: number): boolean
	local moment = Data.moments[kind]
	if moment == nil then
		return false
	end
	local before = last[kind]
	return before == nil or now - before >= moment.cooldown
end

-- Texte affiché : « level » ou « quest » donnent une clé de Strings, rien sinon.
function PlayerMoments.textKey(text: string?): string?
	if text == "level" then
		return "hud_level"
	elseif text == "quest" then
		return "moment_quest_done"
	end
	return nil
end

-- Plan d'un moment. `reduced` : « réduire les mouvements » (moins de particules, rien qui monte ni
-- qui jaillisse, opacité réduite). `rarity` : pour le butin rare, change la couleur et ajoute des
-- scintillements. Rend nil pour un moment inconnu.
function PlayerMoments.plan(kind: string, reduced: boolean, rarity: string?): Plan?
	local moment = Data.moments[kind]
	if moment == nil then
		return nil
	end
	local color, accent, extra = moment.color, moment.accent, 0
	local tier = if rarity ~= nil then Data.rarity[rarity] else nil
	if kind == "rareLoot" and tier ~= nil then
		color, accent, extra = tier.color, tier.accent, if reduced then 0 else tier.extra
	end
	local steps: { Step } = {}
	for _, source in moment.steps do
		if not (reduced and source.motion == true and source.stream ~= nil) then
			local step: Step = table.clone(source)
			if reduced then
				step.count = math.max(1, math.ceil(source.count * Data.CALM_COUNT))
				step.opacity = (source.opacity or 1) * Data.CALM_OPACITY
				step.rise = nil
			elseif extra > 0 and source.kind == "glint" then
				step.count = source.count + extra
			end
			table.insert(steps, step)
		end
	end
	return {
		duration = math.min(moment.duration, Data.MAX_DURATION),
		color = color,
		accent = accent,
		text = moment.text,
		steps = steps,
	}
end

return PlayerMoments
