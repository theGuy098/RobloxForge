--!strict
-- Ce que dit la page Compétences d'après les données d'une compétence : durée, et phrase anglaise (les
-- descriptions écrites de SkillData et ArmorData sont en français). Logique pure.

local CompetenceTexte = {}

local EFFECTS: { [string]: string } = {
	stun = "stuns",
	slow = "slows",
	bleed = "causes bleeding",
	burn = "burns",
	shield = "shields",
	regen = "heals over time",
	power = "raises damage",
	guard = "reduces damage taken",
	lifesteal = "steals life",
}

-- Durée de l'effet le plus long, en secondes (0 : immédiat).
function CompetenceTexte.duration(def: any): number
	local longest = 0
	for _, effect in def.effects or {} do
		longest = math.max(longest, effect.duration or 0)
	end
	return longest
end

local function target(shape: any): string
	if shape.kind == "cone" then
		return "enemies in front of you"
	elseif shape.kind == "line" then
		return "enemies in a line"
	elseif shape.kind == "circle" then
		return if (shape.range or 0) > 0 then "enemies in a distant area" else "enemies around you"
	elseif shape.kind == "self" then
		return "yourself"
	end
	return if (shape.range or 0) > 20 then "one enemy from afar" else "one enemy"
end

function CompetenceTexte.english(def: any): string
	local first: string
	if def.kind == "heal" then
		first = if def.shape.kind == "self" then "Heals you" else "Heals you or your allies"
	elseif def.kind == "support" then
		first = "Strengthens you"
	else
		first = "Hits " .. target(def.shape)
	end
	local extras: { string } = {}
	for _, effect in def.effects or {} do
		local words = EFFECTS[effect.type]
		if words then
			table.insert(extras, words)
		end
	end
	if #extras > 0 then
		first ..= " and " .. table.concat(extras, ", ")
	end
	return first .. "."
end

return CompetenceTexte
