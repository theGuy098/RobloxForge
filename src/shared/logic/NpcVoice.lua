--!strict
-- Choix des répliques parlées d'un PNJ (pur, déterministe). Chaque PNJ reçoit toujours le même
-- type de voix, la même voix parmi celles du type, puis une réplique au hasard à chaque rencontre.

local NpcVoice = {}

export type Line = { file: string, text: string, asset: string, start: number?, length: number? }
export type Voice = { name: string, lines: { [string]: { Line } } }
export type Library = { [string]: { Voice } }

local function hash(text: string): number
	local sum = 7
	for i = 1, #text do
		sum = (sum * 31 + string.byte(text, i)) % 2147483629
	end
	return sum
end

-- Type de voix d'un PNJ : le rôle impose marchand/forgeron, sinon l'âge tiré de l'identifiant.
function NpcVoice.archetype(npcId: string, role: string, forge: boolean, female: boolean): string
	if role == "marchand" then
		return if female then "femme_adulte" else "marchand"
	end
	if forge and not female then
		return "forgeron"
	end
	local n = hash(npcId) % 100
	if female then
		if n < 25 then
			return "jeune_fille"
		elseif n < 75 then
			return "femme_adulte"
		end
		return "vieille_femme"
	end
	if role == "donneur" and n < 30 then
		return "garde"
	end
	if n < 30 then
		return "jeune_homme"
	elseif n < 70 then
		return "homme_adulte"
	end
	return "vieil_homme"
end

-- Catégorie de réplique propre au rôle (en plus des saluts et des adieux).
function NpcVoice.roleCategory(role: string, forge: boolean, archetype: string): string
	if role == "marchand" then
		return "marchand"
	elseif forge then
		return "forgeron"
	elseif archetype == "garde" then
		return "garde"
	elseif role == "donneur" then
		return "donneur"
	end
	return "habitant"
end

function NpcVoice.voiceOf(library: Library, archetype: string, npcId: string): Voice?
	local voices = library[archetype]
	if voices == nil or #voices == 0 then
		return nil
	end
	return voices[hash(npcId .. "#voix") % #voices + 1]
end

-- Réplique de la catégorie demandée ; `roll` vient d'un hasard (math.random en jeu, fixe en test).
function NpcVoice.pick(voice: Voice, category: string, roll: number): Line?
	local lines = voice.lines[category]
	if lines == nil or #lines == 0 then
		return nil
	end
	return lines[math.floor(roll * #lines) % #lines + 1]
end

return NpcVoice
