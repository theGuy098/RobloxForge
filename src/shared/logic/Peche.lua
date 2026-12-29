--!strict
-- Pêche (logique pure, déterministe, sans API Roblox) : lancer, attente, touche, ferrage, combat. Le serveur tient
-- l'état de chaque pêcheur et décide de tout ; le client n'envoie que « lancer », « ferrer », « tirer / lâcher ».
-- Le poisson est choisi au lancer d'après l'heure, la météo et l'endroit de l'eau ; le temps de touche est tiré par
-- le serveur ; le combat est une simulation de tension : tirer fatigue le poisson, tirer trop fort casse la ligne.
-- Version simple (accessibilité) : fenêtre de ferrage plus large, tension plafonnée, aucune casse.

local Seeded = require("./Seeded")

local Peche = {}

export type Phase = "idle" | "wait" | "bite" | "fight"

export type State = {
	phase: Phase,
	counter: number,
	lastCast: number,
	casts: { number },
	history: { { number } }, -- { temps, x, z } des lancers récents
	fish: any?,
	easy: boolean,
	biteAt: number,
	-- combat
	tension: number,
	fatigue: number,
	reeling: boolean,
	lastStep: number,
	over: number,
	slack: number,
	pullUntil: number,
	nextPull: number,
	fightStart: number,
	good: number,
	total: number,
	rng: (() -> number)?,
	seedText: string,
}

export type Catch = { fish: any, big: boolean, goodShare: number }

function Peche.newState(): State
	return {
		phase = "idle",
		counter = 0,
		lastCast = -math.huge,
		casts = {},
		history = {},
		fish = nil,
		easy = false,
		biteAt = 0,
		tension = 0,
		fatigue = 1,
		reeling = false,
		lastStep = 0,
		over = 0,
		slack = 0,
		pullUntil = 0,
		nextPull = 0,
		fightStart = 0,
		good = 0,
		total = 0,
		rng = nil,
		seedText = "",
	}
end

-- Habitat d'un point d'eau : « gue » (eau basse), « courant » et « fosse » en rivière, « calme » et « profond » en lac.
function Peche.habitat(waterKind: string, depth: number): string
	if depth < 2.5 then
		return "gue"
	end
	if waterKind == "lac" or waterKind == "mer" then
		return if depth >= 4 then "profond" else "calme"
	end
	return if depth >= 5 then "fosse" else "courant"
end

-- Eau dans l'axe du regard (lookX, lookZ) : le premier point de rivière ou de lac, du plus proche au plus loin, en
-- balayant un cône étroit. `reader` : CarteRelief. Renvoie x, z, genre d'eau, profondeur ; rien sans eau.
local ANGLES = { 0, 12, -12, 24, -24, 35, -35 } -- degrés autour du regard

function Peche.findWater(
	reader: any,
	rules: any,
	px: number,
	pz: number,
	lookX: number,
	lookZ: number
): (number?, number?, string?, number?)
	local base = math.atan2(lookX, lookZ)
	for _, degrees in ANGLES do
		local angle = base + math.rad(degrees)
		local dx, dz = math.sin(angle), math.cos(angle)
		local d = rules.castMin
		while d <= rules.castMax do
			local x, z = px + dx * d, pz + dz * d
			local h, level, kind = reader.sample(x, z)
			if level ~= nil and (kind == "riviere" or kind == "lac") then
				return x, z, kind, level - h
			end
			d += rules.castStep
		end
	end
	return nil, nil, nil, nil
end

local function inWindows(hour: number, windows: { { number } }): boolean
	for _, w in windows do
		local from, to = w[1], w[2]
		if
			(from <= to and hour >= from and hour < to)
			or (from > to and (hour >= from or hour < to))
		then
			return true
		end
	end
	return false
end

-- Poids de chaque poisson dans ces conditions : liste { fish, weight } (poids nul exclus).
function Peche.weights(
	region: any,
	hour: number,
	weather: string,
	habitat: string
): { { fish: any, weight: number } }
	local out = {}
	for _, fish in region.fish do
		local base = fish.habitats[habitat]
		if base ~= nil and base > 0 then
			local w = fish.weight * base * (fish.weather[weather] or 1)
			if fish.hours ~= nil and not inWindows(hour, fish.hours) then
				w *= fish.offHours
			end
			if w > 0 then
				table.insert(out, { fish = fish, weight = w })
			end
		end
	end
	return out
