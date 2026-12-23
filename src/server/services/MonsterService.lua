--!strict
-- Anime les monstres : une seule boucle à fréquence réduite, uniquement près des joueurs.
-- Les déplacements viennent de shared/logic/MonsterAI, les attaques de
-- shared/logic/monstres/Attaques ; ici on déplace, on marque les zones, on publie l'état et on
-- blesse. Les attaques en cours sont suivies à chaque image pour frapper à l'heure.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonsterAIData = require(Shared.data.MonsterAIData)
local Catalogue = require(Shared.data.monstres.catalogue)
local Equilibrage = require(Shared.data.monstres.equilibrage)
local MonsterAI = require(Shared.logic.MonsterAI)
local Attaques = require(Shared.logic.monstres.Attaques)
local Styles = require(Shared.logic.monstres.Styles)
local Skills = require(Shared.logic.Skills)
local VfxRules = require(Shared.logic.VfxRules)
local VfxZone = require(Shared.logic.VfxZone)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local CombatService = require(script.Parent.CombatService)
local ProgressionService = require(script.Parent.ProgressionService)
local VfxService = require(script.Parent.VfxService)

local MARKER_NAME = "AttackWarning" -- un Model : retiré aussi des copies de la finition
local MARKER_COLOR = Color3.fromRGB(230, 50, 40)
-- Teinte du marqueur selon l'effet de la compétence (feu, glace, venin...).
local EFFECT_COLORS: { [string]: Color3 } = {
	brulure = Color3.fromRGB(255, 120, 30),
	gel = Color3.fromRGB(110, 190, 255),
	poison = Color3.fromRGB(110, 210, 70),
	attire = Color3.fromRGB(190, 70, 220),
	repousse = Color3.fromRGB(240, 200, 60),
	etourdit = Color3.fromRGB(255, 240, 120),
	saignement = Color3.fromRGB(170, 20, 40),
}
local markerColor = MARKER_COLOR
local MARKER_SLICE = math.rad(15) -- tranche d'un marqueur en cône

local ai = MonsterAI.new(MonsterAIData)
local attaques = Attaques.new(Equilibrage)

export type Body = {
	brain: MonsterAI.Brain,
	home: CFrame,
	boss: boolean,
	damageFactor: number,
	part: Part,
	-- Effets posés par les compétences (étourdissement, ralentissement, saignement...).
	effects: Skills.Effects,
	etat: Attaques.Etat,
	profil: Attaques.Profil,
	walkSpeed: number?,
	runSpeed: number?,
	engaged: boolean,
	-- Attaque en cours : cible visée, origine et direction figées, avancée de la charge.
	targetId: number,
	origin: Vector3,
	direction: Vector3,
	travel: number,
	covered: number,
	touched: { [Player]: boolean },
	marker: Model?,
}

export type Monster = {
	part: Part,
	name: string,
	level: number,
	health: number,
	maxHealth: number,
	-- Identifiant d'espèce du bestiaire, pour choisir les effets visuels.
	vfxId: string,
	body: Body,
}

type Seen = {
	player: Player,
	humanoid: Humanoid,
	root: BasePart,
	position: Vector3,
	safe: boolean,
}

local MonsterService = {}

local random = Random.new()
local spawnPoints: { Vector3 } = {}
local continent = false

local bodies: { [BasePart]: Body } = {}
-- Monstres qui ont une attaque en cours.
local fighting: { [Body]: Monster } = {}

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { Workspace.Terrain }

local function isSafe(x: number, z: number): boolean
	for _, point in spawnPoints do
		if (x - point.X) ^ 2 + (z - point.Z) ^ 2 < MonsterAIData.spawnSafeRadius ^ 2 then
			return true
		end
	end
	-- Villes du monde chargé : celles du continent, ou les trois du monde local de la place (WorldPlaces).
	for _, city in WorldPlaces.cities(continent) do
		local radius = city.radius + MonsterAIData.citySafeMargin
		if (x - city.x) ^ 2 + (z - city.z) ^ 2 < radius ^ 2 then
			return true
		end
	end
	return false
