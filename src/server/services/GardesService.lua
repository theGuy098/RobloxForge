--!strict
-- Les gardes des villes, la geôle provisoire et les tableaux des primes (drapeau `gardes`). Les règles sont dans
-- logic/Gardes ; l'arrestation passe par CrimeService. Les gardes ne blessent personne.
--
-- À démarrer AVANT ServicesVilleService, PrisonService et CrimeService : il pose des pièces étiquetées qu'ils lisent.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Crime = require(Shared.logic.Crime)
local Gardes = require(Shared.logic.Gardes)
local GardesData = require(Shared.data.GardesData)
local PrisonData = require(Shared.data.PrisonData)
local RegionMap = require(Shared.data.RegionMap)
local ServerConfig = require(Shared.data.ServerConfig)
local Textes = require(Shared.data.textes.Gardes)
local AuditLog = require(script.Parent.AuditLog)
local CrimeService = require(script.Parent.CrimeService)
local PlayerService = require(script.Parent.PlayerService)
local PrisonService = require(script.Parent.PrisonService)

export type Deps = {
	getData: ((player: Player) -> any)?,
	now: (() -> number)?,
	-- Corps d'un garde, déjà dans le monde (les essais en fournissent un faux).
	makeGuard: ((id: string, town: string) -> Model?)?,
	-- Hauteur du sol près de `hint`.
	ground: ((x: number, z: number, hint: number) -> number)?,
}

type Post = { town: Gardes.Town, x: number, y: number, z: number }
type Body = { guard: Gardes.Guard, model: Model?, lift: number }
type Active = { watch: Gardes.Watch, bodies: { Body } }

local GardesService = {}

local COLORS = { 70, 80, 120 }

local deps: Deps = {}
local started = false
local posts: { Post } = {}
local active: { [string]: Active } = {}
local arrivedAt: { [number]: number } = {}

local function currentTime(): number
	local now = deps.now
	return if now then now() else os.clock()
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root :: BasePart?
end

local function groundAt(x: number, z: number, hint: number): number
	local lookup = deps.ground
	if lookup then
		local y = lookup(x, z, hint)
		if math.abs(y - hint) <= 12 then
			return y
		end
	end
	return hint
end

local function folder(): Instance
	local found = Workspace:FindFirstChild("Gardes")
	if found then
		return found
	end
	local made = Instance.new("Folder")
	made.Name = "Gardes"
	made.Parent = Workspace
	return made
end

-- Pièces posées ----------------------------------------------------------------

local function block(name: string, size: Vector3, position: Vector3, color: Color3): BasePart
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.Color = color
	part.Material = Enum.Material.Slate
	part.Parent = folder()
	return part
end

local function anchor(tag: string, name: string, position: Vector3): BasePart
	local part = block(name, Vector3.new(1, 1, 1), position, Color3.new())
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	CollectionService:AddTag(part, tag)
	return part
end

local function posed(tag: string, name: string?, near: Vector3?): boolean
	for _, part in CollectionService:GetTagged(tag) do
		if
			part:IsA("BasePart")
			and (name == nil or part.Name == name)
			and (near == nil or (part.Position - near).Magnitude <= 40)
		then
			return true
		end
	end
	return false
end

-- Une cellule fermée par nom. Le décor posé avec la cathédrale gagne : sa pièce étiquetée suffit.
local function buildCells()
	local side, height = GardesData.cellule.cote, GardesData.cellule.hauteur
	local stone, iron = Color3.fromRGB(105, 100, 92), Color3.fromRGB(55, 55, 60)
	for _, name in PrisonData.cells do
		local point = GardesData.cellules[name]
		if point == nil or posed(PrisonService.CELL_TAG, name) then
			continue
		end
		local x, y, z = point[1], point[2], point[3]
		local half = side / 2
		block("Sol", Vector3.new(side + 2, 1, side + 2), Vector3.new(x, y - 0.5, z), stone)
		block(
			"Plafond",
			Vector3.new(side + 2, 1, side + 2),
			Vector3.new(x, y + height + 0.5, z),
			stone
		)
		for _, wall in
			{ { half + 0.5, 0, 1, side }, { -half - 0.5, 0, 1, side }, { 0, -half - 0.5, side, 1 } }
		do
			block(
				"Mur",
				Vector3.new(wall[3], height, wall[4]),
				Vector3.new(x + wall[1], y + height / 2, z + wall[2]),
				stone
			)
		end
		-- La face à barreaux.
		for bar = -3, 3 do
			block(
				"Barreau",
				Vector3.new(0.6, height, 0.6),
				Vector3.new(x + bar * side / 7, y + height / 2, z + half + 0.5),
				iron
			)
		end
		anchor(PrisonService.CELL_TAG, name, Vector3.new(x, y + 1, z))
	end
