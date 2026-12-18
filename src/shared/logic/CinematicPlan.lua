--!strict
-- Règles de lecture des cinématiques, en fonctions pures : faut-il jouer ? quelle variante (complète,
-- courte, à mouvement réduit) ? quelle est la file d'attente ? Aucun appel Roblox : le temps
-- (`now`, secondes) et le contexte du joueur sont fournis par l'appelant.
--
-- « Déjà vu » : un ensemble `{ [id] = true }` par joueur. Un boss déjà présenté repasse en version
-- courte ; une ville déjà visitée ne se rejoue pas (sauf `context.replay`).

local CameraPath = (require :: any)(
	if game ~= nil then script.Parent.CameraPath else "./CameraPath"
)
local CinematicData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.CinematicData else "../data/CinematicData"
)

export type Seen = { [string]: boolean }

export type Context = {
	inCombat: boolean?,
	groupSize: number?, -- joueurs réunis autour du joueur (1 = seul)
	groupAgreed: boolean?, -- les autres joueurs ont accepté la lecture collective
	replay: boolean?, -- rejouer une ville déjà visitée (option explicite)
}

-- Requête mise en file : `id` est obligatoire ; les autres champs (ancre, rappel...) sont transportés.
export type Request = {
	id: string,
	kind: string?,
	priority: number?,
	startedAt: number?,
	deadline: number?,
	[string]: any,
}

export type State = {
	current: Request?,
	pending: { Request },
}

local rules = CinematicData.rules

-- Un boss passe avant une ville : c'est la rencontre la plus importante du parcours.
local PRIORITY = { boss = 2, town = 1 }

-- Longueur maximale d'un texte d'écran, en octets (les accents comptent pour deux).
local MAX_TEXT_BYTES = 80

local CinematicPlan = {}

local byId: { [string]: any } = {}
for _, def in CinematicData.list do
	byId[def.id] = def
end

function CinematicPlan.get(id: any): any?
	if type(id) ~= "string" then
		return nil
	end
	return byId[id]
end

-- Copie superficielle d'une définition, avec des champs remplacés.
local function withFields(def: any, overrides: { [string]: any }): any
	local copy = table.clone(def)
	for key, value in overrides do
		copy[key] = value
	end
	return copy
end

local function copyPoint(p: any): any
	return {
		t = p.t,
		pos = { x = p.pos.x, y = p.pos.y, z = p.pos.z },
		look = { x = p.look.x, y = p.look.y, z = p.look.z },
		fov = p.fov,
		ease = p.ease,
		cut = p.cut,
	}
end

-- Textes ramenés dans les `limit` premières secondes ; ceux qui commencent après sont retirés.
local function clipTexts(texts: { any }, limit: number): { any }
	local kept = {}
	for _, text in texts do
		if text.at < limit then
			table.insert(kept, {
				at = text.at,
				hold = math.min(text.hold, limit - text.at),
				text = text.text,
			})
		end
	end
	return kept
end

-- Vrai si la cinématique peut démarrer maintenant pour ce joueur. Le temps et l'état de réduction
-- de mouvement ne bloquent jamais : ils changent seulement la variante jouée.
function CinematicPlan.shouldPlay(id: any, seen: Seen?, context: Context?): boolean
	local def = CinematicPlan.get(id)
	if def == nil then
		return false
	end
	local ctx: Context = context or {}
	-- Une cinématique qui s'ouvre en plein combat couperait l'action : on attend la fin du combat.
	if ctx.inCombat == true then
		return false
	end
	local group = if type(ctx.groupSize) == "number" then ctx.groupSize else 1
	if group > 1 and ctx.groupAgreed ~= true then
		return false
	end
	if def.kind == "town" and seen ~= nil and seen[id] == true and ctx.replay ~= true then
		return false
	end
	return true
end