end

-- Hauteur du sol sous (x, z), cherchée autour de `y` ; nil dans l'eau ou le vide.
local function groundAt(x: number, y: number, z: number): number?
	local hit = Workspace:Raycast(Vector3.new(x, y + 60, z), Vector3.new(0, -200, 0), groundParams)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

local function flatten(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

local function increment(part: Part, name: string)
	local value = part:GetAttribute(name)
	part:SetAttribute(name, (if type(value) == "number" then value else 0) + 1)
end

-- Le monstre doit déjà être posé à son point d'apparition, avec son attribut Species.
function MonsterService.newBody(part: Part, boss: boolean, damageFactor: number): Body
	part.CanCollide = false
	local species = part:GetAttribute("Species")
	local def = if type(species) == "string" then Catalogue[species] else nil
	local variantOf = part:GetAttribute("VariantOf")
	local style = if type(species) == "string"
		then Styles.pour(species, if type(variantOf) == "string" then variantOf else nil)
		else nil
	def = Styles.appliquer(def, style)
	local body: Body = {
		brain = ai.newBrain(),
		home = part.CFrame,
		boss = boss,
		damageFactor = damageFactor,
		part = part,
		effects = {},
		etat = attaques.nouvelEtat(),
		profil = attaques.profil(def, part.Size.X, part.Size.Y),
		walkSpeed = if def then def.vitesseMarche else nil,
		runSpeed = if def then def.vitesseCourse else nil,
		engaged = false,
		targetId = 0,
		origin = part.Position,
		direction = part.CFrame.LookVector,
		travel = 0,
		covered = 0,
		touched = {},
		marker = nil,
	}
	part:SetAttribute("AnimState", "idle")
	part:SetAttribute("AttackCount", 0)
	part:SetAttribute("AttackCancel", 0)
	part:SetAttribute("HitCount", 0)
	part:SetAttribute("Frozen", false)
	part:SetAttribute("SpeedFactor", 1)
	bodies[part] = body
	part.Destroying:Connect(function()
		bodies[part] = nil
		fighting[body] = nil
	end)
	return body
end

local function clearMarker(body: Body)
	if body.marker then
		body.marker:Destroy()
		body.marker = nil
	end
end

local function endAttack(body: Body)
	clearMarker(body)
	fighting[body] = nil
end

local function interrupt(body: Body, cause: Attaques.Cause, now: number)
	if attaques.interrompre(body.etat, cause, now) then
		endAttack(body)
		increment(body.part, "AttackCancel")
	end
end

local function cancelAttack(body: Body)
	if body.etat.attaque then
		body.etat.attaque = nil
		increment(body.part, "AttackCancel")
	end
	endAttack(body)
end

local function markerPart(model: Model, part: BasePart, size: Vector3, cframe: CFrame)
	part.Name = "Zone"
	part.Size = size
	part.CFrame = cframe
	part.Color = markerColor
	part.Material = Enum.Material.Neon
	part.Transparency = 0.65
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = model
end

-- Marqueur rouge au sol, à la forme exacte de la zone testée. Il dure le temps de la préparation.
local function showMarker(body: Body, zone: VfxZone.Zone, duration: number, effet: string?)
	clearMarker(body)
	markerColor = (if effet then EFFECT_COLORS[effet] else nil) or MARKER_COLOR
	local part = body.part
	local start = body.origin - Vector3.new(0, part.Size.Y / 2 - 0.25, 0)
	local extent = VfxZone.extent(zone)
	-- Incliné vers le sol du bout de la zone, pour ne pas s'enterrer dans une pente.
	local finish = start + body.direction * extent
	local ground = groundAt(finish.X, finish.Y, finish.Z)
	if ground and math.abs(ground + 0.25 - start.Y) < extent / 2 then
		finish = Vector3.new(finish.X, ground + 0.25, finish.Z)
	end
	local frame = CFrame.lookAt(start, finish)

	local model = Instance.new("Model")
	model.Name = MARKER_NAME
	model:SetAttribute("Shape", zone.kind)
	model:SetAttribute("Length", zone.length)
	model:SetAttribute("Width", zone.width)
	model:SetAttribute("Radius", zone.radius)
	model:SetAttribute("Angle", zone.angle)
	model:SetAttribute("Start", Workspace:GetServerTimeNow())
	model:SetAttribute("Duration", duration)

	if zone.kind == "line" then
		markerPart(
			model,
			Instance.new("Part"),
			Vector3.new(zone.width, 0.2, zone.length),
			frame * CFrame.new(0, 0, -zone.length / 2)
		)
	else
		local angle = math.rad(zone.angle)
		local slices = math.ceil(angle / MARKER_SLICE)
		local step = angle / slices
		local depth = zone.radius * math.cos(step / 2)
		local half = zone.radius * math.sin(step / 2)
		for index = 1, slices do
			local turn = -angle / 2 + step * (index - 0.5)
			local forward = Vector3.new(math.sin(turn), 0, -math.cos(turn))
			-- Deux triangles rectangles accolés forment chaque tranche.
			for _, side in { 1, -1 } do
				local across = Vector3.new(math.cos(turn), 0, math.sin(turn)) * side
				local center = forward * (depth / 2) + across * (half / 2)
				markerPart(
					model,
					Instance.new("WedgePart"),
					Vector3.new(0.2, half, depth),
					frame * CFrame.fromMatrix(center, across:Cross(forward), across, forward)
				)
			end
		end
	end
	model.Parent = part.Parent
	-- Filet de sécurité si le monstre disparaît pendant la préparation.
	Debris:AddItem(model, duration + 0.5)
	body.marker = model
end

-- Remet le monstre chez lui, calme (mort, réapparition).
function MonsterService.reset(monster: Monster)
	local body = monster.body
	cancelAttack(body)
	body.etat = attaques.nouvelEtat()
	body.brain = ai.newBrain()
	body.engaged = false
	table.clear(body.effects)
	monster.part:SetAttribute("AnimState", "idle")
	monster.part:SetAttribute("Frozen", false)
	monster.part:SetAttribute("SpeedFactor", 1)
	monster.part:PivotTo(body.home)
end

local function playVfx(monster: Monster, event: string, target: BasePart?)
	local position = monster.part.Position
	VfxService.broadcast({
		source = "monster",
		key = VfxRules.monster(event, monster.vfxId),
		caster = monster.part,
		casterPosition = position,
		target = target,
		targetPosition = if target then target.Position else position,
		area = if target then target.Position - Vector3.new(0, 2.8, 0) else position,
	})
end

-- Effet de disparition, à appeler avant de cacher le monstre.
function MonsterService.playDeath(monster: Monster)
	local position = monster.part.Position
	VfxService.broadcast({
		source = "monster",
		key = VfxRules.monster("death", monster.vfxId),
		casterPosition = position,
		targetPosition = position,
		area = position - Vector3.new(0, monster.part.Size.Y / 2, 0),
	})
end

-- Vrai si le monstre a déjà un adversaire (combat engagé) ; faux = il n'a rien remarqué.
function MonsterService.isEngaged(monster: Monster): boolean
	return (monster.body.brain :: any).targetId ~= nil
end

function MonsterService.provoke(monster: Monster, player: Player)
	ai.provoke(monster.body.brain, player.UserId)
end

local function lookAround(): { Seen }
	local list: { Seen } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		-- Niveau 0 : données pas encore chargées, on laisse le joueur tranquille.
		if root and humanoid and humanoid.Health > 0 and ProgressionService.levelOf(player) > 0 then
			local position = (root :: BasePart).Position
			table.insert(list, {
				player = player,
				humanoid = humanoid,
				root = root :: BasePart,
				position = position,
				safe = isSafe(position.X, position.Z),
			})
		end
	end
	return list
end

local function findSeen(seen: { Seen }, userId: number?): Seen?
	for _, item in seen do
		if item.player.UserId == userId then
			return item
		end
	end
	return nil
end

local function atHeight(part: Part, position: Vector3): boolean
	return math.abs(position.Y - part.Position.Y) <= part.Size.Y / 2 + MonsterAIData.heightReach
end

local function damagePlayer(monster: Monster, item: Seen, scale: number, unavoidable: boolean)
	local body = monster.body
	local fraction = ai.damageFraction(
		monster.level,
		ProgressionService.levelOf(item.player),
		body.damageFactor * scale,
		body.boss
	)
	CombatService.hitPlayer(item.player, item.humanoid, fraction, {
		part = monster.part :: BasePart,
		effects = body.effects,
		unavoidable = unavoidable,
	})
end

-- Effet de position d'une compétence : « attire » ramène le joueur vers le monstre (main qui
-- attrape), « repousse » l'éloigne. Les autres effets (brûlure, gel...) sont de la mise en scène.
local function applyEffect(monster: Monster, item: Seen, effet: string?)
	if effet ~= "attire" and effet ~= "repousse" then
		return
	end
	local part = monster.part
	local offset = flatten(item.root.Position - part.Position)
	if offset.Magnitude < 0.1 then
		return
	end
	local keep = part.Size.X / 2 + 3
	local target = if effet == "attire"
		then part.Position + offset.Unit * math.min(offset.Magnitude, keep)
		else item.root.Position + offset.Unit * 12
	if isSafe(target.X, target.Z) or groundAt(target.X, item.root.Position.Y, target.Z) == nil then
		return
	end
	item.root.CFrame = CFrame.new(target.X, item.root.Position.Y, target.Z)
		* item.root.CFrame.Rotation
