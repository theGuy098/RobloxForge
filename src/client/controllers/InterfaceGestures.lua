--!strict
-- Portier des interfaces : le personnage fait le geste, puis la page prend la place de l'objet tenu (§20.4).
-- Règles pures dans logic/GestureTimeline, poses et objets dans data/GestureData. Ce module ne bloque jamais : au moindre
-- souci (personnage absent, assis, à la nage), la page s'ouvre sans geste.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GestureData = require(Shared.data.GestureData)
local GestureTimeline = require(Shared.logic.GestureTimeline)
local AnimDef = require(Shared.logic.combat.AnimDef)
local Ik = require(Shared.logic.combat.Ik)
local ui = script.Parent.Parent.ui
local CombatPulse = require(ui.CombatPulse)
local HeldObjects = require(ui.HeldObjects)
local PageManager = require(ui.PageManager)
local AnimPlayer = require(script.Parent.combat.AnimPlayer)

local InterfaceGestures = {}

InterfaceGestures.TAG = "interface"
local TAG = InterfaceGestures.TAG
local FADE = 0.1
-- L'appui qui ouvre la page ne doit pas aussitôt couper le geste (s).
local GRACE = 0.06
-- Sous ce mouvement demandé, le joueur ne marche pas.
local STILL = 0.1
-- Le menu se rouvre sans arrêt : son geste est déjà bref, il ne compte pas dans les ouvertures rapprochées.
local UNCOUNTED = { menu = true }

type Set = { main: GestureTimeline.Def, hold: GestureTimeline.Def }

type Active = {
	page: string,
	gesture: GestureData.Gesture,
	run: GestureTimeline.Run,
	character: Model,
	held: HeldObjects.Held?,
	proceed: ((origin: PageManager.Rect?) -> ())?,
	-- Rangement : l'objet refait le chemin à l'envers.
	awayAt: number?,
	awayFrom: number,
	awayTime: number,
	dropped: boolean, -- objet abandonné (le joueur marche)
}

local sets: { [string]: Set } = {}
local active: Active? = nil
local history: GestureTimeline.History = {}
local started = false

-- Prévient les joueurs proches. Sans attendre : si le remote n'est pas déclaré, le geste reste simplement local.
function InterfaceGestures.send(id: string)
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = folder and folder:FindFirstChild("PlayGesture")
	if remote ~= nil and remote:IsA("RemoteEvent") then
		remote:FireServer(id)
	end
end

local function setFor(gesture: GestureData.Gesture): Set
	local cached = sets[gesture.id]
	if cached ~= nil then
		return cached
	end
	local main = GestureTimeline.compile({
		id = "interface." .. gesture.id,
		duration = gesture.duration,
		keys = gesture.keys,
	})
	local created = { main = main, hold = GestureTimeline.breathe(main) }
	sets[gesture.id] = created
	return created
end

local FREE_STATES = {
	[Enum.HumanoidStateType.Running] = true,
	[Enum.HumanoidStateType.RunningNoPhysics] = true,
	[Enum.HumanoidStateType.Landed] = true,
	[Enum.HumanoidStateType.GettingUp] = true,
}

-- Personnage debout et libre de ses mains, ou nil.
function InterfaceGestures.free(): (Model?, Humanoid?)
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character == nil or humanoid == nil or humanoid.Health <= 0 or humanoid.Sit then
		return nil, nil
	end
	if not FREE_STATES[humanoid:GetState()] or humanoid.RigType ~= Enum.HumanoidRigType.R15 then
		return nil, nil
	end
	-- Un coup ou une esquive en cours garde la main.
	local def, _, tag = AnimPlayer.current(character)
	if def ~= nil and tag ~= TAG and tag ~= "emote" and tag ~= "draw" then
		return nil, nil
	end
	return character, humanoid
end

local function reduced(): boolean
	return GuiService.ReducedMotionEnabled or not PageManager.animationsEnabled
end

-- Rectangle de l'écran qui entoure des points du monde.
local function onScreen(points: { Vector3 }): PageManager.Rect?
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return nil
	end
	local flat = {}
	for _, point in points do
		local at = camera:WorldToViewportPoint(point)
		table.insert(flat, { x = at.X, y = at.Y, z = at.Z })
	end
	return GestureTimeline.bounds(flat, camera.ViewportSize.X, camera.ViewportSize.Y)
