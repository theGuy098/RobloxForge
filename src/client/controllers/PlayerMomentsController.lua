--!strict
-- Moments forts du joueur : montée de niveau, soin, téléportation, quête terminée, butin rare, et
-- coup critique (appelé par HitFeelController). Chaque moment est une courte suite de particules
-- autour du personnage (plan de logic/PlayerMoments), sous 1,5 s, sobre, et réduite sous « réduire
-- les mouvements ». Les particules passent par FxParticles : plafond de VfxPool et textures de
-- data/VfxTextures.lua (moteur tant que les identifiants sont vides).
-- Détections : niveau (State), vie (Humanoid), saut de position (Heartbeat), quête (QuestState,
-- message du serveur), butin (LootReceived). stop() coupe toutes les connexions et efface les textes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.PlayerMomentsData)
local PlayerMoments = require(Shared.logic.PlayerMoments)
local Strings = require(Shared.data.Strings)
local FxParticles = require(script.Parent.combat.FxParticles)
local QuestController = require(script.Parent.QuestController)
local RemoteClient = require(script.Parent.RemoteClient)
local State = require(script.Parent.State)
local VfxPool = require(script.Parent.VfxPool)

local PlayerMomentsController = {}

-- Hauteur entre le centre du personnage (HumanoidRootPart) et ses pieds, en studs.
local FEET_OFFSET = 3
-- Taille du texte flottant : largeur et hauteur en pixels.
local TEXT_WIDTH = 220
local TEXT_HEIGHT = 36
local TEXT_FADE_IN = 0.15 -- s
local TEXT_FADE_OUT = 0.4 -- s

local running = false
local stateHooked = false -- State.onChange n'a pas de désabonnement : on ne s'y accroche qu'une fois
local connections: { RBXScriptConnection } = {}
local unsubscribers: { () -> () } = {}
local liveTexts: { [Instance]: boolean } = {}
local last: { [string]: number } = {}
local lastLevel: number? = nil
local lastQuestMessage: string? = nil
local characterConnections: { RBXScriptConnection } = {}

local function rgb(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

local function rootOf(): BasePart?
	local player = Players.LocalPlayer
	local character = if player then player.Character else nil
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	return if root and root:IsA("BasePart") then root else nil
end

-- Texte flottant : monte un peu et s'efface. Détruit avec le moment, ou par stop().
local function floatText(root: BasePart, text: string, color: Color3, duration: number)
	local player = Players.LocalPlayer
	local playerGui = if player then player:FindFirstChildOfClass("PlayerGui") else nil
	if playerGui == nil then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "MomentText"
	gui.Adornee = root
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(TEXT_WIDTH, TEXT_HEIGHT)
	gui.StudsOffset = Vector3.new(0, Data.TEXT_HEIGHT, 0)
	gui.ResetOnSpawn = false
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.TextTransparency = 1
	label.Parent = gui
	gui.Parent = playerGui
	liveTexts[gui] = true
	local calm = VfxPool.reducedMotion()
	TweenService:Create(label, TweenInfo.new(TEXT_FADE_IN), { TextTransparency = 0 }):Play()
	if not calm then
		TweenService:Create(
			gui,
			TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ StudsOffset = Vector3.new(0, Data.TEXT_HEIGHT + Data.TEXT_RISE, 0) }
		):Play()
	end
	task.delay(math.max(0, duration - TEXT_FADE_OUT), function()
		if gui.Parent ~= nil then
			TweenService:Create(
				label,
				TweenInfo.new(TEXT_FADE_OUT),
				{ TextTransparency = 1, TextStrokeTransparency = 1 }
			):Play()
		end
	end)
	task.delay(duration, function()
		liveTexts[gui] = nil
		gui:Destroy()
	end)
end

local function textOf(key: string?, level: number?): string?
	local name = PlayerMoments.textKey(key)
	if name == nil then
		return nil
	end
	if name == "hud_level" then
		return if level then Strings.get(name, level) else nil
	end
	return Strings.get(name)
end

-- Pose un moment à `position` (centre du personnage, ou le point du coup pour un critique).
local function play(
	kind: string,
	position: Vector3,
	extra: { rarity: string?, level: number? }?,
	forced: boolean?
)
	if (not running and forced ~= true) or not PlayerMoments.ready(last, kind, os.clock()) then
		return
	end
	local settings: { rarity: string?, level: number? } = extra or {}
	local plan = PlayerMoments.plan(kind, VfxPool.reducedMotion(), settings.rarity)
	if plan == nil then
		return
	end
	last[kind] = os.clock()
	local main, accent = rgb(plan.color), rgb(plan.accent)
	local feet = position - Vector3.new(0, FEET_OFFSET, 0)
	local base = if kind == "critical" then position else feet
	for _, step in plan.steps do
		local origin = base + Vector3.new(0, step.height, 0)
		local box = if step.box then Vector3.new(step.box[1], step.box[2], step.box[3]) else nil
		local emission: FxParticles.Options = {
			position = origin,
			color = if step.accent then accent else main,
			color2 = if step.accent then main else accent,
			size = step.size,
			life = step.life,
			opacity = step.opacity,
			direction = if step.rise then Vector3.yAxis else nil,
			speed = step.rise,
			spread = if step.rise then 8 else nil,
			gravity = if step.rise then -step.rise * 0.4 else nil,
			box = box,
			own = true,
		}
		task.delay(step.delay, function()
			if not running and forced ~= true then
				return
			end
			if step.stream ~= nil then
				FxParticles.stream(step.kind :: any, step.count, step.stream, emission, nil)
			else
				FxParticles.burst(step.kind :: any, step.count, emission)
			end
		end)
	end
	local root = rootOf()
	local label = textOf(plan.text, settings.level)
	if label ~= nil and root ~= nil then
		floatText(root, label, accent, plan.duration)
	end
