--!strict
-- Combat côté client : entrées (Input Action System), réponse immédiate (animation, effets,
-- élan, hitstop) puis intention envoyée au serveur, seul juge des dégâts. Joue aussi les
-- actions des autres joueurs et les impacts confirmés.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.data.combat.Balance)
local Categories = require(Shared.data.combat.Categories)
local ComboMachine = require(Shared.logic.combat.ComboMachine)
local Hitbox = require(Shared.logic.combat.Hitbox)
local Moveset = require(Shared.logic.combat.Moveset)
local Profiles = require(Shared.logic.combat.Profiles)
local ServerConfig = require(Shared.data.ServerConfig)
local AnimPlayer = require(script.Parent.AnimPlayer)
local CombatFx = require(script.Parent.CombatFx)
local Performer = require(script.Parent.Performer)
local MovementController = require(script.Parent.Parent.MovementController)
local RemoteClient = require(script.Parent.Parent.RemoteClient)
local SfxController = require(script.Parent.Parent.SfxController)
local FxDirector = require(script.Parent.FxDirector)
local VfxPlayer = require(script.Parent.Parent.VfxPlayer)
local DialoguePanel = require(script.Parent.Parent.Parent.ui.DialoguePanel)
local PageManager = require(script.Parent.Parent.Parent.ui.PageManager)

local CombatController = {}

local localPlayer = Players.LocalPlayer

-- Touches : clavier, manette. Q est la touche « A » d'un clavier AZERTY.
CombatController.bindings = {
	attack = { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 },
	skill1 = { Enum.KeyCode.R, Enum.KeyCode.ButtonX },
	skill2 = { Enum.KeyCode.F, Enum.KeyCode.ButtonY },
	ultimate = { Enum.KeyCode.G, Enum.KeyCode.ButtonR1 },
	guard = { Enum.KeyCode.V, Enum.KeyCode.MouseMiddleButton, Enum.KeyCode.ButtonL2 },
	dodge = { Enum.KeyCode.Q, Enum.KeyCode.ButtonB },
} :: { [string]: { Enum.KeyCode } }
CombatController.actions = {} :: { [string]: InputAction }

export type Cooldown = { readyAt: number, duration: number }
local cooldowns: { [string]: Cooldown } = {}

local machine = ComboMachine.new()
local holding = false
local buffered = 0 -- appui mémorisé pour la fenêtre d'annulation
local busyUntil = 0
local guarding = false
local faceDirection: Vector3? = nil
local faceUntil = 0
local restoreAt = 0
local predictedAt = 0
local hitCount, lastHitAt = 0, 0
local listeners: { (name: string, value: any) -> () } = {}

local function emit(name: string, value: any)
	for _, listener in listeners do
		task.spawn(listener, name, value)
	end
end

-- Pour l'interface : "cooldown", "combo" (nombre de coups portés), "refused", et avec le drapeau
-- `retoursCombat` "hit" (chaque coup porté par le joueur, tel que le serveur le confirme).
function CombatController.onChange(listener: (name: string, value: any) -> ())
	table.insert(listeners, listener)
end

function CombatController.cooldown(slot: string): (number, number)
	local entry = cooldowns[slot]
	if not entry then
		return 0, 0
	end
	return math.max(0, entry.readyAt - os.clock()), entry.duration
end

local function setCooldown(slot: string, duration: number)
	cooldowns[slot] = { readyAt = os.clock() + duration, duration = duration }
	emit("cooldown", slot)
end

local function living(): (Model?, Humanoid?, BasePart?)
	local character = localPlayer.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if
		not humanoid
		or not root
		or not root:IsA("BasePart")
		or humanoid.Health <= 0
		or humanoid.Sit
	then
		return nil, nil, nil
	end
	return character, humanoid, root
end

local function equipped(character: Model): (string?, string?)
	local category = character:GetAttribute("WeaponCategory")
	local weaponId = character:GetAttribute("WeaponId")
	return if type(category) == "string" then category else nil,
		if type(weaponId) == "string" then weaponId else nil
end

local function interfaceOpen(): boolean
	if
		PageManager.current() ~= nil
		or DialoguePanel.isOpen()
		or UserInputService:GetFocusedTextBox() ~= nil
	then
		return true
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return true
	end
	local menu = playerGui:FindFirstChild("MainMenu")
	if menu and menu:IsA("ScreenGui") and menu.Enabled then
		return true
	end
	return playerGui:FindFirstChild("Cinematic") ~= nil
