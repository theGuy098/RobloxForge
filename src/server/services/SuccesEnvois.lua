--!strict
-- Envois des faits de succès (docs/reprise/branchement/fiche_succes.md §5). Les services appellent ici en une
-- ligne, en `pcall`, après que leur action a réussi. Drapeau `rewards` éteint : chaque fonction sort aussitôt,
-- sans rien calculer ni retenir. Les compteurs fréquents (dégâts, marche, écus...) sont cumulés et envoyés
-- toutes les FLUSH_SECONDS au plus.

-- Sans Roblox (un essai Lune charge un service avec son propre `require`), le module se charge quand même et
-- chaque envoi est sans effet, comme drapeau éteint.
local Players: any, ServerConfig: any, ArmorData: any, ReputationData: any, WeaponCatalog: any
local DayNight: any, Guide: any, Reputation: any
if game ~= nil then
	Players = game:GetService("Players")
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared") :: any
	ServerConfig = require(Shared.data.ServerConfig) :: any
	ArmorData = require(Shared.data.ArmorData) :: any
	ReputationData = require(Shared.data.ReputationData) :: any
	WeaponCatalog = require(Shared.data.WeaponCatalog) :: any
	DayNight = require(Shared.logic.DayNight) :: any
	Guide = require(Shared.logic.Guide) :: any
	Reputation = require(Shared.logic.Reputation) :: any
end

local SuccesEnvois = {}

SuccesEnvois.FLUSH_SECONDS = 2
-- Un même joueur ne gagne « rejoindre un groupe » qu'une fois par cette durée, et une fois par compagnon.
SuccesEnvois.PARTY_COOLDOWN = 600
-- Au-delà, entre deux passages de la marche (2 s), c'est un transport et non un pas.
SuccesEnvois.MAX_STEP_STUDS = 120
-- Durée pendant laquelle le dernier boss qui a frappé est tenu pour la cause d'une mort.
local BOSS_BLOW_SECONDS = 20

local weapons: { [string]: boolean } = {}
for _, weapon in if WeaponCatalog then WeaponCatalog.weapons else {} do
	weapons[weapon.id] = true
end

local weak = { __mode = "k" }
-- [joueur] = { [clé] = { fact, boss, amount } }
local buffers: { [Player]: { [string]: any } } = {}
local lastBoss: { [Player]: { id: string, at: number } } = setmetatable({}, weak) :: any
local fallen: { [Player]: number } = setmetatable({}, weak) :: any
local dodges: { [Player]: number } = setmetatable({}, weak) :: any
local guards: { [Player]: number } = setmetatable({}, weak) :: any
local walkers: { [Player]: { x: number, z: number, zone: string? } } = setmetatable({}, weak) :: any
-- Un combat de boss est reconnu à sa table (WorldService : `fight`, repaires : `ledger`) : neuve à chaque combat.
local combats: { [any]: any } = setmetatable({}, weak) :: any
-- Gardés tant que le serveur vit : partir et revenir ne les efface pas.
local companions: { [string]: boolean } = {}
local partyCounted: { [number]: number } = {}

local function active(): boolean
	return ServerConfig ~= nil and ServerConfig.features.rewards == true
end

local function hub(): any
	return require(script.Parent.GameEvents) :: any
end

local function send(player: Player, fact: string, payload: any?)
	local ok, err = pcall(hub().emit, player, fact, payload)
	if not ok then
		warn("[SuccesEnvois] " .. fact .. " : " .. tostring(err))
	end
end

-- Un fait rare, envoyé tout de suite.
function SuccesEnvois.envoyer(player: Player, fact: string, payload: any?)
	if active() then
		send(player, fact, payload)
	end
end

local function flush(player: Player)
	local buffer = buffers[player]
	buffers[player] = nil
	if buffer == nil or (player :: Instance).Parent == nil then
		return
	end
	for _, entry in buffer do
		local amount = math.floor(entry.amount)
		if amount >= 1 then
			send(player, entry.fact, { amount = amount, boss = entry.boss })
		end
	end
end

-- Un compteur fréquent : ajouté au lot du joueur, envoyé au bout de FLUSH_SECONDS.
function SuccesEnvois.cumuler(player: Player, fact: string, amount: number, boss: string?)
	if not active() or not (amount > 0 and amount < math.huge) then
		return
	end
	local buffer = buffers[player]
	if buffer == nil then
		buffer = {}
		buffers[player] = buffer
		task.delay(SuccesEnvois.FLUSH_SECONDS, flush, player)
	end
	local key = fact .. ":" .. (boss or "")
	local entry = buffer[key]
	if entry == nil then
		entry = { fact = fact, boss = boss, amount = 0 }
		buffer[key] = entry
	end
	entry.amount += amount