end

-- Coup critique du joueur : à appeler depuis HitFeelController.onHit quand `own` et `critical`.
function PlayerMomentsController.critical(position: Vector3)
	play("critical", position, nil)
end

-- Joue un moment sans attendre la détection (essais en Studio, commandes de test). Ne dépend ni
-- de start() ni du joueur local : le texte flottant n'apparaît que s'il y a un personnage local.
function PlayerMomentsController.preview(
	kind: string,
	position: Vector3,
	extra: { rarity: string?, level: number? }?
)
	play(kind, position, extra, true)
end

local function onState()
	local player = State.player
	local level = if type(player) == "table" and type(player.level) == "number"
		then player.level
		else nil
	if PlayerMoments.levelGained(lastLevel, level) then
		local root = rootOf()
		if root ~= nil then
			play("levelUp", root.Position, { level = level })
		end
	end
	if level ~= nil then
		lastLevel = level
	end
end

local function watchCharacter(character: Model)
	for _, connection in characterConnections do
		connection:Disconnect()
	end
	table.clear(characterConnections)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if humanoid == nil or not humanoid:IsA("Humanoid") then
		return
	end
	local health = humanoid.Health
	table.insert(
		characterConnections,
		humanoid.HealthChanged:Connect(function(current: number)
			local before = health
			health = current
			if PlayerMoments.healed(before, current, humanoid.MaxHealth) then
				local root = rootOf()
				if root ~= nil then
					play("heal", root.Position, nil)
				end
			end
		end)
	)
end

function PlayerMomentsController.start()
	if running then
		return
	end
	running = true
	local player = Players.LocalPlayer

	-- Niveau : l'état reçu du serveur.
	if not stateHooked then
		stateHooked = true
		State.onChange(function()
			if running then
				onState()
			end
		end)
	end
	onState()

	-- Soin : la vie du personnage courant.
	table.insert(
		connections,
		player.CharacterAdded:Connect(function(character: Model)
			task.spawn(watchCharacter, character)
		end)
	)
	if player.Character then
		task.spawn(watchCharacter, player.Character)
	end

	-- Téléportation : un saut de position en une seule image.
	local previous: Vector3? = nil
	local currentCharacter: Model? = nil
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function()
			local root = rootOf()
			if root == nil then
				previous = nil
				return
			end
			-- Nouveau personnage (réapparition) : on repart de sa position, sans saut.
			if root.Parent ~= currentCharacter then
				currentCharacter = root.Parent :: Model?
				previous = root.Position
				return
			end
			local before = previous
			previous = root.Position
			if before ~= nil and PlayerMoments.teleported((root.Position - before).Magnitude) then
				-- Arrivée : l'éclat et l'anneau se posent à la nouvelle position.
				play("teleport", root.Position, nil)
			end
		end)
	)

	-- Quête terminée : le message « Quête terminée : … » du serveur, une seule fois par message.
	local unsubscribe = QuestController.onChanged(function(view: any)
		local message = if type(view) == "table"
			then PlayerMoments.findQuestDone(view.messages)
			else nil
		if message ~= nil and message ~= lastQuestMessage then
			lastQuestMessage = message
			local root = rootOf()
			if root ~= nil then
				play("questDone", root.Position, nil)
			end
		elseif message == nil then
			lastQuestMessage = nil
		end
	end)
	table.insert(unsubscribers, unsubscribe)

	-- Butin rare : un coffre ou un boss a livré une pièce épique ou légendaire.
	task.spawn(function()
		local ok, connection = pcall(function(): any
			return RemoteClient.listen("LootReceived", function(payload: any)
				local rarity = PlayerMoments.rarestLoot(payload)
				local root = rootOf()
				if rarity ~= nil and root ~= nil then
					play("rareLoot", root.Position, { rarity = rarity })
				end
			end)
		end)
		if ok and connection ~= nil and running then
			table.insert(connections, connection)
		elseif ok and connection ~= nil then
			(connection :: any):Disconnect()
		end
	end)
end

-- Coupe toutes les écoutes et efface les textes flottants.
function PlayerMomentsController.stop()
	running = false
	for _, connection in connections do
		pcall(function()
			(connection :: any):Disconnect()
		end)
	end
	table.clear(connections)
	for _, unsubscribe in unsubscribers do
		pcall(unsubscribe)
	end
	table.clear(unsubscribers)
	for _, connection in characterConnections do
		connection:Disconnect()
	end
	table.clear(characterConnections)
	for gui in liveTexts do
		gui:Destroy()
	end
	table.clear(liveTexts)
	table.clear(last)
	lastLevel = nil
	lastQuestMessage = nil
end

-- Nombre d'écoutes ouvertes (tests et diagnostic).
function PlayerMomentsController.status(): { connections: number, texts: number }
	local texts = 0
	for _ in liveTexts do
		texts += 1
	end
	return {
		connections = #connections + #unsubscribers + #characterConnections,
		texts = texts,
	}
end

return PlayerMomentsController
