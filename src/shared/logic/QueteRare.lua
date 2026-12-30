--!strict
-- Quêtes rares (PD §12.1, §12.4) : budget, tirage, conditions, expiration. Logique pure : l'heure, les hasards et
-- l'état (profil, registre commun) sont passés par l'appelant. Les objectifs suivent le moteur du prologue
-- (logic/MainQuest) : aucun type nouveau. Le contenu des quêtes reste côté serveur (histoire/QuetesRares).

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local MainQuest = load("logic", "MainQuest")

local QueteRare = {}

QueteRare.CONFIG = {
	-- Budget : au plus `per` quêtes par semaine pour `for_` actifs réguliers ; une seule en dessous.
	per = 3,
	for_ = 50,
	-- Actif régulier : au moins `regularDays` jours différents sur `windowDays`.
	regularDays = 3,
	windowDays = 14,
	-- Chance par contrôle, une fois les conditions réunies, et intervalle entre deux contrôles (secondes).
	chance = 0.02,
	checkSeconds = 60,
	-- Semaines sans nouvelle quête rare pour un même joueur après une attribution.
	cooldownWeeks = 8,
	-- Livre de classe : 1 quête réussie sur 20 ; parmi eux 90 % rare, 9 % épique, 1 % légendaire [P15].
	bookChance = 1 / 20,
	bookRare = 0.90,
	bookEpic = 0.09,
}

local DAY = 86400

export type Moment = string
export type Conditions = { lieu: string, moment: Moment, objet: string }
export type Active = { id: string, debut: number, fin: number, index: number, count: number }
export type Done = { jour: number, issue: string }
-- Champ `quetesRares` du profil.
export type State = {
	jours: { number },
	semaine: number,
	derniere: number,
	faites: { [string]: Done },
	active: Active?,
}
export type Ledger = { actifs: number, prises: { [string]: { q: string, t: number } } }
export type Facts = {
	places: { [string]: boolean },
	moment: Moment,
	materials: { [string]: number },
}
export type Pools = { lieux: { string }, moments: { string }, objets: { string } }

----------------------------------------------------------------------------------------------------------
-- Temps

function QueteRare.day(now: number): number
	return math.floor(now / DAY)
end

-- Semaine qui commence le lundi à 0 h UTC (le jour 0 était un jeudi).
function QueteRare.week(now: number): number
	return math.floor((QueteRare.day(now) + 3) / 7)
end

function QueteRare.weekStart(week: number): number
	return (week * 7 - 3) * DAY
end

function QueteRare.moment(hour: number): Moment
	if hour >= 5 and hour < 10 then
		return "matin"
	elseif hour >= 10 and hour < 17 then
		return "jour"
	elseif hour >= 17 and hour < 20 then
		return "soir"
	end
	return "nuit"
end

----------------------------------------------------------------------------------------------------------
-- Actifs réguliers et budget

-- Ajoute `today` et oublie ce qui sort de la fenêtre. Renvoie une liste neuve, triée.
function QueteRare.noteDay(jours: { number }, today: number): { number }
	local kept: { number } = {}
	for _, day in jours do
		if day > today - QueteRare.CONFIG.windowDays and day < today then
			table.insert(kept, day)
		end
	end
	table.insert(kept, today)
	table.sort(kept)
	return kept
end

function QueteRare.isRegular(jours: { number }, today: number): boolean
	local count, seen = 0, {}
	for _, day in jours do
		if not seen[day] and day > today - QueteRare.CONFIG.windowDays and day <= today then
			seen[day] = true
			count += 1
		end
	end
	return count >= QueteRare.CONFIG.regularDays
end

function QueteRare.cap(actifs: number): number
	if actifs < 1 then
		return 0
	elseif actifs < QueteRare.CONFIG.for_ then
		return 1
	end
	return math.floor(actifs * QueteRare.CONFIG.per / QueteRare.CONFIG.for_)
end

-- Part du budget ouverte à l'instant `now` : étalée sur la semaine, pour que le lundi n'emporte pas tout.
function QueteRare.allowed(cap: number, now: number): number
	if cap <= 0 then
		return 0
	end
	local elapsed = (now - QueteRare.weekStart(QueteRare.week(now))) / (7 * DAY)
	return math.min(cap, math.floor(cap * elapsed) + 1)
end

----------------------------------------------------------------------------------------------------------
-- Registre commun d'une semaine (une clé de DataStore). Fonctions pures : rejouables par UpdateAsync.