end

-- M1 : portée et angle vérifiés à l'instant de l'impact ; l'esquive ne protège pas.
local function strikeM1(monster: Monster)
	local body, part = monster.body, monster.part
	local item = findSeen(lookAround(), body.targetId)
	if item == nil or item.safe or not atHeight(part, item.position) then
		return
	end
	local position, look = part.Position, part.CFrame.LookVector
	local target = item.position
	if
		not Attaques.toucheM1(
			body.profil,
			position.X,
			position.Z,
			look.X,
			look.Z,
			target.X,
			target.Z
		)
	then
		return
	end
	playVfx(monster, "attack", item.root)
	local scale = body.profil.m1.degats
	if not body.profil.m1.tir then
		damagePlayer(monster, item, scale, true)
		return
	end
	-- Projectile à tête chercheuse : il touche à l'arrivée, où que soit la cible.
	local flight = (target - position).Magnitude / Equilibrage.m1.vitesseProjectile
	task.delay(flight, function()
		if
			monster.health > 0
			and item.player.Character == item.humanoid.Parent
			and item.humanoid.Health > 0
		then
			damagePlayer(monster, item, scale, true)
		end
	end)
end

local function strikeCone(monster: Monster)
	local body, part = monster.body, monster.part
	local zone = Attaques.zoneCone(body.profil)
	local origin, direction = body.origin, body.direction
	for _, item in lookAround() do
		local position = item.position
		if
			not item.safe
			and atHeight(part, position)
			and Attaques.dansZone(
				zone,
				origin.X,
				origin.Z,
				direction.X,
				direction.Z,
				position.X,
				position.Z
			)
		then
			playVfx(monster, "attack", item.root)
			damagePlayer(monster, item, body.profil.cone.degats, false)
			applyEffect(monster, item, body.profil.cone.effet)
		end
	end
