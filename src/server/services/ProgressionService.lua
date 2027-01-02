--!strict
-- Progression d'un joueur côté serveur : gain d'XP et d'Écus, montée de niveau, répartition et
-- réattribution des points. Toute la logique chiffrée vient de shared/logic (Progression, Stats).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Progression = require(Shared.logic.Progression)
local ProgressionData = require(Shared.data.ProgressionData)
local Classes = require(Shared.logic.Classes)
local ClassData = require(Shared.data.ClassData)
local Stats = require(Shared.logic.Stats)
local ArbreEffets = require(Shared.logic.ArbreEffets)
local ArbreMarque = require(Shared.logic.ArbreMarque)
local StatsAuto = require(Shared.logic.StatsAuto)
local DataSchema = require(Shared.logic.DataSchema)
local DeathDrops = require(Shared.logic.DeathDrops)
local ServerConfig = require(Shared.data.ServerConfig)
local Destiny = require(Shared.logic.Destiny)
local DestinyData = require(Shared.data.DestinyData)
local ItemStats = require(Shared.logic.ItemStats)
local Durability = require(Shared.logic.Durability)
local WeaponCatalog = require(Shared.data.WeaponCatalog)
local AuditLog = require(script.Parent.AuditLog)
local ForgeFeux = require(script.Parent.ForgeFeux)
local DataService = require(script.Parent.Parent.persistence.DataService)
local GameEvents = require(script.Parent.GameEvents)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

local progression = Progression.new(ProgressionData.xp)
local goldRandom = Random.new()
local classes = Classes.new(ClassData, ProgressionData.stats.affinity)
local stats =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)

local destiny = Destiny.new(DestinyData)

local ProgressionService = {}

-- Bonus du panneau du destin d'un joueur pour un type (degats, defense, xp, ecus), en fraction.
function ProgressionService.destinyBonus(player: Player, kind: string, category: string?): number
	local data = DataService.get(player)
	return if data then destiny.bonus(data.destiny, kind, category) else 0
end

local variantByWeapon: { [string]: number } = {}
for _, weapon in WeaponCatalog.weapons do
	variantByWeapon[weapon.id] = weapon.itemLevel
end

-- Facteur de dégâts de l'arme équipée : niveau de l'arme (bridé au niveau du joueur), rareté, modèle.
-- Sans arme forgée équipée : 1 (aucun malus).
function ProgressionService.weaponFactor(player: Player): number
	local data = DataService.get(player)
	if data == nil or data.equippedWeaponId == nil then
		return 1
	end
	local item = data.items[data.equippedWeaponId]
	if item == nil then
		return 1
	end
	return ItemStats.damageFactor(
		item.itemLevel,
		item.rarity,
		variantByWeapon[item.defId] or 1,
		data.level
	) * ItemStats.itemBonus(item) * Durability.itemEfficiency(item) * ForgeFeux.effetsDe(item).degats
end

-- Les cinq qualités de l'arme équipée (drapeau `forgeGestes`) ; neutres sans arme forgée à la main.
function ProgressionService.weaponEffects(player: Player)
	local data = DataService.get(player)
	local uid = data and data.equippedWeaponId
	return ForgeFeux.effetsDe(if data and uid then data.items[uid] else nil)
end

type KillListener = (player: Player, monsterLevel: number, species: string?) -> ()
local killListeners: { KillListener } = {}

-- À l'arrivée : conversion aux stats automatiques (drapeau `arbreMarque`, une seule fois) et retour de ce qui
-- attendait une place dans le sac.
local function prepare(player: Player, data: DataService.PlayerData)
	if (ServerConfig :: any).features.arbreMarque == true and StatsAuto.convertir(data) then
		AuditLog.record("stats_converted", { userId = player.UserId, level = data.level })
	end
	DeathDrops.release(data)
	-- Effets de l'arbre sans classe : des attributs, relus par les services de combat.
	if (ServerConfig :: any).features.arbreMarque == true then
		ArbreEffets.poser(player, data)
	end
end

-- Photographie publique de l'état de progression, envoyée au client.
local function snapshot(data: DataService.PlayerData): { [string]: any }
	local values: { [string]: number } = {}
	local converted = StatsAuto.converti(data)
	local points = if converted then StatsAuto.stats(data) else data.stats
	for _, name in ProgressionData.stats.names do
		values[name] = stats.effectiveValue(data.level, name, points[name] or 0)
			* (1 + classes.statBonus(data.classId, name))
	end
	return {
		level = data.level,
		xp = data.xp,
		xpRequired = progression.xpRequired(data.level),
		unspentPoints = data.unspentPoints,
		maxPointsPerStat = if converted
			then StatsAuto.maximum(data.level)
			else stats.maxPointsPerStat(data.level),
		stats = points,
		converti = converted,
		-- Points de compétence encore à placer (profil converti seulement) : la marque pulse tant qu'il y en a.
		pointsArbre = if converted
			then math.max(0, ArbreMarque.disponibles(data.level, (data :: any).arbre.noeuds))
			else nil,
		values = values,
		ecus = data.ecus,
		introSeen = data.introSeen,
		respecAllCost = stats.respecCost(data.level, false),
		respecOneCost = stats.respecCost(data.level, true),
	}
