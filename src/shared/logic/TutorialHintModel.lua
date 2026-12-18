--!strict
-- Bandeau d'indice du tutoriel : décide, à chaque instant, si l'indice de l'étape en cours doit être
-- affiché. Logique pure : l'horloge et l'état du tutoriel sont injectés, et l'interface ne fait qu'afficher
-- le résultat. Le bandeau ne bloque jamais le jeu : il ne fait que proposer un indice déjà calculé par
-- TutorialPlan (`status.hint`).
--
-- Ordre de priorité (le premier motif qui s'applique gagne) :
--   1. tutoriel fini ou passé        -> rien
--   2. aucune étape en cours          -> rien
--   3. aucun indice encore disponible -> rien (délai de TutorialPlan non écoulé)
--   4. étape fermée par le joueur     -> rien, pour cette étape seulement
--   5. écran ouvert (menu, dialogue)  -> rien, le bandeau cède la place sans rien compter
--   6. bandeau déjà affiché pour cette étape -> il reste affiché (pas une nouvelle apparition)
--   7. nouvelle apparition : plafond par étape, plafond total, puis délai minimal entre deux apparitions.
-- Une apparition qui n'est pas permise ne consomme rien : le bandeau réapparaîtra quand elle le sera.

export type Config = {
	-- Nombre maximal d'apparitions pour une même étape.
	maxShowsPerStep: number,
	-- Nombre maximal d'apparitions sur toute la partie.
	maxShowsTotal: number,
	-- Délai minimal (s) entre le début de deux apparitions : évite le bandeau qui clignote quand les
	-- étapes s'enchaînent vite.
	minIntervalSeconds: number,
}

export type Input = {
	-- Identifiant de l'étape en cours, nil quand il n'y en a pas.
	stepId: string?,
	-- Indice proposé par TutorialPlan:status(), nil tant que le délai n'est pas écoulé.
	hint: string?,
	-- Palier d'indice : 0 rien, 1 indice, 2 bouton « passer » disponible.
	stage: number,
	finished: boolean,
	skipped: boolean,
	canSkipStep: boolean,
	-- Vrai quand un écran (page ouverte, dialogue) occupe l'interface.
	uiBusy: boolean,
	-- Horloge en secondes, injectée (os.clock dans la couche Roblox).
	now: number,
}

export type Decision = {
	visible: boolean,
	stepId: string?,
	canSkipStep: boolean,
	-- Motif court de la décision (utile aux tests et au diagnostic).
	reason: string,
}

-- Ce qui est gardé d'une session à l'autre. L'instant de la dernière apparition n'est pas sauvegardé :
-- il vient d'une horloge propre à chaque session (os.clock), il n'aurait aucun sens après une reprise.
export type SavedState = {
	shownPerStep: { [string]: number }?,
	totalShown: number?,
	dismissed: { [string]: boolean }?,
}

export type Model = {
	decide: (self: Model, input: Input) -> Decision,
	dismiss: (self: Model, stepId: string) -> boolean,
	serialize: (self: Model) -> SavedState,
}

local TutorialHintModel = {}

-- Valeurs prudentes : un indice par étape au plus deux fois, dix apparitions au total, et au moins
-- 30 s entre deux bandeaux.
TutorialHintModel.DEFAULT_CONFIG = {
	maxShowsPerStep = 2,
	maxShowsTotal = 10,
	minIntervalSeconds = 30,
} :: Config

local function isCount(value: any): boolean
	return typeof(value) == "number" and value >= 0 and value % 1 == 0 and value < math.huge
end

local function isFiniteNumber(value: any): boolean
	return typeof(value) == "number" and value == value and value > -math.huge and value < math.huge
end

-- Renvoie la liste des erreurs de configuration (vide si tout va bien).
function TutorialHintModel.validateConfig(config: any): { string }
	local errors: { string } = {}
	if typeof(config) ~= "table" then
		return { "configuration absente" }
	end
	if not isCount(config.maxShowsPerStep) then
		table.insert(errors, "maxShowsPerStep doit être un entier positif ou nul")
	end
	if not isCount(config.maxShowsTotal) then
		table.insert(errors, "maxShowsTotal doit être un entier positif ou nul")
	end
	if not isFiniteNumber(config.minIntervalSeconds) or config.minIntervalSeconds < 0 then
		table.insert(errors, "minIntervalSeconds doit être un nombre positif ou nul")
	end
	return errors
end

-- Crée un modèle. Une configuration invalide renvoie une erreur plutôt que de tourner avec des valeurs
-- absurdes ; une sauvegarde abîmée repart de zéro, champ par champ.
function TutorialHintModel.new(config: Config, savedState: SavedState?): Model
	local errors = TutorialHintModel.validateConfig(config)
	assert(#errors == 0, "TutorialHintModel : " .. table.concat(errors, " ; "))
	local settings: Config = config

	local shownPerStep: { [string]: number } = {}
	local totalShown = 0
	local dismissed: { [string]: boolean } = {}
	if typeof(savedState) == "table" then
		local saved = savedState :: any
		if typeof(saved.shownPerStep) == "table" then
			for id, count in saved.shownPerStep do
				if typeof(id) == "string" and id ~= "" and isCount(count) then
					shownPerStep[id] = count
				end
			end
		end
		if isCount(saved.totalShown) then
			totalShown = saved.totalShown
		end
		if typeof(saved.dismissed) == "table" then
			for id, value in saved.dismissed do
				if typeof(id) == "string" and id ~= "" and value == true then
					dismissed[id] = true
				end
			end
		end
	end

	-- Étape dont le bandeau est affiché en ce moment, et instant de son apparition.
	local activeStepId: string? = nil
	local lastShownAt: number? = nil

	local model = {} :: any

	local function hidden(reason: string, stepId: string?): Decision
		return { visible = false, stepId = stepId, canSkipStep = false, reason = reason }
	end

	function model:decide(input: Input): Decision
		if input.finished or input.skipped then
			activeStepId = nil
			return hidden("tutorial_over", nil)
		end
		local stepId = input.stepId
		if typeof(stepId) ~= "string" or stepId == "" then
			activeStepId = nil
			return hidden("no_step", nil)
		end
		if input.stage < 1 or typeof(input.hint) ~= "string" or input.hint == "" then
			return hidden("no_hint_yet", stepId)
		end
		if dismissed[stepId] then
			return hidden("dismissed", stepId)
		end
		if input.uiBusy then
			return hidden("ui_busy", stepId)
		end
		if not isFiniteNumber(input.now) then
			return hidden("bad_clock", stepId)
		end

		local canSkip = input.canSkipStep == true
		if activeStepId == stepId then
			return { visible = true, stepId = stepId, canSkipStep = canSkip, reason = "showing" }
		end

		-- Nouvelle apparition : elle ne se fait que si les plafonds et le délai le permettent.
		if (shownPerStep[stepId] or 0) >= settings.maxShowsPerStep then
			return hidden("step_cap", stepId)
		end
		if totalShown >= settings.maxShowsTotal then
			return hidden("total_cap", stepId)
		end
		-- Un instant plus ancien que la dernière apparition (horloge remise à zéro) ne bloque pas.
		if lastShownAt ~= nil then
			local elapsed = input.now - lastShownAt
			if elapsed >= 0 and elapsed < settings.minIntervalSeconds then
				return hidden("cooldown", stepId)
			end
		end

		activeStepId = stepId
		lastShownAt = input.now
		shownPerStep[stepId] = (shownPerStep[stepId] or 0) + 1
		totalShown += 1
		return { visible = true, stepId = stepId, canSkipStep = canSkip, reason = "appeared" }
	end

	function model:dismiss(stepId: string): boolean
		if typeof(stepId) ~= "string" or stepId == "" then
			return false
		end
		dismissed[stepId] = true
		return true
	end

	function model:serialize(): SavedState
		local countCopy = table.clone(shownPerStep)
		local dismissedCopy = table.clone(dismissed)
		return { shownPerStep = countCopy, totalShown = totalShown, dismissed = dismissedCopy }
	end

	return model :: Model
end

return TutorialHintModel
