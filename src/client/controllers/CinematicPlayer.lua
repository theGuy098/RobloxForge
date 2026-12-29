--!strict
-- Lecteur des cinématiques à caméra scriptée. Pour une requête : la caméra passe en Scriptable, suit
-- la trajectoire (CameraPath) à chaque image, avec bandes noires et titre en fondu. Un saut (bouton
-- « Passer », Espace ou Entrée) ou la mort du personnage l'arrête. La caméra revient TOUJOURS à l'état
-- qu'elle avait avant, même en cas d'erreur, et une lecture ne dure jamais plus de 13 secondes.
-- Les règles (quoi jouer, variante, file) sont dans shared/logic/CinematicPlan.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local CameraPath = require(Shared.logic.CameraPath)
local CinematicPlan = require(Shared.logic.CinematicPlan)
local Theme = require(script.Parent.Parent.ui.Theme)

type Request = CinematicPlan.Request
type Vec = CameraPath.Vec

type Label = { at: number, hold: number, instance: TextLabel }

type Active = {
	request: Request,
	duration: number,
	deadline: number,
	started: number,
	path: CameraPath.Path,
	labels: { Label },
	gui: ScreenGui,
	camera: Camera,
	previousType: Enum.CameraType,
	previousCFrame: CFrame,
	previousFov: number,
	hud: ScreenGui?,
	hudWasEnabled: boolean,
	connections: { RBXScriptConnection },
	done: boolean,
}

-- Nom du ScreenGui de client/ui/Cinematic.lua (intro du slime) : son état n'est pas exposé, sa
-- présence dans PlayerGui est le seul signal disponible.
local INTRO_GUI = "Cinematic"
local RENDER_NAME = "RobloxForgeCinematic"
-- Juste après le suivi de caméra par défaut : notre CFrame l'emporte pour la durée de la lecture.
local CAMERA_PRIORITY = Enum.RenderPriority.Camera.Value + 1
local FADE_SECONDS = 0.6
local SKIP_KEYS = { Enum.KeyCode.Space, Enum.KeyCode.Return }
-- Zone du bouton « Passer » : au moins 44 px de haut pour un doigt sur mobile.
local SKIP_SIZE = UDim2.fromOffset(120, 44)

local localPlayer = Players.LocalPlayer

local CinematicPlayer = {}

local state: CinematicPlan.State = CinematicPlan.newState()
local seen: CinematicPlan.Seen = {}
local active: Active? = nil

local function isReducedMotion(): boolean
	return localPlayer:GetAttribute("ReducedMotion") == true or GuiService.ReducedMotionEnabled
end

local function introRunning(): boolean
	local playerGui = localPlayer:FindFirstChild("PlayerGui")
	return playerGui ~= nil and playerGui:FindFirstChild(INTRO_GUI) ~= nil
end

local function toVector3(v: Vec): Vector3
	return Vector3.new(v.x, v.y, v.z)
end

local function toCFrame(frame: CameraPath.Frame): CFrame
	return CFrame.lookAt(toVector3(frame.pos), toVector3(frame.look))
end

-- Opacité d'un titre : fondu d'entrée, palier, fondu de sortie.
local function labelAlpha(label: Label, elapsed: number): number
	local local_t = elapsed - label.at
	if local_t < 0 or local_t > label.hold then
		return 0
	end
	local fadeIn = math.clamp(local_t / FADE_SECONDS, 0, 1)
	local fadeOut = math.clamp((label.hold - local_t) / FADE_SECONDS, 0, 1)
	return math.min(fadeIn, fadeOut)
end

-- Remet la caméra, l'interface et les attributs dans l'état d'avant la lecture. Chaque étape est
-- protégée : une erreur sur l'une ne doit pas empêcher les autres.
local function restore(current: Active)
	pcall(RunService.UnbindFromRenderStep, RunService, RENDER_NAME)
	for _, connection in current.connections do
		connection:Disconnect()
	end
	pcall(function()
		current.camera.CameraType = current.previousType
		current.camera.CFrame = current.previousCFrame
		current.camera.FieldOfView = current.previousFov
	end)
	if current.hud ~= nil then
		pcall(function()
			current.hud.Enabled = current.hudWasEnabled
		end)
	end
	pcall(function()
		localPlayer:SetAttribute("CinematicPlaying", nil)
		localPlayer:SetAttribute("CinematicDucking", nil)
	end)
	pcall(function()
		current.gui:Destroy()
	end)
