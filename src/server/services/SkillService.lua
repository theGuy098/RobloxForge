--!strict
-- Compétences côté serveur. Le client envoie seulement l'identifiant : le serveur vérifie classe,
-- niveau, énergie et recharge (Skills.lua), choisit les cibles (SkillTargeting.lua), applique
-- dégâts, soins et effets, puis annonce l'effet visuel aux clients proches.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArbreTechniques = require(Shared.logic.ArbreTechniques)
local ArmorData = require(Shared.data.ArmorData)
local SkillData = require(Shared.data.SkillData)
local SkillTargeting = require(Shared.logic.SkillTargeting)
local ServerConfig = require(Shared.data.ServerConfig)
local Skills = require(Shared.logic.Skills)
local AuditLog = require(script.Parent.AuditLog)
local CombatService = require(script.Parent.CombatService)
local ProgressionService = require(script.Parent.ProgressionService)
local VfxService = require(script.Parent.VfxService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local TICK_SECONDS = 0.25

local skills = CombatService.skills
-- Capacités des pièces d'armure : mêmes règles, instance séparée (énergie et recharges à part).
local armorSkills = Skills.new(ArmorData.skillData :: any)

local SkillService = {}

local casters: { [Player]: Skills.Caster } = {}
local armorCasters: { [Player]: Skills.Caster } = {}
-- Monstres portant des effets dans la durée, avec le joueur qui les a posés.
local burning: { [any]: { foe: CombatService.Foe, source: Player } } = {}

local function aliveParts(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or humanoid == nil or humanoid.Health <= 0 then
		return nil, nil
	end
	return root :: BasePart, humanoid
end

local function use(player: Player, skillId: string, slot: string?): any
	local armor = slot ~= nil
	local data = DataService.get(player)
	-- selene: allow(shadowing)
	local skills = if armor then armorSkills else skills
	-- selene: allow(shadowing)
	local casters = if armor then armorCasters else casters
	local def = skills.get(skillId)
	-- Technique de l'arbre de la marque : compétence donnée ou améliorée, relue du profil.
	local arbre = if not armor
			and data
			and (ServerConfig.features :: any).arbreMarque == true
		then ArbreTechniques.pour(data, skillId)
		else nil
	if arbre then
		skills, def = ArbreTechniques.moteur(arbre), arbre
	end
	if armor and data then
		-- La capacité doit être celle d'une pièce réellement portée à cet emplacement.
		local uid = if data.equipment then data.equipment[slot :: string] else nil
		local item = if uid then data.items[uid] else nil
		local piece = if item then ArmorData.piece(item.defId) else nil
		if piece == nil or piece.skillId ~= skillId or piece.slot ~= slot then
			return { ok = false, reason = "unavailable" }
		end
	end
	local root, humanoid = aliveParts(player)
	if data == nil or def == nil or root == nil or humanoid == nil then
		return { ok = false, reason = "unavailable" }
	end
	local now = os.clock()
	local caster = casters[player]
	if caster == nil then
		caster = skills.newCaster(now)
		casters[player] = caster
	end
	skills.regen(caster, now)

	local origin = root.Position
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)

	local foes =
		CombatService.foesNear(origin, SkillTargeting.reach(def, SkillData.rangeTolerance), player)
	local foePoints: { SkillTargeting.Foe } = {}
	for index, foe in foes do
		-- Les distances se mesurent jusqu'au bord du monstre, pas jusqu'à son centre.
		local offset =
			Vector3.new(foe.part.Position.X - origin.X, 0, foe.part.Position.Z - origin.Z)
		local length = offset.Magnitude
		local edge = if length > 0.01
			then offset.Unit * math.max(0.5, length - foe.part.Size.X / 2)
			else offset
		table.insert(foePoints, { index = index, x = origin.X + edge.X, z = origin.Z + edge.Z })
	end

	local allies: { { player: Player, root: BasePart, humanoid: Humanoid } } = {}
	local allyPoints: { SkillTargeting.Ally } = {}
	for _, other in Players:GetPlayers() do
		local otherRoot, otherHumanoid = aliveParts(other)
		if otherRoot and otherHumanoid then
			table.insert(allies, { player = other, root = otherRoot, humanoid = otherHumanoid })
			table.insert(allyPoints, {
				index = #allies,
				x = otherRoot.Position.X,
				z = otherRoot.Position.Z,
				ratio = otherHumanoid.Health / math.max(1, otherHumanoid.MaxHealth),
				self = other == player,
			})
		end
	end

	local plan = SkillTargeting.plan(
		skills,
		def,
		SkillData.rangeTolerance,
		{ x = origin.X, z = origin.Z },
		{ x = flat.X, z = flat.Z },
		foePoints,
		allyPoints
	)
	local casterEffects = CombatService.effectsOf(player)
	local ok, reason = skills.use(caster, {
		classId = if armor then "armure" elseif arbre then arbre.classId else (data.classId or ""),
		level = if armor or arbre then 1 else data.level,
		skillId = skillId,
		now = now,
		distance = plan.distance,
	}, casterEffects)
	if not ok then
		return { ok = false, reason = reason, resource = caster.resource }
	end

	local snapshot = ProgressionService.snapshotOf(player)
	local values = if snapshot then snapshot.values else {}
	local targetPart: BasePart? = nil
	local selfHealing = 0

	for _, index in plan.foes do
		local foe = foes[index]
		targetPart = targetPart or foe.part
		local outcome = skills.resolve(skillId, values, casterEffects, foe.effects, now)
		if outcome then
			selfHealing += outcome.selfHealing
			if #foe.effects > 0 then
				burning[foe.key] = { foe = foe, source = player }
			end
			local dealt = skills.mitigate(foe.effects, outcome.damage, now)
			if dealt > 0 or def.kind == "damage" then
				foe.damage(dealt, player)
			end
		end
	end
	for _, index in plan.allies do
		local ally = allies[index]
		targetPart = targetPart or ally.root
		local receiver = CombatService.effectsOf(ally.player)
		local outcome = skills.resolve(skillId, values, casterEffects, receiver, now)
		if outcome then
			CombatService.heal(ally.player, ally.humanoid, outcome.healing)
		end
	end
	CombatService.heal(player, humanoid, selfHealing)

	local ground = origin.Y - 2.8
	local aim = Vector3.new(plan.aim.x, ground, plan.aim.z)
	VfxService.broadcast({
		source = if armor then "armor" else "skill",
		key = if armor then "skill_" .. skillId:sub(8) else skillId,
		caster = root,
		casterPosition = origin,
		target = targetPart,
		targetPosition = if targetPart
			then targetPart.Position
			else Vector3.new(aim.X, origin.Y, aim.Z),
		area = aim,
	})

	return {
		ok = true,
		resource = caster.resource,
		cooldown = skills.cooldownRemaining(caster, skillId, now),
		hits = #plan.foes,
	}
end

-- Saignements, brûlures et régénérations.
local function tick()
	local now = os.clock()
	for key, entry in burning do
		local foe = entry.foe
		if not foe.alive() or #foe.effects == 0 or entry.source.Parent ~= Players then
			burning[key] = nil
			continue
		end
		local hurt = skills.tick(foe.effects, now)
		if hurt > 0 then
			foe.damage(skills.mitigate(foe.effects, hurt, now), entry.source)
		end
	end
	for _, player in Players:GetPlayers() do
		local effects = CombatService.effectsOf(player)
		if #effects == 0 then
			continue
		end
		local _, humanoid = aliveParts(player)
		if humanoid == nil then
			table.clear(effects)
			continue
		end
		local _, heal = skills.tick(effects, now)
		CombatService.heal(player, humanoid, heal)
	end
end

function SkillService.forget(player: Player)
	casters[player] = nil
	armorCasters[player] = nil
end

function SkillService.start()
	RemoteService.on("UseSkill", function(player: Player, skillId: string): any
		local result = use(player, skillId)
		if result.ok then
			AuditLog.record(
				"skill_used",
				{ userId = player.UserId, skill = skillId, hits = result.hits }
			)
		end
		return result
	end)
	RemoteService.on("UseArmorSkill", function(player: Player, slot: string): any
		local data = DataService.get(player)
		local uid = if data
				and data.equipment
				and type(slot) == "string"
			then data.equipment[slot]
			else nil
		local item = if uid and data then data.items[uid] else nil
		local piece = if item then ArmorData.piece(item.defId) else nil
		if piece == nil then
			return { ok = false, reason = "unavailable" }
		end
		local result = use(player, piece.skillId, slot)
		if result.ok then
			AuditLog.record(
				"armor_skill_used",
				{ userId = player.UserId, skill = piece.skillId, hits = result.hits }
			)
		end
		return result
	end)
	task.spawn(function()
		while true do
			task.wait(TICK_SECONDS)
			tick()
		end
	end)
end

return SkillService
