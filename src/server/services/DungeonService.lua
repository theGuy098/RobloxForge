--!strict
-- Donjons : entrées, parties en cours, récompenses, choix final. Les règles sont dans shared/logic/DungeonRun ; ce
-- service relie une partie aux joueurs, au profil et à un « hôte », seul à savoir où se passe la partie.
--
-- Hôte retenu : DungeonLocalHost, une zone à l'écart dans la même place. Pas de téléportation : aucun écran de
-- chargement sur téléphone, le profil reste chargé (la session de sauvegarde ne change pas de serveur), le groupe et la
-- quête continuent. Prix à payer : la mémoire du serveur, d'où MAX_RUNS. Une place réservée pourra le remplacer en
-- respectant le type `Host`, sans toucher aux règles.
--
-- Éteint par défaut (ServerConfig.features.dungeons).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cave = require(Shared.data.donjons.CaveQuiRespire) :: any
local Reglages = require(Shared.data.donjons.Reglages) :: any
local DungeonBreath = require(Shared.logic.DungeonBreath)
local DungeonProgress = require(Shared.logic.DungeonProgress)
local DungeonRooms = require(Shared.logic.DungeonRooms)
local DungeonRun = require(Shared.logic.DungeonRun)
local ServerConfig = require(Shared.data.ServerConfig)
local StoryFlow = require(Shared.logic.StoryFlow) :: any
local DungeonChoix = require(script.Parent.Parent.donjons.DungeonChoix) :: any
local Sylve = require(script.Parent.Parent.donjons.SouterrainsDeLaSylve) :: any
local Phare = require(script.Parent.Parent.donjons.GaleriesDuPhare) :: any
local AuditLog = require(script.Parent.AuditLog)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

-- Battement du service : assez fin pour qu'un coup de boss tombe avec son annonce.
local TICK_SECONDS = 0.15
local VIEW_SECONDS = 1
-- Instances ouvertes à la fois sur un serveur.
local MAX_RUNS = 6
-- Abri contre le souffle, en studs autour d'un renfoncement.
local SHELTER_RADIUS = 7
-- Un joueur hors du plan plus longtemps que ça est sorti par un autre chemin (voyage, téléportation).
local OUTSIDE_SECONDS = 4
-- Même règle que MonsterAI.damageFraction : un boss plus haut que le joueur fait plus mal.
local GAP = { perLevel = 0.05, min = 0.25, max = 2.5 }
local MAX_HIT = 0.6

export type Where = { alive: boolean, x: number, z: number, room: string? }
export type Callbacks = {
	-- Repère touché : « repere », « coffre », « voie », « choix » ou « sortie ».
	used: (player: Player, action: string, key: string) -> (),
	foeDown: (key: string, hitters: { number }) -> (),
	bossHit: (player: Player, amount: number) -> (),
}
export type Host = {
	open: (id: string, plan: any, def: any, callbacks: Callbacks) -> boolean,
	close: (id: string) -> (),
	place: (id: string, player: Player, room: string) -> (),
	release: (id: string, player: Player) -> (),
	where: (id: string, player: Player) -> Where?,
	door: (id: string, room: string, open: boolean) -> (),
	mark: (id: string, key: string, state: string) -> (),
	breath: (id: string, phase: string) -> (),
	chant: (id: string, keys: { string }, step: number) -> (),
	push: (id: string, player: Player, speed: number) -> (),
	foes: (id: string, event: any) -> (),
	clear: (id: string, room: string) -> (),
	boss: (id: string, what: string, detail: any) -> (),
	choice: (id: string, choice: any) -> (),
}
export type Deps = {
	host: Host,
	getData: (player: Player) -> any,
	playerOf: (userId: number) -> Player?,
	near: (player: Player, dungeonId: string) -> boolean,
	-- Coups de référence d'un joueur moyen, en PV par seconde.
	damagePerSecond: (level: number) -> number,
	rewardKill: (player: Player, level: number, factor: number, species: string?) -> (),
	foeLoot: (player: Player, species: string, level: number) -> (),
	materials: (player: Player, source: string, list: { any }) -> (),
	emit: (player: Player, name: string, payload: any) -> (),
	-- Frappe un joueur d'une part de sa vie. Vrai s'il a paré.
	strike: (player: Player, id: string, fraction: number) -> boolean,
	groupOf: (player: Player) -> string?,
	wayOf: (player: Player) -> string?,
	changed: (player: Player) -> (),
	now: () -> number,
	wall: () -> number,
}

