--!strict
-- Règles serveur de la récolte (logique pure, sans API Roblox) : un geste commence près du gisement, dure un
-- minimum de temps, se termine près du gisement ; sa qualité vient de la précision du geste, jamais du hasard ;
-- le gisement se partage sans que personne soit lésé ; l'expérience et les unités ont des plafonds glissants.
-- Le service ne donne que ce que ces fonctions accordent : aucune récompense sans contrôle de distance et de délai.

local GatherRules = {}

export type Pos = { x: number, y: number, z: number }

export type Session = {
	token: number,
	nodeId: string,
	kind: string,
	startedAt: number,
	duration: number,
	sweet: number,
	width: number,
	easy: boolean,
}

export type Ledger = {
	counter: number,
	lastBegin: number,
	begins: { number },
	open: Session?,
	units: { { number } },
	xp: { { number } },
}

export type Outcome = { tier: number, precision: number, session: Session }

function GatherRules.newLedger(): Ledger
	return { counter = 0, lastBegin = -math.huge, begins = {}, open = nil, units = {}, xp = {} }
end

-- Distance au sol (x, z) et écart vertical sont contrôlés séparément : une falaise n'ouvre pas un gisement.
function GatherRules.near(rules: any, a: Pos, b: Pos): boolean
	local dx, dz = a.x - b.x, a.z - b.z
	local reach = rules.promptDistance + rules.slack
	return dx * dx + dz * dz <= reach * reach and math.abs(a.y - b.y) <= rules.height
end

local function prune(list: { { number } }, now: number, window: number)
	while #list > 0 and list[1][1] <= now - window do
		table.remove(list, 1)
	end
end

local function sum(list: { { number } }): number
	local total = 0
	for _, item in list do
		total += item[2]
	end
	return total
end

-- Début de geste. `req` : now, player (Pos), node (Pos), nodeReadyAt, alive, kind, nodeId, gesture, roll (0 à 1), easy.
-- Renvoie la session, ou nil et la raison : "mort", "loin", "pas_pret", "trop_vite", "trop_de_gestes".
function GatherRules.begin(rules: any, ledger: Ledger, req: any): (Session?, string?)
	if not req.alive then
		return nil, "mort"
	end
	if not GatherRules.near(rules, req.player, req.node) then
		return nil, "loin"
	end
	if req.nodeReadyAt > req.now then
		return nil, "pas_pret"
	end
	if req.now - ledger.lastBegin < rules.minGap then
		return nil, "trop_vite"
	end
	while #ledger.begins > 0 and ledger.begins[1] <= req.now - 60 do
		table.remove(ledger.begins, 1)
	end
	if #ledger.begins >= rules.maxPerMinute then
		return nil, "trop_de_gestes"
	end
	local g = req.gesture
	ledger.counter += 1
	ledger.lastBegin = req.now
	table.insert(ledger.begins, req.now)
	local session: Session = {
		token = ledger.counter,
		nodeId = req.nodeId,
		kind = req.kind,
		startedAt = req.now,
		duration = g.duration,
		sweet = g.sweetMin + (g.sweetMax - g.sweetMin) * req.roll,
		width = g.width,
		easy = req.easy == true,
	}
	ledger.open = session
	return session, nil
end

-- Fin de geste. `req` : now, player (Pos), node (Pos), alive, token. Consomme la session quoi qu'il arrive.
-- Raisons : "pas_de_geste", "jeton", "trop_tot", "trop_tard", "loin", "mort".
function GatherRules.finish(rules: any, ledger: Ledger, req: any): (Outcome?, string?)
	local session = ledger.open
	if session == nil then
		return nil, "pas_de_geste"
	end
	if session.token ~= req.token then
		return nil, "jeton"
	end
	ledger.open = nil
	if not req.alive then
		return nil, "mort"
	end
	local elapsed = req.now - session.startedAt
	if elapsed < session.duration * rules.minElapsed then
		return nil, "trop_tot"
	end
	if elapsed > session.duration + rules.grace then
		return nil, "trop_tard"
	end
	if not GatherRules.near(rules, req.player, req.node) then
		return nil, "loin"
	end
	local precision = 1 - math.abs(elapsed / session.duration - session.sweet) / session.width
	local tier = if precision >= rules.fineAt then 2 elseif precision >= 0 then 1 else 0
	-- Version simple : un seul appui, sans viser ; le geste est toujours « soigné ».
	if session.easy then
		tier = 1
	end
	return { tier = tier, precision = precision, session = session }, nil
end

-- Unités voulues par un geste de qualité `tier` (0 brut, 1 soigné, 2 fin).
function GatherRules.units(rules: any, tier: number): number
	return rules.units[tier + 1]
end

-- Part qu'un joueur peut prendre d'un gisement quand `others` autres gestes y sont en cours : jamais plus que sa
-- part équitable, le dernier prend le reste. La somme ne dépasse jamais `remaining`.
function GatherRules.take(remaining: number, wanted: number, others: number): number
	if remaining <= 0 or wanted <= 0 then
		return 0
	end
	local fair = math.ceil(remaining / (math.max(0, others) + 1))
	return math.min(wanted, remaining, fair)
end

-- Plafond d'unités sur une heure glissante : renvoie ce qui est accordé (0 au-delà du plafond).
function GatherRules.capUnits(rules: any, ledger: Ledger, now: number, units: number): number
	prune(ledger.units, now, rules.hourSeconds)
	local granted = math.max(0, math.min(units, rules.unitsPerHour - sum(ledger.units)))
	if granted > 0 then
		table.insert(ledger.units, { now, granted })
	end
	return granted
end

-- Expérience d'un geste : minutes de combat équivalentes x expérience par minute du niveau du gisement, avec l'écart
-- de niveau du combat. Plafond glissant en minutes équivalentes du niveau du joueur : au-delà, 0.
function GatherRules.xp(
	progression: any,
	rules: any,
	ledger: Ledger,
	now: number,
	playerLevel: number,
	nodeLevel: number,
	minutes: number
): number
	prune(ledger.xp, now, rules.hourSeconds)
	local xp = math.floor(
		minutes
				* progression.xpPerMinute(nodeLevel)
				* progression.gapMultiplier(playerLevel, nodeLevel)
			+ 0.5
	)
	local equivalent = xp / math.max(1, progression.xpPerMinute(playerLevel))
	if xp <= 0 or sum(ledger.xp) + equivalent > rules.xpMinutesPerHour then
		return 0
	end
	table.insert(ledger.xp, { now, equivalent })
	return xp
end

return GatherRules
