--!strict
-- Mort du personnage (serveur) : à chaque mort appliquée, la pénalité douce calculée par DeathFlow
-- (écus plafonnés, durabilité par objet, dette d'XP), une tombe pour les écus perdus, puis une réapparition
-- au dernier point sûr. Aucun objet n'est retiré et aucun niveau n'est perdu.
--
-- Ce service ne lit ni n'écrit le profil lui-même : tout passe par `deps` (voir DeathService.start). Le
-- profil n'a pas encore de champ de durabilité par objet ni de dette d'XP (docs/profil_joueur.md), et
-- ajouter ces champs au schéma relève d'une autre tâche.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DeathFlow = require(Shared.logic.DeathFlow)
local DeathPenalty = require(Shared.logic.DeathPenalty)
local AuditLog = require(script.Parent.AuditLog)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Position = DeathFlow.Position
export type EquippedItem = DeathFlow.EquippedItem

-- Ce que le service lit du profil au moment de la mort.
export type State = {
	level: number,
	ecus: number,
	xpDebt: number,
	equipped: { EquippedItem },
	lastSafe: Position?,
}

-- Ce que le service demande d'écrire. `ecusDelta` est négatif pour une perte et positif pour une tombe
-- récupérée. `xpDebt` est la nouvelle dette absolue ; nil signifie « inchangée ».
export type Change = {
	ecusDelta: number,
	xpDebt: number?,
	items: { DeathFlow.ItemChange },
}

export type Deps = {
	-- Lit l'état utile du joueur ; nil si son profil n'est pas chargé.
	read: (player: Player) -> State?,
	-- Applique le changement ; renvoie false si la sauvegarde l'a refusé (rien n'est alors compté comme fait).
	write: (player: Player, change: Change) -> boolean,
	-- Place le personnage réapparu au point donné (appelé au CharacterAdded qui suit la mort).
	respawn: (player: Player, position: Position) -> (),
	-- Point de repli si le joueur n'a pas de dernier point sûr, et lieu de la tombe si la position de mort est inconnue.
	spawnPoint: Position,
	-- Horloge en secondes entières. Par défaut os.time ; injectable pour les tests.
	now: (() -> number)?,
}

local DeathService = {}

local deps: Deps? = nil
local started = false

-- Toutes les tables sont indexées par userId et vidées à la sortie du joueur.
local histories: { [number]: { number } } = {}
local lastPenaltyAt: { [number]: number } = {}
local pendingRespawn: { [number]: Position } = {}
local graves: { [number]: DeathPenalty.Grave } = {}

local function currentTime(injected: Deps): number
	local now = injected.now
	if now ~= nil then
		return now()
	end
	return os.time()
end

-- Position de la mort, lue sur le modèle du personnage. Nil si Roblox ne peut pas la donner.
local function positionOf(character: Model): Position?
	local ok, cframe = pcall(function()
		return character:GetPivot()
	end)
	if not ok then
		return nil
	end
	local origin = (cframe :: CFrame).Position
	return { x = origin.X, y = origin.Y, z = origin.Z }
end