end

local startRequest

-- Termine la lecture `request` (idempotent) puis lance la suivante de la file.
local function complete(request: Request)
	local current = active
	if current == nil or current.done or current.request ~= request then
		return
	end
	current.done = true
	active = nil
	restore(current)

	local nextStarted
	state, nextStarted = CinematicPlan.finish(state, request.id, os.clock())
	if type(request.onDone) == "function" then
		local ok, message = pcall(request.onDone)
		if not ok then
			warn(`[RobloxForge] cinématique {request.id} : rappel de fin : {message}`)
		end
	end
	if nextStarted ~= nil then
		startRequest(nextStarted)
	end
end

local function addInterface(gui: ScreenGui, variant: any, current: Active)
	local black = Color3.new(0, 0, 0)
	-- Bandes de cinéma, opaques une fois le fondu d'entrée terminé.
	for _, top in { true, false } do
		local bar = Instance.new("Frame")
		bar.Name = if top then "BandeHaute" else "BandeBasse"
		bar.BackgroundColor3 = black
		bar.BorderSizePixel = 0
		bar.Size = UDim2.fromScale(1, 0.1)
		bar.AnchorPoint = Vector2.new(0, if top then 0 else 1)
		bar.Position = UDim2.fromScale(0, if top then 0 else 1)
		bar.ZIndex = 3
		bar.Parent = gui
	end

	for _, text in variant.texts do
		local label = Theme.title(gui, text.text)
		label.Name = "Titre"
		label.TextSize = 40
		label.TextColor3 = Theme.colors.cream
		label.TextTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.42)
		label.Size = UDim2.fromOffset(720, 70)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.ZIndex = 4
		table.insert(current.labels, { at = text.at, hold = text.hold, instance = label })
	end

	-- Bouton « Passer » : toujours présent quand la cinématique est passable.
	if variant.skippable == true then
		local skip = Theme.button(gui, Strings.get("interfaces_passer"), nil, SKIP_SIZE)
		skip.Name = "Passer"
		skip.AnchorPoint = Vector2.new(1, 1)
		skip.Position = UDim2.new(1, -16, 1, -16)
		skip.ZIndex = 6
		skip.Activated:Connect(function()
			complete(current.request)
		end)
	end
end

-- Chaque image : position de la caméra, fondus des bandes et des titres, fin par durée ou par délai.
local function step(_dt: number)
	local current = active
	if current == nil or current.done then
		return
	end
	local now = os.clock()
	local elapsed = now - current.started
	if elapsed >= current.duration or now >= current.deadline then
		complete(current.request)
		return
	end
	local frame = CameraPath.sample(current.path, elapsed)
	current.camera.CFrame = toCFrame(frame)
	current.camera.FieldOfView = frame.fov

	local bars = math.clamp(elapsed / FADE_SECONDS, 0, 1)
	for _, item in current.gui:GetChildren() do
		if item:IsA("Frame") then
			item.BackgroundTransparency = 1 - bars
		end
	end
	for _, label in current.labels do
		label.instance.TextTransparency = 1 - labelAlpha(label, elapsed)
	end
end

-- Mise en place de la lecture dans l'enregistrement `current` (déjà créé, avec son ScreenGui).
-- Tout effet de bord passe par ici : en cas d'erreur, l'appelant appelle `restore`.
local function attach(current: Active, variant: any)
	local request = current.request
	local camera = current.camera
	camera.CameraType = Enum.CameraType.Scriptable
	local first = CameraPath.sample(current.path, 0)
	camera.CFrame = toCFrame(first)
	camera.FieldOfView = first.fov

	if current.hud ~= nil then
		current.hud.Enabled = false
	end
	localPlayer:SetAttribute("CinematicPlaying", true)
	localPlayer:SetAttribute("CinematicDucking", variant.ducking == true)

	-- Sortie anticipée : passer, mourir, quitter le personnage.
	table.insert(
		current.connections,
		UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
			if processed or input.UserInputType ~= Enum.UserInputType.Keyboard then
				return
			end
			if table.find(SKIP_KEYS, input.KeyCode) ~= nil and variant.skippable == true then
				complete(request)
			end
		end)
	)
	table.insert(
		current.connections,
		localPlayer.CharacterRemoving:Connect(function()
			complete(request)
		end)
	)
	local character = localPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid ~= nil then
		table.insert(
			current.connections,
			humanoid.Died:Connect(function()
				complete(request)
			end)
		)
	end

	RunService:BindToRenderStep(RENDER_NAME, CAMERA_PRIORITY, step)
