--!strict
-- Relie les données d'effets au lecteur : événements du serveur, avertissements de zone des
-- monstres, et auras permanentes des armes et armures des joueurs proches (d'après les attributs
-- posés sur les personnages).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local ArmorPoses = require(Shared.logic.combat.ArmorPoses)
local MonsterAIData = require(Shared.data.MonsterAIData)
local SkillData = require(Shared.data.SkillData)
local VfxRules = require(Shared.logic.VfxRules)
local VfxZone = require(Shared.logic.VfxZone)
local RemoteClient = require(script.Parent.RemoteClient)
local SfxController = require(script.Parent.SfxController)
local VfxIndicator = require(script.Parent.VfxIndicator)
local VfxMotifs = require(script.Parent.VfxMotifs)
local VfxPlayer = require(script.Parent.VfxPlayer)
local GestesClasse = require(script.Parent.combat.GestesClasse)
local Performer = require(script.Parent.combat.Performer)
local FxDirector = require(script.Parent.combat.FxDirector)

local AURA_REFRESH = 1
local AURA_ATTRIBUTES = { "WeaponCategory", "WeaponRarity", "ArmorType", "ArmorRarity" }

local VfxController = {}

-- Une famille absente ou illisible donne une table vide : jamais d'erreur en jeu.
local function load(name: string): { [string]: any }
	local module = Shared.data:FindFirstChild(name)
	if module == nil or not module:IsA("ModuleScript") then
		return {}
	end
	local ok, data = pcall(require :: any, module)
	if not ok or type(data) ~= "table" then
		warn(`[RobloxForge] effets illisibles : {name}`)
		return {}
	end
	return data
end

local families: { [string]: { [string]: any } } = {
	weapon = load("WeaponVfx"),
	armor = load("ArmorVfx"),
	skill = load("SkillVfx"),
	monster = load("MonsterVfx"),
}

function VfxController.family(source: string): { [string]: any }
	return families[source] or {}
end

function VfxController.effect(source: string, key: string): any
	return VfxController.family(source)[key]
end

type Aura = { signature: string, core: Instance?, root: Instance, stop: { () -> () } }

local auras: { [Player]: Aura } = {}

local function clearAura(player: Player)
	local aura = auras[player]
	if aura then
		for _, stop in aura.stop do
			stop()
		end
		auras[player] = nil
	end
end

local function text(value: any): string?
	return if type(value) == "string" then value else nil
end

local function updateAura(player: Player)
	if player.Parent == nil then
		clearAura(player)
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local camera = Workspace.CurrentCamera
	if
		character == nil
		or root == nil
		or not root:IsA("BasePart")
		or humanoid == nil
		or humanoid.Health <= 0
		or camera == nil
		or (camera.CFrame.Position - root.Position).Magnitude > VfxPlayer.auraDistance()
	then
		clearAura(player)
		return
	end
	local weaponKey = VfxRules.weaponAura(
		text(character:GetAttribute("WeaponCategory")),
		text(character:GetAttribute("WeaponRarity"))
	)
	local armorKey = VfxRules.armorAura(
		text(character:GetAttribute("ArmorType")),
		text(character:GetAttribute("ArmorRarity"))
	)
	local weapon = character:FindFirstChild("HeldWeapon")
	local core = weapon and weapon:FindFirstChild("Core")
	local signature = `{weaponKey or ""}|{armorKey or ""}`
	local current = auras[player]
	if
		current
		and current.signature == signature
		and current.core == core
		and current.root == root
	then
		return
	end
	clearAura(player)
	local aura: Aura = { signature = signature, core = core, root = root, stop = {} }
	local context = { caster = root, casterPosition = root.Position }
	if weaponKey and core then
		table.insert(
			aura.stop,
			VfxPlayer.attach(VfxController.effect("weapon", weaponKey), context)
		)
	end
	if armorKey then
		table.insert(aura.stop, VfxPlayer.attach(VfxController.effect("armor", armorKey), context))
	end
	auras[player] = aura
end

local skillDefs: { [string]: any } = {}
for _, list in SkillData.classes do
	for _, def in list do
		skillDefs[def.id] = def
	end
end

-- Monstres dont le coup annoncé a été interrompu (étourdissement, abandon).
-- Clés faibles : un monstre détruit ne reste pas retenu par cette table.
local interrupted: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- Repère au sol à `position`, tourné vers `forward`.
local function groundFrame(position: Vector3, forward: Vector3, context: VfxPlayer.Context): CFrame
	local height = context.casterPosition.Y
	local floor = VfxPlayer.ground(Vector3.new(position.X, height + 2, position.Z), context)
	local origin = Vector3.new(position.X, floor.Y, position.Z)
	return CFrame.lookAt(origin, origin + forward)
end

local function directionOf(context: VfxPlayer.Context): Vector3
	local from = context.casterPosition
	for _, point in { context.area or from, context.targetPosition or from } do
		local offset = flat(point - from)
		if offset.Magnitude > 0.5 then
			return offset.Unit
		end
	end
	local caster = context.caster
	local look = if caster then flat(caster.CFrame.LookVector) else Vector3.zero
	return if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