end

-- Là où la main gauche sera à la fin du geste : le menu s'ouvre à cet endroit sans attendre qu'elle arrive.
local function restingHand(character: Model, main: GestureTimeline.Def): PageManager.Rect?
	local root = character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return nil
	end
	local bones = Ik.solve(AnimDef.sample(main, main.duration) :: any)
	local at =
		root.CFrame:PointToWorldSpace((bones.LeftHand.pos * HeldObjects.scale(character)) :: any)
	return onScreen({ at })
end

local function release(entry: Active)
	if entry.held ~= nil then
		HeldObjects.destroy(entry.held)
		entry.held = nil
	end
	if active == entry then
		active = nil
	end
end

local function objectTime(entry: Active, now: number): number
	return GestureTimeline.animTime(entry.run, now, entry.gesture.duration)
end

-- Affiche la page à la place de l'objet.
local function reveal(entry: Active)
	local proceed = entry.proceed
	if proceed == nil then
		return
	end
	entry.proceed = nil
	local origin: PageManager.Rect? = nil
	if entry.page == "menu" then
		origin = restingHand(entry.character, setFor(entry.gesture).main)
	elseif entry.held ~= nil and not entry.dropped then
		origin = onScreen(
			HeldObjects.update(entry.held, entry.character, objectTime(entry, os.clock()), 0)
		)
	end
	proceed(origin)
end

-- Range l'objet : le même geste, à l'envers. `hurried` : d'un coup.
local function putAway(entry: Active, hurried: boolean)
	if entry.awayAt ~= nil then
		return
	end
	local now = os.clock()
	entry.proceed = nil
	entry.awayAt = now
	entry.awayFrom = objectTime(entry, now)
	entry.awayTime = if hurried then GestureTimeline.PUT_AWAY_HIT else GestureTimeline.PUT_AWAY
	local _, _, tag = AnimPlayer.current(entry.character)
	if tag ~= TAG then
		return -- un coup ou une esquive a déjà repris le corps
	end
	if hurried or entry.dropped then
		AnimPlayer.stop(entry.character, GestureTimeline.PUT_AWAY_HIT, TAG)
	else
		AnimPlayer.play(
			entry.character,
			GestureTimeline.reverse(setFor(entry.gesture).main, entry.awayTime, entry.awayFrom),
			{ fade = 0.05, tag = TAG }
		)
	end
end

local function open(page: string, proceed: (origin: PageManager.Rect?) -> ())
	local current = active
	if current ~= nil then
		if current.page == page and current.proceed ~= nil then
			-- Même touche deux fois : le joueur est pressé.
			GestureTimeline.interrupt(current.run, "input")
			reveal(current)
			return
		end
		-- La main passe d'un objet à l'autre : l'ancien disparaît, le corps enchaîne.
		release(current)
	end
	local gesture = GestureData.forPage(page)
	if gesture == nil then
		proceed(nil)
		return
	end
	local now = os.clock()
	local character, humanoid = InterfaceGestures.free()
	local combat = CombatPulse.active()
	local version: GestureTimeline.Version = GestureTimeline.choose(true, {
		now = now,
		inCombat = combat,
		reduced = reduced(),
		moving = humanoid ~= nil and humanoid.MoveDirection.Magnitude > STILL,
		free = character ~= nil,
	}, if UNCOUNTED[page] then {} else history)
	if not UNCOUNTED[page] then
		history = GestureTimeline.record(history, now)
	end
	if version == "none" or character == nil then
		proceed(nil)
		return
	end
	local run = GestureTimeline.begin(gesture, version, now, combat)
	local set = setFor(gesture)
	local played = AnimPlayer.play(character, set.main, {
		speed = run.speed,
		fade = if version == "long" then FADE else 0.05,
		hold = true,
		tag = TAG,
	})
	if not played then
		proceed(nil)
		return
	end
	local object = if gesture.object then GestureData.objects[gesture.object] else nil
	local entry: Active = {
		page = page,
		gesture = gesture,
		run = run,
		character = character,
		held = if object then HeldObjects.create(object, gesture.id) else nil,
		proceed = proceed,
		awayAt = nil,
		awayFrom = 0,
		awayTime = 0,
		dropped = false,
	}
	active = entry
	InterfaceGestures.send(gesture.id)
