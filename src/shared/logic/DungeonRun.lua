--!strict
-- Une partie de donjon, du seuil à la sortie (logique pure) : membres, salles, vagues, énigme, boss, défaites, choix
-- final, récompenses. Aucun service Roblox : le temps, le hasard et les positions viennent de l'appelant.
--
-- Chaque action rend une liste d'évènements que DungeonService applique. Le moteur ne sait pas OÙ se passe la partie
-- (zone à l'écart ou place réservée) : il ne nomme que des salles et des joueurs. Évènements :
--   entre / sort { userId, room? | reason }         place ou ressort un joueur
--   salle { room } · vague { room, foes, level, health, damage } · ouverte { room } · nettoie { room }
--   enigme { room, key, result } · indice { room } · chant { room, keys, step } · repos { room } · verrou { userId, room, way }
--   mort { userId, penalty } · retour { userId, room } · defaite { tries }
--   boss { ... }                                    évènements de DungeonBoss, tels quels
--   tue { userIds, looter, species, level, factor } un ennemi ordinaire est vaincu
--   recompense { userId, reward } · victoire { userIds } · choix { userId, value } · fin {} · ferme {}

local function shared(group: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(group)
				:WaitForChild(name)
			else if group == "logic" then `./{name}` else `../{group}/{name}`
	)
end
local DungeonBoss = shared("logic", "DungeonBoss")
local DungeonBreath = shared("logic", "DungeonBreath")
local DungeonLedger = shared("logic", "DungeonLedger")
local DungeonPuzzle = shared("logic", "DungeonPuzzle")
local DungeonRewards = shared("logic", "DungeonRewards")
local DungeonRooms = shared("logic", "DungeonRooms")
local Seeded = shared("logic", "Seeded")
local Reglages = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("donjons")
			:WaitForChild("Reglages")
		else "../data/donjons/Reglages"
)

export type Info = {
	level: number,
	way: string?, -- voie du joueur : Forge, Pacte, Vie, ou nil
	bossReady: boolean, -- butin de boss disponible (DungeonProgress.bossReady)
	needsChoice: boolean, -- le choix d'histoire de ce donjon est encore à faire
}
export type Member = {
	userId: number,
	info: Info,
	status: string, -- dedans, absent (place gardée), parti
	awaySince: number?,
	room: string,
	down: boolean,
	downAt: number?,
	penalized: boolean,
	rewarded: boolean,
	owed: any?,
	choice: string?,
	chests: { [string]: boolean },
}
export type RoomState = {
	status: string, -- close, active, faite
	waves: { { any } }, -- vagues de cette salle, comptées pour le groupe à l'entrée
	wave: number,
	alive: { [string]: any },
	startedAt: number,
	nextWaveAt: number?,
	puzzle: any?,
	chantAt: number?,
}
export type Event = { kind: string, [string]: any }
export type Run = {
	id: string,
	def: any,
	plan: any,
	difficulty: string,
	rules: any,
	level: number,
	createdAt: number,
	phase: string, -- ouvert, choix, fini, ferme
	finishedAt: number?,
	members: { [number]: Member },
	rooms: { [string]: RoomState },
	checkpoint: string,
	ledger: any,
	acts: { [number]: number },
	boss: any?,
	bossSince: number?,
	defeats: number,
	deaths: number,
	turn: number,
	bossHealth: (level: number, seconds: number) -> number,
	onlyChoice: boolean,
}
export type Options = {
	id: string,
	plan: any,
	difficulty: string,
	level: number, -- niveau moyen du groupe
	-- PV d'un boss qu'un joueur seul de ce niveau bat en `seconds` secondes de coups.
	bossHealth: (level: number, seconds: number) -> number,
	-- Le combat est déjà gagné, il ne manque que le choix (joueur parti sans choisir).
	onlyChoice: boolean?,
}

local DungeonRun = {}