function QueteRare.ledger(old: any): Ledger
	local ledger: Ledger = { actifs = 0, prises = {} }
	if type(old) == "table" then
		if type(old.actifs) == "number" and old.actifs > 0 then
			ledger.actifs = math.floor(old.actifs)
		end
		if type(old.prises) == "table" then
			ledger.prises = table.clone(old.prises)
		end
	end
	return ledger
end

-- Compte un actif régulier de plus (une fois par joueur et par semaine : le profil le retient).
function QueteRare.register(old: any): Ledger
	local ledger = QueteRare.ledger(old)
	ledger.actifs += 1
	return ledger
end

-- Réserve une place. `previous` : actifs réguliers de la semaine d'avant, base du budget (0 : première semaine,
-- on prend ceux de la semaine en cours). Une seule prise par joueur et par semaine.
function QueteRare.claim(
	old: any,
	userId: number,
	questId: string,
	now: number,
	previous: number
): (Ledger, boolean, string?)
	local ledger = QueteRare.ledger(old)
	local key = tostring(userId)
	if ledger.prises[key] ~= nil then
		return ledger, false, "already"
	end
	local taken = 0
	for _ in ledger.prises do
		taken += 1
	end
	local base = if previous > 0 then previous else ledger.actifs
	if taken >= QueteRare.allowed(QueteRare.cap(base), now) then
		return ledger, false, "budget"
	end
	ledger.prises[key] = { q = questId, t = now }
	return ledger, true, nil
end

----------------------------------------------------------------------------------------------------------
-- Conditions personnelles et tirage

-- Empreinte stable d'un texte (FNV-1a réduite), dans [0, 2^31).
function QueteRare.hash(text: string): number
	local hash = 2166136261
	for i = 1, #text do
		hash = bit32.bxor(hash, string.byte(text, i))
		-- Multiplication par 16777619 modulo 2^32, en deux moitiés pour rester exacte.
		hash = (bit32.lshift(hash, 24) + hash * 403) % 4294967296
	end
	-- Brassage final : sans lui, deux joueurs voisins auraient des conditions voisines.
	hash = bit32.bxor(hash, bit32.rshift(hash, 15))
	return hash % 2147483648
end

