--!strict
-- Moteur de l'histoire (logique pure, aucune API Roblox) : chapitres, quêtes, objectifs, embranchements.
-- Les données (`story`) viennent de server/histoire/RecitComplet. L'avancement tient dans le champ `mainQuest` du
-- profil, même forme que l'ancien prologue : { current, index, count, done }. Les choix vivent dans
-- `storyFlags` et arrivent ici par le contexte (DialogueFlow.contextOf).
--
-- Embranchement : une quête ou un objectif peut porter `when`, une liste de conditions de DialogueTree. Si
-- elles ne passent pas, il est sauté. Les chemins se rejoignent donc toujours, et rien ne peut bloquer.
-- `index` reste la position dans la liste écrite, sautés compris : une sauvegarde garde son sens.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local DialogueFlow = load("logic", "DialogueFlow")
local DialogueTree = load("logic", "DialogueTree")
local Routes = load("data", "ReperesMonstresRoutes")
local Cote = load("data", "ReperesMonstresCote")

-- Types d'objectif. Un objectif avec `scene` se termine quand la scène est jouée jusqu'au bout.
--   talk (parler), reach (aller), kill (abattre), gather (récolter), craft (fabriquer), deliver (remettre),
--   forge (forger une arme), choose (choix définitif), class (avoir un livre de classe ouvert),
--   escort (suivre des étapes dans l'ordre), useMark (poser la marque), rest (se reposer),
--   interact (geste sur un objet), dungeon (finir un donjon ; `standIn` le remplace tant qu'il n'existe pas).
export type Objective = {
	type: string,
	target: string,
	-- Autres cibles acceptées (espèces, matériaux…). La cible « * » accepte tout.
	also: { string }?,
	kind: string?,
	item: string?,
	count: number?,
	scene: string?,
	-- Où se joue la scène d'un choix, dont la cible est le drapeau.
	at: string?,
	-- Points à franchir ou à toucher dans l'ordre (escorte, geste répété).
	path: { string }?,
	when: { string }?,
	-- Domaine dont dépend l'objectif (forge, cuisine, donjons... : StoryFlow.readiness). Tant qu'il n'est pas
	-- prêt, `standIn` prend la place de l'objectif ; sans `standIn`, l'objectif est sauté.
	lien: string?,
	-- Domaine de chasse d'un objectif `kill` loin du Val : remplacé seulement si `ready` le dit expressément absent.
	chasse: string?,
	standIn: Objective?,
	label: string,
}

export type Quest = {
	id: string,
	chapter: string,
	title: string,
	level: number,
	when: { string }?,
	objectives: { Objective },
	reward: { xp: number, ecus: number, materials: any?, consumables: any? },
	-- Quête annoncée mais pas encore écrite : l'histoire s'arrête devant, proprement.
	coming: boolean?,
	-- Domaine de chasse de la région de la quête : tant qu'il n'est pas prêt (rien à chasser à portée), la quête n'est
	-- pas verrouillée par le niveau. Absent : la région du Val d'Aube (`ready.niveaux`).
	chasse: string?,
}

export type Story = {
	quests: { Quest },
	byId: { [string]: Quest },
	order: { [string]: number },
	scenes: { [string]: any },
	points: { [string]: any },
}

export type State = {
	current: string?,
	index: number,
	count: number,
	done: { [string]: boolean },
}

export type Event = {
	type: string,
	target: string?,
	species: string?,
	region: string?,
	kind: string?,
	item: string?,
	value: string?,
	amount: number?,
}

-- Ce qui vient de changer, dans l'ordre : objectiveDone, questDone (avec `reward`), questStarted, chapterDone.
export type Change = { kind: string, questId: string?, chapter: string?, reward: any? }

local StoryFlow = {}

StoryFlow.TYPES = {
	talk = true,
	reach = true,
	kill = true,
	gather = true,
	craft = true,
	deliver = true,
	forge = true,
	choose = true,
	class = true,
	escort = true,
	useMark = true,
	rest = true,
	interact = true,
	dungeon = true,
}
-- Objectifs accomplis d'un geste sur un point du monde (voir `points`).
StoryFlow.GESTURES = { useMark = true, rest = true, interact = true }

local function whole(value: any): number?
	if type(value) == "number" and value == value and math.abs(value) < 1e9 then
		return math.floor(value)
	end
	return nil
end

function StoryFlow.required(objective: Objective): number
	if objective.path ~= nil then
		return #objective.path
	end
	-- Donjon et son remplaçant : la quantité du remplaçant (bêtes à abattre, ou gestes d'un trajet).
	if objective.type == "dungeon" and objective.standIn ~= nil then
		return StoryFlow.required(objective.standIn)
	end
	return objective.count or 1
end

-- Objectif à montrer et à toucher. Sans `context.ready`, un donjon écrit accepte aussi son remplaçant : si celui-ci
-- est un geste, son point doit apparaître, sinon rien ne permet de l'accomplir quand le donjon est fermé.
function StoryFlow.touchable(objective: Objective): Objective
	local standIn = objective.standIn
	if objective.type == "dungeon" and standIn ~= nil and StoryFlow.GESTURES[standIn.type] then
		return standIn
	end
	return objective
end

-- Domaine d'un objectif qui n'écrit pas son `lien`.
local DOMAIN_OF: { [string]: string } = {
	kill = "monstres",
	gather = "recolte",
	forge = "forge",
	craft = "artisanat",
	dungeon = "donjons",
	class = "livres",
}

-- Donjons que DungeonService sait ouvrir (un autre donjon n'est jamais prêt), avec le niveau qu'il demande pour les
-- ouvrir (`levelMin` de leur plan, tenu égal par tests/ParcoursTranche).
StoryFlow.DUNGEONS = {
	cave_qui_respire = 8,
	souterrains_de_la_sylve = 20,
	galeries_du_phare = 30,
}

-- Vrai si le domaine de l'objectif est prêt. Un `lien` écrit demande `ready[lien] == true`. Le domaine déduit du
-- type, lui, n'est absent que si `ready` le dit expressément (`false`).
local function linked(objective: Objective, context: any): boolean
	local ready = context.ready
	if type(ready) ~= "table" then
		return objective.lien == nil
	end
	local domain = objective.lien or DOMAIN_OF[objective.type]
	if objective.type == "dungeon" and ready.donjons == true then
		local needed = StoryFlow.DUNGEONS[objective.target]
		-- Trop bas pour ouvrir la porte : le remplaçant, jamais une impasse.
		return needed ~= nil and (context.level or needed) >= needed
	end
	if objective.lien ~= nil then
		return ready[domain] == true
	end
	if objective.chasse ~= nil and ready[objective.chasse] == false then
		return false
	end
	return domain == nil or ready[domain] ~= false
end

-- Traduit ce qui tourne en « prêt ». `features` : drapeaux du serveur ; `profile` : profil de démarrage
-- ({ services, oldWorld }). `niveaux` faux : rien ne permet de gagner des niveaux, aucune quête n'est verrouillée.
function StoryFlow.readiness(features: any, profile: any): { [string]: boolean }
	local services: { [string]: boolean } = {}
	for _, name in (profile and profile.services) or {} do
		services[name] = true
	end
	local monstres = features.monstresVal == true or (profile ~= nil and profile.oldWorld == true)
	return {
		monstres = monstres,
		donjons = features.dungeons == true,
		forge = features.forgeGestes == true or services.ForgeService == true,
		recolte = features.recolte == true or services.GatherService == true,
		cuisine = features.cuisine == true,
		peche = features.peche == true,
		artisanat = services.CraftingService == true,
		livres = services.ClassService == true,
		niveaux = monstres,
		-- Loin du Val d'Aube. Un seul domaine de chasse pour toutes ces quêtes : il faut les deux chantiers de
		-- repaires (route et Sylve) et leurs espèces prêtes, sinon le remplaçant reste.
		chasse_loin = features.monstresVal == true
			and features.repairesRoute == true
			and features.repairesSylve == true
			and Routes.pret("repairesRoute")
			and Routes.pret("repairesSylve"),
		-- La côte et les marais : drapeau `repairesCote` et ses espèces prêtes.
		chasse_cote = features.monstresVal == true
			and features.repairesCote == true
			and Cote.pret(),
		-- Auréval : les premières bêtes sont à trois minutes de la Tour, à l'opposé de la suite. Toujours le remplaçant.
		chasse_aureval = false,
		-- Bois de Hautépine : la récolte par région, avec la Sylve.
		bois_loin = features.recolte == true and features.repairesSylve == true,
	}
end

-- Niveau qui manque encore pour la quête.
local function levelLocked(quest: Quest, context: any): boolean
	local ready = context.ready
	if
		type(ready) == "table"
		and (ready.niveaux == false or (quest.chasse ~= nil and ready[quest.chasse] ~= true))
	then
		return false
	end
	return (context.level or 1) < quest.level
end

-- Objectif réellement demandé : le remplaçant (et le sien, au besoin) quand le domaine n'est pas prêt. Il garde le
-- texte et les conditions de l'objectif écrit. Sans `context.ready`, l'objectif écrit accepte aussi son remplaçant.
function StoryFlow.effective(objective: Objective, context: any): Objective
	if type(context.ready) ~= "table" or objective.standIn == nil then
		return objective
	end
	local actual = objective
	while actual.standIn ~= nil and not linked(actual, context) do
		actual = actual.standIn
	end
	local result = table.clone(actual)
	result.label = objective.label
	result.standIn = nil
	return result
end

-- Plus grande quantité que l'objectif, ou l'un de ses remplaçants, peut demander.
local function largest(objective: Objective): number
	local most, step = 1, objective :: Objective?
	while step ~= nil do
		most = math.max(most, StoryFlow.required(step))
		step = step.standIn
	end
	return most
end

local function copy(state: State): State
	return {
		current = state.current,
		index = state.index,
		count = state.count,
		done = table.clone(state.done),
	}
end

-- Première quête non faite, dans l'ordre du récit, à partir de `from`.
local function nextQuest(story: Story, done: { [string]: boolean }, from: number): string?
	for index = from, #story.quests do
		-- `avant` (petits travaux) : jamais proposé à qui a déjà fait la quête devant laquelle il se place.
		local quest: any = story.quests[index]
		if done[quest.id] ~= true and (quest.avant == nil or done[quest.avant] ~= true) then
			return quest.id
		end
	end
	return nil
end

-- Objectif déjà rempli par ce que l'on sait du joueur, sans attendre d'évènement.
local function alreadyMet(objective: Objective, context: any): boolean
	if objective.type == "choose" then
		return DialogueTree.meets({ "flag:" .. objective.target }, context)
	end
	return objective.type == "class" and context.hasClass == true
end

-- Objectif qu'aucun système ne permet, ni lui ni ses remplaçants : il est sauté.
local function unplayable(objective: Objective, context: any): boolean
	if type(context.ready) ~= "table" then
		return objective.standIn == nil and not linked(objective, context)
	end
	return not linked(StoryFlow.effective(objective, context), context)
end

-- Avancement ramené sous ce que l'objectif réel demande (le remplaçant peut demander moins que l'écrit).
local function clampCount(objective: Objective, count: number, context: any): number
	if type(context.ready) ~= "table" then
		return count
	end
	return math.min(count, math.max(0, StoryFlow.required(objective) - 1))
end

-- Avance tant qu'il n'y a rien à faire : sauts d'embranchement, objectifs déjà remplis, quête finie.
-- Modifie `state` (une copie faite par l'appelant) et remplit `changes`.
local function settle(story: Story, state: State, context: any, changes: { Change })
	while state.current ~= nil do
		local quest = story.byId[state.current]
		if quest.coming then
			return
		end
		local position = story.order[quest.id]
		if
			state.index == 1
			and state.count == 0
			and not DialogueTree.meets(quest.when, context)
		then
			state.current = nextQuest(story, state.done, position + 1)
			continue
		end
		local objective = quest.objectives[state.index]
		-- L'embranchement fermé est passé même sous verrou de niveau : quand la récompense qui lève le verrou est versée,
		-- l'objectif montré est déjà le bon.
		if objective ~= nil and not DialogueTree.meets(objective.when, context) then
			state.index += 1
			state.count = 0
			continue
		end
		if levelLocked(quest, context) then
			return
		end
		if objective == nil then
			state.done[quest.id] = true
			table.insert(changes, { kind = "questDone", questId = quest.id, reward = quest.reward })
			local following = nextQuest(story, state.done, position + 1)
			state.current, state.index, state.count = following, 1, 0
			local chapter = if following ~= nil then story.byId[following].chapter else nil
			if chapter ~= quest.chapter then
				table.insert(changes, { kind = "chapterDone", chapter = quest.chapter })
			end
			if following ~= nil then
				table.insert(changes, { kind = "questStarted", questId = following })
			end
		elseif unplayable(objective, context) then
			state.index += 1
			state.count = 0
		elseif alreadyMet(objective, context) then
			state.index += 1
			state.count = 0
			table.insert(changes, { kind = "objectiveDone", questId = quest.id })
		else
			return
		end
	end
end

-- Avancement lu dans le profil, réparé si besoin. Une quête inconnue (ancien prologue) ou déjà faite renvoie à
-- la première quête non faite ; les quêtes faites, même inconnues ici, sont gardées telles quelles.
function StoryFlow.load(story: Story, saved: any): State
	local done: { [string]: boolean } = {}
	local fields = if type(saved) == "table" then saved else {}
	if type(fields.done) == "table" then
		for id, value in fields.done :: { [any]: any } do
			if type(id) == "string" and value == true then
				done[id] = true
			end
		end
	end
	local current = fields.current
	if type(current) ~= "string" or story.byId[current] == nil or done[current] then
		return { current = nextQuest(story, done, 1), index = 1, count = 0, done = done }
	end
	local objectives = story.byId[current].objectives
	local index = math.clamp(whole(fields.index) or 1, 1, #objectives + 1)
	local objective = objectives[index]
	local limit = if objective ~= nil then largest(objective) - 1 else 0
	return {
		current = current,
		index = index,
		count = math.clamp(whole(fields.count) or 0, 0, limit),
		done = done,
	}
end

-- Forme écrite dans le profil (`mainQuest`).
function StoryFlow.save(state: State): State
	return copy(state)
end

-- Quête et objectif en cours, ou nil si le récit est fini. `locked` : niveau insuffisant. `coming` : la suite
-- n'est pas encore écrite. Dans ces deux cas, `objective` est nil.
function StoryFlow.current(
	story: Story,
	state: State,
	context: any
): {
	quest: Quest,
	objective: Objective?,
	count: number,
	required: number,
	locked: boolean,
	coming: boolean,
}?
	local quest = if state.current ~= nil then story.byId[state.current] else nil
	if quest == nil then
		return nil
	end
	local locked = levelLocked(quest, context)
	local coming = quest.coming == true
	local written = if locked or coming then nil else quest.objectives[state.index]
	local objective = if written ~= nil then StoryFlow.effective(written, context) else nil
	return {
		quest = quest,
		objective = objective,
		count = if objective ~= nil
			then clampCount(objective, state.count, context)
			else state.count,
		required = if objective ~= nil then StoryFlow.required(objective) else 1,
		locked = locked,
		coming = coming,
	}
end

local function hits(objective: Objective, id: string?): boolean
	if id == nil then
		return false
	end
	return id == objective.target
		or objective.target == "*"
		or (objective.also ~= nil and table.find(objective.also, id) ~= nil)
end

-- Ce qu'un évènement apporte à l'objectif : 0 s'il ne le concerne pas.
local function progressFor(objective: Objective, count: number, event: Event): number
	local amount = math.max(0, whole(event.amount) or 1)
	if objective.type == "dungeon" then
		if event.type == "dungeon" and hits(objective, event.target) then
			return StoryFlow.required(objective)
		end
		return if objective.standIn ~= nil then progressFor(objective.standIn, count, event) else 0
	end
	if objective.scene ~= nil then
		return if event.type == "scene" and event.target == objective.scene then 1 else 0
	end
	-- Donjon fini alors qu'il fallait encore « y aller » : on y est donc allé.
	if
		objective.type == "reach"
		and event.type == "dungeon"
		and event.target == objective.target
	then
		return 1
	end
	if event.type ~= objective.type then
		return 0
	end
	if objective.type == "kill" then
		local matched = hits(objective, event.target)
			or hits(objective, event.species)
			or hits(objective, event.region)
		return if matched then 1 else 0
	elseif objective.type == "gather" then
		local matched = hits(objective, event.target)
			or (objective.kind ~= nil and objective.kind == event.kind)
		return if matched then amount else 0
	elseif objective.path ~= nil then
		-- Les étapes se franchissent dans l'ordre : on ne saute pas un morceau de route.
		local reached = if objective.type == "escort" then event.value else event.target
		return if reached ~= nil and reached == objective.path[count + 1] then 1 else 0
	elseif objective.type == "deliver" then
		return if hits(objective, event.target) and event.item == objective.item then amount else 0
	elseif objective.type == "forge" then
		return if objective.target == "arme" or hits(objective, event.target) then 1 else 0
	elseif objective.type == "reach" then
		return if hits(objective, event.target) or hits(objective, event.region) then 1 else 0
	elseif objective.type == "choose" or objective.type == "class" then
		return 0 -- réglés par le contexte (voir `alreadyMet`)
	end
	return if hits(objective, event.target) then amount else 0
end

-- Fait avancer l'histoire. `event` nil : simple mise à jour (niveau gagné, drapeau posé, connexion).
-- L'état reçu n'est jamais modifié. Renvoie le nouvel état, ce qui a changé, et vrai si quelque chose a bougé.
function StoryFlow.advance(
	story: Story,
	state: State,
	event: Event?,
	context: any
): (State, { Change }, boolean)
	local result = copy(state)
	local changes: { Change } = {}
	settle(story, result, context, changes)
	local moved = false
	-- Un donjon fini remplit « y aller », puis « le finir » : seul cas où un évènement compte deux fois.
	for _ = 1, if event ~= nil and event.type == "dungeon" then 2 else 1 do
		local now = StoryFlow.current(story, result, context)
		if event == nil or now == nil or now.objective == nil then
			break
		end
		result.count = now.count
		local gain = progressFor(now.objective, result.count, event)
		if gain == 0 then
			break
		end
		moved = true
		result.count = math.min(now.required, result.count + gain)
		if result.count >= now.required then
			result.index += 1
			result.count = 0
			table.insert(changes, { kind = "objectiveDone", questId = now.quest.id })
			settle(story, result, context, changes)
		end
		if now.objective.type ~= "reach" then
			break
		end
	end
	moved = moved
		or result.current ~= state.current
		or result.index ~= state.index
		or result.count ~= state.count
	return result, changes, moved
end

-- Contexte du récit lu dans un profil : niveau, objets, drapeaux, états des quêtes. `extra` : drapeaux
-- calculés, jamais enregistrés (voir `variant`).
-- `ready` : domaines prêts (voir `effective`).
function StoryFlow.contextOf(
	state: State,
	data: any,
	extra: { [string]: string }?,
	ready: { [string]: boolean }?
): any
	local context: any = DialogueFlow.contextOf(data, StoryFlow.questStates(state), extra)
	context.ready = ready
	return context
end

-- Évènement du récit tiré d'un signal de quête (GameEventMap), ou nil s'il ne concerne pas l'histoire.
function StoryFlow.eventFrom(name: string, payload: any): Event?
	if not StoryFlow.TYPES[name] then
		return nil
	end
	local fields: { [string]: any } = if type(payload) == "table" then payload else {}
	local function text(key: string): string?
		return if type(fields[key]) == "string" then fields[key] else nil
	end
	return {
		type = name,
		target = text("target"),
		species = text("species"),
		region = text("region"),
		kind = text("kind"),
		item = text("item"),
		value = text("value"),
		amount = whole(fields.amount),
	}
end

-- Lit l'avancement du profil, applique un évènement et réécrit `data.mainQuest` en une fois. Seul point
-- d'écriture : les récompenses à verser sont dans les changements `questDone`, qui n'arrivent qu'une fois.
function StoryFlow.apply(
	story: Story,
	data: any,
	event: Event?,
	extra: { [string]: string }?,
	ready: { [string]: boolean }?
): ({ Change }, boolean)
	local state = StoryFlow.load(story, data.mainQuest)
	local result, changes, moved =
		StoryFlow.advance(story, state, event, StoryFlow.contextOf(state, data, extra, ready))
	if moved then
		data.mainQuest = StoryFlow.save(result)
	end
	return changes, moved
end

-- Scène à jouer quand le joueur s'adresse à ce personnage ou touche cet objet, ou nil.
function StoryFlow.sceneAt(story: Story, state: State, context: any, targetId: string): any?
	local now = StoryFlow.current(story, state, context)
	local objective = if now ~= nil then now.objective else nil
	if objective == nil or objective.scene == nil then
		return nil
	end
	local scene = story.scenes[objective.scene]
	return if scene ~= nil and scene.npcId == targetId then scene else nil
end

-- Point du monde où l'objectif se joue (objet à toucher, prochaine étape d'escorte), ou nil.
function StoryFlow.pointOf(story: Story, objective: Objective?, count: number): any?
	if objective == nil then
		return nil
	end
	objective = StoryFlow.touchable(objective)
	if objective.path ~= nil then
		return story.points[objective.path[count + 1] or ""]
	end
	if objective.scene ~= nil then
		return story.points[story.scenes[objective.scene].npcId]
	end
	return if StoryFlow.GESTURES[objective.type] then story.points[objective.target] else nil
end

-- Endroit à montrer pour l'objectif réel, ou nil s'il n'y en a aucun. `npcAt(id)` : position d'un personnage
-- ({ x, z }) ; `placeAt(spot)` : position d'un point ou d'un repère ; `centres` : villes du récit. L'objectif qui
-- se fait « n'importe où » (chasse, récolte, forge, livre) montre son remplaçant, sinon l'étape voisine.
function StoryFlow.guideSpot(
	story: Story,
	quest: Quest,
	index: number,
	count: number,
	context: any,
	npcAt: (id: string) -> { x: number, z: number }?,
	placeAt: (spot: any) -> (number?, number?),
	centres: { [string]: any }
): { x: number, z: number }?
	local function locate(objective: Objective, at: number): { x: number, z: number }?
		local reperes = (story :: any).reperes or {}
		local spot = StoryFlow.pointOf(story, objective, at) or reperes[objective.target]
		if spot ~= nil then
			local x, z = placeAt(spot)
			if x ~= nil and z ~= nil then
				return { x = x, z = z }
			end
		end
		local npc = npcAt(objective.at or objective.target)
		if npc ~= nil then
			return npc
		end
		local centre = centres[objective.target]
		return if centre ~= nil then { x = centre.x, z = centre.z } else nil
	end
	local written = quest.objectives[index]
	if written == nil then
		return nil
	end
	local objective = StoryFlow.effective(written, context)
	local found = locate(objective, math.min(count, StoryFlow.required(objective) - 1))
	if found ~= nil then
		return found
	end
	if written.standIn ~= nil then
		local step = written.standIn :: Objective?
		while step ~= nil do
			found = locate(step, 0)
			if found ~= nil then
				return found
			end
			step = step.standIn
		end
	end
	-- L'étape d'avant (on en vient), puis celle d'après.
	for distance = 1, #quest.objectives do
		for _, other in { index - distance, index + distance } do
			local neighbour = quest.objectives[other]
			if neighbour ~= nil then
				found = locate(StoryFlow.effective(neighbour, context), 0)
				if found ~= nil then
					return found
				end
			end
		end
	end
	return nil
end

-- États des quêtes pour les conditions de dialogue : « active » ou « done ».
function StoryFlow.questStates(state: State): { [string]: string }
	local states: { [string]: string } = {}
	for id in state.done do
		states[id] = "done"
	end
	if state.current ~= nil then
		states[state.current] = "active"
	end
	return states
end

-- Entrées du journal (format de QuestJournal) : ce qui est fait, ce qui est en cours, et rien de la suite, pour
-- ne pas la dévoiler. `text` traduit une clé.
function StoryFlow.journalEntries(
	story: Story,
	state: State,
	context: any,
	text: (key: string) -> string
): { any }
	local entries = {}
	for _, quest in story.quests do
		if state.done[quest.id] == true then
			table.insert(entries, {
				id = quest.id,
				source = "main",
				title = text(quest.title),
				level = quest.level,
				status = "done",
			})
		elseif quest.id == state.current and not quest.coming then
			local now = StoryFlow.current(story, state, context)
			local entry: { [string]: any } = {
				id = quest.id,
				source = "main",
				title = text(quest.title),
				level = quest.level,
				status = "locked",
			}
			if now ~= nil and now.objective ~= nil then
				entry.status = "active"
				entry.label = text(now.objective.label)
				entry.count = now.count
				entry.required = now.required
			end
			table.insert(entries, entry)
		end
	end
	return entries
end

-- Variante d'un secret, de 1 à `variants`, tirée de l'identité du joueur : toujours la même pour lui.
function StoryFlow.variant(userId: number, variants: number): number
	local id = math.abs(whole(userId) or 0)
	-- Mélange simple : deux comptes créés à la suite n'ont pas forcément des secrets voisins.
	return (id * 7919 + math.floor(id / 97)) % variants + 1
end

-- ---------------------------------------------------------------------------------------------
-- Contrôle des données
-- ---------------------------------------------------------------------------------------------

local function checkConditions(list: { string }?, where: string, report: (string) -> ())
	for _, text in list or {} :: { string } do
		local _, reason = DialogueTree.parse(text)
		if reason ~= nil then
			report(where .. " : " .. reason)
		end
	end
end

-- Liste les défauts du récit (vide = jouable) : identifiants, types, scènes, points, conditions.
function StoryFlow.validate(story: Story): { string }
	local problems: { string } = {}
	local function report(text: string)
		table.insert(problems, text)
	end
	local seen: { [string]: boolean } = {}
	local level = 0
	for _, quest in story.quests do
		if seen[quest.id] then
			report(quest.id .. " : identifiant en double")
		end
		seen[quest.id] = true
		if quest.level < level then
			report(quest.id .. " : niveau plus bas que la quête précédente")
		end
		level = quest.level
		checkConditions(quest.when, quest.id, report)
		-- `when` est relu tant que la quête n'a pas avancé : un choix qu'elle fait elle-même la ferait sauter.
		for _, objective in quest.objectives do
			for _, text in quest.when or {} :: { string } do
				if objective.type == "choose" and string.find(text, objective.target, 1, true) then
					report(quest.id .. " : dépend de son propre choix")
				end
			end
		end
		if #quest.objectives == 0 then
			report(quest.id .. " : aucun objectif")
		end
		for index, objective in quest.objectives do
			local where = quest.id .. " objectif " .. index
			checkConditions(objective.when, where, report)
			if not StoryFlow.TYPES[objective.type] then
				report(where .. " : type inconnu « " .. tostring(objective.type) .. " »")
			elseif not quest.coming then
				local scene = if objective.scene ~= nil then story.scenes[objective.scene] else nil
				if objective.scene ~= nil and scene == nil then
					report(where .. " : scène absente « " .. objective.scene .. " »")
				end
				if objective.type == "choose" and scene == nil then
					report(where .. " : un choix se fait dans une scène")
				end
				if scene ~= nil and scene.npcId ~= (objective.at or objective.target) then
					report(where .. " : la scène se joue ailleurs (" .. scene.npcId .. ")")
				end
				if StoryFlow.GESTURES[objective.type] and story.points[objective.target] == nil then
					report(where .. " : point absent « " .. objective.target .. " »")
				end
				if objective.type == "escort" and objective.path == nil then
					report(where .. " : trajet absent")
				end
				if objective.path ~= nil then
					for _, id in objective.path do
						if story.points[id] == nil then
							report(where .. " : étape absente « " .. id .. " »")
						end
					end
				end
				local step = objective :: Objective?
				while step ~= nil do
					if StoryFlow.required(step) < 1 then
						report(where .. " : quantité nulle")
					end
					if not StoryFlow.TYPES[step.type] then
						report(where .. " : remplaçant de type inconnu")
					end
					local touched: { string } = step.path
						or (
							if StoryFlow.GESTURES[step.type] and step.scene == nil
								then { step.target }
								else {}
						)
					for _, id in touched do
						if story.points[id] == nil then
							report(where .. " : point absent « " .. id .. " »")
						end
					end
					step = step.standIn
				end
			end
		end
	end
	return problems
end

return StoryFlow