end

-- Clic sur un bouton de l'interface : ce n'est pas une attaque.
local function overButton(): boolean
	if
		UserInputService.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse
		or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter
	then
		return false
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return false
	end
	local point = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
	for _, object in playerGui:GetGuiObjectsAtPosition(point.X, point.Y) do
		if object:IsA("GuiButton") or (object.Active and object.BackgroundTransparency < 1) then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------------------------------
-- Visée

-- Monstres visibles côté client (retours immédiats seulement ; le serveur décide).
local function monsters(): { BasePart }
	local list: { BasePart } = {}
	local folder = Workspace:FindFirstChild("Greybox")
	if folder then
		for _, item in folder:GetChildren() do
			if
				item:IsA("BasePart")
				and item.Transparency < 0.5
				and item.Name ~= "IntroSlime"
				and item.Size.X >= 1.5
			then
				table.insert(list, item)
			end
		end
	end
	return list
end

-- Visée verrouillée au doigt (drapeau `verrouillage`, éteint) : nil tant qu'elle n'est pas lancée.
local Verrouillage: any = nil

local function locked(): Vector3?
	return if Verrouillage then Verrouillage.point() else nil
end

function CombatController.aimPoint(): Vector3
	local camera = Workspace.CurrentCamera
	local character, _, root = living()
	if not camera or not character or not root then
		return Vector3.zero
	end
	local held = locked()
	if held then
		return held
	end
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	if touch or pad then
		-- Cible douce : le monstre le plus proche devant la caméra.
		local look = camera.CFrame.LookVector
		local heading = Vector3.new(look.X, 0, look.Z)
		local best: BasePart? = nil
		local bestScore = 40
		for _, monster in monsters() do
			local offset = monster.Position - root.Position
			local flat = Vector3.new(offset.X, 0, offset.Z)
			local distance = flat.Magnitude
			local facing = if distance > 0.1 and heading.Magnitude > 0.1
				then flat.Unit:Dot(heading.Unit)
				else 1
			local score = distance * (2 - facing)
			if score < bestScore then
				best, bestScore = monster, score
			end
		end
		if best then
			return best.Position
		end
	end
	local point = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then UserInputService:GetMouseLocation()
		else camera.ViewportSize / 2
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored: { Instance } = { character }
	for _, name in { "VfxPool", "MonsterVisuals" } do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(ignored, folder)
		end
	end
	params.FilterDescendantsInstances = ignored
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	return if hit then hit.Position else ray.Origin + ray.Direction * 60
end

-- Une compétence qui demande plus d'une seconde d'incantation se verrouille toute seule : la cible
-- la plus proche du viseur (écran), sinon la plus proche du joueur, sinon un point devant lui.
-- Les compétences plus rapides gardent la visée manuelle.
local LOCK_ON_SECONDS = 1.0
local LOCK_ON_RANGE = 70

local function lockOn(_character: Model, root: BasePart): Vector3
	local held = locked()
	if held then
		return held
	end
	local camera = Workspace.CurrentCamera
	local center = if camera then camera.ViewportSize / 2 else Vector2.zero
	if camera and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		center = UserInputService:GetMouseLocation()
	end
	local nearestToCrosshair: BasePart? = nil
	local crosshairGap = math.huge
	local nearestToPlayer: BasePart? = nil
	local playerGap = math.huge
	for _, monster in monsters() do
		local distance = (monster.Position - root.Position).Magnitude
		if distance > LOCK_ON_RANGE then
			continue
		end
		if distance < playerGap then
			nearestToPlayer, playerGap = monster, distance
		end
		if camera then
			local screen, onScreen = camera:WorldToViewportPoint(monster.Position)
			if onScreen then
				local gap = (Vector2.new(screen.X, screen.Y) - center).Magnitude
				if gap < crosshairGap then
					nearestToCrosshair, crosshairGap = monster, gap
				end
			end
		end
	end
	local chosen = nearestToCrosshair or nearestToPlayer
	if chosen then
		return chosen.Position
	end
	return root.Position + root.CFrame.LookVector * 14
end