end

-- Combat -------------------------------------------------------------------------

local function bossOf(part: BasePart): string?
	local species = part:GetAttribute("Species")
	return if part:GetAttribute("Boss") == true and type(species) == "string" then species else nil
end

-- Un coup du joueur a porté. Ni les joueurs ni le mannequin d'entraînement ne comptent.
local function isMonster(foe: any): boolean
	return foe.player == nil and foe.key ~= "mannequin_entrainement"
end

function SuccesEnvois.degats(player: Player, foe: any, amount: number)
	if active() and isMonster(foe) then
		SuccesEnvois.cumuler(player, "damageDealt", amount, bossOf(foe.part))
	end
end

function SuccesEnvois.combo(player: Player, targets: { any })
	if not active() then
		return
	end
	for _, foe in targets do
		if isMonster(foe) then
			SuccesEnvois.cumuler(player, "comboHit", 1)
			return
		end
	end
end

local function fromPlayer(part: BasePart): boolean
	for _, other in Players:GetPlayers() do
		if other.Character ~= nil and part.Parent == other.Character then
			return true
		end
	end
	return false
end

-- Points de vie perdus sous le coup d'un monstre (un coup de joueur ne compte pas : duels arrangés).
function SuccesEnvois.subi(player: Player, amount: number, source: any, attacker: Player?)
	if not active() or attacker ~= nil or not (amount > 0) then
		return
	end
	local boss = if source then bossOf(source.part) else nil
	if boss ~= nil then
		lastBoss[player] = { id = boss, at = os.clock() }
	end
	SuccesEnvois.cumuler(player, "damageTaken", amount)
end

-- Une esquive compte une fois, même si elle évite plusieurs coups. `untilAt` : fin de cette esquive.
function SuccesEnvois.esquive(player: Player, source: any, untilAt: number)
	if not active() or source == nil or dodges[player] == untilAt or fromPlayer(source.part) then
		return
	end
	dodges[player] = untilAt
	send(player, "perfectDodge", { boss = bossOf(source.part) })
end

-- Une parade compte une fois par mise en garde. `since` : début de la garde.
function SuccesEnvois.parade(player: Player, source: any, since: number)
	if not active() or guards[player] == since or fromPlayer(source.part) then
		return
	end
	guards[player] = since
	send(player, "parried", { boss = bossOf(source.part) })
end

-- Une mort comptée. Tomber sous les coups d'un autre joueur ne compte pas.
function SuccesEnvois.mort(player: Player, cause: string)
	if not active() or cause == "player" then
		return
	end
	local now = os.clock()
	fallen[player] = now
	local blow = lastBoss[player]
	local recent = cause == "monster" and blow ~= nil and now - blow.at <= BOSS_BLOW_SECONDS
	lastBoss[player] = nil
	send(player, "playerDied", { boss = if recent and blow then blow.id else nil })
end

-- Boss ---------------------------------------------------------------------------

-- Appelé à chaque coup porté à un boss : engagement (une fois par joueur et par combat) et phases franchies,
-- lues sur l'attribut `BossPhase` que pose BossPhaseService.
function SuccesEnvois.combat(fight: any, part: BasePart, boss: string, player: Player)
	if not active() or fight == nil then
		return
	end
	local state = combats[fight]
	if state == nil then
		state = { debut = os.clock(), players = {}, phase = 1, boss = boss }
		combats[fight] = state
	end
	local phase = part:GetAttribute("BossPhase")
	if type(phase) == "number" and phase > state.phase then
		state.phase = phase
		for other in state.players do
			send(other, "bossPhaseCleared", { target = boss })
		end
	end
	if not state.players[player] then
		state.players[player] = true
		send(player, "bossEngaged", { target = boss })
	end
end

-- Complète la charge de `bossKilled` pour un vainqueur, et compte sa dernière phase (boss à phases seulement).
function SuccesEnvois.bossTue(
	fight: any,
	part: BasePart,
	winner: Player,
	killer: Player,
	winners: number,
	payload: { [string]: any }
): { [string]: any }
	if not active() then
		return payload
	end
	payload.solo = winners == 1
	payload.finalBlow = winner == killer
	local state = if fight ~= nil then combats[fight] else nil
	if state ~= nil then
		payload.duration = os.clock() - state.debut
		local at = fallen[winner]
		payload.downed = at ~= nil and at >= state.debut
		if type(part:GetAttribute("BossPhase")) == "number" then
			send(winner, "bossPhaseCleared", { target = state.boss })
		end
	end
	return payload
end

-- Ajoute `elite` et `night` au fait `monsterKilled`. `hour` : heure de jeu.
function SuccesEnvois.monstre(fact: { [string]: any }, elite: boolean, hour: () -> number)
	if active() then
		fact.elite = elite
		fact.night = DayNight.isNight(hour())
	end