end

local function color3(value: { number }): Color3
	return Color3.fromRGB(value[1], value[2], value[3])
end

-- Mise en scène « vidéo » de la famille du motif (data/combat/fx/classes.lua), aux couleurs de la classe.
-- Clés : la famille, ou « famille_big » pour les compétences lourdes et les ultimes.
local function classFx(motif: any, context: VfxPlayer.Context, target: Vector3?, phase: string)
	local caster = context.caster
	local character = caster and caster.Parent
	if not character or not character:IsA("Model") or not motif.family then
		return
	end
	local primary = color3(motif.color)
	local secondary = color3(motif.color2)
	local look: any = {
		primary = primary,
		secondary = secondary,
		glow = secondary:Lerp(Color3.new(1, 1, 1), 0.5),
		trail = "",
		arc = "",
		impact = "",
		scale = 1,
	}
	local key = if motif.big then motif.family .. "_big" else motif.family
	FxDirector.fire({
		category = "classes",
		theme = nil,
		character = character,
		own = character == Players.LocalPlayer.Character,
		look = look,
		target = target,
		tip = nil,
	}, key, phase)
end

local function stage(
	motif: any,
	area: VfxZone.Zone,
	frame: CFrame,
	context: VfxPlayer.Context,
	target: Vector3,
	tempo: number
)
	classFx(motif, context, target, "impact")
	-- Son sur mesure de la mise en scène (silencieux tant que l'asset n'est pas envoyé à Roblox).
	if motif.weight then
		SfxController.custom(`cls.{motif.family}.{motif.weight}`, target, false, 0.9)
	end
	VfxMotifs.play(motif.family, {
		area = area,
		frame = frame,
		caster = context.casterPosition,
		target = target,
		color = color3(motif.color),
		color2 = color3(motif.color2),
		variant = motif.variant,
		tempo = tempo,
		density = VfxPlayer.density(),
	})
end

-- Compétence : zone exacte qui se remplit pendant la préparation, pose, puis mise en scène.
local function playSkill(effect: any, def: any, context: VfxPlayer.Context)
	local motif = effect.motif
	if not VfxPlayer.canPlay(context) then
		return
	end
	local windup, tempo = VfxRules.timing(def.animation.windup, motif.tempo, motif.ultimate)
	local area = VfxZone.fromShape(def.shape)
	local targetPoint = context.targetPosition or context.casterPosition
	local origin = context.casterPosition
	if area.anchor == "aim" then
		origin = context.area or targetPoint
	elseif area.anchor == "target" then
		origin = targetPoint
		local target = context.target
		-- Un gros monstre garde un cercle visible autour de lui.
		if target and def.kind == "damage" then
			area.radius = math.max(area.radius, target.Size.X / 2 + 1)
		end
	end
	local frame = groundFrame(origin, directionOf(context), context)
	local ally = def.kind ~= "damage"
	VfxIndicator.show(
		area,
		frame,
		if ally then VfxIndicator.colors.ally else VfxIndicator.colors.offense,
		windup,
		function(position: Vector3): Vector3
			return VfxPlayer.ground(position, context)
		end,
		VfxPlayer.density()
	)
	SfxController.custom(`cls.{motif.family}.cast`, context.casterPosition, false, 0.7)
	classFx(motif, context, context.casterPosition, "cast")
	local character = context.caster and context.caster.Parent
	if character and character:IsA("Model") then
		Performer.pose(character, def.animation.pose, windup, def.id)
	end
	task.delay(windup, function()
		local target: Vector3
		if area.anchor == "target" then
			local part = context.target
			target = if part and part.Parent then part.Position else targetPoint
		elseif area.kind == "circle" then
			target = frame.Position + Vector3.new(0, 2.8, 0)
		else
			target = frame:PointToWorldSpace(Vector3.new(0, 2.8, -VfxZone.extent(area) * 0.65))
		end
		stage(motif, area, frame, context, target, tempo)
		if motif.big then
			VfxPlayer.heavyImpact(context, target, color3(motif.color2), motif.ultimate == true)
		end
	end)
	VfxPlayer.play(effect, context, windup)
end