-- Ensemble « déjà vu » avec la nouvelle entrée (l'ensemble d'origine n'est pas modifié).
function CinematicPlan.markSeen(seen: Seen?, id: string): Seen
	local nextSeen: Seen = table.clone(seen or {})
	if byId[id] ~= nil then
		nextSeen[id] = true
	end
	return nextSeen
end

-- Forme compacte à enregistrer : identifiants connus, triés, séparés par des virgules.
function CinematicPlan.serialize(seen: Seen?): string
	local ids = {}
	local source: Seen = seen or {}
	for id, value in source do
		if value == true and byId[id] ~= nil then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	return table.concat(ids, ",")
end

-- Relit la forme compacte. Un texte invalide ou un identifiant retiré des données donne un ensemble
-- vide pour cet élément, sans erreur.
function CinematicPlan.deserialize(text: any): Seen
	local seen: Seen = {}
	if type(text) ~= "string" then
		return seen
	end
	for id in string.gmatch(text, "[^,]+") do
		if byId[id] ~= nil then
			seen[id] = true
		end
	end
	return seen
end

-- Version à mouvement réduit : un plan fixe (aucun balayage), sur le cadrage final, court.
function CinematicPlan.reducedVersion(def: any): any
	local duration = math.min(def.duration, rules.reducedSeconds)
	local last = def.path[#def.path]
	local frame = copyPoint(last)
	frame.t = 0
	local hold = copyPoint(frame)
	hold.t = duration
	return withFields(def, {
		duration = duration,
		path = { frame, hold },
		texts = clipTexts(def.texts, duration),
		variant = "reduced",
	})
end

-- Version courte d'un boss déjà présenté : le début du plan, et le titre affiché tôt.
function CinematicPlan.shortVersion(def: any): any
	local duration = rules.bossShortSeconds
	local texts = {}
	local first = def.texts[1]
	if first ~= nil then
		table.insert(texts, {
			at = rules.bossShortTitleAt,
			hold = math.min(rules.bossShortTitleHold, duration - rules.bossShortTitleAt),
			text = first.text,
		})
	end
	return withFields(def, {
		duration = duration,
		path = CameraPath.trim(def.path, duration),
		texts = texts,
		variant = "short",
	})
end

-- Variante à jouer pour un identifiant : à mouvement réduit d'abord, puis courte pour un boss déjà
-- vu, sinon complète. Renvoie nil si l'identifiant n'existe pas.
function CinematicPlan.variantFor(id: any, seen: Seen?, reducedMotion: boolean?): any?
	local def = CinematicPlan.get(id)
	if def == nil then
		return nil
	end
	if reducedMotion == true then
		return CinematicPlan.reducedVersion(def)
	end
	if def.kind == "boss" and seen ~= nil and seen[def.id] == true then
		return CinematicPlan.shortVersion(def)
	end
	return withFields(def, { variant = "full" })
end

-- Problèmes d'une définition, en français. Liste vide = définition jouable.
function CinematicPlan.problems(def: any): { string }
	local issues: { string } = {}
	if type(def) ~= "table" then
		return { "définition absente" }
	end
	local label = tostring(def.id)
	if type(def.id) ~= "string" or def.id == "" then
		table.insert(issues, "identifiant manquant")
	end

	local prefix = if def.kind == "town"
		then "enterTown:"
		elseif def.kind == "boss" then "bossAggro:"
		else nil
	if prefix == nil then
		table.insert(issues, `{label} : genre « {tostring(def.kind)} » inconnu`)
	elseif type(def.targetId) ~= "string" or def.targetId == "" then
		table.insert(issues, `{label} : cible manquante`)
	elseif def.trigger ~= prefix .. def.targetId then
		table.insert(issues, `{label} : déclencheur attendu « {prefix}{def.targetId} »`)
	end

	if type(def.duration) ~= "number" or def.duration <= 0 or def.duration > rules.maxSeconds then
		table.insert(issues, `{label} : durée hors de 0 à {rules.maxSeconds} s`)
	end
	if def.skippable ~= true then
		table.insert(issues, `{label} : doit pouvoir être passée`)
	end
	if def.playerInvulnerable ~= true then
		table.insert(issues, `{label} : le joueur doit être invulnérable pendant la lecture`)
	end
	if type(def.ducking) ~= "boolean" then
		table.insert(issues, `{label} : ducking doit être un booléen`)
	end

	local ok, reason = CameraPath.validate(def.path)
	if not ok then
		table.insert(issues, `{label} : trajectoire invalide, {reason}`)
	elseif
		type(def.duration) == "number"
		and math.abs(CameraPath.duration(def.path) - def.duration) > 1e-6
	then
		table.insert(
			issues,
			`{label} : la trajectoire dure {CameraPath.duration(def.path)} s, la cinématique {def.duration} s`
		)
	end

	if type(def.texts) ~= "table" then
		table.insert(issues, `{label} : textes absents`)
	else
		for i, text in def.texts do
			if type(text.text) ~= "string" or text.text == "" then
				table.insert(issues, `{label} : texte {i} vide`)
			elseif #text.text > MAX_TEXT_BYTES then
				table.insert(issues, `{label} : texte {i} trop long`)
			end
			if type(text.at) ~= "number" or text.at < 0 then
				table.insert(issues, `{label} : texte {i} commence à un temps invalide`)
			end
			if type(text.hold) ~= "number" or text.hold <= 0 then
				table.insert(issues, `{label} : texte {i} sans durée d'affichage`)
			elseif
				type(text.at) == "number"
				and type(def.duration) == "number"
				and text.at + text.hold > def.duration + 1e-6
			then
				table.insert(issues, `{label} : texte {i} dépasse la fin de la cinématique`)
			end
		end
	end
	return issues
end

-- Problèmes de toutes les données livrées, plus les doublons d'identifiant ou de déclencheur.
function CinematicPlan.dataProblems(): { string }
	local issues: { string } = {}
	local ids: { [string]: boolean } = {}
	local triggers: { [string]: boolean } = {}
	for _, def in CinematicData.list do
		for _, message in CinematicPlan.problems(def) do
			table.insert(issues, message)
		end
		if ids[def.id] then
			table.insert(issues, `identifiant en double : {def.id}`)
		end
		if triggers[def.trigger] then
			table.insert(issues, `déclencheur en double : {def.trigger}`)
		end
		ids[def.id] = true
		triggers[def.trigger] = true
	end
	return issues
end

function CinematicPlan.newState(): State
	return { current = nil, pending = {} }
end

local function copyState(state: State): State
	local pending = {}
	for i, item in state.pending do
		pending[i] = table.clone(item)
	end
	return { current = state.current, pending = pending }
end

local function isQueued(state: State, id: string): boolean
	if state.current ~= nil and state.current.id == id then
		return true
	end
	for _, item in state.pending do
		if item.id == id then
			return true
		end
	end
	return false
end

-- Index de la requête la plus prioritaire, la plus ancienne en cas d'égalité.
local function bestIndex(pending: { Request }): number
	local index = 1
	for i = 2, #pending do
		if pending[i].priority > pending[index].priority then
			index = i
		end
	end
	return index
end

-- Index de la requête la moins prioritaire, la plus récente en cas d'égalité.
local function lowestIndex(pending: { Request }): number
	local index = 1
	for i = 2, #pending do
		if pending[i].priority <= pending[index].priority then
			index = i
		end
	end
	return index
end

-- Démarre la requête suivante si rien ne joue. Le minuteur de sécurité est fixé ici.
local function startNext(state: State, now: number): Request?
	if state.current ~= nil or #state.pending == 0 then
		return nil
	end
	local item = table.remove(state.pending, bestIndex(state.pending)) :: Request
	item.startedAt = now
	item.deadline = now + rules.maxSeconds + rules.safetySeconds
	state.current = item
	return item
end

-- Coupe la lecture en cours si son minuteur de sécurité est échu.
local function expire(state: State, now: number)
	local current = state.current
	if current ~= nil and current.deadline ~= nil and now >= current.deadline then
		state.current = nil
	end
end

-- Ajoute des requêtes à la file (une seule lecture à la fois, file bornée, boss avant ville) et
-- démarre la première si rien ne joue. Retourne le nouvel état et la requête lancée (ou nil).
-- Les identifiants inconnus ou déjà en file sont ignorés ; si la file est pleine, une requête
-- ne remplace qu'une requête de priorité strictement inférieure.
function CinematicPlan.queue(state: State, requests: { Request }, now: number): (State, Request?)
	local nextState = copyState(state)
	expire(nextState, now)
	for _, request in requests do
		local def = CinematicPlan.get(request.id)
		if def ~= nil and not isQueued(nextState, request.id) then
			local item = table.clone(request)
			item.kind = def.kind
			item.priority = PRIORITY[def.kind]
			if #nextState.pending < rules.maxPending then
				table.insert(nextState.pending, item)
			else
				local index = lowestIndex(nextState.pending)
				if item.priority > nextState.pending[index].priority then
					nextState.pending[index] = item
				end
			end
		end
	end
	return nextState, startNext(nextState, now)
end

-- Fin de la lecture `id` : libère la voie et lance la suivante. Une fin signalée pour une autre
-- lecture que celle en cours est sans effet (l'état est seulement recopié).
function CinematicPlan.finish(state: State, id: string, now: number): (State, Request?)
	local nextState = copyState(state)
	if nextState.current ~= nil and nextState.current.id == id then
		nextState.current = nil
	end
	expire(nextState, now)
	return nextState, startNext(nextState, now)
end

-- Relance la file sans événement de fin : applique le minuteur de sécurité, puis démarre si la
-- voie est libre. À appeler depuis une boucle de contrôle quand aucune fin n'a été signalée.
function CinematicPlan.tick(state: State, now: number): (State, Request?)
	local nextState = copyState(state)
	expire(nextState, now)
	return nextState, startNext(nextState, now)
end

return CinematicPlan