local function pick(list: { string }, seed: string): string
	return list[1 + QueteRare.hash(seed) % #list]
end

-- Conditions de la quête pour ce joueur cette semaine. `quest.lieu` / `quest.moment` fixent un thème.
function QueteRare.conditions(userId: number, quest: any, week: number, pools: Pools): Conditions
	local seed = `{userId}|{quest.id}|{week}`
	return {
		lieu = quest.lieu or pick(pools.lieux, seed .. "|lieu"),
		moment = quest.moment or pick(pools.moments, seed .. "|moment"),
		objet = quest.objet or pick(pools.objets, seed .. "|objet"),
	}
end

function QueteRare.met(
	conditions: Conditions,
	facts: Facts,
	count: (any, string) -> number
): boolean
	return facts.places[conditions.lieu] == true
		and facts.moment == conditions.moment
		and count(facts.materials, conditions.objet) > 0
end

function QueteRare.blank(): State
	return { jours = {}, semaine = 0, derniere = 0, faites = {}, active = nil }
end

-- Quêtes que ce joueur peut encore recevoir : régulier, rien en cours, repos écoulé, jamais vécue.
function QueteRare.eligible(state: State, quests: { any }, level: number, now: number): { any }
	local week = QueteRare.week(now)
	local result = {}
	if
		state.active ~= nil
		or not QueteRare.isRegular(state.jours, QueteRare.day(now))
		or (state.derniere > 0 and week - state.derniere < QueteRare.CONFIG.cooldownWeeks)
	then
		return result
	end
	for _, quest in quests do
		if state.faites[quest.id] == nil and level >= quest.level then
			table.insert(result, quest)
		end
	end
	return result
end

-- Tirage : parmi les quêtes dont les conditions sont réunies, une chance très faible. `roll1` et `roll2`
-- sont des hasards du serveur dans [0, 1[.
function QueteRare.draw(
	userId: number,
	state: State,
	quests: { any },
	level: number,
	facts: Facts,
	pools: Pools,
	count: (any, string) -> number,
	now: number,
	roll1: number,
	roll2: number
): any?
	if roll1 >= QueteRare.CONFIG.chance then
		return nil
	end
	local week = QueteRare.week(now)
	local ready = {}
	for _, quest in QueteRare.eligible(state, quests, level, now) do
		if QueteRare.met(QueteRare.conditions(userId, quest, week, pools), facts, count) then
			table.insert(ready, quest)
		end
	end
	if #ready == 0 then
		return nil
	end
	return ready[math.min(#ready, 1 + math.floor(roll2 * #ready))]
end

----------------------------------------------------------------------------------------------------------
-- Vie d'une quête

-- Une seule chance : la quête est marquée dès qu'elle commence.
function QueteRare.start(state: State, quest: any, now: number): boolean
	if state.active ~= nil or state.faites[quest.id] ~= nil then
		return false
	end
	state.active = { id = quest.id, debut = now, fin = now + quest.duree, index = 1, count = 0 }
	state.faites[quest.id] = { jour = QueteRare.day(now), issue = "commencee" }
	state.derniere = QueteRare.week(now)
	return true
end

local function close(state: State, issue: string)
	local active = state.active
	if active ~= nil then
		local done = state.faites[active.id]
		if done ~= nil then
			done.issue = issue
		end
		state.active = nil
	end
end

-- Ferme la quête dont le temps est passé (le temps court aussi hors ligne). Vrai si elle vient d'expirer.
function QueteRare.expire(state: State, now: number): boolean
	if state.active ~= nil and now >= state.active.fin then
		close(state, "expiree")
		return true
	end
	return false
end

-- Objectif en cours, ou nil.
function QueteRare.objective(state: State, quest: any): any?
	local active = state.active
	if active == nil or active.id ~= quest.id then
		return nil
	end
	return quest.objectifs[active.index]
end

-- Fait avancer la quête en cours. Renvoie "rien", "progres", "objectif", "reussie", "ratee" ou "expiree".
-- "reussie" n'est renvoyé qu'une fois : la quête est fermée dans le même pas, la récompense aussi.
function QueteRare.advance(
	state: State,
	quest: any,
	eventName: string,
	payload: { [string]: any },
	level: number,
	now: number
): string
	local active = state.active
	if active == nil or active.id ~= quest.id then
		return "rien"
	end
	if QueteRare.expire(state, now) then
		return "expiree"
	end
	local forbidden = quest.interdit
	if forbidden ~= nil and forbidden.type == eventName and forbidden.target == payload.target then
		close(state, "ratee")
		return "ratee"
	end
	local data = {
		firstId = quest.id,
		quests = {
			{
				id = quest.id,
				level = quest.level,
				objectives = quest.objectifs,
				reward = quest.reward,
			},
		},
	}
	local nextState, changes = MainQuest.advance({
		current = quest.id,
		index = active.index,
		count = active.count,
		done = {},
		level = math.max(level, quest.level),
	}, {
		type = eventName,
		target = payload.target,
		species = payload.species,
		region = payload.region,
		item = payload.item,
		amount = payload.amount,
	}, data)
	if nextState.done[quest.id] then
		close(state, "reussie")
		return "reussie"
	end
	if #changes == 0 then
		return "rien"
	end
	local moved = nextState.index ~= active.index
	active.index, active.count = nextState.index, nextState.count
	return if moved then "objectif" else "progres"
end

-- Récompense à verser : XP et écus grandissent avec le niveau, pour rester « beaucoup » à tout âge.
function QueteRare.reward(quest: any, level: number): any
	local scale = 1 + 0.1 * math.max(0, level - quest.level)
	return {
		xp = math.floor(quest.reward.xp * scale),
		ecus = math.floor(quest.reward.ecus * scale),
		materials = table.clone(quest.reward.materials or {}),
		consumables = {},
	}
end

-- Rareté du livre de classe d'une quête réussie, ou nil (19 fois sur 20). `finished` : raretés dont des classes
-- sont jouables ; sinon le livre redevient rare.
function QueteRare.book(
	roll1: number,
	roll2: number,
	finished: { epique: boolean?, legendaire: boolean? }
): string?
	if roll1 >= QueteRare.CONFIG.bookChance then
		return nil
	end
	if roll2 < QueteRare.CONFIG.bookRare then
		return "rare"
	elseif roll2 < QueteRare.CONFIG.bookRare + QueteRare.CONFIG.bookEpic then
		return if finished.epique then "epique" else "rare"
	end
	return if finished.legendaire then "legendaire" else "rare"
end

return QueteRare
