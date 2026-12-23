--!strict
-- Corps du personnage pendant les gestes d'ouverture (plan §20.4) : pose du haut du corps (AnimPlayer), objet
-- tenu (GestureProps) et marque qui s'allume dans la paume. Fournit le `presenter` d'OpeningFlow.
-- La pose est tenue tant que l'écran reste ouvert ; un combat ou une blessure la coupe net.
--
-- Les autres joueurs voient le geste : le client annonce sa pose (remote « UiPose »), le serveur la valide et
-- la pose en attribut « UiPose » sur le personnage ; chaque client l'anime chez lui. Sans ce remote, le geste
-- reste local, rien d'autre ne change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GesturePlan = require(Shared.logic.GesturePlan)
local UiPoses = require(Shared.logic.UiPoses)
local GestureProps = require(script.Parent.GestureProps)
local HudPresenceController = require(script.Parent.HudPresenceController)
local AnimPlayer = require(script.Parent.combat.AnimPlayer)
local OpeningFlow = require(script.Parent.Parent.ui.OpeningFlow)
local MarkGlow = require(script.Parent.Parent.ui.MarkGlow)

local UiGestureController = {}

local TAG = "ui" -- étiquette d'AnimPlayer : un geste ne coupe jamais une action de combat
local FADE_IN, FADE_OUT = 0.1, 0.18 -- s
local OPEN_FROM, OPEN_TO = 0.18, 0.62 -- s : moments où l'objet commence et finit de s'ouvrir
local VIEW_DISTANCE = 70 -- studs : au-delà, le geste d'un autre joueur ne se voit pas
-- Objets montrés chez les autres joueurs selon la pose.
local PROP_OF: { [string]: string } = { unroll = "scroll", openBag = "bag", openBook = "notebook" }

type Actor = {
	character: Model,
	pose: string,
	prop: GestureProps.Prop?,
	glow: MarkGlow.Glow?,
	step: RBXScriptConnection?,
}
local actors: { [Model]: Actor } = {}
local started = false

local function limb(character: Model, name: string): BasePart?
	local found = character:FindFirstChild(name)
	return if found ~= nil and found:IsA("BasePart") then found else nil
end

local function stop(character: Model)
	local actor = actors[character]
	if actor == nil then
		return
	end
	actors[character] = nil
	if actor.step ~= nil then
		actor.step:Disconnect()
	end
	if actor.prop ~= nil then
		actor.prop.destroy()
	end
	if actor.glow ~= nil then
		actor.glow.destroy()
	end
	AnimPlayer.stop(character, FADE_OUT, TAG)
end

local function begin(character: Model, poseName: string, propName: string?)
	stop(character)
	local pose = UiPoses.get(poseName)
	local _, _, tag = AnimPlayer.current(character)
	if pose == nil or (tag ~= nil and tag ~= TAG) then
		return
	end
	if not AnimPlayer.play(character, pose, { tag = TAG, hold = true, fade = FADE_IN }) then
		return
	end
	local actor: Actor = { character = character, pose = poseName }
	actors[character] = actor
	local left, right = limb(character, "LeftHand"), limb(character, "RightHand")
	local body = limb(character, "UpperTorso")
	if left == nil or right == nil or body == nil then
		return
	end
	if poseName == "raiseHand" or poseName == "lookPalm" then
		actor.glow = MarkGlow.attach(right)
	end
	if propName == nil then
		return
	end
	local prop = GestureProps.create(propName, character)
	actor.prop = prop
	if prop == nil then
		return
	end
	local from = os.clock()
	local function place()
		local a = math.clamp((os.clock() - from - OPEN_FROM) / (OPEN_TO - OPEN_FROM), 0, 1)
		prop.update(left.CFrame, right.CFrame, body.CFrame, a * a * (3 - 2 * a))
	end
	place()
	-- Après la simulation : les mains sont à leur place définitive pour cette image.
	actor.step = RunService.PreRender:Connect(function()
		if character.Parent == nil or left.Parent == nil or right.Parent == nil then
			stop(character)
			return
		end
		place()
	end)
end

-- Position à l'écran, dans le repère d'un ScreenGui ordinaire (sous la barre de Roblox).
local function onScreen(world: Vector3): Vector2?
	local camera = workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local point, visible = camera:WorldToScreenPoint(world)
	return if visible then Vector2.new(point.X, point.Y) else nil
end

local function origin(): Vector2?
	local character = Players.LocalPlayer.Character
	if character == nil then
		return nil
	end
	local actor = actors[character]
	if actor ~= nil and actor.prop ~= nil then
		return onScreen(actor.prop.center())
	end
	local hand = limb(character, "RightHand")
	return if hand ~= nil then onScreen(hand.Position) else nil
end

local function announce(pose: string)
	-- Dans son propre fil : un remote absent peut attendre.
	task.spawn(function()
		local remotes = ReplicatedStorage:FindFirstChild("Remotes")
		local remote = if remotes ~= nil then remotes:FindFirstChild("UiPose") else nil
		if remote ~= nil and remote:IsA("RemoteEvent") then
			remote:FireServer(pose)
		end
	end)
end

local function watchOther(player: Player)
	local function hook(character: Model)
		character:GetAttributeChangedSignal("UiPose"):Connect(function()
			local pose = character:GetAttribute("UiPose")
			local own = Players.LocalPlayer.Character
			local root, mine = character.PrimaryPart, if own ~= nil then own.PrimaryPart else nil
			local near = root ~= nil
				and mine ~= nil
				and (root.Position - mine.Position).Magnitude < VIEW_DISTANCE
			if GesturePlan.isPose(pose) and near then
				begin(character, pose :: string, PROP_OF[pose :: string])
			else
				stop(character)
			end
		end)
	end
	player.CharacterAdded:Connect(hook)
	if player.Character ~= nil then
		hook(player.Character)
	end
end

function UiGestureController.start()
	if started then
		return
	end
	started = true
	local localPlayer = Players.LocalPlayer
	OpeningFlow.presenter = {
		inCombat = HudPresenceController.inCombat,
		begin = function(gesture: GesturePlan.Gesture)
			local character = localPlayer.Character
			if character ~= nil then
				begin(character, gesture.pose, gesture.prop)
				announce(gesture.pose)
			end
		end,
		origin = origin,
		finish = function()
			local character = localPlayer.Character
			if character ~= nil and actors[character] ~= nil then
				stop(character)
				announce("")
			end
		end,
	}
	-- Attaqué : l'objet disparaît d'un coup, la page reste à la main du joueur.
	local function guard(character: Model)
		character:GetAttributeChangedSignal("Sheathed"):Connect(function()
			if character:GetAttribute("Sheathed") == false then
				stop(character)
			end
		end)
		local humanoid = character:WaitForChild("Humanoid", 5)
		if humanoid ~= nil and humanoid:IsA("Humanoid") then
			local last = humanoid.Health
			humanoid.HealthChanged:Connect(function(health: number)
				if health < last then
					stop(character)
				end
				last = health
			end)
		end
	end
	localPlayer.CharacterAdded:Connect(guard)
	if localPlayer.Character ~= nil then
		task.spawn(guard, localPlayer.Character)
	end
	Players.PlayerAdded:Connect(watchOther)
	for _, player in Players:GetPlayers() do
		if player ~= localPlayer then
			watchOther(player)
		end
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		if player.Character ~= nil then
			stop(player.Character)
		end
	end)
end

-- Essais en Studio : joue un geste sur un personnage quelconque, sans joueur.
UiGestureController.begin = begin
UiGestureController.stop = stop

return UiGestureController
