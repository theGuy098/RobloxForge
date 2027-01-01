--!strict
-- Les occasions des premiers pas (drapeau `premiersPas`) : à quel moment chaque système sert. N'affiche rien :
-- TutorialHint montre la phrase dans son bandeau, la file de shared/logic/PremiersPas choisit laquelle.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local PremiersPas = require(Shared.logic.PremiersPas)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local controllers = script.Parent.Parent.controllers
local RemoteClient = require(controllers.RemoteClient)
local CombatPulse = require(script.Parent.CombatPulse)

local PremiersPasSources = {}

-- Distance au centre d'Auréval (studs) à partir de laquelle la Guilde est présentée.
local GUILD_NEAR = 150
local CHECK_SECONDS = 1

-- `offer(id)` est appelé chaque fois qu'un système sert (la file ignore ce qui a déjà été dit).
function PremiersPasSources.start(offer: (string) -> ())
	local features = ServerConfig.features :: any
	local player = Players.LocalPlayer

	ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
		local id = PremiersPas.fromPrompt(
			prompt:GetAttribute("GatherId") ~= nil,
			function(tag: string): boolean
				local at: Instance? = prompt.Parent
				for _ = 1, 2 do
					if at == nil then
						break
					end
					if CollectionService:HasTag(at, tag) then
						return true
					end
					at = at.Parent
				end
				return false
			end
		)
		if id ~= nil then
			offer(id)
		end
	end)

	local function listen(name: string, callback: (any) -> ())
		-- Un remote absent (système éteint) fait attendre : hors du démarrage.
		task.spawn(function()
			pcall(RemoteClient.listen, name, callback)
		end)
	end
	listen("LootReceived", function(payload: any)
		if type(payload) == "table" and type(payload.items) == "table" and #payload.items > 0 then
			offer("vu_sac")
		end
	end)
	if features.death == true then
		listen("DeathState", function()
			offer("vu_mort")
		end)
	end
	if features.courrier == true then
		listen("CourrierPastille", function(payload: any)
			if type(payload) == "table" and (tonumber(payload.nonLus) or 0) > 0 then
				offer("vu_courrier")
			end
		end)
	end

	local found, MountController = pcall(function()
		return require(controllers.MountController) :: any
	end)
	local fought = false
	task.spawn(function()
		while true do
			pcall(function()
				if CombatPulse.active() then
					fought = true
				elseif fought then
					-- Après le premier combat, pas pendant.
					offer("vu_competences")
				end
				local gui = player:FindFirstChildOfClass("PlayerGui")
				local water = gui and gui:FindFirstChild("PecheBouton")
				if water and water:IsA("ScreenGui") and water.Enabled then
					offer("vu_peche")
				end
				if found and #MountController.state().owned > 0 then
					offer("vu_monture")
				end
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if features.guilde == true and root and root:IsA("BasePart") then
					local world = Workspace:FindFirstChild("World")
					for _, city in WorldPlaces.cities(WorldPlaces.isContinent(world)) do
						local dx, dz = root.Position.X - city.x, root.Position.Z - city.z
						if city.id == "aureval" and dx * dx + dz * dz < GUILD_NEAR * GUILD_NEAR then
							offer("vu_guilde")
						end
					end
				end
			end)
			task.wait(CHECK_SECONDS)
		end
	end)
end

return PremiersPasSources