-- Oriente le personnage vers la visée (0,05 s) et renvoie l'angle envoyé au serveur.
local function face(root: BasePart, humanoid: Humanoid, aim: Vector3, hold: number): number
	local flat = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
	if flat.Magnitude < 4 then
		local camera = Workspace.CurrentCamera
		local look = if camera then camera.CFrame.LookVector else root.CFrame.LookVector
		flat = Vector3.new(look.X, 0, look.Z)
	end
	if flat.Magnitude < 0.01 then
		flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	local direction = flat.Unit
	faceDirection = direction
	faceUntil = os.clock() + 0.07
	restoreAt = os.clock() + hold
	humanoid.AutoRotate = false
	return math.atan2(-direction.X, -direction.Z)
end

local function send(action: string, yaw: number, aim: Vector3, way: string?)
	RemoteClient.fire("CombatIntent", action, yaw, aim.X, aim.Y, aim.Z, way or "none")
end

---------------------------------------------------------------------------------------------------
-- Élan et retours immédiats

local function push(direction: Vector3, speed: number, duration: number)
	local _, _, root = living()
	if not root or direction.Magnitude < 0.01 then
		return
	end
	local attachment = root:FindFirstChild("RootAttachment")
	if not attachment or not attachment:IsA("Attachment") then
		return
	end
	local old = root:FindFirstChild("CombatPush")
	if old then
		old:Destroy()
	end
	local velocity = Instance.new("LinearVelocity")
	velocity.Name = "CombatPush"
	velocity.Attachment0 = attachment
	velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	velocity.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	velocity.MaxAxesForce = Vector3.new(200000, 0, 200000) -- la gravité reste libre
	velocity.VectorVelocity = direction.Unit * speed
	velocity.Parent = root
	task.delay(duration, function()
		velocity:Destroy()
	end)
end

-- Élan d'un coup : s'arrête au contact du monstre visé au lieu de le traverser.
local function lunge(distance: number, duration: number)
	local _, _, root = living()
	if not root then
		return
	end
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	if look.Magnitude < 0.01 then
		return
	end
	look = look.Unit
	if distance > 0 then
		for _, monster in monsters() do
			local offset = monster.Position - root.Position
			local forward = Vector3.new(offset.X, 0, offset.Z):Dot(look)
			local side = (Vector3.new(offset.X, 0, offset.Z) - look * forward).Magnitude
			if forward > 0 and side < monster.Size.X / 2 + 2 then
				distance = math.min(distance, math.max(0, forward - monster.Size.X / 2 - 2.5))
			end
		end
	end
	if math.abs(distance) > 0.3 then
		push(look * math.sign(distance), math.abs(distance) / math.max(0.05, duration), duration)
	end
end

-- Thème de l'arme du joueur local (renseigné à chaque action) : couche de timbre des impacts.
local ownTheme: string? = nil

local function hitstop(category: string, finisher: boolean): number
	local stop = Balance.hitstop
	if finisher then
		return stop.finishers[category] or stop.finisher
	end
	return stop.hit
end

local function predict(shape: any, finisher: boolean, aim: Vector3, look: any, category: string)
	local character, _, root = living()
	if not character or not root or shape.kind == "Target" then
		return
	end
	local direction = root.CFrame.LookVector
	local query = {
		x = root.Position.X,
		z = root.Position.Z,
		dirX = direction.X,
		dirZ = direction.Z,
		aimX = aim.X,
		aimZ = aim.Z,
	}
	local touched = 0
	for _, monster in monsters() do
		if
			math.abs(monster.Position.Y - root.Position.Y) <= 14
			and Hitbox.test(
				shape,
				query,
				monster.Position.X,
				monster.Position.Z,
				monster.Size.X / 2
			)
		then
			touched += 1
			if touched <= 4 then
				local toward = root.Position - monster.Position
				local at = monster.Position
					+ (if toward.Magnitude > 0.1 then toward.Unit else Vector3.yAxis)
						* monster.Size.X
						* 0.42
				if not FxDirector.hit(character, look, ownTheme, at, true) then
					CombatFx.impact(at, look, finisher, true)
				end
			end
		end
	end
	if touched > 0 then
		predictedAt = os.clock()
		AnimPlayer.freeze(character, hitstop(category, finisher))
		VfxPlayer.shake(
			root.Position,
			if finisher then 0.32 else 0.13,
			if finisher then 0.18 else 0.1
		)
		SfxController.combat(if finisher then "hitHeavy" else "hit", nil, true)
	end