end

-- Ruée en ligne droite : chaque joueur sur la trajectoire n'est concerné qu'une fois, qu'il
-- esquive ou non.
local function advanceCharge(monster: Monster, attaque: Attaques.Attaque, now: number)
	local body, part = monster.body, monster.part
	local speed = Equilibrage.charge.vitesse * attaque.facteur
	local distance =
		math.min(body.travel, (math.min(now, attaque.finFrappe) - attaque.impacts[1]) * speed)
	if distance <= body.covered then
		return
	end
	local origin, direction = body.origin, body.direction
	local x, z = origin.X + direction.X * distance, origin.Z + direction.Z * distance
	local ground = groundAt(x, part.Position.Y, z)
	local y = if ground then ground + part.Size.Y / 2 else part.Position.Y
	local here = Vector3.new(x, y, z)
	part:PivotTo(CFrame.lookAt(here, here + direction))

	for _, item in lookAround() do
		local position = item.position
		if
			not body.touched[item.player]
			and not item.safe
			and atHeight(part, position)
			and Attaques.dansBalayage(
				body.profil,
				body.travel,
				origin.X,
				origin.Z,
				direction.X,
				direction.Z,
				body.covered,
				distance,
				position.X,
				position.Z
			)
		then
			body.touched[item.player] = true
			playVfx(monster, "attack", item.root)
			damagePlayer(monster, item, body.profil.charge.degats, false)
			applyEffect(monster, item, body.profil.charge.effet)
		end
	end
	body.covered = distance
