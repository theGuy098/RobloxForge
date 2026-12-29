--!strict
-- Boss mondiaux à horaires fixes (logique pure, sans API Roblox, déterministe).
--
-- Tout se calcule en secondes UTC depuis l'époque Unix. Il n'y a délibérément aucune heure locale :
-- un serveur qui passe à l'heure d'été ou d'hiver ne voit donc aucun créneau se décaler ou se répéter.
--
-- Chaque boss a un décalage `offset` (secondes dans sa période) et une période (3 h par défaut). Son
-- k-ième créneau commence à offset + k × période et dure `windowSeconds` (25 min par défaut). Des
-- décalages différents évitent que deux boss apparaissent en même temps. Si malgré tout deux fenêtres
-- se recouvrent, `activeOne` ne retient qu'un seul boss : celui dont la fenêtre a commencé en premier.
--
-- Le temps `now` est toujours fourni par l'appelant : le module ne lit jamais l'horloge.

local WorldBossSchedule = {}

-- Réglages. Les récompenses par rang sont listées du meilleur au moins bon ; `through` est le rang
-- le plus élevé couvert par le palier.
WorldBossSchedule.config = {
	period = 10800, -- 3 h entre deux créneaux d'un même boss
	windowSeconds = 1500, -- 25 min d'apparition
	prealertSeconds = 600, -- première annonce, 10 min avant
	alertSeconds = 60, -- annonce pressante, 1 min avant
	minShare = 0.02, -- part minimale des dégâts totaux pour être classé (2 %)
	minDamage = 100, -- en dessous, quelques coups isolés ne comptent pas
	rewards = {
		{ through = 1, tier = "legendaire" },
		{ through = 3, tier = "epique" },
		{ through = 10, tier = "rare" },
		{ through = math.huge, tier = "commun" },
	},
}