end

---------------------------------------------------------------------------------------------------
-- Actions du joueur

local function contextFor(
	character: Model,
	category: string,
	weaponId: string?,
	aim: Vector3
): Performer.Context
	local context = Performer.context(character, category, weaponId, aim)
	ownTheme = context.theme
	context.onMove = lunge
	return context
end

local function tryAttack(): boolean
	local character, humanoid, root = living()
	if not character or not humanoid or not root or guarding or interfaceOpen() then
		return false
	end
	local category, weaponId = equipped(character)
	local now = os.clock()
	if not category or now < busyUntil or not AnimPlayer.set(character) then
		return false
	end
	local steps = Categories.get(category).moveset.combo
	local index = ComboMachine.peek(machine, steps, now, Balance.combo.resetAfter, 0)
	if not index then
		return false
	end
	local profile = Profiles.get(weaponId, category)
	ComboMachine.commit(machine, steps, index, now, profile.speed, Balance.combo.cancelAt)
	buffered = 0

	local duration = steps[index].duration / profile.speed
	local aim = CombatController.aimPoint()
	local yaw = face(root, humanoid, aim, duration * 0.8)
	send("attack", yaw, aim)

	local context = contextFor(character, category, weaponId, aim)
	local shape = Balance.categories[context.category].steps[index]
	local finisher = index == #steps
	context.onHit = function()
		predict(shape, finisher, aim, context.look, context.category)
	end
	Performer.combo(context, index, profile.speed)
	MovementController.limit("attack", Balance.attackWalkSpeed, duration * 0.85)
	return true
end

function CombatController.attack()
	buffered = os.clock() + 0.25
	tryAttack()
end

-- Clé de mise en scène de chaque touche de compétence (data/combat/fx/slots).
local SLOT_KEYS: { [string]: string } =
	{ skill1 = "slot_r", skill2 = "slot_f", ultimate = "slot_g" }

-- Capacité 1, capacité 2 ou ultime.
function CombatController.use(slot: string)
	local character, humanoid, root = living()
	if not character or not humanoid or not root or guarding or interfaceOpen() then
		return
	end
	local category, weaponId = equipped(character)
	local now = os.clock()
	if not category or not AnimPlayer.set(character) then
		return
	end
	if (CombatController.cooldown(slot)) > 0 then
		emit("refused", slot)
		return
	end
	if now < busyUntil then
		return
	end
	local data = Categories.get(category)
	local profile = Profiles.get(weaponId, data.id)
	local steps: any
	if slot == "ultimate" then
		steps = {}
		for index, step in Profiles.ultimate(weaponId, data.id).steps do
			steps[index] = {
				brick = step.brick,
				params = step.params,
				speed = profile.speed * (step.speedMult or 1),
			}
		end
		setCooldown(slot, Balance.ultimate.cooldown)
		emit("ultimate", Profiles.ultimate(weaponId, data.id).name)
	else
		local skill = data.skills[if slot == "skill1" then 1 else 2]
		if not skill then
			return
		end
		steps = skill.steps
		setCooldown(slot, Balance.skill.cooldown)
		emit("skill", skill.name)
	end

	local total = 0
	local firstKind: string? = nil
	for _, step in steps :: { any } do
		local action = Moveset.brick(data.id, step.brick, step.params)
		total += action.duration / (step.speed or profile.speed)
		firstKind = firstKind or (action.hits[1] and action.hits[1].kind)
	end
	busyUntil = now + total * 0.9
	ComboMachine.reset(machine)

	local aim = if total > LOCK_ON_SECONDS
		then lockOn(character, root)
		else CombatController.aimPoint()
	local yaw = face(root, humanoid, aim, total)
	send(slot, yaw, aim)

	local context = contextFor(character, data.id, weaponId, aim)
	context.slot = SLOT_KEYS[slot]
	context.onHit = function(kind: string)
		local shape = table.clone(Balance.bricks[kind] or {}) :: any
		if shape.kind == "Box" and shape.behind then
			shape.behind = nil
			shape.range = 8
		end
		if shape.kind then
			predict(shape, slot == "ultimate", aim, context.look, context.category)
		end
	end
	Performer.sequence(context, steps, profile.speed)
	MovementController.limit("attack", Balance.attackWalkSpeed, total * 0.9)