local function onDeath(player: Player, character: Model)
	local injected = deps
	if injected == nil then
		return
	end
	local userId = player.UserId
	local now = currentTime(injected)
	local state = injected.read(player)
	if state == nil then
		AuditLog.record("death_no_profile", { userId = userId }, "warn")
		return
	end

	local previous = histories[userId] or {}
	local penalty, reason =
		DeathFlow.planPenalty(state.level, state.ecus, previous, now, lastPenaltyAt[userId], nil)
	if penalty == nil then
		-- Double signal de mort (cooldown) ou profil aberrant : rien n'est appliqué, rien n'est compté.
		AuditLog.record("death_penalty_skipped", { userId = userId, reason = reason }, "info")
		return
	end

	-- Les écus perdus ne dépassent jamais la bourse, même si la config change.
	local ecusLost = math.min(penalty.ecusLost, math.floor(state.ecus))
	local changes = DeathFlow.wearEquipment(state.equipped, penalty.durabilityLossPct)
	local debt =
		DeathFlow.addXpDebt(state.xpDebt, penalty.xpDebt, DeathPenalty.DEFAULT_CONFIG.xpDebtCap)

	local written = injected.write(player, {
		ecusDelta = -ecusLost,
		xpDebt = debt,
		items = changes,
	})
	if not written then
		-- Rien n'a été écrit : la mort n'est pas comptée, un nouvel essai reste possible.
		AuditLog.record("death_write_failed", { userId = userId }, "warn")
		return
	end

	local recentBefore = DeathFlow.recentDeaths(previous, now)
	histories[userId] = DeathFlow.recordDeath(previous, now)
	lastPenaltyAt[userId] = now

	-- Tombe : seulement si des écus ont été perdus. Sans position de mort, elle est posée au point de repli.
	local graveSeconds: number? = nil
	if ecusLost > 0 then
		local graveAt = positionOf(character) or injected.spawnPoint
		local grave = DeathPenalty.graveReward(ecusLost, graveAt, now, nil)
		if grave ~= nil then
			graves[userId] = grave
			graveSeconds = grave.expiresAt - now
		end
	end

	local point = DeathFlow.respawnPoint(state.lastSafe, injected.spawnPoint)
	if point ~= nil then
		pendingRespawn[userId] = point
	end

	local summary = DeathFlow.summary({
		ecusLost = ecusLost,
		durabilityLossPct = penalty.durabilityLossPct,
		xpDebt = penalty.xpDebt,
	}, changes)
	RemoteService.push(player, "DeathState", {
		ecusLost = summary.ecusLost,
		durabilityLossPct = summary.durabilityLossPct,
		xpDebt = summary.xpDebt,
		damagedItems = summary.damagedItems,
		graveSeconds = graveSeconds,
	})

	AuditLog.record("death_penalty", {
		userId = userId,
		level = state.level,
		ecusLost = summary.ecusLost,
		durabilityLossPct = summary.durabilityLossPct,
		xpDebt = summary.xpDebt,
		damagedItems = summary.damagedItems,
		recentDeaths = recentBefore,
	})
end

local function onCharacterAdded(player: Player, character: Model)
	local userId = player.UserId
	local point = pendingRespawn[userId]
	pendingRespawn[userId] = nil
	local injected = deps
	if point ~= nil and injected ~= nil then
		-- Enveloppé dans une fonction qui renvoie nil : pcall donne alors (ok, erreur) de façon typée.
		local ok, err = pcall(function()
			injected.respawn(player, point)
			return nil
		end)
		if not ok then
			AuditLog.record("respawn_error", { userId = userId, error = tostring(err) }, "warn")
		end
	end

	-- Le Humanoid peut arriver après le personnage : on attend sans bloquer les autres joueurs.
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid ~= nil and humanoid:IsA("Humanoid") then
		humanoid.Died:Connect(function()
			local ok, err = pcall(function()
				onDeath(player, character)
				return nil
			end)
			if not ok then
				AuditLog.record("death_error", { userId = userId, error = tostring(err) }, "warn")
			end
		end)
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		task.spawn(onCharacterAdded, player, character)
	end)
	local existing = player.Character
	if existing ~= nil then
		task.spawn(onCharacterAdded, player, existing)
	end
end

local function forget(player: Player)
	local userId = player.UserId
	histories[userId] = nil
	lastPenaltyAt[userId] = nil
	pendingRespawn[userId] = nil
	graves[userId] = nil
end

-- Récupère les écus de la tombe du joueur, si elle existe encore. Renvoie (écus, nil) en cas de succès,
-- sinon (0, raison) avec la raison de DeathPenalty.claimGrave ou "not_started" / "write_failed".
function DeathService.claimGrave(player: Player): (number, string?)
	local injected = deps
	if injected == nil then
		return 0, "not_started"
	end
	local userId = player.UserId
	local grave = graves[userId]
	local ecus, reason = DeathPenalty.claimGrave(grave, currentTime(injected), userId, userId)
	if reason ~= nil then
		return 0, reason
	end
	-- Une tombe ne se récupère qu'une fois : elle est retirée avant l'écriture, et rendue si l'écriture échoue.
	graves[userId] = nil
	local written = injected.write(player, { ecusDelta = ecus, items = {} })
	if not written then
		graves[userId] = grave
		return 0, "write_failed"
	end
	return ecus, nil
end

function DeathService.start(injected: Deps)
	assert(not started, "DeathService already started")
	assert(
		type(injected.read) == "function"
			and type(injected.write) == "function"
			and type(injected.respawn) == "function",
		"DeathService : read, write et respawn sont requis"
	)
	started = true
	deps = injected

	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(forget)
	for _, player in Players:GetPlayers() do
		watch(player)
	end

	AuditLog.record("death_ready", { cooldown = DeathFlow.COOLDOWN_SECONDS })
end

return DeathService