export type Def = {
	id: string,
	name: string,
	zone: string,
	offset: number, -- secondes depuis le début de la période, dans [0 ; period[
	period: number?, -- nil : config.period
	windowSeconds: number?, -- nil : config.windowSeconds
}

export type Occurrence = {
	id: string,
	index: number, -- numéro du créneau (peut être négatif avant l'époque)
	startsAt: number,
	endsAt: number,
}

export type Announcement = {
	kind: string, -- prealerte, alerte, apparition, eclipse, mort
	at: number, -- instant de l'événement, en secondes UTC
	leadSeconds: number, -- secondes restant avant l'événement (0 si déjà à l'instant)
	message: string,
	startsAt: number, -- début du créneau concerné
}

export type Ranked = { id: any, damage: number, rank: number, tier: string }

local function periodOf(def: Def): number
	return def.period or WorldBossSchedule.config.period
end

local function windowOf(def: Def): number
	return def.windowSeconds or WorldBossSchedule.config.windowSeconds
end

-- Liste des problèmes de la définition (vide si elle est utilisable).
function WorldBossSchedule.validate(def: any): { string }
	local problems: { string } = {}
	if type(def) ~= "table" then
		return { "définition absente" }
	end
	if type(def.id) ~= "string" or def.id == "" then
		table.insert(problems, "identifiant manquant")
	end
	if type(def.name) ~= "string" or def.name == "" then
		table.insert(problems, `{tostring(def.id)} : nom manquant`)
	end
	local period = periodOf(def)
	local window = windowOf(def)
	if type(def.offset) ~= "number" or def.offset < 0 or def.offset >= period then
		table.insert(problems, `{tostring(def.id)} : décalage hors de [0 ; période[`)
	end
	if period <= 0 then
		table.insert(problems, `{tostring(def.id)} : période non positive`)
	end
	if window <= 0 or window >= period then
		table.insert(problems, `{tostring(def.id)} : fenêtre hors de ]0 ; période[`)
	end
	return problems
end

local function occurrenceAt(def: Def, index: number): Occurrence
	local start = def.offset + index * periodOf(def)
	return {
		id = def.id,
		index = index,
		startsAt = start,
		endsAt = start + windowOf(def),
	}
end

-- Numéro du créneau dont la période contient `now` (le dernier commencé, actif ou non).
local function indexAt(now: number, def: Def): number
	return math.floor((now - def.offset) / periodOf(def))
end

-- Créneau en cours du boss, ou nil si sa fenêtre n'est pas ouverte à `now`.
function WorldBossSchedule.active(now: number, def: Def): Occurrence?
	local occurrence = occurrenceAt(def, indexAt(now, def))
	if now >= occurrence.startsAt and now < occurrence.endsAt then
		return occurrence
	end
	return nil
end

-- Prochain créneau dont le début est strictement après `now` (le créneau en cours n'est pas compté).
function WorldBossSchedule.next(now: number, def: Def): Occurrence
	return occurrenceAt(def, indexAt(now, def) + 1)
end

-- Boss mondial unique actif parmi `defs` : le créneau ouvert le plus tôt l'emporte, à égalité la
-- première définition de la liste. Renvoie nil si aucune fenêtre n'est ouverte.
function WorldBossSchedule.activeOne(now: number, defs: { Def }): Occurrence?
	local best: Occurrence? = nil
	for _, def in defs do
		local occurrence = WorldBossSchedule.active(now, def)
		if occurrence and (best == nil or occurrence.startsAt < best.startsAt) then
			best = occurrence
		end
	end
	return best
end

-- Vrai si les fenêtres de deux boss de même période se recouvrent (les périodes différentes ne sont
-- pas comparées : les designers gardent une période commune à tous les boss mondiaux).
function WorldBossSchedule.overlaps(a: Def, b: Def): boolean
	local period = periodOf(a)
	if periodOf(b) ~= period then
		return false
	end
	-- Écart circulaire entre les deux décalages : la fenêtre de b commence `gap` secondes après celle de a.
	local gap = (b.offset - a.offset) % period
	return gap < windowOf(a) or period - gap < windowOf(b)
end

-- Paires de boss dont les fenêtres se recouvrent (liste d'identifiants « a/b »). Vide si le calendrier est sûr.
function WorldBossSchedule.conflicts(defs: { Def }): { string }
	local found: { string } = {}
	for i = 1, #defs do
		for j = i + 1, #defs do
			if WorldBossSchedule.overlaps(defs[i], defs[j]) then
				table.insert(found, `{defs[i].id}/{defs[j].id}`)
			end
		end
	end
	return found
end

local function eventsOf(occurrence: Occurrence, killedAt: number?): { { kind: string, at: number } }
	local config = WorldBossSchedule.config
	local events = {
		{ kind = "prealerte", at = occurrence.startsAt - config.prealertSeconds },
		{ kind = "alerte", at = occurrence.startsAt - config.alertSeconds },
		{ kind = "apparition", at = occurrence.startsAt },
	}
	-- Une mort pendant la fenêtre remplace l'éclipse de fin de fenêtre.
	if killedAt ~= nil and killedAt >= occurrence.startsAt and killedAt < occurrence.endsAt then
		table.insert(events, { kind = "mort", at = killedAt })
	else
		table.insert(events, { kind = "eclipse", at = occurrence.endsAt })
	end
	return events
end

local function minutes(seconds: number): string
	local n = math.ceil(seconds / 60)
	return if n > 1 then `{n} minutes` else `{n} minute`
end

local function messageFor(kind: string, def: Def): string
	if kind == "prealerte" then
		return `{def.name} apparaîtra dans {minutes(WorldBossSchedule.config.prealertSeconds)}.`
	elseif kind == "alerte" then
		return `{def.name} apparaîtra dans {minutes(WorldBossSchedule.config.alertSeconds)} !`
	elseif kind == "apparition" then
		return `{def.name} est apparu dans {def.zone} : il restera {windowOf(def) // 60} minutes.`
	elseif kind == "mort" then
		return `{def.name} a été vaincu. Le classement des dégâts est établi.`
	end
	return `{def.name} disparaît dans les brumes.`
end

-- Prochaine annonce à faire pour ce boss : la première de ses étapes (pré-alerte, alerte, apparition,
-- éclipse ou mort) dont l'instant n'est pas passé. `killedAt` (optionnel) est l'instant de la mort du
-- boss ; une mort pendant la fenêtre remplace l'éclipse. Après une mort, rien n'est annoncé jusqu'au
-- créneau suivant, car la mort déjà passée n'est plus une étape à venir.
function WorldBossSchedule.announce(now: number, def: Def, killedAt: number?): Announcement
	local current = indexAt(now, def)
	for index = current, current + 1 do
		local occurrence = occurrenceAt(def, index)
		for _, event in eventsOf(occurrence, killedAt) do
			if event.at >= now then
				return {
					kind = event.kind,
					at = event.at,
					leadSeconds = event.at - now,
					message = messageFor(event.kind, def),
					startsAt = occurrence.startsAt,
				}
			end
		end
	end
	-- Inatteignable : le créneau suivant a toujours une pré-alerte à venir.
	error("annonce introuvable")
end

-- Place un identifiant dans le classement : pour l'ordre des ex æquo, on compare sa forme texte.
local function idOrder(a: any, b: any): boolean
	return tostring(a) < tostring(b)
end

-- Palier de récompense d'un rang (1 = premier).
local function tierFor(rank: number): string
	for _, reward in WorldBossSchedule.config.rewards do
		if rank <= reward.through then
			return reward.tier
		end
	end
	return WorldBossSchedule.config.rewards[#WorldBossSchedule.config.rewards].tier
end

-- Classement des dégâts. `damageTable` : { [identifiant] = dégâts }. Seuls comptent les dégâts
-- numériques, finis et positifs ; un joueur n'est classé que s'il atteint à la fois `minDamage` et
-- `minShare` des dégâts totaux. Renvoie au plus `n` rangs (tous les classés si n est nil), du plus
-- fort au plus faible ; à dégâts égaux, l'ordre suit la forme texte de l'identifiant.
function WorldBossSchedule.rank(damageTable: { [any]: any }, n: number?): { Ranked }
	local config = WorldBossSchedule.config
	local entries: { { id: any, damage: number } } = {}
	local total = 0
	for id, damage in damageTable do
		if type(damage) == "number" and damage == damage and damage > 0 and damage < math.huge then
			total += damage
			table.insert(entries, { id = id, damage = damage })
		end
	end
	local threshold = math.max(config.minDamage, total * config.minShare)
	local eligible = {}
	for _, entry in entries do
		if entry.damage >= threshold then
			table.insert(eligible, entry)
		end
	end
	table.sort(eligible, function(a, b)
		if a.damage ~= b.damage then
			return a.damage > b.damage
		end
		return idOrder(a.id, b.id)
	end)
	local limit = #eligible
	if n ~= nil then
		limit = math.min(limit, math.max(0, math.floor(n)))
	end
	local ranked: { Ranked } = {}
	for position = 1, limit do
		local entry = eligible[position]
		table.insert(ranked, {
			id = entry.id,
			damage = entry.damage,
			rank = position,
			tier = tierFor(position),
		})
	end
	return ranked
end

return WorldBossSchedule
