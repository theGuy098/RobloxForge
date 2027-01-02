--!strict
-- Tutoriel guidé : machine d'état pure. Elle reçoit les événements du jeu (« moved », « attacked »...)
-- et renvoie ce qui a été accompli. Les données et l'horloge sont injectées ; la couche Roblox ne
-- fait que relayer les événements et afficher les consignes.
-- Règles : une étape peut être validée en avance (l'ordre n'est pas imposé), le tutoriel ne bloque
-- jamais le joueur (indice puis bouton « passer » après un temps d'attente), et l'état est
-- sérialisable pour reprendre après une déconnexion.

export type Reward = {
	xp: number,
	ecus: number,
	materials: { [string]: number }?,
	consumables: { [string]: number }?,
}

export type Step = {
	id: string,
	title: string,
	pc: string,
	touch: string,
	trigger: string,
	target: string?,
	optional: boolean?,
	-- Drapeau dont l'étape a besoin (voir Data.isAvailable).
	feature: string?,
	hint: string,
	reward: Reward,
}

export type Data = {
	steps: { Step },
	fixedTriggers: { string },
	hintAfterSeconds: number,
	skipAfterSeconds: number,
	-- Faux : l'étape n'est ni montrée ni exigée (son système est éteint). Absent : toutes les étapes comptent.
	isAvailable: ((step: Step) -> boolean)?,
}

export type SavedState = {
	index: number?,
	done: { [string]: boolean }?,
	skipped: boolean?,
}

-- Charge utile d'un événement : `target` identifie le PNJ, le lieu ou l'objet visé.
export type Payload = {
	target: string?,
}

export type Result = {
	-- Première étape validée par cet événement (ordre des données).
	completedStep: Step?,
	-- Toutes les étapes validées par cet événement, y compris celles anticipées.
	completedSteps: { Step },
	-- Étape en cours après l'événement ; nil quand le tutoriel est fini ou passé.
	nextStep: Step?,
	-- Somme des récompenses des étapes validées (nil si aucune).
	reward: Reward?,
	finished: boolean,
}

export type Status = {
	-- 0 : rien à signaler ; 1 : indice disponible ; 2 : bouton « passer » disponible.
	stage: number,
	hint: string?,
	canSkipStep: boolean,
}

local TutorialPlan = {}

local ZONE_PREFIX = "zoneEntered:"

-- Vrai si le nom d'événement appartient au tutoriel (fixe, ou « zoneEntered:<identifiant> »).
local function isKnownTrigger(data: Data, name: string): boolean
	if string.sub(name, 1, #ZONE_PREFIX) == ZONE_PREFIX then
		return #name > #ZONE_PREFIX
	end
	return table.find(data.fixedTriggers, name) ~= nil
end

-- Vrai si l'événement valide l'étape. Une étape qui vise une cible (un PNJ précis) n'est validée
-- que par un événement qui vise la même cible.
local function matches(step: Step, eventName: string, target: string?): boolean
	if step.trigger ~= eventName then
		return false
	end
	return step.target == nil or step.target == target
end

-- Additionne deux récompenses : XP et écus s'ajoutent, matériaux et consommables se fusionnent.
local function addReward(total: Reward?, extra: Reward): Reward
	local sum: Reward = total or { xp = 0, ecus = 0 }
	sum.xp += extra.xp
	sum.ecus += extra.ecus
	if extra.materials ~= nil then
		local merged = sum.materials or {}
		for id, count in extra.materials do
			merged[id] = (merged[id] or 0) + count
		end
		sum.materials = merged
	end
	if extra.consumables ~= nil then
		local merged = sum.consumables or {}
		for id, count in extra.consumables do
			merged[id] = (merged[id] or 0) + count
		end
		sum.consumables = merged
	end
	return sum
end

-- Crée une machine d'état. `clock()` renvoie le temps présent en secondes (injecté pour les tests).
-- `savedState` vient de :serialize() ; une sauvegarde absente ou abîmée repart de zéro.
function TutorialPlan.new(data: Data, savedState: SavedState?, clock: () -> number)
	local known: { [string]: boolean } = {}
	for _, step in data.steps do
		known[step.id] = true
	end

	local done: { [string]: boolean } = {}
	local skipped = false
	if typeof(savedState) == "table" then
		local saved = savedState :: SavedState
		if typeof(saved.done) == "table" then
			local savedDone = saved.done :: { [string]: boolean }
			for id, value in savedDone do
				-- Une étape retirée des données ne doit pas bloquer la fin du tutoriel.
				-- `vu_` : phrases des premiers pas déjà dites, gardées ici (aucun champ de profil en plus).
				if value == true and (known[id] or string.sub(id, 1, 3) == "vu_") then
					done[id] = true
				end
			end
		end
		skipped = saved.skipped == true
	end

	-- Horodatage du début de l'étape en cours : il sert au délai d'indice. Il n'est pas sauvegardé :
	-- après une reprise, le délai repart à zéro, sans pénaliser le joueur.
	local stepStartedAt = clock()

	local plan = {}

	local function available(step: Step): boolean
		return data.isAvailable == nil or data.isAvailable(step)
	end

	-- Position de la première étape non validée, nil quand toutes le sont.
	local function firstUndoneIndex(): number?
		for i, step in data.steps do
			if not done[step.id] and available(step) then
				return i
			end
		end
		return nil
	end

	-- Le tutoriel est fini quand toutes les étapes obligatoires sont validées, ou qu'il a été passé.
	local function isFinished(): boolean
		if skipped then
			return true
		end
		for _, step in data.steps do
			if not done[step.id] and step.optional ~= true and available(step) then
				return false
			end
		end
		return true
	end

	-- Étape affichée : la première non validée, sauf quand le tutoriel est terminé.
	local function currentStep(): Step?
		if isFinished() then
			return nil
		end
		local index = firstUndoneIndex()
		return if index ~= nil then data.steps[index] else nil
	end

	-- Relaye un événement du jeu. Les étapes optionnelles restent validables après la fin du tutoriel.
	function plan:onEvent(eventName: string, payload: Payload?): Result
		local target = if payload ~= nil then payload.target else nil
		local result: Result = {
			completedStep = nil,
			completedSteps = {},
			nextStep = nil,
			reward = nil,
			finished = isFinished(),
		}
		if skipped or not isKnownTrigger(data, eventName) then
			result.nextStep = currentStep()
			return result
		end

		-- Toute étape non validée qui correspond est validée, même si elle est plus loin dans la liste.
		for _, step in data.steps do
			if not done[step.id] and matches(step, eventName, target) then
				done[step.id] = true
				table.insert(result.completedSteps, step)
				result.reward = addReward(result.reward, step.reward)
			end
		end

		if #result.completedSteps > 0 then
			result.completedStep = result.completedSteps[1]
			-- Le délai d'indice repart pour l'étape suivante.
			stepStartedAt = clock()
		end
		result.nextStep = currentStep()
		result.finished = isFinished()
		return result
	end

	-- Indice et bouton « passer ». Après `hintAfterSeconds` sur la même étape : un indice.
	-- Après `skipAfterSeconds` : le bouton « passer » apparaît aussi.
	function plan:status(): Status
		local status: Status = { stage = 0, hint = nil, canSkipStep = false }
		local step = currentStep()
		if step == nil then
			return status
		end
		local waited = clock() - stepStartedAt
		if waited >= data.hintAfterSeconds then
			status.stage = 1
			status.hint = step.hint
		end
		if waited >= data.skipAfterSeconds then
			status.stage = 2
			status.canSkipStep = true
		end
		return status
	end

	-- Passe l'étape en cours, sans récompense, seulement quand le bouton est proposé.
	-- Renvoie false et une raison si ce n'est pas permis.
	function plan:skipStep(): (boolean, string?)
		if skipped then
			return false, "tutorial_skipped"
		end
		local step = currentStep()
		if step == nil then
			return false, "nothing_to_skip"
		end
		if not plan:status().canSkipStep then
			return false, "not_yet"
		end
		done[step.id] = true
		stepStartedAt = clock()
		return true, nil
	end

	-- Premiers pas : note une phrase déjà dite. Renvoie false si elle l'était.
	function plan:mark(id: string): boolean
		if string.sub(id, 1, 3) ~= "vu_" or done[id] then
			return false
		end
		done[id] = true
		return true
	end

	function plan:marks(): { string }
		local list: { string } = {}
		for id in done do
			if string.sub(id, 1, 3) == "vu_" then
				table.insert(list, id)
			end
		end
		return list
	end

	-- Saut permanent du tutoriel entier : aucun événement ne le relance.
	function plan:skip()
		skipped = true
	end

	function plan:current(): Step?
		return currentStep()
	end

	function plan:isFinished(): boolean
		return isFinished()
	end

	function plan:isSkipped(): boolean
		return skipped
	end

	-- État minimal et sérialisable : `done` contient les identifiants validés.
	function plan:serialize(): SavedState
		local copy: { [string]: boolean } = {}
		for id in done do
			copy[id] = true
		end
		return {
			index = firstUndoneIndex() or (#data.steps + 1),
			done = copy,
			skipped = skipped,
		}
	end

	return plan
end

-- Vérifie les données du tutoriel. Renvoie la liste des erreurs (vide si tout va bien).
function TutorialPlan.validate(data: Data): { string }
	local errors: { string } = {}
	local ids: { [string]: boolean } = {}
	for i, step in data.steps do
		local label = "étape " .. i .. " (" .. tostring(step.id) .. ")"
		if typeof(step.id) ~= "string" or step.id == "" then
			table.insert(errors, label .. " : identifiant vide")
		elseif ids[step.id] then
			table.insert(errors, label .. " : identifiant en double")
		end
		ids[step.id] = true
		if typeof(step.trigger) ~= "string" or not isKnownTrigger(data, step.trigger) then
			table.insert(
				errors,
				label .. " : événement inconnu « " .. tostring(step.trigger) .. " »"
			)
		end
		for _, field in { "pc", "touch", "hint" } do
			local text = (step :: any)[field]
			if typeof(text) ~= "string" or text == "" then
				table.insert(errors, label .. " : consigne « " .. field .. " » vide")
			elseif (utf8.len(text) or 0) > 120 then
				table.insert(
					errors,
					label .. " : consigne « " .. field .. " » de plus de 120 caractères"
				)
			end
		end
		if step.reward.xp < 0 or step.reward.ecus < 0 then
			table.insert(errors, label .. " : récompense négative")
		end
	end
	return errors
end

return TutorialPlan