end

-- Le butin de ce boss : LootService le reporte sur `lootCollected`.
function SuccesEnvois.butinDe(reward: any, boss: string): any
	if active() then
		reward.boss = boss
	end
	return reward
end

-- Monde --------------------------------------------------------------------------

-- Un passage de la boucle de marche (NpcService, toutes les 2 s) : mètres parcourus à pied et région quittée.
function SuccesEnvois.marche(player: Player, x: number, z: number)
	if not active() then
		return
	end
	local last = walkers[player]
	local zone: string? = nil
	local zoneOf = hub().zoneDe
	if zoneOf ~= nil then
		local ok, found = pcall(zoneOf, player)
		zone = if ok then found else nil
	end
	walkers[player] = { x = x, z = z, zone = zone or (last and last.zone) }
	if zone ~= nil and (last == nil or last.zone ~= zone) then
		send(player, "zoneEntered", { zone = zone })
	end
	if last == nil then
		return
	end
	if player:GetAttribute("Mounted") ~= nil or player:GetAttribute("Gliding") == true then
		return
	end
	local studs = math.sqrt((x - last.x) ^ 2 + (z - last.z) ^ 2)
	if studs <= SuccesEnvois.MAX_STEP_STUDS then
		SuccesEnvois.cumuler(player, "walked", studs * Guide.METRES_PER_STUD)
	end
end

-- Possessions et métiers ---------------------------------------------------------

-- Après une forge, un achat ou un butin : niveau de forge, modèles d'armes et pièces d'armure possédés.
-- `item` : l'objet qui vient d'être créé, s'il y en a un.
function SuccesEnvois.objets(player: Player, data: any, item: any?)
	if not active() or data == nil then
		return
	end
	local seen: { [string]: boolean } = {}
	local armes, armures = 0, 0
	for _, owned in data.items or {} do
		local id = owned.defId
		if not seen[id] then
			seen[id] = true
			if weapons[id] then
				armes += 1
			elseif ArmorData.byId[id] ~= nil then
				armures += 1
			end
		end
	end
	send(player, "forgeLevel", { value = data.forgeLevel })
	send(player, "weaponsOwned", { value = armes })
	send(player, "armorOwned", { value = armures })
	if item ~= nil and item.rarity == "legendaire" then
		send(player, "legendaryObtained")
	end
end

-- Le plus haut niveau de métier d'artisanat.
function SuccesEnvois.metiers(player: Player, data: any)
	if not active() then
		return
	end
	local best = 0
	for _, skill in data.skills or {} do
		best = math.max(best, skill.level or 0)
	end
	send(player, "skillLevel", { value = best })
end

-- Social -------------------------------------------------------------------------

-- `player` vient d'accepter une invitation ; `members` : le groupe après. Un compagnon déjà compté (sur ce
-- serveur) ne compte plus, et chacun au plus une fois par PARTY_COOLDOWN.
function SuccesEnvois.groupe(player: Player, members: { number }?)
	if not active() or members == nil then
		return
	end
	local function count(userId: number)
		local member = Players:GetPlayerByUserId(userId)
		local at = partyCounted[userId]
		if member ~= nil and (at == nil or os.clock() - at >= SuccesEnvois.PARTY_COOLDOWN) then
			partyCounted[userId] = os.clock()
			send(member, "partyJoined")
		end
	end
	local new = false
	for _, other in members do
		if other == player.UserId then
			continue
		end
		local key = `{math.min(player.UserId, other)}:{math.max(player.UserId, other)}`
		if not companions[key] then
			companions[key] = true
			new = true
			-- Un groupe de deux vient de se former : celui qui invitait le rejoint aussi.
			if #members == 2 then
				count(other)
			end
		end
	end
	if new then
		count(player.UserId)
	end
end

-- Ventes conclues : chaque vendeur connecté est prévenu. Se vendre à soi-même ne compte pas.
function SuccesEnvois.ventes(fills: { any }, sellers: { [string]: Player })
	if not active() then
		return
	end
	for _, fill in fills do
		local seller = sellers[fill.sellerId]
		if seller and fill.sellerId ~= fill.buyerId then
			send(seller, "marketSale")
		end
	end
end

function SuccesEnvois.allies(player: Player, reputation: any)
	if not active() then
		return
	end
	local allied = 0
	for _, entry in reputation or {} do
		local opinion = (entry.points or 0) - (entry.grudge or 0)
		if Reputation.standing(ReputationData, opinion).id == "allie" then
			allied += 1
		end
	end
	send(player, "citiesAllied", { value = allied })
end

return SuccesEnvois