end

function CombatController.dodge(roll: boolean?)
	local character, humanoid, root = living()
	if not character or not humanoid or not root or interfaceOpen() then
		return
	end
	local category, weaponId = equipped(character)
	if not category or (CombatController.cooldown("dodge")) > 0 then
		return
	end
	local move = humanoid.MoveDirection
	local direction = if move.Magnitude > 0.1 then move else root.CFrame.LookVector
	direction = Vector3.new(direction.X, 0, direction.Z)
	if direction.Magnitude < 0.01 then
		return
	end
	local way = "front"
	local localDirection = root.CFrame:VectorToObjectSpace(direction)
	if math.abs(localDirection.X) > math.abs(localDirection.Z) then
		way = if localDirection.X > 0 then "right" else "left"
	elseif localDirection.Z > 0 then
		way = "back"
	end
	-- Une roulade part toujours vers l'avant du corps : on tourne le personnage dans sa direction.
	local yaw = math.atan2(-root.CFrame.LookVector.X, -root.CFrame.LookVector.Z)
	if roll then
		yaw = math.atan2(-direction.X, -direction.Z)
		faceDirection = direction.Unit
		faceUntil = os.clock() + 0.07
		restoreAt = os.clock() + 0.45
		humanoid.AutoRotate = false
		way = "front"
	end
	busyUntil = os.clock() + Balance.dodge.duration
	guarding = false
	-- L'esquive annule garde et attaque : leurs ralentissements tombent avec elles.
	MovementController.limit("guard", nil, 0)
	MovementController.limit("attack", nil, 0)
	ComboMachine.reset(machine)
	setCooldown("dodge", Balance.dodge.cooldown)
	send("dodge", yaw, root.Position, way)
	Performer.dodge(contextFor(character, category, weaponId, root.Position), way, roll == true)
	push(
		direction,
		if roll then Balance.dodge.speed * 0.7 else Balance.dodge.speed,
		if roll then 0.28 else Balance.dodge.duration
	)
end

function CombatController.guard(active: boolean)
	local character, humanoid, root = living()
	if not character or not humanoid or not root then
		guarding = false
		return
	end
	local category, weaponId = equipped(character)
	if not category then
		return
	end
	local family = Categories.get(category).moveset.family
	if family == "bow" or family == "crossbow" then
		if active then
			CombatController.dodge(true)
		end
		return
	end
	if active == guarding or (active and interfaceOpen()) then
		return
	end
	guarding = active
	local aim = CombatController.aimPoint()
	local yaw = if active then face(root, humanoid, aim, 0.2) else 0
	send(if active then "guardStart" else "guardStop", yaw, aim)
	if active then
		ComboMachine.reset(machine)
		busyUntil = 0
		MovementController.limit("attack", nil, 0)
		MovementController.limit("guard", Balance.guard.walkSpeed, 30)
	else
		MovementController.limit("guard", nil, 0)
	end
	Performer.guard(contextFor(character, category, weaponId, aim), active)
end

---------------------------------------------------------------------------------------------------
-- Réception

local function characterOf(userId: any): Model?
	local player = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	return player and player.Character
end

local function onHits(event: any)
	local character = characterOf(event.user)
	local own = event.user == localPlayer.UserId
	local look = CombatFx.palette(Profiles.get(event.weaponId, event.category))
	local melee = Categories.get(event.category).moveset.family == "melee"
	-- Un coup déjà montré par la prédiction n'est pas rejoué.
	local predicted = own and melee and os.clock() - predictedAt < 0.8
	local _, _, root = living()
	for index, hit in event.hits do
		CombatFx.damage(hit.position, hit.amount, hit.critical)
		if not predicted and index <= 5 then
			local at = hit.position
			if character and character.PrimaryPart then
				local toward = character.PrimaryPart.Position - at
				if toward.Magnitude > 0.1 then
					at += toward.Unit * (hit.size or 3) * 0.42
				end
			end
			if
				not FxDirector.hit(
					character,
					look,
					Profiles.get(event.weaponId, event.category).theme,
					at,
					own
				)
			then
				CombatFx.impact(at, look, event.finisher == true, own)
			end
			SfxController.combat(
				if event.finisher then "hitHeavy" else "hit",
				if own then nil else at,
				own
			)
		end
		if hit.critical and own then
			SfxController.combat("critical", nil, true)
			if root then
				VfxPlayer.shake(root.Position, 0.4, 0.2)
			end
		end
		if own and (ServerConfig.features :: any).retoursCombat == true then
			emit("hit", {
				position = hit.position,
				amount = hit.amount,
				critical = hit.critical == true,
				finisher = event.finisher == true,
			})
		end
	end
	if character and not predicted and melee then
		AnimPlayer.freeze(character, hitstop(event.category, event.finisher == true))
	end
	if own then
		local now = os.clock()
		hitCount = if now - lastHitAt < 2.5 then hitCount + #event.hits else #event.hits
		lastHitAt = now
		emit("combo", hitCount)
	end
