--!strict
-- Finitions cosmétiques : mémorise le choix de chaque joueur, décide quand en jouer une et prévient
-- les clients proches. Le serveur ne dessine rien : il fournit seulement une copie figée de la cible.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FinisherData = require(Shared.data.FinisherData)
local Finisher = require(Shared.logic.Finisher)
local RetoursCombat = require(Shared.logic.RetoursCombat)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local rules = Finisher.new(FinisherData)

-- Le temps que les clients proches copient la cible.
local GHOST_LIFETIME = 8

local FinisherService = {}

local choices: { [Player]: string } = {}
local lastAuto: { [Player]: number } = {}
local owned: { [Player]: { [string]: boolean } } = {}
local random = Random.new()
local ghosts: Folder? = nil

local function equip(player: Player, id: string)
	choices[player] = id
	player:SetAttribute(FinisherData.attribute, id)
end

-- Accorde une finition gagnée (mémoire seule : rien n'en donne encore, et rien n'est sauvegardé).
function FinisherService.grant(player: Player, id: string): boolean
	if rules.get(id) == nil then
		return false
	end
	local list = owned[player] or {}
	list[id] = true
	owned[player] = list
	return true
end

-- Copie inerte de la cible, à prendre avant qu'elle soit cachée ou déplacée.
local function snapshot(target: Instance): Instance?
	local folder = ghosts
	if folder == nil then
		return nil
	end
	local archivable = target.Archivable
	target.Archivable = true
	local copy: Instance? = target:Clone()
	target.Archivable = archivable
	if copy == nil then
		return nil
	end
	for _, item in copy:GetDescendants() do
		if
			item:IsA("LuaSourceContainer")
			or item:IsA("BillboardGui")
			or item:IsA("ProximityPrompt")
			or item:IsA("Sound")
			or item.Name == "AttackWarning"
		then
			item:Destroy()
		end
	end
	if copy:IsA("BasePart") then
		copy.Anchored = true
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			item.Anchored = true
		end
	end
	copy.Parent = folder
	Debris:AddItem(copy, GHOST_LIFETIME)
	return copy
end

-- Joue la finition équipée par `killer` sur un modèle, une pièce ou une simple position.
function FinisherService.play(killer: Player, target: Instance | Vector3): boolean
	local position: Vector3
	local ghost: Instance? = nil
	local victim: Instance? = nil
	if typeof(target) == "Vector3" then
		position = target
	elseif target:IsA("Model") then
		position = target:GetPivot().Position
		ghost = snapshot(target)
		-- Un personnage de joueur reste visible côté serveur : chaque client le cache.
		if Players:GetPlayerFromCharacter(target) then
			victim = target
		end
	elseif target:IsA("BasePart") then
		position = target.Position
		ghost = snapshot(target)
	else
		return false
	end

	local payload = {
		id = rules.resolve(choices[killer]).id,
		position = position,
		ghost = ghost,
		victim = victim,
		killer = killer.UserId,
	}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if
			player == killer
			or (character and rules.hears((character:GetPivot().Position - position).Magnitude))
		then
			RemoteService.push(player, "PlayFinisher", payload)
		end
	end
	return true
end

-- À appeler à la mort d'un monstre, avant de le cacher.
function FinisherService.onMonsterKill(killer: Player, target: BasePart, boss: boolean)
	local now = os.clock()
	local triggered = rules.triggers({
		victim = "monster",
		boss = boss,
		roll = random:NextNumber(),
		sinceLast = now - (lastAuto[killer] or -math.huge),
	})
	if triggered and FinisherService.play(killer, target) then
		lastAuto[killer] = now
	end
end

-- Crochet du PvP (pas encore de combat entre joueurs) : à appeler quand `killer` achève `victim`.
function FinisherService.onPlayerKill(killer: Player, victim: Player)
	local character = victim.Character
	if character and killer ~= victim then
		FinisherService.play(killer, character)
	end
end

function FinisherService.start()
	local folder = Instance.new("Folder")
	folder.Name = "FinisherGhosts"
	folder.Parent = ReplicatedStorage
	ghosts = folder

	RemoteService.on("SetFinisher", function(player: Player, id: string): any
		-- La possession se vérifie ici : le client ne décide pas. En Studio tout reste essayable (page Test).
		if
			rules.get(id) == nil
			or not RetoursCombat.canEquipFinisher(
				id,
				FinisherData.default,
				owned[player],
				RunService:IsStudio()
			)
		then
			return { ok = false }
		end
		equip(player, id)
		return { ok = true }
	end)

	Players.PlayerAdded:Connect(function(player: Player)
		equip(player, FinisherData.default)
	end)
	for _, player in Players:GetPlayers() do
		equip(player, FinisherData.default)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		choices[player] = nil
		lastAuto[player] = nil
		owned[player] = nil
	end)
end

return FinisherService