end

-- Suivi à chaque image d'une attaque en cours.
local function progress(monster: Monster, now: number)
	local body, part = monster.body, monster.part
	if monster.health <= 0 or part.Parent == nil then
		cancelAttack(body)
		return
	end
	local control = attaques.controle(body.effects, now)
	if control.etourdi or control.gele then
		interrupt(body, "controle", now)
		return
	end
	local attaque = body.etat.attaque
	if attaque == nil then
		endAttack(body)
		return
	end
	-- Pendant la préparation d'une zone, un recul ne doit pas décaler le monstre de son marqueur.
	if attaque.genre ~= "m1" and now < attaque.impacts[1] then
		if (part.Position - body.origin).Magnitude > 0.05 then
			part:PivotTo(part.CFrame.Rotation + body.origin)
		end
		return
	end
	local due, finished = attaques.avancer(body.etat, now)
	for _ in due do
		if attaque.genre == "m1" then
			-- Un coup précédent de l'enchaînement a pu être paré : le monstre est alors étourdi.
			if attaques.controle(body.effects, now).etourdi then
				interrupt(body, "controle", now)
				return
			end
			strikeM1(monster)
		else
			clearMarker(body)
			if attaque.genre == "cone" then
				strikeCone(monster)
			end
		end
	end
	if attaque.genre == "charge" then
		advanceCharge(monster, attaque, now)
	end
	if finished then
		endAttack(body)
	elseif attaques.enRecuperation(body.etat, now) then
		part:SetAttribute("AnimState", "recover")
	end
end

-- Longueur réellement libre devant le monstre : ni eau, ni vide, ni zone sûre.
local function clearPath(part: Part, direction: Vector3, length: number): number
	local origin = part.Position
	local free = 0
	for step = 1, math.ceil(length / 2) do
		local distance = math.min(length, step * 2)
		local x, z = origin.X + direction.X * distance, origin.Z + direction.Z * distance
		if isSafe(x, z) or groundAt(x, origin.Y, z) == nil then
			break
		end
		free = distance
	end
	return free
end

