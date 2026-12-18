--!strict
-- Ce que les joueurs doivent voir des évènements mondiaux à l'instant `now` : boss mondial en préparation
-- ou en cours, saisons actives et prochaine saison. Logique pure, sans API Roblox : l'horloge (secondes
-- UTC, comme os.time) et la liste des boss sont toujours passées en paramètre, et le même instant donne
-- toujours le même résultat. Les créneaux viennent de WorldBossSchedule (UTC, sans heure locale) et les
-- saisons de SeasonEvents. Ce module n'appelle jamais l'horloge et n'apparaît aucun monstre : il annonce.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune (même motif que RewardFlow).
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local WorldBossSchedule = load("logic", "WorldBossSchedule")
local SeasonEvents = load("logic", "SeasonEvents")

local WorldEventFlow = {}

-- Phases annoncées pour un boss, de la plus lointaine à la plus proche de l'apparition.
-- « apparition » : la fenêtre est ouverte. « mort » : le boss a été vaincu pendant cette fenêtre.
export type BossDef = {
	id: string,
	name: string,
	zone: string,
	offset: number,
	period: number?,
	windowSeconds: number?,
}

export type BossEvent = {
	id: string,
	name: string,
	zone: string,
	phase: string, -- prealerte, alerte, apparition, mort
	startsAt: number, -- début du créneau concerné
	endsAt: number, -- fin du créneau concerné
	minutesLeft: number, -- minutes entières arrondies au-dessus, avant l'apparition ou avant la fin
}

export type SeasonInfo = { id: string, name: string }

export type NextSeason = { id: string, name: string, startsAt: number }

export type Snapshot = {
	boss: BossEvent?,
	seasons: { SeasonInfo },
	nextSeason: NextSeason?,
}

-- Boss mondiaux proposés (docs/donjons_evenements.md, section 2). Ce planning n'est pas encore validé par le
-- design : il vit ici, et non dans un fichier de données, tant qu'aucun WorldBossData n'existe.
-- Les trois fenêtres ne se recouvrent pas (WorldBossSchedule.conflicts vide), ce que les tests vérifient.
WorldEventFlow.bosses = {
	{ id = "vieux_crabe_roi", name = "Vieux Crabe-Roi", zone = "zone_rives", offset = 0 },
	{ id = "meunier_fendu", name = "Meunier Fendu", zone = "zone_champs_de_sel", offset = 3600 },
	{
		id = "cerf_blanc_des_brumes",
		name = "Cerf Blanc des Brumes",
		zone = "zone_sylve_grise",
		offset = 7200,
	},
}

-- Un instant n'est exploitable que s'il est un nombre fini : NaN ou infini donneraient des créneaux absurdes.
local function isFiniteTime(now: any): boolean
	return type(now) == "number" and now == now and now ~= math.huge and now ~= -math.huge
end

-- Minutes entières arrondies au-dessus : 9 min 30 s restantes s'affichent « 10 min ».
local function minutesOf(seconds: number): number
	return math.ceil(seconds / 60)
end

-- Évènement de boss à l'instant `now` pour une définition, ou nil si rien n'est à montrer.
-- Une fenêtre ouverte prime sur la préparation ; la mort n'est retenue que si elle a eu lieu dans CE créneau.
local function bossEventAt(now: number, def: BossDef, killedAt: number?): BossEvent?
	local config = WorldBossSchedule.config
	local active = WorldBossSchedule.active(now, def)
	if active ~= nil then
		local phase = "apparition"
		if killedAt ~= nil and killedAt >= active.startsAt and killedAt < active.endsAt then
			phase = "mort"
		end
		return {
			id = def.id,
			name = def.name,
			zone = def.zone,
			phase = phase,
			startsAt = active.startsAt,
			endsAt = active.endsAt,
			minutesLeft = minutesOf(active.endsAt - now),
		}
	end
	-- Fenêtre fermée : seul le créneau suivant peut être annoncé. Son début est toujours après `now`.
	local upcoming = WorldBossSchedule.next(now, def)
	local remaining = upcoming.startsAt - now
	local phase: string? = nil
	if remaining <= config.alertSeconds then
		phase = "alerte"
	elseif remaining <= config.prealertSeconds then
		phase = "prealerte"
	end
	if phase == nil then
		return nil
	end
	return {
		id = def.id,
		name = def.name,
		zone = def.zone,
		phase = phase,
		startsAt = upcoming.startsAt,
		endsAt = upcoming.endsAt,
		minutesLeft = minutesOf(remaining),
	}
end

-- Choisit le boss à montrer : une fenêtre ouverte l'emporte sur une préparation, puis le début le plus
-- proche, à égalité la première définition de la liste. Les définitions invalides sont ignorées.
local function pickBoss(now: number, defs: { BossDef }, killedAt: { [string]: number }?): BossEvent?
	local best: BossEvent? = nil
	for _, def in defs do
		if #WorldBossSchedule.validate(def) == 0 then
			local event = bossEventAt(now, def, if killedAt then killedAt[def.id] else nil)
			if event ~= nil then
				local bestOpen = best ~= nil
					and (best.phase == "apparition" or best.phase == "mort")
				local eventOpen = event.phase == "apparition" or event.phase == "mort"
				if
					best == nil
					or (eventOpen and not bestOpen)
					or (eventOpen == bestOpen and event.startsAt < best.startsAt)
				then
					best = event
				end
			end
		end
	end
	return best
end

-- Instantané complet à l'instant `now` (secondes UTC). `bosses` vaut WorldEventFlow.bosses par défaut ;
-- `killedAt` associe à un identifiant de boss l'instant de sa mort (optionnel). Un instant invalide donne
-- un instantané vide plutôt qu'une erreur, pour que le service ne plante jamais sur une horloge défaillante.
function WorldEventFlow.snapshot(
	now: number,
	bosses: { BossDef }?,
	killedAt: { [string]: number }?
): Snapshot
	if not isFiniteTime(now) then
		return { boss = nil, seasons = {}, nextSeason = nil }
	end
	local seasons: { SeasonInfo } = {}
	for _, event in SeasonEvents.active(now) do
		table.insert(seasons, { id = event.id, name = event.name })
	end
	local nextList = SeasonEvents.upcoming(now, 1)
	local nextSeason: NextSeason? = nil
	if #nextList > 0 then
		local first = nextList[1]
		nextSeason = { id = first.id, name = first.name, startsAt = first.startsAt }
	end
	return {
		boss = pickBoss(now, bosses or WorldEventFlow.bosses, killedAt),
		seasons = seasons,
		nextSeason = nextSeason,
	}
end

-- Empreinte de l'instantané : deux instantanés qui s'affichent pareil ont la même empreinte. Le service
-- n'envoie un nouvel état que lorsqu'elle change (changement de phase, minute affichée, saison).
function WorldEventFlow.keyOf(snapshot: Snapshot): string
	local parts: { string } = {}
	local boss = snapshot.boss
	if boss ~= nil then
		table.insert(parts, `{boss.id}|{boss.phase}|{boss.minutesLeft}`)
	else
		table.insert(parts, "-")
	end
	local ids: { string } = {}
	for _, season in snapshot.seasons do
		table.insert(ids, season.id)
	end
	table.insert(parts, table.concat(ids, ","))
	local nextSeason = snapshot.nextSeason
	table.insert(parts, if nextSeason ~= nil then nextSeason.id else "-")
	return table.concat(parts, ";")
end

return WorldEventFlow
