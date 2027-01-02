--!strict
-- Voyager (drapeau `voyage`, éteint : `start` ne fait rien) : le serveur note les villes visitées dans le champ de
-- profil `discovered` (le même que les passeurs) et les donne à la carte. Le trajet lui-même est un guidage côté
-- client : la vitesse et la position restent contrôlées par MountService et AntiCheat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PasseursData = require(Shared.data.PasseursData)
local ServerConfig = require(Shared.data.ServerConfig)
local Trajet = require(Shared.logic.Trajet)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local VoyageService = {}
local started = false

-- Note la ville où se tient le joueur. Renvoie son identifiant si elle est neuve.
function VoyageService.regarder(player: Player): string?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local data: any = DataService.get(player)
	if root == nil or data == nil then
		return nil
	end
	local id = Trajet.villeEn(root.Position.X, root.Position.Z)
	if id == nil then
		return nil
	end
	data.discovered = data.discovered or {}
	if data.discovered[id] then
		return nil
	end
	data.discovered[id] = true
	return id
end

local function etat(player: Player): any
	local data: any = DataService.get(player)
	if data == nil then
		return nil
	end
	VoyageService.regarder(player)
	local villes = {}
	for id, vue in data.discovered or {} do
		if vue == true then
			table.insert(villes, id)
		end
	end
	return { villes = villes }
end

function VoyageService.start()
	if started or (ServerConfig.features :: any).voyage ~= true then
		return
	end
	started = true
	RemoteService.on("VoyageEtat", etat)
	task.spawn(function()
		while true do
			task.wait(PasseursData.discoverPeriod)
			for _, player in Players:GetPlayers() do
				VoyageService.regarder(player)
			end
		end
	end)
end

return VoyageService