local function launch(
	monster: Monster,
	genre: Attaques.Genre,
	item: Seen,
	now: number,
	factor: number
)
	local body, part = monster.body, monster.part
	local travel = 0
	if genre ~= "m1" then
		-- Orientation figée au début : le marqueur et la frappe partagent origine et direction.
		local flat = flatten(item.position - part.Position)
		if flat.Magnitude < 0.1 then
			flat = flatten(part.CFrame.LookVector)
		end
		local direction = flat.Unit
		if genre == "charge" then
			travel = clearPath(part, direction, body.profil.charge.longueur)
			if travel < Equilibrage.charge.trajetMin then
				body.etat.pretCharge = now + Equilibrage.charge.nouvelEssai
				return
			end
		end
		part:PivotTo(CFrame.lookAt(part.Position, part.Position + direction))
		body.origin, body.direction = part.Position, direction
	end
	local attaque = attaques.lancer(body.etat, body.profil, genre, now, factor, travel)
	body.targetId = item.player.UserId
	body.travel, body.covered = travel, 0
	table.clear(body.touched)
	if genre == "charge" then
		showMarker(
			body,
			Attaques.zoneCharge(body.profil, travel),
			attaque.preparation,
			body.profil.charge.effet
		)
	elseif genre == "cone" then
		showMarker(
			body,
			Attaques.zoneCone(body.profil),
			attaque.preparation,
			body.profil.cone.effet
		)
	end
	part:SetAttribute("AnimState", "idle")
	part:SetAttribute("AttackKind", genre)
	part:SetAttribute(
		"AttackVariant",
		(
			if genre == "charge"
				then body.profil.charge.variante
				elseif genre == "cone" then body.profil.cone.variante
				else nil
		) or ""
	)
	part:SetAttribute("AttackStart", Workspace:GetServerTimeNow())
	part:SetAttribute("AttackPrepare", attaque.preparation)
	part:SetAttribute("AttackDuration", attaque.duree)
	increment(part, "AttackCount")
	fighting[body] = monster
end

-- Déplace le monstre en le collant au sol ; il n'avance ni dans l'eau ni dans le vide.
local function move(monster: Monster, decision: MonsterAI.Decision)
	local part = monster.part
	local position = part.Position
	local x, z = position.X, position.Z
	local y = position.Y
	local moved = false
	if decision.x ~= x or decision.z ~= z then
		local ground = groundAt(decision.x, y, decision.z)
		if ground then
			x, z = decision.x, decision.z
			y = ground + part.Size.Y / 2
			moved = true
		end
	end
	local here = Vector3.new(x, y, z)
	local faceX, faceZ = decision.faceX, decision.faceZ
	if faceX and faceZ and (math.abs(faceX - x) > 0.1 or math.abs(faceZ - z) > 0.1) then
		local goal = CFrame.lookAt(here, Vector3.new(faceX, y, faceZ))
		if moved or goal.LookVector:Dot(part.CFrame.LookVector) < 0.995 then
			part:PivotTo(goal)
		end
	elseif moved then
		part:PivotTo(part.CFrame.Rotation + here)
	end
end