end

local function onAction(event: any)
	local character = characterOf(event.user)
	if not character or character == localPlayer.Character then
		return
	end
	local aim = if typeof(event.aim) == "Vector3" then event.aim else Vector3.zero
	local context = Performer.context(character, event.category, event.weaponId, aim)
	if event.kind == "combo" then
		Performer.combo(context, event.step, event.speed or 1)
	elseif event.kind == "skill1" or event.kind == "skill2" or event.kind == "ultimate" then
		context.slot = SLOT_KEYS[event.kind]
		Performer.sequence(context, event.steps, event.speed or 1)
	elseif event.kind == "dodge" or event.kind == "roll" then
		Performer.dodge(context, event.direction or "front", event.kind == "roll")
	elseif event.kind == "guard" then
		Performer.guard(context, event.active == true)
	end
end

local function onEvent(event: any)
	if type(event) ~= "table" then
		return
	end
	if event.type == "action" then
		onAction(event)
	elseif event.type == "hits" then
		onHits(event)
	elseif event.type == "cooldown" then
		setCooldown(event.slot, event.duration)
	elseif event.type == "blocked" then
		local character, _, root = living()
		if character and root and typeof(event.position) == "Vector3" then
			local toward = event.position - root.Position
			local at = root.Position
				+ (if toward.Magnitude > 0.1 then toward.Unit else root.CFrame.LookVector) * 2.2
			local category, weaponId = equipped(character)
			local look = CombatFx.palette(Profiles.get(weaponId, category))
			CombatFx.impact(at, look, event.parry == true, true)
			SfxController.combat(if event.parry then "parry" else "block", nil, true)
			VfxPlayer.shake(root.Position, if event.parry then 0.25 else 0.15, 0.12)
			if event.parry then
				emit("parry", true)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Posture des personnages et préparation des animations

-- Compile à l'avance les briques de l'arme tenue pour éviter tout à-coup au premier usage.
local function prewarm(category: string, weaponId: string?)
	task.spawn(function()
		local data = Categories.get(category)
		Moveset.get(data.id, task.wait)
		local steps = {}
		for _, skill in data.skills do
			for _, step in skill.steps do
				table.insert(steps, step)
			end
		end
		for _, step in Profiles.ultimate(weaponId, data.id).steps do
			table.insert(steps, step :: any)
		end
		for _, step in steps do
			Moveset.brick(data.id, step.brick, step.params)
			task.wait()
		end
	end)
end