end

-- Libère la requête sans l'avoir jouée (erreur de mise en place) : rappel de fin, puis suivante.
local function abandon(request: Request)
	local nextStarted
	state, nextStarted = CinematicPlan.finish(state, request.id, os.clock())
	if type(request.onDone) == "function" then
		pcall(request.onDone)
	end
	if nextStarted ~= nil then
		startRequest(nextStarted)
	end
end

function startRequest(request: Request)
	local variant = CinematicPlan.variantFor(request.id, seen, request.reduced == true)
	if variant == nil then
		abandon(request)
		return
	end
	seen = CinematicPlan.markSeen(seen, request.id)

	local camera = Workspace.CurrentCamera
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if camera == nil or playerGui == nil then
		abandon(request)
		return
	end

	local anchor = request.anchor
	local origin = if typeof(anchor) == "Vector3"
		then { x = anchor.X, y = anchor.Y, z = anchor.Z }
		else { x = 0, y = 0, z = 0 }
	local yaw = if type(request.yaw) == "number" then request.yaw else 0
	local now = os.clock()

	local gui = Instance.new("ScreenGui")
	gui.Name = "CinematicPlayer"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 110
	gui.Parent = playerGui

	local hud = playerGui:FindFirstChild("Hud")
	local hasHud = hud ~= nil and hud:IsA("ScreenGui")
	local current: Active = {
		request = request,
		duration = variant.duration,
		deadline = request.deadline or now,
		started = now,
		path = CameraPath.relativeTo(variant.path, origin, yaw),
		labels = {},
		gui = gui,
		camera = camera,
		previousType = camera.CameraType,
		previousCFrame = camera.CFrame,
		previousFov = camera.FieldOfView,
		hud = if hasHud then hud :: ScreenGui else nil,
		hudWasEnabled = if hasHud then (hud :: ScreenGui).Enabled else false,
		connections = {},
		done = false,
	}
	addInterface(gui, variant, current)
	active = current

	local ok, message = pcall(function()
		attach(current, variant)
	end)
	if not ok then
		warn(`[RobloxForge] cinématique {request.id} : {message}`)
		active = nil
		restore(current)
		abandon(request)
		return
	end

	-- Minuteur de sécurité : arrête la lecture même si aucun événement n'arrive.
	task.delay(math.max(current.deadline - now, 0), function()
		complete(request)
	end)
end

-- Demande la lecture de `id` autour de `anchorPosition` (Vector3) orienté par `anchorYaw` (degrés).
-- Retourne "playing" (lancée), "queued" (mise en file derrière une lecture en cours) ou "refused"
-- (règles de CinematicPlan, ou cinématique d'introduction en cours). `onDone` est appelé à la fin.
function CinematicPlayer.play(
	id: string,
	anchorPosition: Vector3,
	anchorYaw: number,
	onDone: (() -> ())?,
	context: CinematicPlan.Context?
): string
	if not CinematicPlan.shouldPlay(id, seen, context) or introRunning() then
		return "refused"
	end
	local request = {
		id = id,
		anchor = anchorPosition,
		yaw = anchorYaw,
		onDone = onDone,
		reduced = isReducedMotion(),
	}
	local nextState, started = CinematicPlan.queue(state, { request }, os.clock())
	state = nextState
	if started == nil then
		return "queued"
	end
	startRequest(started)
	return "playing"
end

-- Passe la lecture en cours (bouton ou action de l'interface).
function CinematicPlayer.skip()
	if active ~= nil then
		complete(active.request)
	end
end

function CinematicPlayer.isPlaying(): boolean
	return active ~= nil
end

-- Identifiants déjà présentés, sous forme compacte, à enregistrer dans le profil du joueur.
function CinematicPlayer.getSeen(): string
	return CinematicPlan.serialize(seen)
end

-- Recharge les identifiants déjà présentés depuis le profil (valeur de getSeen).
function CinematicPlayer.setSeen(text: string)
	seen = CinematicPlan.deserialize(text)
end

return CinematicPlayer