type Live = {
	id: string,
	run: any,
	def: any,
	group: string,
	breath: string,
	outside: { [number]: number },
	pushed: { [number]: number },
	waiting: { [number]: string }, -- joueurs à poser dès qu'ils ont un personnage vivant
	viewAt: number,
}

local DungeonService = {}

local all: { any } = { Cave, Sylve, Phare }
local defs: { [string]: any } = { [Cave.id] = Cave, [Sylve.id] = Sylve, [Phare.id] = Phare }
-- Donjons à drapeau : chaque plan porte son choix de fin et son entrée. StoryFlow.DUNGEONS est rempli ici seulement :
-- drapeau éteint, les quêtes gardent leur remplaçant.
local function ouvrir(liste: { any })
	local entrees = require(script.Parent.Parent.donjons.DungeonEntrees) :: any
	for _, def in liste do
		table.insert(all, def)
		defs[def.id] = def
		DungeonChoix[def.id] = def.choix
		entrees[def.id] = def.entree
		StoryFlow.DUNGEONS[def.id] = def.levelMin
	end
end
if ServerConfig.features.donjonsChapitres then
	ouvrir({
		require(script.Parent.Parent.donjons.MaraisDesNoyes) :: any,
		require(script.Parent.Parent.donjons.KourganeDuPremierKhan) :: any,
		require(script.Parent.Parent.donjons.ArchivesEnsablees) :: any,
	})
end
if ServerConfig.features.donjonsFin then
	ouvrir({
		require(script.Parent.Parent.donjons.ColGele) :: any,
		require(script.Parent.Parent.donjons.TempleColosse) :: any,
		require(script.Parent.Parent.donjons.FailleDArdent) :: any,
		require(script.Parent.Parent.donjons.EnclumeFendue) :: any,
		require(script.Parent.Parent.donjons.CrypteDesTroisCouronnes) :: any,
	})
end