end

local function buildBoards()
	for _, point in GardesData.tableaux do
		local x, z = point[1], point[3]
		local y = groundAt(x, z, point[2])
		local at = Vector3.new(x, y + 1, z)
		if posed(CrimeService.BOARD_TAG, nil, at) then
			continue
		end
		local wood = Color3.fromRGB(110, 75, 45)
		for _, dx in { -3, 3 } do
			block("Poteau", Vector3.new(0.6, 7, 0.6), Vector3.new(x + dx, y + 3.5, z - 0.6), wood)
		end
		local board = block("Panneau", Vector3.new(7, 4, 0.4), Vector3.new(x, y + 5, z - 0.6), wood)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local surface = Instance.new("SurfaceGui")
			surface.Face = face
			surface.Parent = board
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.TextScaled = true
			label.TextColor3 = Color3.fromRGB(240, 220, 170)
			label.Text = `{Textes.fr.gardes_tableau}\n{Textes.en.gardes_tableau}`
			label.Parent = surface
		end
		anchor(CrimeService.BOARD_TAG, Textes.fr.gardes_tableau, at)
	end
end

-- Les gardes -------------------------------------------------------------------

-- Un habitant garde : même corps et même tenue que les gardes de NpcHabitantsLocaux.
local function habitant(id: string, _: string): Model?
	local NpcModules = require(Shared.data.NpcModules)
	local NpcLines = require(Shared.data.NpcLines)
	local NpcComposer = require(Shared.logic.NpcComposer)
	local NpcRoster = require(Shared.logic.NpcRoster)
	local NpcOutfit = require(script.Parent.NpcOutfit)
	local model = Players:CreateHumanoidModelFromDescription(
		Instance.new("HumanoidDescription"),
		Enum.HumanoidRigType.R15
	)
	for _, item in model:GetDescendants() do
		if item:IsA("BaseScript") or item:IsA("BodyColors") then
			item:Destroy()
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.EvaluateStateMachine = false
		humanoid.AutomaticScalingEnabled = false
	end
	NpcOutfit.prepare(model)
	NpcOutfit.shape(model, NpcComposer.buildFor(NpcModules.builds, id))
	NpcOutfit.dress(
		model,
		{
			id = id,
			role = "habitant",
			name = "Garde",
			title = "Garde",
			female = false,
			look = NpcRoster.look(NpcLines, id, COLORS),
		} :: any
	)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	for _, item in model:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
		end
	end
	model.Name = id
	model.Parent = folder()
	return model
end

-- « ! » au-dessus d'un garde qui interpelle : lisible sans texte.
local function mark(model: Model, shown: boolean)
	local root = model:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return
	end
	local found = root:FindFirstChild("Alerte")
	if not shown then
		if found then
			found:Destroy()
		end
		return
	end
	if found then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Alerte"
	gui.Size = UDim2.fromScale(2, 2)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 190, 40)
	label.Text = "!"
	label.Parent = gui
	gui.Parent = root
end

local function place(body: Body, hint: number)
	local guard, model = body.guard, body.model
	if model == nil then
		return
	end
	local y = groundAt(guard.x, guard.z, hint) + body.lift
	local at = Vector3.new(guard.x, y, guard.z)
	local toward = Vector3.new(guard.faceX, y, guard.faceZ)
	model:PivotTo(
		if (toward - at).Magnitude > 0.1 then CFrame.lookAt(at, toward) else CFrame.new(at)
	)
end

local function wake(post: Post): Active
	local rules = GardesData.regles
	local entry: Active = { watch = Gardes.newWatch(), bodies = {} }
	for index = 1, rules.parPoste do
		local guard = Gardes.newGuard(post.town, post.x, post.z, index, rules.parPoste, rules)
		local make = deps.makeGuard or habitant
		local ok, model = (pcall :: any)(make, `garde_{post.town.id}_{index}`, post.town.id)
		if not ok then
			AuditLog.record("gardes_model_error", { error = tostring(model) }, "warn")
			model = nil
		end
		local body: Body = { guard = guard, model = model, lift = 3 }
		place(body, post.y)
		table.insert(entry.bodies, body)
	end
	return entry