-- Coup de monstre (au moment de l'impact) ou spécial de boss (annoncé au début de la préparation).
local function playMonster(effect: any, context: VfxPlayer.Context)
	local motif = effect.motif
	local caster = context.caster
	if not VfxPlayer.canPlay(context) then
		return
	end
	local targetPoint = context.targetPosition or context.casterPosition
	if not motif.boss then
		local area = VfxZone.circle(3, "target")
		local frame = groundFrame(targetPoint, directionOf(context), context)
		stage(motif, area, frame, context, targetPoint, motif.tempo)
		VfxPlayer.play(effect, context)
		return
	end
	local profile = MonsterAIData.boss
	local width = if caster then caster.Size.X else 6
	local area = VfxZone.circle(width / 2 + profile.reach)
	local frame = groundFrame(context.casterPosition, directionOf(context), context)
	local started = os.clock()
	task.delay(profile.windupSeconds, function()
		if caster and (interrupted[caster] or 0) >= started then
			return
		end
		local center = frame.Position + Vector3.new(0, 3, 0)
		stage(motif, area, frame, context, center, motif.tempo)
		VfxPlayer.heavyImpact(context, center, color3(motif.color2), true)
		VfxPlayer.play(effect, context)
	end)
end

-- Joue l'effet `key` de la famille `source` (aussi utilisé par l'aperçu des effets).
-- Posture d'une compétence d'armure : indépendante de l'arme, tenue pendant la préparation.
local armorPoseOf: { [string]: any }? = nil
local function playArmorPose(key: string, context: VfxPlayer.Context)
	local poses: { [string]: any } = armorPoseOf or {}
	if armorPoseOf == nil then
		for _, def in ArmorData.skillData.classes.armure do
			poses[def.id] = def.animation
		end
		armorPoseOf = poses
	end
	local animation = poses["armure." .. string.sub(key, 7)]
	local character = context.caster and context.caster.Parent
	if animation == nil or character == nil or not character:IsA("Model") then
		return
	end
	local def = ArmorPoses.build(animation.pose, animation.windup, 0.7)
	if def then
		Performer.armorPose(character, def)
	end
end

function VfxController.play(source: string, key: string, context: VfxPlayer.Context)
	local effect = VfxController.effect(source, key)
	if type(effect) ~= "table" then
		return
	end
	if source == "armor" then
		playArmorPose(key, context)
	end
	local def = if source == "skill" then skillDefs[key] else nil
	if def and effect.motif then
		playSkill(effect, def, context)
	elseif source == "monster" and effect.motif then
		playMonster(effect, context)
	else
		VfxPlayer.play(effect, context)
	end
end

-- Le serveur pose un disque « AttackWarning » sous un monstre qui prépare un coup : on le remplace
-- localement par l'indicateur qui se remplit, à la vraie portée (sans la marge d'esquive).
local function watchWarning(disc: Instance)
	local monster = disc.Parent
	if not disc:IsA("BasePart") or monster == nil or not monster:IsA("BasePart") then
		return
	end
	local radius = disc.Size.Y / 2 - MonsterAIData.normal.dodgeSlack
	local reach = radius - monster.Size.X / 2
	local boss = reach > (MonsterAIData.normal.reach + MonsterAIData.boss.reach) / 2
	local profile = if boss then MonsterAIData.boss else MonsterAIData.normal
	local context = { caster = monster, casterPosition = monster.Position }
	if radius <= 0 or not VfxPlayer.canPlay(context) then
		return
	end
	disc.LocalTransparencyModifier = 1
	local started = os.clock()
	local indicator = VfxIndicator.show(
		VfxZone.circle(radius),
		CFrame.new(disc.Position),
		VfxIndicator.colors.danger,
		profile.windupSeconds,
		function(position: Vector3): Vector3
			return VfxPlayer.ground(position, context)
		end,
		VfxPlayer.density()
	)
	disc.AncestryChanged:Connect(function(_, parent: Instance?)
		if parent ~= nil then
			return
		end
		if os.clock() - started >= profile.windupSeconds * 0.8 then
			indicator.flash()
		else
			interrupted[monster] = os.clock()
			indicator.cancel()
		end
	end)
end

local function onEvent(event: any)
	if type(event) ~= "table" or typeof(event.casterPosition) ~= "Vector3" then
		return
	end
	VfxController.play(event.source, event.key, {
		caster = event.caster,
		casterPosition = event.casterPosition,
		target = event.target,
		targetPosition = event.targetPosition,
		area = event.area,
	})
end

function VfxController.start()
	GestesClasse.start()
	task.spawn(function()
		RemoteClient.listen("PlayVfx", onEvent)
	end)
	Workspace.DescendantAdded:Connect(function(item: Instance)
		if item.Name == "AttackWarning" then
			task.defer(watchWarning, item)
		end
	end)
	Players.PlayerRemoving:Connect(clearAura)
	-- Les changements d'équipement et d'apparition sont reçus par événement ; le balayage
	-- périodique ne sert plus qu'à la distance à la caméra (qui n'a pas d'événement).
	local function watchPlayer(player: Player)
		local function watchCharacter(character: Model)
			for _, name in AURA_ATTRIBUTES do
				character:GetAttributeChangedSignal(name):Connect(function()
					updateAura(player)
				end)
			end
			character.ChildAdded:Connect(function(child: Instance)
				if child.Name == "HeldWeapon" then
					task.defer(updateAura, player)
				end
			end)
			task.defer(updateAura, player)
		end
		player.CharacterAdded:Connect(watchCharacter)
		if player.Character then
			watchCharacter(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				updateAura(player)
			end
			task.wait(AURA_REFRESH)
		end
	end)
end

return VfxController
