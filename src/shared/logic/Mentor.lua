--!strict
-- Maître et apprenti (logique pure, PD §17.2). Vérifie tout avant d'écrire : un refus ne change rien.
-- `profil.mentor` = { master, apprentices, techniques }. Une technique par couple maître-apprenti, pour toujours :
-- rompre puis resigner n'en donne pas une de plus.

local DataSchema = require("./DataSchema")
local MentorData = require("../data/MentorData")

local Mentor = {}

-- Renvoie (true) ou (false, raison).
function Mentor.canSign(
	master: any,
	masterId: number,
	apprentice: any,
	apprenticeId: number
): (boolean, string?)
	local m, a = master.mentor, apprentice.mentor
	if masterId == apprenticeId then
		return false, "self"
	end
	if master.forgeLevel < MentorData.masterForgeLevel then
		return false, "not_master_yet"
	end
	if master.forgeLevel - apprentice.forgeLevel < MentorData.minLevelGap then
		return false, "gap_too_small"
	end
	if a.master ~= 0 then
		return false, "has_master"
	end
	if m.master == apprenticeId or table.find(a.apprentices, masterId) then
		return false, "crossed"
	end
	if
		table.find(m.apprentices, apprenticeId) == nil
		and #m.apprentices >= MentorData.maxApprentices
	then
		return false, "no_place"
	end
	return true, nil
end

function Mentor.sign(
	master: any,
	masterId: number,
	apprentice: any,
	apprenticeId: number
): (boolean, string?)
	local ok, reason = Mentor.canSign(master, masterId, apprentice, apprenticeId)
	if not ok then
		return false, reason
	end
	if table.find(master.mentor.apprentices, apprenticeId) == nil then
		table.insert(master.mentor.apprentices, apprenticeId)
	end
	apprentice.mentor.master = masterId
	return true, nil
end

local function isTechnique(technique: string): boolean
	return string.sub(technique, 1, #MentorData.techniquePrefix) == MentorData.techniquePrefix
end

-- Ce que le maître connaît et que l'apprenti ignore ; vide s'il a déjà transmis à cet apprenti.
function Mentor.teachable(master: any, masterId: number, apprentice: any): { string }
	local result = {}
	local known = apprentice.mentor.techniques
	if table.find(known, MentorData.taughtPrefix .. masterId) then
		return result
	end
	for _, technique in master.mentor.techniques do
		if isTechnique(technique) and table.find(known, technique) == nil then
			table.insert(result, technique)
		end
	end
	return result
end

function Mentor.teach(
	master: any,
	masterId: number,
	apprentice: any,
	apprenticeId: number,
	technique: string
): (boolean, string?)
	if
		apprentice.mentor.master ~= masterId
		or table.find(master.mentor.apprentices, apprenticeId) == nil
	then
		return false, "not_bound"
	end
	local known = apprentice.mentor.techniques
	if table.find(known, MentorData.taughtPrefix .. masterId) then
		return false, "already_taught"
	end
	if table.find(Mentor.teachable(master, masterId, apprentice), technique) == nil then
		return false, "unknown_technique"
	end
	-- La technique et la trace prennent deux places.
	if #known + 2 > DataSchema.LIMITS.techniques then
		return false, "too_many"
	end
	table.insert(known, technique)
	table.insert(known, MentorData.taughtPrefix .. masterId)
	return true, nil
end

-- Rompt le lien, vu d'un seul profil (l'autre peut être absent). Renvoie false s'il n'y avait pas de lien.
function Mentor.forget(data: any, otherId: number): boolean
	local mentor = data.mentor
	local found = false
	if mentor.master == otherId and otherId ~= 0 then
		mentor.master = 0
		found = true
	end
	local index = table.find(mentor.apprentices, otherId)
	if index then
		table.remove(mentor.apprentices, index)
		found = true
	end
	return found
end

-- Deux joueurs présents : un lien que l'un a rompu en l'absence de l'autre s'efface chez l'autre aussi.
function Mentor.reconcile(
	master: any,
	masterId: number,
	apprentice: any,
	apprenticeId: number
): boolean
	local listed = table.find(master.mentor.apprentices, apprenticeId) ~= nil
	local bound = apprentice.mentor.master == masterId
	if listed == bound then
		return false
	end
	if listed then
		Mentor.forget(master, apprenticeId)
	else
		apprentice.mentor.master = 0
	end
	return true
end

return Mentor