end

local function sleep(entry: Active)
	for _, body in entry.bodies do
		if body.model then
			body.model:Destroy()
		end
	end
end

local function targetsOf(): ({ Gardes.Target }, { [number]: Player })
	local targets: { Gardes.Target } = {}
	local players: { [number]: Player } = {}
	local getData = deps.getData
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local data = getData and getData(player)
		if root and data ~= nil then
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			players[player.UserId] = player
			table.insert(targets, {
				userId = player.UserId,
				x = root.Position.X,
				z = root.Position.Z,
				state = Crime.read(data).state,
				alive = humanoid == nil or humanoid.Health > 0,
				arrivedAt = arrivedAt[player.UserId],
			})
		end
	end
	return targets, players
end

local function step(dt: number)
	-- Sans service pour juger ou pour enfermer, les gardes ne font rien du tout.
	local working = CrimeService.isStarted() and PrisonService.isStarted()
	local rules = GardesData.regles
	local targets, players = targetsOf()
	local now = currentTime()
	for _, post in posts do
		local near = false
		for _, target in targets do
			if (target.x - post.x) ^ 2 + (target.z - post.z) ^ 2 <= rules.eveil ^ 2 then
				near = true
				break
			end
		end
		local entry = active[post.town.id]
		if not (near and working) then
			if entry then
				sleep(entry)
				active[post.town.id] = nil
			end
			continue
		end
		if entry == nil then
			entry = wake(post)
			active[post.town.id] = entry
		end
		local current = entry :: Active
		local guards = {}
		for _, body in current.bodies do
			table.insert(guards, body.guard)
		end
		for _, event in Gardes.step(current.watch, guards, targets, now, dt, rules) do
			local player = players[event.userId]
			if not player then
				continue
			end
			if event.kind == "arrestation" then
				if CrimeService.arrest(player) then
					CrimeService.push(player, "arrestation")
				end
			elseif event.kind ~= "fin" then
				CrimeService.push(player, event.kind)
			end
		end
		for _, body in current.bodies do
			if body.model then
				mark(body.model, body.guard.mode ~= "ronde")
				place(body, post.y)
			end
		end
	end
end

local function watch(player: Player)
	player.CharacterAdded:Connect(function()
		arrivedAt[player.UserId] = currentTime()
	end)
	arrivedAt[player.UserId] = currentTime()
end

-- Évadé : dehors, sur la terre ferme, hors de toute ville.
local function exit(player: Player): boolean
	local SafeTeleport = require(script.Parent.SafeTeleport)
	local spot = GardesData.sortieEvasion
	arrivedAt[player.UserId] = currentTime()
	return SafeTeleport.move(player, spot.x, spot.z) == true
end

function GardesService.isStarted(): boolean
	return started
end

function GardesService.start(injected: Deps?)
	if started or ServerConfig.features.gardes ~= true then
		return
	end
	deps = if injected then table.clone(injected) else {}
	if deps.getData == nil then
		local DataService = require(script.Parent.Parent.persistence.DataService)
		deps.getData = DataService.get
	end
	if deps.ground == nil then
		local SafeTeleport = require(script.Parent.SafeTeleport)
		deps.ground = function(x: number, z: number, hint: number): number
			local feet = SafeTeleport.find(x, z)
			return if feet then feet.Y else hint
		end
	end
	started = true

	for _, town in RegionMap.towns do
		local point = GardesData.postes[town.id]
		if point then
			table.insert(posts, { town = town :: any, x = point[1], y = point[2], z = point[3] })
		end
	end
	if ServerConfig.features.prison == true then
		buildCells()
		PrisonService.setExit(exit)
	end
	if ServerConfig.features.crime == true then
		buildBoards()
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	PlayerService.onLeaving(function(player: Player)
		arrivedAt[player.UserId] = nil
	end)
	task.spawn(function()
		while started do
			local cadence = GardesData.regles.cadence
			task.wait(cadence)
			local ok, err = (pcall :: any)(step, cadence)
			if not ok then
				AuditLog.record("gardes_watch_error", { error = tostring(err) }, "warn")
			end
		end
	end)
	AuditLog.record("gardes_ready", {})
end

return GardesService
