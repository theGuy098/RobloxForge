--!strict
-- Mannequin d'entraînement côté serveur : une cible ancrée près de la ville de départ, qui compte les
-- dégâts que chaque joueur lui inflige. Il reçoit les coups par l'API existante CombatService.registerFoes,
-- sans rien modifier dans CombatService : les attaques le touchent comme un monstre, mais il n'a ni vie
-- retirée, ni mort, ni butin, ni XP (il n'entre ni dans les monstres, ni dans les boss).
-- Un TrainingDummy (logique pure) par joueur : chacun voit ses propres dégâts et son propre DPS.
-- Désactivé par défaut (ServerConfig.features.training) : rien ne démarre sans un appel à start().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContinentData = require(Shared.data.ContinentData)
local TrainingDummy = require(Shared.logic.TrainingDummy)
local TrainingFlow = require(Shared.logic.TrainingFlow)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local CombatService = require(script.Parent.CombatService)
local TerrainService = require(script.Parent.TerrainService)

local TrainingDummyService = {}

-- Dimensions du corps du mannequin (studs). La largeur sert à la portée des attaques (CombatService lit
-- `part.Size.X`) : elle doit donc rester celle d'un corps d'homme, pas celle d'un décor.
local BODY_SIZE = Vector3.new(2, 5, 1)
local TICK_INTERVAL = 1 -- secondes entre deux contrôles d'inactivité (réinitialisation des combats)

local started = false
local dummies: { [number]: TrainingDummy.Dummy } = {}
local lastPushAt: { [number]: number } = {}

-- Envoie le relevé au joueur. `report` non nul : le combat vient de se terminer, on envoie son bilan.
local function publish(player: Player, dummy: TrainingDummy.Dummy, now: number, report: string?)
	local stats = TrainingFlow.statsPayload(dummy:snapshot(now), report)
	RemoteService.push(player, "TrainingStats", stats)
	lastPushAt[player.UserId] = now
end

local function dummyOf(player: Player): TrainingDummy.Dummy
	local existing = dummies[player.UserId]
	if existing ~= nil then
		return existing
	end
	local created = TrainingDummy.new()
	dummies[player.UserId] = created
	return created
end

-- Coup d'un joueur sur le mannequin. Renvoie les événements produits par TrainingDummy (utile aux tests
-- et aux branchements). Un horodatage invalide ou un dégât invalide ne change rien.
function TrainingDummyService.registerHit(
	player: Player,
	damage: number,
	now: number
): { TrainingDummy.Event }
	local dummy = dummyOf(player)
	local events = dummy:hit(damage, now)
	local report: string? = nil
	for _, event in events do
		if event.kind == "reset" then
			report = event.report
		end
	end
	-- Un bilan de combat part toujours ; un simple coup suit la cadence bornée de TrainingFlow.
	if report ~= nil or TrainingFlow.shouldPush(lastPushAt[player.UserId], now) then
		publish(player, dummy, now, report)
	end
	return events
end

-- Relevé de fin de combat pour les joueurs restés inactifs : TrainingDummy se réinitialise seul.
local function tickAll(now: number)
	for userId, dummy in dummies do
		local player = Players:GetPlayerByUserId(userId)
		if player == nil then
			dummies[userId] = nil
			lastPushAt[userId] = nil
		else
			for _, event in dummy:tick(now) do
				if event.kind == "reset" then
					publish(player, dummy, now, event.report)
				end
			end
		end
	end
end

-- Point d'ancrage au sol : la ville de départ, décalée par TrainingFlow (le mannequin se pose à côté de la route).
local function anchorPoint(): (number?, number?)
	local town = ContinentData.startZone.towns[1]
	local x, z =
		TrainingFlow.dummyPosition(ContinentData.start.x + town[1], ContinentData.start.z + town[2])
	return x, z
end

-- Crée le modèle du mannequin : un corps ancré, étiqueté. Le corps est ancré : il ne tombe pas et ne bouge pas.
local function buildModel(x: number, z: number): (Model, Part)
	local ground = TerrainService.sample(x, z)
	local model = Instance.new("Model")
	model.Name = "MannequinEntrainement"

	local body = Instance.new("Part")
	body.Name = "Corps"
	body.Anchored = true
	body.CanCollide = true
	body.Size = BODY_SIZE
	body.Material = Enum.Material.Wood
	body.Color = Color3.fromRGB(150, 110, 70)
	-- Le centre du corps est à mi-hauteur, posé sur le sol calculé (le lissage du terrain ajoute groundOffset).
	body.Position = Vector3.new(x, ground + ContinentData.groundOffset + BODY_SIZE.Y / 2, z)
	body.Parent = model
	model.PrimaryPart = body

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 40)
	gui.StudsOffset = Vector3.new(0, BODY_SIZE.Y / 2 + 1, 0)
	gui.Adornee = body
	gui.Parent = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = TrainingFlow.LABEL
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.Parent = gui

	model:SetAttribute("TrainingDummy", true)
	return model, body
end

-- Démarre le mannequin : un seul appel. Le dossier World est préféré s'il existe (lieu normal), sinon Workspace.
function TrainingDummyService.start()
	assert(not started, "TrainingDummyService already started")
	started = true

	local x, z = anchorPoint()
	if x == nil or z == nil then
		warn(
			"[RobloxForge] TrainingDummyService : point de la ville de départ invalide, mannequin non posé"
		)
		return
	end
	local model, body = buildModel(x, z)
	model.Parent = Workspace:FindFirstChild("World") or Workspace

	-- Le mannequin ne meurt jamais : alive() reste vrai, damage() ne fait que compter le coup.
	CombatService.registerFoes(function()
		return {
			{
				key = "mannequin_entrainement",
				part = body,
				effects = {} :: any,
				alive = function(): boolean
					return true
				end,
				damage = function(amount: number, player: Player)
					TrainingDummyService.registerHit(player, amount, os.clock())
				end,
			} :: CombatService.Foe,
		}
	end)

	-- Relevés de fin de combat : un joueur qui s'arrête de frapper reçoit son bilan sans rien faire.
	task.spawn(function()
		while true do
			task.wait(TICK_INTERVAL)
			tickAll(os.clock())
		end
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		dummies[player.UserId] = nil
		lastPushAt[player.UserId] = nil
	end)
end

return TrainingDummyService