local deps: Deps
local started = false
local lives: { [string]: Live } = {}
local liveOf: { [number]: Live } = {}
-- Parts gagnées par un joueur absent, versées à son retour sur ce serveur.
local owed: { [number]: { { reward: any, def: any, difficulty: string } } } = {}
-- Récompenses déjà versées : un identifiant ne se paie qu'une fois.
local paid: { [string]: boolean } = {}
local verdicts: { [number]: { character: any, penalty: boolean } } = {}
-- Groupes dont le donjon est en train de se bâtir (l'hôte prend quelques images).
local opening: { [string]: boolean } = {}
local counter = 0

local function notice(player: Player, key: string, extra: any?)
	local payload: any = if extra ~= nil then table.clone(extra) else {}
	payload.key = key
	RemoteService.push(player, "DungeonNotice", payload)
end

local function toAll(live: Live, key: string, extra: any?)
	for _, member in DungeonRun.present(live.run) do
		local player = deps.playerOf(member.userId)
		if player ~= nil then
			notice(player, key, extra)
		end
	end
end

-- Verse une récompense. Rend faux si le profil n'est pas là : elle reste due.
local function pay(player: Player, promised: any, def: any, difficulty: string): boolean
	local reward = promised
	if paid[reward.id] then
		return true
	end
	local data = deps.getData(player)
	if data == nil then
		return false
	end
	paid[reward.id] = true
	if reward.source == "donjon" then
		reward = DungeonProgress.atPayment(
			data,
			def.id,
			reward,
			def.rewards.bossDelaySeconds,
			deps.wall()
		)
		-- Noté avant de verser : deux parts payées en même temps ne donnent pas deux butins de boss.
		DungeonProgress.recordWin(data, def.id, difficulty, reward.bossLoot, deps.wall())
	end
	if reward.kills > 0 then
		deps.rewardKill(player, reward.level, reward.kills, nil)
	end
	if #reward.materials > 0 then
		deps.materials(player, reward.source, reward.materials)
	end
	if reward.source == "donjon" then
		deps.emit(player, "dungeonCleared", { target = def.id })
	end
	AuditLog.record("dungeon_reward", {
		userId = player.UserId,
		reward = reward.id,
		materials = #reward.materials,
	})
	deps.changed(player)
	return true
end

local function keepOwed(userId: number, reward: any, live: Live)
	local list = owed[userId] or {}
	owed[userId] = list
	table.insert(list, { reward = reward, def = live.def, difficulty = live.run.difficulty })
end

-- Écrit le choix au profil, prévient l'histoire, puis verse ce que la scène aurait donné.
local function settleChoice(live: Live, player: Player, value: string): boolean
	local choice = DungeonChoix[live.def.id]
	local data = deps.getData(player)
	if choice == nil or data == nil or DungeonProgress.choice(data, choice.flag) ~= nil then
		return false
	end
	if not DungeonProgress.choose(data, choice.flag, value, choice.values) then
		return false
	end
	deps.emit(player, "choiceMade", { target = choice.flag, value = value })
	if #choice.gives[value] > 0 then
		deps.materials(player, "donjon_choix", choice.gives[value])
	end
	AuditLog.record("dungeon_choice", { userId = player.UserId, flag = choice.flag, value = value })
	deps.changed(player)
	return true
end

local function strikeAll(live: Live, event: any)
	for _, userId in event.hits do
		local player = deps.playerOf(userId)
		local data = if player ~= nil then deps.getData(player) else nil
		if player == nil or data == nil then
			continue
		end
		local gap = math.clamp(1 + (live.run.level - data.level) * GAP.perLevel, GAP.min, GAP.max)
		local parried = deps.strike(player, live.id, math.min(MAX_HIT, event.damage * gap))
		if parried and event.parry then
			DungeonService.dispatch(live, DungeonRun.parried(live.run, userId, deps.now()))
		elseif event.push ~= nil and not parried then
			-- Le vent reprend la main au battement suivant : la poussée ne dure qu'un instant.
			live.pushed[userId] = event.push
			deps.host.push(live.id, player, event.push)
		end
	end
end

local function bossEvent(live: Live, event: any)
	deps.host.boss(live.id, event.what, event)
	if event.what == "phase" then
		toAll(live, event.text)
	elseif event.what == "calme" then
		toAll(live, live.def.boss.calmText)
	elseif event.what == "annonce" then
		toAll(
			live,
			event.name,
			{ gesture = event.gesture, sound = event.sound, parry = event.parry }
		)
	elseif event.what == "coup" then
		strikeAll(live, event)
	end
end

local function doorsAfter(live: Live, roomId: string)
	for _, room in live.run.plan.rooms do
		if room.from == roomId and room.way == nil then
			deps.host.door(live.id, room.id, true)
		end
	end
	if live.run.plan.byId[roomId].way ~= nil then
		deps.host.door(live.id, roomId, true)
	end
end

local function onExit(live: Live, player: Player?, event: any)
	local userId = event.userId
	if player ~= nil then
		deps.host.release(live.id, player)
		RemoteService.push(player, "DungeonState", { closed = true })
		if event.reason == "sortie" and live.run.phase == "ouvert" then
			notice(player, "donjon_reste", { args = { math.floor(Reglages.absenceSeconds / 60) } })
		end
	end
	live.outside[userId] = nil
	live.pushed[userId] = nil
	live.waiting[userId] = nil
	if live.run.members[userId].status == "parti" and liveOf[userId] == live then
		liveOf[userId] = nil
	end
end

local function onClosed(live: Live)
	for _, due in DungeonRun.takeOwed(live.run) do
		keepOwed(due.userId, due.reward, live)
	end
	deps.host.close(live.id)
	lives[live.id] = nil
	for userId, other in table.clone(liveOf) do
		if other == live then
			liveOf[userId] = nil
		end
	end
	local prefix = live.id .. ":"
	for id in table.clone(paid) do
		-- Une part encore due garde sa trace ; les autres ne peuvent plus être redemandées.
		if string.sub(id, 1, #prefix) == prefix then
			paid[id] = nil
		end
	end
end

-- Applique les évènements du moteur, dans l'ordre.
function DungeonService.dispatch(live: Live, events: { any })
	local id, host = live.id, deps.host
	if #events > 0 then
		live.viewAt = 0
	end
	for _, event in events do
		local kind = event.kind
		local player: Player? = if event.userId ~= nil then deps.playerOf(event.userId) else nil
		if kind == "entre" or kind == "retour" then
			live.waiting[event.userId] = event.room
		elseif kind == "sort" then
			onExit(live, player, event)
		elseif kind == "ouverte" then
			doorsAfter(live, event.room)
		elseif kind == "vague" then
			host.foes(id, event)
		elseif kind == "nettoie" then
			host.clear(id, event.room)
		elseif kind == "enigme" then
			local puzzle = live.run.plan.byId[event.room].puzzle
			host.mark(id, event.key, event.result)
			-- Dans une suite, une erreur efface tout : chaque repère s'éteint, pas seulement le dernier.
			if event.result == "eteint" and puzzle.kind == "ordre" then
				for _, key in puzzle.keys do
					host.mark(id, key, "eteint")
				end
			end
			if event.result ~= "deja" and event.result ~= "inconnu" and player ~= nil then
				notice(player, `{live.def.texts.enigme}_{event.result}`)
			end
		elseif kind == "indice" then
			toAll(live, live.def.texts.indice)
		elseif kind == "chant" then
			host.chant(id, event.keys, event.step)
			-- La phrase prévient aussi qui joue sans le son.
			for _, member in DungeonRun.present(live.run) do
				local hearer = deps.playerOf(member.userId)
				if hearer ~= nil and member.room == event.room then
					notice(hearer, live.def.texts.chant, { sound = "donjon_pierre_chante" })
				end
			end
		elseif kind == "repos" then
			toAll(live, "donjon_repos")
		elseif kind == "mort" then
			if player ~= nil and not event.penalty then
				notice(player, "donjon_mort")
			end
		elseif kind == "defaite" then
			toAll(live, "donjon_defaite")
			host.boss(id, "retire", event)
		elseif kind == "boss" then
			bossEvent(live, event)
		elseif kind == "tue" then
			for _, userId in event.userIds do
				local killer = deps.playerOf(userId)
				if killer ~= nil then
					deps.rewardKill(killer, event.level, event.factor, event.species)
					deps.emit(killer, "monsterKilled", { species = event.species })
				end
			end
			local looter = deps.playerOf(event.looter)
			if looter ~= nil then
				deps.foeLoot(looter, event.species, event.level)
			end
		elseif kind == "recompense" then
			if player == nil or not pay(player, event.reward, live.def, live.run.difficulty) then
				keepOwed(event.userId, event.reward, live)
			end
		elseif kind == "victoire" then
			toAll(live, "donjon_victoire")
			-- Un fait par vainqueur présent, pour les succès et les quêtes : ni butin ni XP en plus.
			local boss = live.def.boss
			for _, userId in event.userIds do
				local winner = deps.playerOf(userId)
				if winner ~= nil then
					deps.emit(winner, "bossKilled", {
						target = boss.id,
						species = boss.species,
						region = live.def.region,
					})
				end
			end
			local choice = DungeonChoix[live.def.id]
			if choice ~= nil and live.run.phase == "choix" then
				host.choice(id, choice)
				toAll(live, "donjon_choix_attend")
			end
		elseif kind == "ferme" then
			onClosed(live)
		end
	end
end

local function onUsed(live: Live, player: Player, action: string, key: string)
	local run, userId, now = live.run, player.UserId, deps.now()
	local member = run.members[userId]
	if member == nil or member.status ~= "dedans" then
		return
	end
	if action == "sortie" then
		DungeonService.dispatch(live, DungeonRun.leave(run, userId, "sortie", now))
	elseif action == "repere" then
		DungeonService.dispatch(live, DungeonRun.usePuzzle(run, userId, key, now))
	elseif action == "coffre" then
		DungeonService.dispatch(live, DungeonRun.openChest(run, userId, key))
	elseif action == "voie" then
		local ok, result = DungeonRun.enterRoom(run, userId, key, now)
		if ok then
			DungeonService.dispatch(live, result)
		else
			local room = run.plan.byId[key]
			notice(player, `donjon_voie_{string.lower(room and room.way or "forge")}`)
		end
	elseif action == "choix" then
		-- Le moteur dit si c'est le moment ; le profil a le dernier mot sur ce qui est déjà choisi.
		if
			run.phase ~= "choix"
			or not member.info.needsChoice
			or member.choice ~= nil
			or not settleChoice(live, player, key)
		then
			notice(player, "donjon_choix_deja")
			return
		end
		local _, events = DungeonRun.choose(run, userId, key, now)
		DungeonService.dispatch(live, events)
		notice(player, DungeonChoix[live.def.id].labels[key].after)
	end
end

-- Le joueur doit-il encore faire le choix de ce donjon ?
local function choiceDue(data: any, def: any): boolean
	local choice = DungeonChoix[def.id]
	if choice == nil or DungeonProgress.choice(data, choice.flag) ~= nil then
		return false
	end
	local quest = data.mainQuest
	local done = if type(quest) == "table" then quest.done else nil
	return type(done) == "table" and done[choice.after] == true
end

local function infoOf(player: Player, data: any, def: any): any
	return {
		level = data.level,
		way = deps.wayOf(player),
		bossReady = DungeonProgress.bossReady(
			DungeonProgress.read(data, def.id),
			def.rewards.bossDelaySeconds,
			deps.wall()
		),
		needsChoice = choiceDue(data, def),
	}
end

local function create(player: Player, data: any, def: any, difficulty: string, group: string): Live?
	counter += 1
	local progress = DungeonProgress.read(data, def.id)
	-- Unique dans le temps et par serveur : c'est la racine de l'identifiant des récompenses.
	local id = `{def.id}:{math.floor(deps.wall())}:{counter}:{player.UserId}`
	local plan =
		DungeonRooms.build(def, id, difficulty, difficulty == "histoire" and progress.wins == 0)
	local run = DungeonRun.new(def, {
		id = id,
		plan = plan,
		difficulty = difficulty,
		level = data.level,
		bossHealth = function(level: number, seconds: number): number
			return deps.damagePerSecond(level) * seconds
		end,
		-- Parti la dernière fois sans choisir : on le ramène devant la bête endormie, rien d'autre à refaire.
		onlyChoice = difficulty == "histoire" and progress.wins > 0 and choiceDue(data, def),
	}, deps.now())
	local live: Live = {
		id = id,
		run = run,
		def = def,
		group = group,
		breath = "",
		outside = {},
		pushed = {},
		waiting = {},
		viewAt = 0,
	}
	local opened = deps.host.open(id, plan, def, {
		used = function(user: Player, action: string, key: string)
			onUsed(live, user, action, key)
		end,
		foeDown = function(key: string, hitters: { number })
			DungeonService.dispatch(live, DungeonRun.foeDown(run, key, hitters, deps.now()))
		end,
		bossHit = function(user: Player, amount: number)
			DungeonService.dispatch(live, DungeonRun.hitBoss(run, user.UserId, amount, deps.now()))
		end,
	})
	if not opened then
		return nil
	end
	lives[id] = live
	for _, room in plan.rooms do
		local free = room.from == nil or run.rooms[room.from].status == "faite"
		deps.host.door(id, room.id, free and room.way == nil)
	end
	if run.phase == "choix" then
		deps.host.boss(id, "endormi", nil)
		deps.host.choice(id, DungeonChoix[def.id])
	end
	return live
end

-- Entrée demandée par le joueur. Renvoie (vrai) ou (faux, raison) ; la raison a un texte `donjon_refus_<raison>`.
function DungeonService.enter(
	player: Player,
	dungeonId: string,
	difficulty: string
): (boolean, string?)
	if not started then
		return false, "place"
	end
	local def, data, userId = defs[dungeonId], deps.getData(player), player.UserId
	if def == nil or data == nil then
		return false, "place"
	end
	if not deps.near(player, dungeonId) then
		return false, if DungeonService.isInside(player) then "deja_dedans" else "loin"
	end
	if DungeonService.isInside(player) then
		return false, "deja_dedans"
	end
	local current = liveOf[userId]
	if current ~= nil and current.def == def then
		-- Une place l'attend : il la reprend, quelle que soit la difficulté demandée.
		local ok, result = DungeonRun.join(current.run, userId, infoOf(player, data, def))
		if ok then
			DungeonService.dispatch(current, result)
			notice(player, "donjon_retour")
			return true, nil
		end
	end
	local allowed, reason = DungeonProgress.canEnter(data, def, difficulty)
	if not allowed then
		return false, reason
	end
	local need = if difficulty == "heroique" then Reglages.heroicPreparation else nil
	local bag = data.consumables or {}
	if need ~= nil and (bag[need.item] or 0) < need.count then
		return false, "preparation"
	end
	local group = deps.groupOf(player) or `seul:{userId}`
	if opening[group] then
		return false, "place"
	end
	local live: Live? = nil
	local count = 0
	for _, other in lives do
		count += 1
		if
			other.group == group
			and other.def == def
			and other.run.difficulty == difficulty
			and other.run.phase == "ouvert"
		then
			live = other
		end
	end
	-- Barrière de niveau : ouvrir demande le niveau du lieu ; rejoindre un groupe déjà en bas reste permis.
	if live == nil and data.level < def.levelMin then
		return false, "niveau"
	end
	if live == nil then
		opening[group] = true
		live = if count < MAX_RUNS then create(player, data, def, difficulty, group) else nil
		opening[group] = nil
		if live == nil then
			return false, "place"
		end
	end
	local joined = live :: Live
	-- La construction rend la main : le joueur a pu partir, ou dépenser sa préparation ailleurs. Tout est relu ici, et
	-- plus rien n'attend jusqu'au retrait.
	local fresh = deps.getData(player)
	if fresh == nil then
		return false, "place"
	end
	data = fresh
	bag = data.consumables or {}
	if need ~= nil and (bag[need.item] or 0) < need.count then
		return false, "preparation"
	end
	local ok, result = DungeonRun.join(joined.run, userId, infoOf(player, data, def))
	if not ok then
		return false, result
	end
	-- La préparation n'est consommée qu'une fois la place acquise.
	if need ~= nil then
		local left = bag[need.item] - need.count
		bag[need.item] = if left > 0 then left else nil
		deps.changed(player)
	end
	liveOf[userId] = joined
	DungeonService.dispatch(joined, result)
	AuditLog.record("dungeon_enter", {
		userId = userId,
		dungeon = dungeonId,
		difficulty = difficulty,
		run = joined.id,
	})
	return true, nil
end

-- Même chose, avec la raison du refus dite au joueur.
function DungeonService.request(player: Player, dungeonId: string, difficulty: string): any
	local ok, reason = DungeonService.enter(player, dungeonId, difficulty)
	if not ok then
		notice(player, `donjon_refus_{reason or "place"}`)
	end
	return { ok = ok, reason = reason }
end

function DungeonService.leave(player: Player, reason: string): boolean
	local live = liveOf[player.UserId]
	if live == nil then
		return false
	end
	DungeonService.dispatch(live, DungeonRun.leave(live.run, player.UserId, reason, deps.now()))
	local member = live.run.members[player.UserId]
	if member.status == "parti" and liveOf[player.UserId] == live then
		liveOf[player.UserId] = nil
	end
	return true
end

-- La salle `roomId` de la partie `id` est-elle finie ? Pour les tests et le diagnostic.
function DungeonService.salleFinie(id: string, roomId: string): boolean
	local live = lives[id]
	return live ~= nil and live.run.rooms[roomId].status == "faite"
end

function DungeonService.isInside(player: Player): boolean
	local live = liveOf[player.UserId]
	local member = if live ~= nil then live.run.members[player.UserId] else nil
	return member ~= nil and member.status == "dedans"
end

-- À appeler à la mort d'un joueur, autant de fois qu'on veut pour un même personnage. Renvoie vrai si la pénalité de
-- mort s'applique : toujours hors d'un donjon, une seule fois par partie dedans.
function DungeonService.deathCounts(player: Player, character: any): boolean
	local userId = player.UserId
	local known = verdicts[userId]
	if known ~= nil and known.character == character then
		return known.penalty
	end
	local live = liveOf[userId]
	if not started or live == nil or not DungeonService.isInside(player) then
		return true
	end
	local events = DungeonRun.died(live.run, userId, deps.now())
	local penalty = true
	for _, event in events do
		if event.kind == "mort" then
			penalty = event.penalty
		end
	end
	verdicts[userId] = { character = character, penalty = penalty }
	DungeonService.dispatch(live, events)
	return penalty
end

-- Un joueur debout : salle franchie, sortie par un autre chemin, vent. Renvoie sa position s'il est face au boss.
local function followOne(
	live: Live,
	member: any,
	player: Player,
	where: Where,
	now: number,
	moment: any
): any?
	local run, userId = live.run, member.userId
	if where.room == nil then
		local since = live.outside[userId] or now
		live.outside[userId] = since
		if now - since >= OUTSIDE_SECONDS then
			DungeonService.dispatch(live, DungeonRun.leave(run, userId, "sortie", now))
		end
		return nil
	end
	live.outside[userId] = nil
	local room = run.plan.byId[where.room]
	if member.room ~= room.id and (room.way == nil or run.rooms[room.id].status == "faite") then
		local ok, result = DungeonRun.enterRoom(run, userId, room.id, now)
		if ok then
			DungeonService.dispatch(live, result)
		end
	end
	-- Le vent du couloir : repousse à l'expiration, attire un peu à l'inspiration, rien à l'abri.
	local spec = room.spec
	local push = 0
	if spec ~= nil and spec.wind and moment ~= nil then
		local x, z = where.x - room.x, where.z - room.z
		if not DungeonBreath.sheltered(spec.shelters, x, z, SHELTER_RADIUS) then
			push = moment.push
		end
	end
	if (live.pushed[userId] or 0) ~= push then
		live.pushed[userId] = push
		deps.host.push(live.id, player, push)
	end
	if room.id == run.plan.boss then
		return { userId = userId, x = where.x, z = where.z }
	end
	return nil
end

local function follow(live: Live, now: number, moment: any): { any }
	local seen: { any } = {}
	for _, member in DungeonRun.present(live.run) do
		local player = deps.playerOf(member.userId)
		local where = if player ~= nil and not member.down
			then deps.host.where(live.id, player)
			else nil
		if player == nil or where == nil or not where.alive then
			continue
		end
		local waiting = live.waiting[member.userId]
		if waiting ~= nil then
			live.waiting[member.userId] = nil
			live.outside[member.userId] = nil
			deps.host.place(live.id, player, waiting)
			continue
		end
		local spot = followOne(live, member, player, where, now, moment)
		if spot ~= nil then
			table.insert(seen, spot)
		end
	end
	return seen
end

-- Choix fait ailleurs (scène de l'histoire) pendant que la partie attend : reconnu, sans rien reverser.
local function syncChoices(live: Live, now: number)
	local choice = DungeonChoix[live.def.id]
	if choice == nil or live.run.phase ~= "choix" then
		return
	end
	for _, member in DungeonRun.present(live.run) do
		if member.info.needsChoice and member.choice == nil then
			local player = deps.playerOf(member.userId)
			local data = if player ~= nil then deps.getData(player) else nil
			local value = if data ~= nil then DungeonProgress.choice(data, choice.flag) else nil
			if value ~= nil then
				local ok, events = DungeonRun.choose(live.run, member.userId, value, now)
				if ok then
					DungeonService.dispatch(live, events)
				end
			end
		end
	end
end

local function pushViews(live: Live, now: number)
	live.viewAt = now + VIEW_SECONDS
	for _, member in DungeonRun.present(live.run) do
		local player = deps.playerOf(member.userId)
		if player ~= nil then
			RemoteService.push(
				player,
				"DungeonState",
				DungeonRun.view(live.run, member.userId, now)
			)
		end
	end
end

local function stepOne(live: Live, now: number)
	local run = live.run
	local moment = nil
	if live.def.breath ~= nil then
		moment = DungeonBreath.at(live.def.breath, run.createdAt, now)
		if moment.phase ~= live.breath then
			live.breath = moment.phase
			deps.host.breath(live.id, moment.phase)
		end
	end
	local seen = follow(live, now, moment)
	syncChoices(live, now)
	DungeonService.dispatch(live, DungeonRun.tick(run, now, seen))
	if lives[live.id] == nil then
		return
	end
	if run.boss ~= nil and run.phase == "ouvert" then
		deps.host.boss(live.id, "etat", { fight = run.boss, level = run.level })
	end
	if now >= live.viewAt then
		pushViews(live, now)
	end
end

-- Un battement de toutes les parties. Une partie en erreur n'arrête pas les autres.
function DungeonService.step()
	local now = deps.now()
	for _, live in table.clone(lives) do
		local ok, err = (pcall :: any)(stepOne, live, now)
		if not ok then
			AuditLog.record("dungeon_step_error", { run = live.id, error = tostring(err) }, "warn")
		end
	end
end

-- Profil chargé : part en attente, puis retour dans la partie qu'une coupure a interrompue.
function DungeonService.onReady(player: Player)
	local userId = player.UserId
	local list = owed[userId] or {}
	owed[userId] = nil
	for _, due in list :: { any } do
		if pay(player, due.reward, due.def, due.difficulty) then
			notice(player, "donjon_part")
		end
	end
	local live = liveOf[userId]
	local data = deps.getData(player)
	if live ~= nil and data ~= nil then
		local ok, result = DungeonRun.join(live.run, userId, infoOf(player, data, live.def))
		if ok then
			DungeonService.dispatch(live, result)
			notice(player, "donjon_retour")
		end
	end
end

function DungeonService.onLeaving(player: Player)
	verdicts[player.UserId] = nil
	DungeonService.leave(player, "deconnexion")
end

function DungeonService.start(injected: Deps?)
	assert(not started, "DungeonService already started")
	if injected ~= nil then
		deps = injected
	else
		local LocalHost = require(script.Parent.DungeonLocalHost) :: any
		local problem = LocalHost.missing()
		if problem ~= nil then
			warn("[RobloxForge] DungeonService non démarré : " .. problem)
			return
		end
		deps = LocalHost.deps()
		local PlayerService = require(script.Parent.PlayerService)
		PlayerService.onReady(function(player: Player)
			DungeonService.onReady(player)
		end)
		PlayerService.onLeaving(DungeonService.onLeaving)
		LocalHost.watchDeaths(DungeonService.deathCounts)
		for _, def in all do
			LocalHost.entrance(def, DungeonService.request)
		end
	end
	started = true
	RemoteService.on("DungeonEnter", DungeonService.request)
	RemoteService.on("DungeonLeave", function(player: Player, reason: string): any
		return { ok = DungeonService.leave(player, reason) }
	end)
	task.spawn(function()
		while started do
			task.wait(TICK_SECONDS)
			DungeonService.step()
		end
	end)
	AuditLog.record("dungeon_ready", { dungeons = #all })
end

return DungeonService