-- Coup reçu : réaction selon la part de vie perdue (jamais au milieu d'un de ses coups).
local function watchHealth(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local health = humanoid.Health
	humanoid.HealthChanged:Connect(function(now: number)
		local lost = (health - now) / math.max(1, humanoid.MaxHealth)
		health = now
		local reaction = Balance.reaction
		if lost < reaction.light or now <= 0 then
			return
		end
		local _, _, tag = AnimPlayer.current(character)
		if tag == "combat" or tag == "guard" then
			return
		end
		local set = AnimPlayer.set(character)
		if not set then
			return
		end
		local anim = if lost >= reaction.knockback
			then set.common.knockback
			elseif lost >= reaction.heavy then set.common.hit_heavy
			else set.common.hit_light
		if anim then
			AnimPlayer.play(character, anim, { tag = "react", fade = 0.05 })
		end
	end)
end

-- Changement d'arme en plein geste : le joueur local abandonne garde, combo et ralentissements.
local function disarm()
	if guarding then
		guarding = false
		send("guardStop", 0, Vector3.zero)
	end
	busyUntil = 0
	buffered = 0
	ComboMachine.reset(machine)
	MovementController.limit("guard", nil, 0)
	MovementController.limit("attack", nil, 0)
end

local function watchCharacter(character: Model)
	task.spawn(function()
		-- Le rig complet doit être là avant de relever les articulations.
		for _, name in
			{
				"Humanoid",
				"HumanoidRootPart",
				"RightHand",
				"LeftHand",
				"RightFoot",
				"LeftFoot",
				"Head",
			}
		do
			if not character:WaitForChild(name, 15) then
				return
			end
		end
		local held: string? = nil
		-- Arme différente de la précédente : tout ce qui est en cours est interrompu.
		local function rearm()
			local category, weaponId = equipped(character)
			local now = tostring(category) .. "/" .. tostring(weaponId)
			if held and held ~= now then
				Performer.cancel(character)
				if character == localPlayer.Character then
					disarm()
				end
			end
			held = now
		end
		local function apply()
			rearm()
			local category, weaponId = equipped(character)
			AnimPlayer.setCategory(character, category)
			if category and character == localPlayer.Character then
				prewarm(category, weaponId)
			end
		end
		apply()
		local function sheathed()
			AnimPlayer.sheathe(character, character:GetAttribute("Sheathed") == true)
		end
		sheathed()
		character:GetAttributeChangedSignal("Sheathed"):Connect(sheathed)
		watchHealth(character)
		local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
		humanoid.Died:Connect(function()
			Performer.cancel(character)
		end)
		character:GetAttributeChangedSignal("WeaponCategory"):Connect(apply)
		character:GetAttributeChangedSignal("WeaponId"):Connect(function()
			rearm()
			local category, weaponId = equipped(character)
			if character == localPlayer.Character and category then
				ComboMachine.reset(machine)
				prewarm(category, weaponId)
			end
		end)
	end)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

local function bind()
	local context = Instance.new("InputContext")
	context.Name = "Combat"
	context.Parent = localPlayer:WaitForChild("PlayerScripts")
	for name, keys in CombatController.bindings do
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		action.Parent = context
		for _, key in keys do
			local binding = Instance.new("InputBinding")
			binding.Name = key.Name
			binding.KeyCode = key
			binding.Parent = action
		end
		CombatController.actions[name] = action
	end
	local actions = CombatController.actions
	actions.attack.Pressed:Connect(function()
		if overButton() then
			return
		end
		holding = true
		CombatController.attack()
	end)
	actions.attack.Released:Connect(function()
		holding = false
	end)
	for _, slot in { "skill1", "skill2", "ultimate" } do
		actions[slot].Pressed:Connect(function()
			CombatController.use(slot)
		end)
	end
	actions.dodge.Pressed:Connect(function()
		CombatController.dodge(false)
	end)
	actions.guard.Pressed:Connect(function()
		CombatController.guard(true)
	end)
	actions.guard.Released:Connect(function()
		CombatController.guard(false)
	end)
end

function CombatController.start()
	if (ServerConfig.features :: any).verrouillage == true then
		Verrouillage = require(script.Parent.Verrouillage)
		Verrouillage.start(monsters)
	end
	AnimPlayer.start()
	bind()
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	localPlayer.CharacterAdded:Connect(function()
		holding, guarding = false, false
		busyUntil, buffered = 0, 0
		faceDirection = nil
		ComboMachine.reset(machine)
		MovementController.limit("guard", nil, 0)
		MovementController.limit("attack", nil, 0)
	end)
	task.spawn(function()
		RemoteClient.listen("CombatEvent", onEvent)
	end)

	RunService.Heartbeat:Connect(function(dt: number)
		local now = os.clock()
		if (holding or now < buffered) and not guarding then
			tryAttack()
		end
		local _, humanoid, root = living()
		if not humanoid or not root then
			return
		end
		if faceDirection then
			if now < faceUntil then
				root.CFrame = root.CFrame:Lerp(
					CFrame.lookAlong(root.Position, faceDirection),
					math.min(1, dt / 0.05)
				)
			elseif now >= restoreAt and not guarding then
				faceDirection = nil
				humanoid.AutoRotate = true
			end
		end
	end)
end

return CombatController