function DungeonRun.new(def: any, options: Options, now: number): Run
	local rules = Reglages.difficulties[options.difficulty]
	assert(rules ~= nil, "difficulté inconnue : " .. tostring(options.difficulty))
	local rooms: { [string]: RoomState } = {}
	for _, room in options.plan.rooms do
		rooms[room.id] = {
			status = if options.onlyChoice then "faite" else "close",
			waves = {},
			wave = 0,
			alive = {},
			startedAt = now,
		}
	end
	local first = options.plan.path[1]
	rooms[first].status = "faite"
	return {
		id = options.id,
		def = def,
		plan = options.plan,
		difficulty = options.difficulty,
		rules = rules,
		level = math.clamp(math.floor(options.level + 0.5), def.levelMin, def.levelMax)
			+ rules.level,
		createdAt = now,
		phase = if options.onlyChoice then "choix" else "ouvert",
		finishedAt = if options.onlyChoice then now else nil,
		members = {},
		rooms = rooms,
		checkpoint = if options.onlyChoice then options.plan.boss else first,
		ledger = DungeonLedger.new(),
		acts = {},
		boss = nil,
		bossSince = nil,
		defeats = 0,
		deaths = 0,
		turn = 0,
		bossHealth = options.bossHealth,
		onlyChoice = options.onlyChoice == true,
	}
end

-- Membres d'un certain statut, dans l'ordre des identifiants.
local function membersOf(run: Run, status: string): { Member }
	local list: { Member } = {}
	for _, member in run.members do
		if member.status == status then
			table.insert(list, member)
		end
	end
	table.sort(list, function(a: Member, b: Member): boolean
		return a.userId < b.userId
	end)
	return list
end

function DungeonRun.present(run: Run): { Member }
	return membersOf(run, "dedans")
end

local function inside(run: Run, userId: number): Member?
	local member = run.members[userId]
	return if member ~= nil and member.status == "dedans" then member else nil
end

-- Entrée, ou retour après une absence. Renvoie (vrai, évènements) ou (faux, raison).
function DungeonRun.join(run: Run, userId: number, info: Info): (boolean, any)
	if run.phase == "ferme" then
		return false, "ferme"
	end
	local member = run.members[userId]
	if member ~= nil and member.status == "dedans" then
		return false, "deja_dedans"
	end
	if member ~= nil and member.status == "parti" then
		return false, "abandonne"
	end
	if member == nil then
		if run.phase ~= "ouvert" and not (run.onlyChoice and info.needsChoice) then
			return false, "deja_fini"
		end
		if #DungeonRun.present(run) + #membersOf(run, "absent") >= Reglages.maxPlayers then
			return false, "complet"
		end
		member = {
			userId = userId,
			info = info,
			status = "dedans",
			room = run.checkpoint,
			down = false,
			penalized = false,
			rewarded = false,
			chests = {},
		}
		run.members[userId] = member
	end
	local entered = member :: Member
	-- Au retour, la fiche du joueur est relue : voie, délai du boss et choix ont pu changer pendant l'absence.
	entered.info = info
	entered.status = "dedans"
	entered.awaySince = nil
	entered.down = false
	entered.room = run.checkpoint
	local events: { Event } = { { kind = "entre", userId = userId, room = run.checkpoint } }
	if entered.owed ~= nil then
		table.insert(events, { kind = "recompense", userId = userId, reward = entered.owed })
		entered.owed = nil
	end
	return true, events
end

-- Tous les membres présents sont-ils à terre ?
local function allDown(run: Run): boolean
	local present = DungeonRun.present(run)
	for _, member in present do
		if not member.down then
			return false
		end
	end
	return #present > 0
end

-- Défaite du groupe : la salle en cours se vide et se referme, le boss se rendort. Le reste est acquis.
local function defeat(run: Run, events: { Event })
	run.defeats += 1
	for _, room in run.plan.rooms do
		local state = run.rooms[room.id]
		if state.status == "active" and state.puzzle == nil then
			state.status = "close"
			-- Les vagues déjà vaincues restent acquises : on reprend à celle qui a fait tomber le groupe.
			state.wave = math.max(0, state.wave - 1)
			state.nextWaveAt = nil
			state.alive = {}
			table.insert(events, { kind = "nettoie", room = room.id })
		end
	end
	run.boss = nil
	run.bossSince = nil
	table.insert(events, { kind = "defaite", tries = run.defeats })
end

local function finish(run: Run, now: number, events: { Event })
	if run.phase == "choix" then
		for _, member in run.members do
			if member.status ~= "parti" and member.info.needsChoice and member.choice == nil then
				return
			end
		end
		run.phase = "fini"
		run.finishedAt = now
		table.insert(events, { kind = "fin" })
	end
end