end

-- Tirage pondéré (`roll` dans [0, 1[). nil si rien ne mord dans ces conditions.
function Peche.pick(list: { { fish: any, weight: number } }, roll: number): any?
	local total = 0
	for _, item in list do
		total += item.weight
	end
	if total <= 0 then
		return nil
	end
	local at = roll * total
	for _, item in list do
		at -= item.weight
		if at < 0 then
			return item.fish
		end
	end
	return list[#list].fish
end

-- Lancers récents près de (x, z) : l'endroit devient méfiant.
function Peche.recent(rules: any, state: State, now: number, x: number, z: number): number
	local count = 0
	local half = rules.spotCell
	for _, item in state.history do
		if
			now - item[1] <= rules.spotMemory
			and math.abs(item[2] - x) <= half
			and math.abs(item[3] - z) <= half
		then
			count += 1
		end
	end
	return count
end

-- Temps d'attente avant la touche : `roll` dans [0, 1[, rallongé par les lancers récents au même endroit.
function Peche.waitSeconds(rules: any, roll: number, recent: number): number
	local base = rules.waitMin + (rules.waitMax - rules.waitMin) * roll
	return base * (1 + math.min(rules.spotPenaltyMax, rules.spotPenalty * recent))
end

-- Lancer. `req` : now, alive, player {x,y,z}, landing {x,z} (point d'eau trouvé par le serveur), fish (choisi), roll,
-- easy, seed (texte). Raisons : "mort", "occupe", "trop_vite", "trop_de_lancers", "loin", "rien_ne_mord".
function Peche.cast(rules: any, state: State, req: any): (boolean, string?)
	if not req.alive then
		return false, "mort"
	end
	if state.phase ~= "idle" then
		return false, "occupe"
	end
	if req.now - state.lastCast < rules.minGap then
		return false, "trop_vite"
	end
	while #state.casts > 0 and state.casts[1] <= req.now - 60 do
		table.remove(state.casts, 1)
	end
	if #state.casts >= rules.maxPerMinute then
		return false, "trop_de_lancers"
	end
	local dx, dz = req.landing.x - req.player.x, req.landing.z - req.player.z
	local reach = rules.castMax + rules.castReach
	if dx * dx + dz * dz > reach * reach then
		return false, "loin"
	end
	if not req.fish then
		return false, "rien_ne_mord"
	end
	local recent = Peche.recent(rules, state, req.now, req.landing.x, req.landing.z)
	state.counter += 1
	state.lastCast = req.now
	table.insert(state.casts, req.now)
	table.insert(state.history, { req.now, req.landing.x, req.landing.z })
	while #state.history > 24 do
		table.remove(state.history, 1)
	end
	state.phase = "wait"
	state.fish = req.fish
	state.easy = req.easy == true
	state.biteAt = req.now + Peche.waitSeconds(rules, req.roll, recent)
	state.seedText = `{req.seed}:{state.counter}`
	return true, nil
end

-- À appeler souvent : renvoie "touche" quand le poisson mord, "echappee" quand la fenêtre de ferrage est passée.
function Peche.update(rules: any, state: State, now: number): string?
	if state.phase == "wait" and now >= state.biteAt then
		state.phase = "bite"
		return "touche"
	end
	if state.phase == "bite" then
		local window = if state.easy then rules.biteWindowEasy else rules.biteWindow
		if now > state.biteAt + window then
			Peche.cancel(state)
			return "echappee"
		end
	end
	return nil
end

function Peche.cancel(state: State)
	state.phase = "idle"
	state.fish = nil
	state.reeling = false
end

-- Ferrage. Trop tôt (avant la touche ou avant le temps de réaction humain) : le poisson est perdu.
function Peche.strike(rules: any, state: State, now: number): (boolean, string?)
	if state.phase == "wait" then
		Peche.cancel(state)
		return false, "trop_tot"
	end
	if state.phase ~= "bite" then
		return false, "pas_de_touche"
	end
	if now - state.biteAt < rules.reactionMin then
		Peche.cancel(state)
		return false, "trop_tot"
	end
	state.phase = "fight"
	state.tension = 0.3
	state.fatigue = 1
	state.reeling = false
	state.lastStep = now
	state.over, state.slack, state.good, state.total = 0, 0, 0, 0
	state.fightStart = now
	local rng = Seeded.new(state.seedText)
	state.rng = rng
	state.pullUntil = 0
	state.nextPull = now + 1 + rng() * 1.5
	return true, nil
end

-- Un pas de simulation jusqu'à `now` : « combat », « prise », « casse » ou « echappe ». Le pas est borné : un client
-- qui se tait ne fait pas avancer le temps, il laisse la ligne telle quelle.
function Peche.step(rules: any, state: State, now: number): string
	if state.phase ~= "fight" or state.fish == nil or state.rng == nil then
		return "combat"
	end
	local fish = state.fish
	local rng = state.rng
	local remaining = now - state.lastStep
	while remaining > 1e-6 do
		local dt = math.min(remaining, rules.maxStep)
		remaining -= dt
		local t = state.lastStep + dt
		state.lastStep = t
		if t >= state.nextPull and t >= state.pullUntil then
			state.pullUntil = t + 0.8 + rng() * 0.5
			state.nextPull = state.pullUntil + (1.2 + rng() * 2.2) * (1.4 - fish.strength * 0.6)
		end
		local pulling = (not state.easy) and t < state.pullUntil
		if state.reeling then
			state.tension += rules.reelUp * dt
			if pulling then
				state.tension += rules.pullUp * fish.strength * dt
			end
		else
			state.tension -= rules.reelDown * dt
		end
		local cap = if state.easy then rules.easyTensionCap else 1
		state.tension = math.clamp(state.tension, 0, cap)
		if state.tension >= rules.breakAt and not state.easy then
			state.over += dt
		else
			state.over = math.max(0, state.over - dt)
		end
		if state.over > rules.breakGrace then
			Peche.cancel(state)
			return "casse"
		end
		local safe = state.tension >= rules.safeLow and state.tension <= rules.safeHigh
		if state.reeling and state.tension >= rules.safeLow then
			local rate = (1 / fish.fatigue) * (if state.tension > rules.safeHigh then 0.5 else 1)
			state.fatigue -= rate * (if state.easy then rules.easyRate else 1) * dt
			state.slack = 0
		elseif state.tension < rules.safeLow then
			-- Ligne molle : le poisson reprend des forces et peut se décrocher.
			state.slack += dt
			state.fatigue = math.min(1, state.fatigue + rules.regain * fish.strength * dt)
		else
			state.slack = 0
		end
		state.total += dt
		if safe then
			state.good += dt
		end
		if state.fatigue <= 0 then
			return "prise"
		end
		if state.slack > 4 or t - state.fightStart > rules.fightTimeout then
			Peche.cancel(state)
			return "echappe"
		end
	end
	return "combat"
end

function Peche.setReeling(state: State, on: boolean)
	state.reeling = on
end

-- Prise : la belle prise (deux unités) récompense un combat mené en zone sûre.
function Peche.landed(rules: any, state: State): Catch?
	local fish = state.fish
	if fish == nil then
		return nil
	end
	local share = if state.total > 0 then state.good / state.total else 0
	Peche.cancel(state)
	return {
		fish = fish,
		big = share >= rules.goodShareForBig and not fish.legendary,
		goodShare = share,
	}
end

-- Rythme moyen d'un pêcheur appliqué : secondes par poisson pris et prises par heure. `efficiency` : part du
-- combat passée à tirer utilement (0,6 pour un joueur correct).
function Peche.pace(rules: any, region: any, efficiency: number): (number, number)
	local totalWeight, fight = 0, 0
	for _, fish in region.fish do
		totalWeight += fish.weight
		fight += fish.weight * fish.fatigue / efficiency
	end
	local wait = (rules.waitMin + rules.waitMax) / 2
	local cycle = wait + fight / totalWeight + rules.overheadSeconds
	return cycle, 3600 / cycle * rules.successRate
end

return Peche
