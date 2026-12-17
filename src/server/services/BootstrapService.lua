--!strict
-- Démarrage d'un lieu SANS monde enregistré dans Studio (pas de Workspace.World, pas de terrain, pas de
-- point d'apparition) : le continent est alors entièrement généré depuis le code. Sert à publier et
-- tester le jeu sans passer par Studio ; dans le lieu normal (World présent) ce module ne fait rien.
--
-- Rôle : créer le conteneur « World » attendu par les services, poser un point d'apparition sur la
-- première ville de départ, précharger le terrain autour, et retenir chaque personnage (ancré) tant que
-- le sol sous ses pieds n'est pas écrit : sans cela le joueur tombe dans le vide pendant la génération.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.ContinentData)

local BootstrapService = {}

local WAIT_LIMIT = 25 -- secondes maximum d'attente du sol avant de libérer le joueur quand même
local DROP_HEIGHT = 6 -- hauteur d'apparition au-dessus du sol calculé (studs)

-- Position d'apparition : la première ville de la zone de départ (coordonnées locales -> monde).
function BootstrapService.spawnXZ(): (number, number)
	local town = Data.startZone.towns[1]
	return Data.start.x + town[1], Data.start.z + town[2]
end

-- Crée Workspace.World (conteneur vide marqué « Continent ») si le lieu n'en contient pas.
-- Renvoie le conteneur et vrai s'il vient d'être créé.
function BootstrapService.ensureWorld(): (Instance, boolean)
	local existing = Workspace:FindFirstChild("World")
	if existing then
		return existing, false
	end
	local world = Instance.new("Folder")
	world.Name = "World"
	world:SetAttribute("Continent", true)
	world.Parent = Workspace
	return world, true
end

-- terrain : TerrainService (injecté pour éviter une dépendance circulaire).
function BootstrapService.start(terrain: any)
	local x, z = BootstrapService.spawnXZ()
	local ground = terrain.sample(x, z)
	local spawnY = ground + Data.groundOffset + DROP_HEIGHT

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "BootstrapSpawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Position = Vector3.new(x, spawnY, z)
	spawn.Parent = Workspace

	-- Le terrain autour du spawn est généré avant (et pendant) l'arrivée du premier joueur.
	terrain.preload(Vector3.new(x, ground, z))

	local function hold(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 10)
		if not root or not root:IsA("BasePart") then
			return
		end
		root.Anchored = true
		local deadline = os.clock() + WAIT_LIMIT
		while os.clock() < deadline and character.Parent ~= nil do
			local p = root.Position
			if terrain.isReady(p.X, p.Z) then
				break
			end
			task.wait(0.25)
		end
		if character.Parent ~= nil then
			-- Replace le personnage juste au-dessus du sol réel (la hauteur a pu changer au fil du chargement).
			local p = root.Position
			local h = terrain.sample(p.X, p.Z)
			root.CFrame = CFrame.new(p.X, h + Data.groundOffset + 4, p.Z)
			root.Anchored = false
		end
		terrain.releasePreload()
	end

	local function watch(player: Player)
		player.CharacterAdded:Connect(hold)
		if player.Character then
			task.spawn(hold, player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return BootstrapService