local function lightenBoss(run: Run)
	if run.boss ~= nil then
		DungeonBoss.lighten(run.boss, #DungeonRun.present(run))
	end
end

-- Départ. `reason` : « abandon » (définitif), « sortie » ou « deconnexion » (place gardée un moment).
function DungeonRun.leave(run: Run, userId: number, reason: string, now: number): { Event }
	local member = run.members[userId]
	if member == nil or member.status == "parti" then
		return {}
	end
	local wasIn = member.status == "dedans"
	if not wasIn and reason ~= "abandon" then
		return {}
	end
	-- Après la victoire, plus rien à garder : sortir, c'est avoir fini (la part due reste due).
	local final = reason == "abandon" or (run.phase == "fini" and reason == "sortie")
	member.status = if final then "parti" else "absent"
	member.awaySince = now
	member.down = false
	for _, state in run.rooms do
		if state.puzzle ~= nil then
			DungeonPuzzle.release(state.puzzle, userId)
		end
	end
	local events: { Event } = {}
	if wasIn then
		table.insert(events, { kind = "sort", userId = userId, reason = reason })
	end
	lightenBoss(run)
	if run.phase == "ouvert" and allDown(run) then
		defeat(run, events)
	end
	finish(run, now, events)
	return events
end

-- Chaque défaite adoucit un peu la suite, selon la difficulté.
local function easeOf(run: Run): number
	return math.max(run.rules.retryFloor, 1 - run.rules.retryEase * run.defeats)
end

local function startWave(run: Run, room: any, state: RoomState, now: number, events: { Event })
	state.wave += 1
	state.nextWaveAt = nil
	local foes = state.waves[state.wave] or {}
	local players = math.max(1, #DungeonRun.present(run))
	for _, foe in foes :: { any } do
		state.alive[foe.key] = foe
	end
	state.startedAt = now
	table.insert(events, {
		kind = "vague",
		room = room.id,
		foes = foes,
		level = run.level,
		health = run.rules.health * (1 + Reglages.group.healthPerExtra * (players - 1)),
		damage = run.rules.damage * easeOf(run),
	})
end

local function complete(run: Run, room: any, events: { Event })
	local state = run.rooms[room.id]
	if state.status == "faite" then
		return
	end
	state.status = "faite"
	state.nextWaveAt = nil
	state.alive = {}
	if room.required then
		run.checkpoint = room.id
	end
	table.insert(events, { kind = "ouverte", room = room.id })
end

local function startBoss(run: Run, room: any, now: number)
	local rules = run.rules
	local ease = easeOf(run)
	local def = run.def.boss
	-- Le boss reste loin des murs, même dans une petite salle.
	local side, ends = math.min(16, room.w / 3), math.min(20, room.d / 3)
	run.boss = DungeonBoss.new(def, {
		players = math.max(1, #DungeonRun.present(run)),
		health = run.bossHealth(run.level, def.healthSeconds) * rules.health * ease,
		damage = rules.damage * ease,
		x = room.x,
		z = room.z + room.d * 0.6,
		bounds = {
			minX = room.x - room.w / 2 + side,
			maxX = room.x + room.w / 2 - side,
			minZ = room.z + ends,
			maxZ = room.z + room.d - ends,
		},
	}, now)
	run.bossSince = now
	DungeonLedger.reset(run.ledger)
end

-- Un joueur passe une porte. Renvoie (vrai, évènements) ou (faux, raison) si la porte reste fermée.
function DungeonRun.enterRoom(run: Run, userId: number, roomId: string, now: number): (boolean, any)
	local member = inside(run, userId)
	local room = run.plan.byId[roomId]
	if member == nil or room == nil then
		return false, "inconnu"
	end
	if member.down then
		return false, "a_terre"
	end
	if room.from ~= nil and run.rooms[room.from].status ~= "faite" then
		return false, "porte_fermee"
	end
	member.room = roomId
	local state = run.rooms[roomId]
	local events: { Event } = {}
	if state.status ~= "close" or run.phase ~= "ouvert" then
		return true, events
	end
	if room.kind == "voie" then
		if member.info.way ~= room.way then
			member.room = room.from
			return false, "voie_fermee"
		end
		complete(run, room, events)
		return true, events
	end
	state.status = "active"
	state.startedAt = now
	-- Une fiche dit combien d'ennemis pour un joueur ; un plan généré arrive avec ses ennemis déjà comptés.
	state.waves = if room.spec ~= nil and room.spec.waves ~= nil
		then DungeonRooms.waves(
			room.spec,
			run.rules.monsters,
			Reglages.group.monstersPerExtra,
			math.max(1, #DungeonRun.present(run))
		)
		else room.waves
	table.insert(events, { kind = "salle", room = roomId })
	if room.kind == "boss" then
		startBoss(run, room, now)
		table.insert(events, { kind = "boss", what = "paisible", room = roomId })
	elseif room.puzzle ~= nil then
		state.puzzle = DungeonPuzzle.new(room.puzzle, Seeded.new(`{run.id}:{roomId}`), now)
		state.chantAt = if room.puzzle.chant ~= nil then now + room.puzzle.chant.first else nil
	elseif #state.waves > 0 then
		startWave(run, room, state, now, events)
	else
		if room.kind == "repos" then
			table.insert(events, { kind = "repos", room = roomId })
		end
		complete(run, room, events)
	end
	return true, events
end

-- Une aide compte pour la participation : énigme, ennemi vaincu, soin signalé par l'appelant.
function DungeonRun.help(run: Run, userId: number)
	if inside(run, userId) ~= nil then
		run.acts[userId] = (run.acts[userId] or 0) + 1
	end
end

function DungeonRun.usePuzzle(run: Run, userId: number, key: string, now: number): { Event }
	local member = inside(run, userId)
	if member == nil or member.down or run.phase ~= "ouvert" then
		return {}
	end
	local room = run.plan.byId[member.room]
	local state = run.rooms[member.room]
	if state.puzzle == nil or state.status ~= "active" then
		return {}
	end
	local phase = "retient"
	if run.def.breath ~= nil then
		phase = DungeonBreath.at(run.def.breath, run.createdAt, now).phase
	end
	local players = 0
	for _, other in DungeonRun.present(run) do
		if other.room == room.id and not other.down then
			players += 1
		end
	end
	local result = DungeonPuzzle.act(state.puzzle, userId, key, phase, players)
	local events: { Event } =
		{ { kind = "enigme", room = room.id, key = key, result = result, userId = userId } }
	if result == "allume" or result == "resolu" then
		DungeonRun.help(run, userId)
	end
	if result == "resolu" then
		complete(run, room, events)
	end
	return events
end

-- Un ennemi ordinaire est vaincu. `hitters` : joueurs qui l'ont touché. Un second appel ne fait rien.
function DungeonRun.foeDown(run: Run, key: string, hitters: { number }, now: number): { Event }
	local events: { Event } = {}
	for _, room in run.plan.rooms do
		local state = run.rooms[room.id]
		local foe = state.alive[key]
		if foe ~= nil then
			state.alive[key] = nil
			local ids: { number } = {}
			for _, userId in hitters do
				if inside(run, userId) ~= nil and table.find(ids, userId) == nil then
					table.insert(ids, userId)
					DungeonRun.help(run, userId)
				end
			end
			table.sort(ids)
			if #ids > 0 then
				run.turn += 1
				local players = #DungeonRun.present(run)
				table.insert(events, {
					kind = "tue",
					userIds = ids,
					-- La dépouille va à chacun son tour ; l'XP va à tous, à effectif d'ennemis égal.
					looter = ids[(run.turn - 1) % #ids + 1],
					species = foe.species,
					elite = foe.elite,
					level = run.level,
					factor = 1 / (1 + Reglages.group.monstersPerExtra * (players - 1)),
				})
			end
			if next(state.alive) == nil then
				if state.wave < #state.waves then
					state.nextWaveAt = now + Reglages.waveSeconds
				else
					complete(run, room, events)
				end
			end
			return events
		end
	end
	return events
end

-- Coffre d'une salle facultative : une fois par joueur, dans une salle ouverte.
function DungeonRun.openChest(run: Run, userId: number, roomId: string): { Event }
	local member = inside(run, userId)
	local room = run.plan.byId[roomId]
	if
		member == nil
		or room == nil
		-- Partie rouverte pour le seul choix : ses salles sont déjà faites, ses coffres ne se reprennent pas.
		or run.onlyChoice
		or member.down
		or member.room ~= roomId
		or (room.kind ~= "tresor" and room.kind ~= "voie")
		or run.rooms[roomId].status ~= "faite"
		or member.chests[roomId]
	then
		return {}
	end
	member.chests[roomId] = true
	return {
		{
			kind = "recompense",
			userId = userId,
			reward = DungeonRewards.chest(
				run.def,
				run.id,
				userId,
				roomId,
				if room.kind == "voie" then "way" else "chest",
				run.level
			),
		},
	}
end

-- Mort d'un joueur. La pénalité n'est due qu'une fois par partie, quel que soit le nombre de chutes.
function DungeonRun.died(run: Run, userId: number, now: number): { Event }
	local member = inside(run, userId)
	if member == nil or member.down then
		return {}
	end
	run.deaths += 1
	member.down = true
	member.downAt = now
	local penalty = not member.penalized
	member.penalized = true
	for _, state in run.rooms do
		if state.puzzle ~= nil then
			DungeonPuzzle.release(state.puzzle, userId)
		end
	end
	local events: { Event } = { { kind = "mort", userId = userId, penalty = penalty } }
	if run.phase == "ouvert" and allDown(run) then
		defeat(run, events)
	end
	return events
end

local function victory(run: Run, now: number, events: { Event })
	local bossRoom = run.plan.byId[run.plan.boss]
	complete(run, bossRoom, events)
	for userId, acts in run.acts do
		DungeonLedger.support(run.ledger, userId, acts / Reglages.actsForSupport)
	end
	local winners: { number } = {}
	for _, userId in DungeonLedger.close(run.ledger) do
		local member = run.members[userId]
		if member ~= nil and member.status ~= "parti" and not member.rewarded then
			member.rewarded = true
			table.insert(winners, userId)
			local reward = DungeonRewards.final(
				run.def,
				run.id,
				userId,
				run.difficulty,
				run.level,
				run.rules.reward,
				member.info.bossReady
			)
			if member.status == "dedans" then
				table.insert(events, { kind = "recompense", userId = userId, reward = reward })
			else
				-- Déconnecté au mauvais moment : sa part l'attend.
				member.owed = reward
			end
		end
	end
	table.insert(events, { kind = "victoire", userIds = winners })
	run.phase = "choix"
	run.finishedAt = now
	finish(run, now, events)
end

local function bossEvents(run: Run, list: { any }, now: number, events: { Event })
	for _, event in list do
		if event.kind == "calme" then
			table.insert(events, { kind = "boss", what = "calme" })
			victory(run, now, events)
		else
			event.what = event.kind
			event.kind = "boss"
			table.insert(events, event)
		end
	end
end

function DungeonRun.hitBoss(run: Run, userId: number, amount: number, now: number): { Event }
	local events: { Event } = {}
	local member = inside(run, userId)
	if run.boss == nil or member == nil or member.down or run.phase ~= "ouvert" then
		return events
	end
	local taken, list = DungeonBoss.hurt(run.boss, amount, now)
	DungeonLedger.damage(run.ledger, userId, taken)
	bossEvents(run, list, now, events)
	return events
end

-- Parade réussie d'un coup de boss, signalée par l'appelant.
function DungeonRun.parried(run: Run, userId: number, now: number): { Event }
	local events: { Event } = {}
	if run.boss ~= nil and inside(run, userId) ~= nil and run.phase == "ouvert" then
		DungeonRun.help(run, userId)
		bossEvents(run, DungeonBoss.stagger(run.boss, now), now, events)
	end
	return events
end

-- Choix final. `value` est validé contre la fiche côté serveur par l'appelant (DungeonProgress.choose).
function DungeonRun.choose(run: Run, userId: number, value: string, now: number): (boolean, any)
	local member = inside(run, userId)
	if member == nil or run.phase ~= "choix" then
		return false, "pas_maintenant"
	end
	if not member.info.needsChoice or member.choice ~= nil then
		return false, "deja_choisi"
	end
	member.choice = value
	local events: { Event } = { { kind = "choix", userId = userId, value = value } }
	finish(run, now, events)
	return true, events
end

local function close(run: Run, events: { Event })
	for _, member in run.members do
		if member.status == "dedans" then
			table.insert(events, { kind = "sort", userId = member.userId, reason = "fermeture" })
		end
		if member.status ~= "parti" then
			member.status = "parti"
		end
	end
	run.phase = "ferme"
	table.insert(events, { kind = "ferme" })
end

-- Parts gagnées mais jamais remises (joueur pas revenu avant la fermeture) : l'appelant les garde pour lui.
function DungeonRun.takeOwed(run: Run): { { userId: number, reward: any } }
	local list: { { userId: number, reward: any } } = {}
	for userId, member in run.members do
		if member.owed ~= nil then
			table.insert(list, { userId = userId, reward = member.owed })
			member.owed = nil
		end
	end
	return list
end

-- Un battement. `positions` : joueurs debout dans la salle du boss, en repère du plan.
function DungeonRun.tick(run: Run, now: number, positions: { any }): { Event }
	local events: { Event } = {}
	if run.phase == "ferme" then
		return events
	end
	-- Absences trop longues.
	for _, member in membersOf(run, "absent") do
		if now - (member.awaySince or now) >= Reglages.absenceSeconds then
			member.status = "parti"
			finish(run, now, events)
		end
	end
	-- Retours à la vie, au dernier repère atteint.
	for _, member in DungeonRun.present(run) do
		if member.down and now - (member.downAt or now) >= Reglages.respawnSeconds then
			member.down = false
			member.room = run.checkpoint
			table.insert(events, { kind = "retour", userId = member.userId, room = run.checkpoint })
		end
	end
	if run.phase == "ouvert" then
		for _, room in run.plan.rooms do
			local state = run.rooms[room.id]
			if state.status ~= "active" then
				continue
			end
			if state.nextWaveAt ~= nil then
				if now >= state.nextWaveAt then
					startWave(run, room, state, now, events)
				end
			elseif state.puzzle ~= nil then
				local signal = DungeonPuzzle.tick(
					state.puzzle,
					now,
					Reglages.puzzleHintSeconds,
					Reglages.puzzleRescueSeconds
				)
				if signal == "indice" then
					table.insert(events, { kind = "indice", room = room.id })
				elseif signal == "secours" then
					complete(run, room, events)
				end
				-- Énigme d'ordre : le lieu redit la suite tant qu'elle n'est pas résolue.
				if state.status == "active" and state.chantAt ~= nil and now >= state.chantAt then
					local chant = room.puzzle.chant
					state.chantAt = now + chant.every
					table.insert(events, {
						kind = "chant",
						room = room.id,
						keys = table.clone(state.puzzle.order),
						step = chant.step,
					})
				end
			elseif room.kind ~= "boss" and now - state.startedAt >= Reglages.roomRescueSeconds then
				-- Ennemi coincé ou perdu : la salle cède, personne n'attend dehors.
				table.insert(events, { kind = "nettoie", room = room.id })
				complete(run, room, events)
			end
		end
		local boss = run.boss
		if boss ~= nil then
			if
				boss.state == "paisible"
				and now - (run.bossSince or now) >= run.def.boss.peacefulSeconds
				and #positions > 0
			then
				bossEvents(run, DungeonBoss.wake(boss, now), now, events)
			end
			bossEvents(run, DungeonBoss.tick(boss, now, positions), now, events)
		end
	elseif now - (run.finishedAt or now) >= Reglages.afterSeconds then
		close(run, events)
		return events
	end
	if
		now - run.createdAt >= Reglages.maxSeconds
		or (#DungeonRun.present(run) == 0 and #membersOf(run, "absent") == 0)
	then
		close(run, events)
	end
	return events
end

-- Résumé pour l'écran d'un joueur : rien que ce qu'il peut déjà voir.
function DungeonRun.view(run: Run, userId: number, now: number): any
	local member = run.members[userId]
	if member == nil then
		return nil
	end
	local room = run.plan.byId[member.room]
	local boss = run.boss
	local players: { any } = {}
	for _, other in DungeonRun.present(run) do
		table.insert(players, { userId = other.userId, down = other.down, room = other.room })
	end
	return {
		dungeon = run.def.id,
		nameKey = run.def.nameKey,
		difficulty = run.difficulty,
		level = run.level,
		phase = run.phase,
		room = member.room,
		roomKey = room and room.nameKey,
		step = table.find(run.plan.path, member.room),
		steps = #run.plan.path,
		players = players,
		seconds = now - run.createdAt,
		mustChoose = run.phase == "choix" and member.info.needsChoice and member.choice == nil,
		boss = if boss ~= nil
			then { state = boss.state, health = boss.health / boss.maxHealth }
			else nil,
	}
end

return DungeonRun