end

local function closed(page: string)
	local entry = active
	if entry ~= nil and entry.page == page then
		putAway(entry, false)
		InterfaceGestures.send("stop")
	end
end

-- Coup reçu ou mort : tout est rangé, la page se ferme.
local function interrupted(reason: string)
	local entry = active
	if entry == nil or entry.awayAt ~= nil then
		return
	end
	if reason == "hit" and not entry.gesture.closeOnHit then
		return
	end
	local outcome = GestureTimeline.interrupt(entry.run, reason)
	if outcome == "ignore" then
		return
	end
	putAway(entry, true)
	InterfaceGestures.send("stop")
	-- Toujours, même si la page n'était pas encore là : le menu a déjà réservé l'écran.
	PageManager.dismiss()
end

local function step()
	local entry = active
	if entry == nil then
		return
	end
	local now = os.clock()
	if entry.character.Parent == nil then
		release(entry)
		return
	end
	local awayAt = entry.awayAt
	if awayAt ~= nil then
		local a = (now - awayAt) / entry.awayTime
		if a >= 1 or entry.dropped then
			release(entry)
		elseif entry.held ~= nil then
			local fade = math.clamp((a - 0.6) / 0.4, 0, 1)
			HeldObjects.update(entry.held, entry.character, entry.awayFrom * (1 - a), fade)
		end
		return
	end

	-- Marche : la page s'ouvre tout de suite, l'objet s'efface et les bras reviennent.
	local humanoid = entry.character:FindFirstChildOfClass("Humanoid")
	if
		not entry.dropped
		and entry.page ~= "menu"
		and humanoid ~= nil
		and humanoid.MoveDirection.Magnitude > STILL
		and entry.run.version == "long"
	then
		if GestureTimeline.interrupt(entry.run, "move") == "reveal" then
			reveal(entry)
		end
		entry.dropped = true
		InterfaceGestures.send("stop")
		AnimPlayer.stop(entry.character, 0.18, TAG)
	end

	local show, done = GestureTimeline.step(entry.run, now)
	if entry.held ~= nil then
		if entry.dropped then
			HeldObjects.destroy(entry.held)
			entry.held = nil
		else
			HeldObjects.update(entry.held, entry.character, objectTime(entry, now), 0)
		end
	end
	if show then
		reveal(entry)
	end
	if done and not entry.dropped then
		local _, _, tag = AnimPlayer.current(entry.character)
		if tag == TAG then
			AnimPlayer.play(entry.character, setFor(entry.gesture).hold, { fade = 0.05, tag = TAG })
		end
	end
end

-- Pose complète d'un geste d'ouverture, pour l'afficher chez les autres joueurs (EmoteController).
function InterfaceGestures.defs(id: string): (GestureTimeline.Def?, GestureTimeline.Def?)
	local gesture = GestureData.gestures[id]
	if gesture == nil then
		return nil, nil
	end
	local set = setFor(gesture)
	return set.main, set.hold
end

function InterfaceGestures.start()
	if started then
		return
	end
	started = true
	CombatPulse.start()
	PageManager.setGate({ open = open, closed = closed })
	CombatPulse.onHit(function()
		interrupted("hit")
	end)
	CombatPulse.onDeath(function()
		interrupted("death")
	end)
	-- L'interface répond dès la première touche : n'importe quel appui pendant le geste ouvre la page.
	UserInputService.InputBegan:Connect(function(input: InputObject)
		local entry = active
		if
			entry == nil
			or entry.proceed == nil
			or entry.awayAt ~= nil
			or input.UserInputType == Enum.UserInputType.Focus
			or os.clock() - entry.run.startedAt < GRACE
		then
			return
		end
		if GestureTimeline.interrupt(entry.run, "input") == "reveal" then
			reveal(entry)
		end
	end)
	-- Après la physique : les mains sont à leur place de cette image.
	RunService.PreRender:Connect(step)
end

return InterfaceGestures