end

local function push(player: Player, data: DataService.PlayerData)
	RemoteService.push(player, "StateChanged", snapshot(data))
end

function ProgressionService.snapshotOf(player: Player): { [string]: any }?
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	prepare(player, data)
	return snapshot(data)
end

-- Valeur de dégâts d'un coup, selon la Force du joueur (avancements inclus).
function ProgressionService.damageOf(player: Player): number
	local data = DataService.get(player)
	if data == nil then
		return 0
	end
	local points = if StatsAuto.converti(data) then StatsAuto.stats(data) else data.stats
	return stats.effectiveValue(data.level, "Force", points.Force or 0)
		* (1 + classes.statBonus(data.classId, "Force"))
		* (1 + destiny.bonus(data.destiny, "degats"))
		-- Repas partagé (RepasService) : attribut posé par le serveur seul.
		* (1 + (tonumber(player:GetAttribute("RepasForce")) or 0))
		-- Clef de l'arbre (ArbreEffets).
		* (1 + (tonumber(player:GetAttribute("ArbreDegats")) or 0))
end

function ProgressionService.levelOf(player: Player): number
	local data = DataService.get(player)
	return if data then data.level else 0
end

-- Dégâts de référence d'un joueur au même niveau avec des points répartis également.
function ProgressionService.referenceDamage(level: number): number
	local balanced = math.floor(stats.totalPoints(level) / #ProgressionData.stats.names)
	return stats.statValue(level, balanced)
end

-- Ajoute de l'XP et des Écus. Renvoie le nombre de niveaux gagnés.
function ProgressionService.grant(player: Player, xpAmount: number, ecuAmount: number): number
	local data = DataService.get(player)
	if data == nil then
		return 0
	end
	local result = progression.applyXp(data.level, data.xp, xpAmount)
	data.level = result.level
	data.xp = result.xp
	local ecusBefore = data.ecus
	data.ecus = math.min(DataSchema.LIMITS.counter, data.ecus + math.max(0, math.floor(ecuAmount)))
	pcall(SuccesEnvois.cumuler, player, "goldEarned", data.ecus - ecusBefore)
	local cut = math.max(0, math.floor(ecuAmount)) - (data.ecus - ecusBefore)
	if cut > 0 then
		AuditLog.record("reward_cut", { userId = player.UserId, ecus = cut }, "warn")
	end
	if result.levelsGained > 0 then
		-- Profil converti : les stats montent seules, aucun point à répartir.
		local points = if StatsAuto.converti(data)
			then 0
			else result.levelsGained * ProgressionData.stats.pointsPerLevel
		data.unspentPoints += points
		AuditLog.record("level_up", { userId = player.UserId, level = data.level, points = points })
		-- Succès « Ascension » : un niveau gagné par montée (après l'enregistrement du niveau).
		pcall(GameEvents.emit, player, "levelGained", { amount = result.levelsGained })
		print(
			string.format(
				"[RobloxForge] %s : niveau %d (+%d points à répartir)",
				player.Name,
				data.level,
				points
			)
		)
	end
	push(player, data)
	return result.levelsGained
end

-- Abonnement aux morts de monstres : `callback(player, monsterLevel, species)` est appelé après chaque
-- récompense accordée (`species` : espèce du monstre, nil si inconnue). Renvoie une fonction qui annule l'abonnement.
function ProgressionService.onKill(callback: KillListener): () -> ()
	table.insert(killListeners, callback)
	return function()
		local index = table.find(killListeners, callback)
		if index ~= nil then
			table.remove(killListeners, index)
		end
	end
end

-- XP et Écus gagnés sur un monstre. `factor` : prime d'une créature rare (1 par défaut).
function ProgressionService.rewardKill(
	player: Player,
	monsterLevel: number,
	factor: number?,
	species: string?
): (number, number)
	local data = DataService.get(player)
	if data == nil then
		return 0, 0
	end
	local xp = math.floor(
		progression.monsterXp(data.level, monsterLevel)
				* (1 + destiny.bonus(data.destiny, "xp"))
				* (1 + (tonumber(player:GetAttribute("RepasEsprit")) or 0))
			+ 0.5
	)
	-- Or attendu par monstre (fraction comprise), arrondi au hasard pour que la moyenne reste exacte : sans cela
	-- un monstre de bas niveau rapporterait toujours 1 écu, loin du revenu visé (plan 16.2).
	local expectedEcus = stats.hourlyIncome(monsterLevel)
		* ProgressionData.economy.monsterGoldFactor
		/ (60 * ProgressionData.xp.monstersPerMinute)
		* progression.gapMultiplier(data.level, monsterLevel)
	local ecus = math.floor(expectedEcus)
	if goldRandom:NextNumber() < expectedEcus - ecus then
		ecus += 1
	end
	ecus = math.floor(ecus * (1 + destiny.bonus(data.destiny, "ecus")) + 0.5)
	-- Fêtes de saison : bonus d'expérience de SeasonEventData.
	if (ServerConfig.features :: any).fetesSaison == true then
		local SeasonEvents = (require :: any)(Shared.logic.SeasonEvents)
		xp = math.floor(xp * (1 + SeasonEvents.combinedBonus(os.time()).xp) + 0.5)
	end
	local bonus = factor or 1
	xp, ecus = math.floor(xp * bonus + 0.5), math.floor(ecus * bonus + 0.5)
	ProgressionService.grant(player, xp, ecus)
	-- Un abonné qui échoue ne doit ni annuler la récompense ni empêcher les autres.
	for _, callback in table.clone(killListeners) do
		local ok, err = (pcall :: any)(callback, player, monsterLevel, species)
		if not ok then
			warn("[ProgressionService] abonné onKill en erreur : " .. tostring(err))
		end
	end
	return xp, ecus
end

function ProgressionService.start()
	RemoteService.on("GetPlayerState", function(player: Player): any
		return ProgressionService.snapshotOf(player)
	end)

	RemoteService.on("IntroSeen", function(player: Player): any
		local data = DataService.get(player)
		if data ~= nil then
			data.introSeen = true
			pcall(SuccesEnvois.envoyer, player, "introSeen")
		end
		return nil
	end)

	RemoteService.on("AllocatePoint", function(player: Player, stat: string, amount: number): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		local ok, reason = stats.allocate(data, stat, amount)
		if not ok then
			AuditLog.record(
				"allocate_refused",
				{ userId = player.UserId, stat = stat, reason = reason }
			)
		end
		push(player, data)
		return { ok = ok, reason = reason, state = snapshot(data) }
	end)

	RemoteService.on("RespecAll", function(player: Player): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		local ok, reason, cost = stats.respec(data, nil)
		if ok then
			AuditLog.record("respec", { userId = player.UserId, scope = "all", cost = cost })
		end
		push(player, data)
		return { ok = ok, reason = reason, state = snapshot(data) }
	end)

	RemoteService.on("RespecStat", function(player: Player, stat: string): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		local ok, reason, cost = stats.respec(data, stat)
		if ok then
			AuditLog.record("respec", { userId = player.UserId, scope = stat, cost = cost })
		end
		push(player, data)
		return { ok = ok, reason = reason, state = snapshot(data) }
	end)

	-- Outil de test : fixe une variable (niveau, XP, Écus, points, délai de changement de classe).
	RemoteService.on("DebugSetVar", function(player: Player, name: string, value: number): any
		local data = DataService.get(player)
		if data == nil then
			return nil
		end
		if name == "level" then
			data.level = math.max(1, value)
			data.xp = 0
			for stat in data.stats do
				data.stats[stat] = ProgressionData.stats.startingPointsPerStat
			end
			data.unspentPoints = if StatsAuto.converti(data)
				then 0
				else ProgressionData.stats.pointsPerLevel * data.level
		elseif name == "xp" then
			data.xp = math.min(value, progression.xpRequired(data.level) - 1)
		elseif name == "ecus" then
			data.ecus = math.clamp(math.floor(value), 0, DataSchema.LIMITS.counter)
		elseif name == "points" and not StatsAuto.converti(data) then
			data.unspentPoints = value
		elseif name == "cooldown" then
			data.classChangedAt = os.time() + value - ClassData.changeCooldownSeconds
		end
		AuditLog.record("debug_set", { userId = player.UserId, var = name, value = value })
		push(player, data)
		return ProgressionService.snapshotOf(player)
	end)

	RemoteService.on("DebugGrantXp", function(player: Player, amount: number): any
		ProgressionService.grant(player, amount, 0)
		return ProgressionService.snapshotOf(player)
	end)
end

function ProgressionService.pushInitial(player: Player)
	local data = DataService.get(player)
	if data ~= nil then
		prepare(player, data)
		push(player, data)
	end
end

return ProgressionService