local function simulate(
	monster: Monster,
	seen: { Seen },
	now: number,
	dt: number,
	onHealed: (Monster) -> ()
)
	local part = monster.part
	local body = monster.body
	Attaques.purger(body.effects, now)
	local control = attaques.controle(body.effects, now)
	part:SetAttribute("Frozen", control.gele)
	part:SetAttribute(
		"SpeedFactor",
		if control.ralenti then Equilibrage.controles.ralentissement else 1
	)
	if control.etourdi or control.gele then
		-- Ni déplacement ni attaque.
		interrupt(body, "controle", now)
		part:SetAttribute("AnimState", "stunned")
		return
	end
	local attaque = body.etat.attaque
	if attaque and attaque.genre ~= "m1" then
		-- Charge ou cône : trajectoire et orientation figées jusqu'à la fin de la récupération.
		local state = "idle"
		if attaques.enRecuperation(body.etat, now) then
			state = "recover"
		elseif attaque.genre == "charge" and attaque.suivant > 1 then
			state = "run"
		end
		part:SetAttribute("AnimState", state)
		return
	end

	if part:GetAttribute("Flying") then
		-- Les oiseaux suivent leur trajectoire dans le ciel (WorldService), pas de poursuite au sol.
		return
	end
	local position = part.Position
	local targets: { MonsterAI.Target } = {}
	-- Faune pacifique : ne remarque personne tant qu'on ne l'a pas attaquée.
	local passive = part:GetAttribute("Passive") == true and body.brain.mode ~= "chase"
	local watched: { Seen } = if passive then {} else seen
	for _, item in watched do
		table.insert(targets, {
			id = item.player.UserId,
			x = item.position.X,
			z = item.position.Z,
			heightGap = item.position.Y - position.Y,
			safe = item.safe,
		})
	end
	local decision = ai.step(body.brain, {
		now = now,
		dt = dt * CombatService.skills.speedMultiplier(body.effects, now),
		x = position.X,
		z = position.Z,
		homeX = body.home.Position.X,
		homeZ = body.home.Position.Z,
		height = part.Size.Y,
		level = monster.level,
		boss = body.boss,
		targets = targets,
		reach = body.profil.m1.rayon,
		walkSpeed = body.walkSpeed,
		runSpeed = body.runSpeed,
		busy = attaque ~= nil,
		isSafe = isSafe,
		random = function(): number
			return random:NextNumber()
		end,
	})

	if decision.event == "reset" then
		cancelAttack(body)
		part:PivotTo(body.home)
		monster.health = monster.maxHealth
		onHealed(monster)
		part:SetAttribute("AnimState", "idle")
		return
	end
	move(monster, decision)
	-- Animation : publiée sur le Part, lue par le client (MonsterVisuals). Rien n'est décidé ici.
	local state = "idle"
	if flatten(part.Position - position).Magnitude > 0.05 then
		state = if body.brain.mode == "chase" then "run" else "walk"
	end
	part:SetAttribute("AnimState", state)

	if body.brain.mode ~= "chase" then
		body.engaged = false
		cancelAttack(body)
		return
	end
	if not body.engaged then
		body.engaged = true
		attaques.engager(body.etat, now)
	end
	local item = findSeen(seen, body.brain.targetId)
	if item == nil or item.safe or not atHeight(part, item.position) then
		return
	end
	local distance = flatten(item.position - part.Position).Magnitude
	local genre: Attaques.Genre? = attaques.choisir(body.etat, body.profil, control, distance, now)
	if genre then
		launch(monster, genre, item, now, attaques.facteur(control))
	end
end

-- Coup reçu d'un joueur : étourdissement léger ; la brûlure peut annuler une préparation.
local function onFoeHit(foe: CombatService.Foe, kind: CombatService.HitKind)
	local body = bodies[foe.part]
	if body == nil then
		return
	end
	if kind == "coup" then
		increment(body.part, "HitCount")
		interrupt(body, "coup", os.clock())
	elseif kind == "brulure" then
		interrupt(body, "brulure", os.clock())
	end
end

-- `monsters` est la liste vivante tenue par WorldService.
function MonsterService.start(
	monsters: { Monster },
	isContinent: boolean,
	onHealed: (Monster) -> ()
)
	continent = isContinent
	for _, item in Workspace:GetDescendants() do
		if item:IsA("SpawnLocation") then
			table.insert(spawnPoints, item.Position)
		end
	end
	CombatService.onFoeHit(onFoeHit)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for _, monster in fighting do
			progress(monster, now)
		end
	end)
	task.spawn(function()
		local previous = os.clock()
		while true do
			task.wait(MonsterAIData.tickSeconds)
			local now = os.clock()
			-- Borne le pas pour éviter les bonds après un à-coup du serveur.
			local dt = math.min(now - previous, 0.3)
			previous = now
			local seen = lookAround()
			for _, monster in monsters do
				if monster.health <= 0 then
					continue
				end
				local active = monster.body.brain.mode ~= "idle"
				if not active then
					local position = monster.part.Position
					for _, item in seen do
						local offset = item.position - position
						if offset.X ^ 2 + offset.Z ^ 2 < MonsterAIData.activeRadius ^ 2 then
							active = true
							break
						end
					end
				end
				if active then
					simulate(monster, seen, now, dt, onHealed)
				end
			end
		end
	end)
end

return MonsterService
