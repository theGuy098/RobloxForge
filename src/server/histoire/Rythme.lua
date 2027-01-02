--!strict
-- Rythme des chapitres 4 à 8 (drapeau `rythmeHistoire`, éteint). Les verrous de niveau demandaient des centaines
-- d'heures de chasse entre deux quêtes : ce module rend une COPIE du récit avec des niveaux plus bas, des quêtes
-- plus généreuses, ou les deux. Le récit d'origine n'est pas touché. La récompense ajoutée se calcule sur la courbe
-- du jeu (aucun chiffre à mettre dans simulations/params.json). Réglages INVENTÉS : voir
-- docs/reprise/branchement/rythme_histoire.md.

local function load(folder: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(folder)
				:WaitForChild(name)
			else `../../shared/{folder}/{name}`
	)
end

local Progression = load("logic", "Progression")
local ProgressionData = load("data", "ProgressionData")

local progression = Progression.new(ProgressionData.xp)

-- `niveaux` : part gardée de l'écart au premier niveau du chapitre 4 (1 : niveaux inchangés).
-- `part` : part de l'expérience entre une quête et la suivante versée par la quête elle-même (0 : rien d'ajouté).
export type Reglage = { niveaux: number, part: number }

local Rythme = {}

Rythme.reglages = {
	bas = { niveaux = 0.5, part = 0 },
	genereux = { niveaux = 1, part = 0.7 },
	mixte = { niveaux = 0.93, part = 0.6 },
} :: { [string]: Reglage }

-- Le réglage joué quand le drapeau est allumé : le créateur choisit ici.
Rythme.choisi = "genereux"

local CHAPITRES = { c4 = true, c5 = true, c6 = true, c7 = true, c8 = true }

function Rythme.appliquer(story: any, nom: string?): any
	local reglage = Rythme.reglages[nom or Rythme.choisi]
	local quests = {}
	local base: number? = nil
	for index, quest in story.quests do
		local copy = table.clone(quest)
		if CHAPITRES[quest.chapter] then
			local first = base or quest.level
			base = first
			copy.level = first + math.floor((quest.level - first) * reglage.niveaux + 0.5)
		end
		quests[index] = copy
	end
	if reglage.part > 0 then
		-- La quête qui précède une quête des chapitres 4 à 8 paie une part du chemin jusqu'à elle.
		for index = 1, #quests - 1 do
			local quest, following = quests[index], quests[index + 1]
			if CHAPITRES[following.chapter] and following.level > quest.level then
				local gap = 0
				for level = quest.level, following.level - 1 do
					gap += progression.xpRequired(level)
				end
				local reward: any = table.clone(quest.reward)
				reward.xp += math.floor(gap * reglage.part)
				quest.reward = reward
			end
		end
	end
	local result = table.clone(story)
	result.quests = quests
	result.byId = table.clone(story.byId)
	for _, quest in quests do
		result.byId[quest.id] = quest
	end
	return result
end

return Rythme
