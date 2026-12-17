--!strict
-- Point de rencontre du combat : les mondes déclarent leurs monstres, les compétences posent des
-- effets sur les joueurs, et tout coup reçu par un joueur passe ici (garde, bouclier, effet d'armure).
-- Les coups reçus par les monstres y sont signalés (interruption de leurs attaques).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CombatConfig = require(Shared.data.CombatConfig)
local Attaques = require(Shared.logic.monstres.Attaques)
local SkillData = require(Shared.data.SkillData)
local SkillTargeting = require(Shared.logic.SkillTargeting)
local Skills = require(Shared.logic.Skills)
local VfxRules = require(Shared.logic.VfxRules)
local ProgressionService = require(script.Parent.ProgressionService)
local VfxService = require(script.Parent.VfxService)

export type Foe = {
	-- Identité stable du monstre (sert à suivre les effets dans la durée).
	key: any,
	part: BasePart,
	effects: Skills.Effects,
	alive: () -> boolean,
	damage: (amount: number, player: Player) -> (),
	-- Faux si le monstre n'a pas encore engagé le combat (attaque surprise à distance).
	engaged: (() -> boolean)?,
}

-- "coup" : dégât direct ; "brulure" et "pulsation" : dégât dans la durée.
export type HitKind = "coup" | "brulure" | "pulsation"

local skills = Skills.new(SkillData)

-- Un dégât dans la durée passe par tick() puis damage() : on le distingue ainsi d'un coup direct.
local pulses: { [Skills.Effects]: HitKind } = setmetatable({}, { __mode = "k" }) :: any
local tickEffects = skills.tick
skills.tick = function(effects: Skills.Effects, now: any): (number, number)
	local burned = Attaques.brulurePrete(effects, now)
	local hurt, heal = tickEffects(effects, now)
	if hurt > 0 then
		pulses[effects] = if burned then "brulure" else "pulsation"
	end
	return hurt, heal
end

-- Les étourdissements posés hors de Skills (parade, finisher) n'ont pas les champs que tick()
-- compare : sans eux, la boucle des brûlures s'arrête sur une erreur.
local function complete(effects: Skills.Effects)
	for _, active in effects :: { any } do
		if active.interval == nil then
			active.interval, active.amount, active.nextTickAt = 0, 0, 0
		end
	end
end

local CombatService = {}
CombatService.skills = skills

local providers: { () -> { Foe } } = {}
local playerEffects: { [Player]: Skills.Effects } = {}
local hitListeners: { (foe: Foe, kind: HitKind) -> () } = {}

function CombatService.registerFoes(provider: () -> { Foe })
	table.insert(providers, provider)
end

function CombatService.onFoeHit(listener: (foe: Foe, kind: HitKind) -> ())
	table.insert(hitListeners, listener)
end

-- Copie de la cible dont les dégâts sont d'abord signalés aux écouteurs.
local function signalled(foe: Foe): Foe
	local copy = table.clone(foe)
	copy.damage = function(amount: number, player: Player)
		local kind: HitKind = pulses[foe.effects] or "coup"
		pulses[foe.effects] = nil
		complete(foe.effects)
		if foe.alive() then
			for _, listener in hitListeners do
				listener(foe, kind)
			end
		end
		foe.damage(amount, player)
	end
	return copy
end

function CombatService.foesNear(position: Vector3, radius: number): { Foe }
	local list: { Foe } = {}
	for _, provider in providers do
		for _, foe in provider() do
			local offset = foe.part.Position - position
			-- La largeur du monstre compte : un gros boss est touché par son bord.
			if
				foe.alive()
				and Vector3.new(offset.X, 0, offset.Z).Magnitude <= radius + foe.part.Size.X / 2
				and math.abs(offset.Y) <= 30
			then
				table.insert(list, signalled(foe))
			end
		end
	end
	return list
end

function CombatService.effectsOf(player: Player): Skills.Effects
	local effects = playerEffects[player]
	if effects == nil then
		effects = {}
		playerEffects[player] = effects
	end
	return effects :: Skills.Effects
end

function CombatService.forget(player: Player)
	playerEffects[player] = nil
end

-- Nombre d'unités de stat que représente la barre de vie entière d'un joueur.
function CombatService.healthPool(player: Player): number
	local level = math.max(1, ProgressionService.levelOf(player))
	return ProgressionService.referenceDamage(level) * CombatConfig.playerHealthInHits
end

function CombatService.heal(player: Player, humanoid: Humanoid, units: number)
	if units <= 0 or humanoid.Health <= 0 then
		return
	end
	local amount =
		SkillTargeting.toHealth(units, CombatService.healthPool(player), humanoid.MaxHealth)
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + amount)
end

local function armorVfx(humanoid: Humanoid, event: string)
	local character = humanoid.Parent
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local armorType = (character :: Instance):GetAttribute("ArmorType")
	VfxService.broadcast({
		source = "armor",
		key = VfxRules.armorEvent(event, if type(armorType) == "string" then armorType else nil),
		caster = root,
		casterPosition = root.Position,
		target = root,
		targetPosition = root.Position,
	})
end

-- `unavoidable` : l'invincibilité de l'esquive ne s'applique pas (M1 des monstres).
type Source = { part: BasePart, effects: Skills.Effects, unavoidable: boolean? }
local defense: ((player: Player, source: Source?) -> number)? = nil

-- Part des dégâts reçus après esquive, parade ou garde (0 à 1).
function CombatService.setDefense(callback: (player: Player, source: Source?) -> number)
	defense = callback
end

local function stunCount(effects: Skills.Effects): number
	local count = 0
	for _, active in effects do
		if active.type == "stun" then
			count += 1
		end
	end
	return count
end

-- Coup d'un monstre : `fraction` des points de vie maximum, avant garde et bouclier.
function CombatService.hitPlayer(
	player: Player,
	humanoid: Humanoid,
	fraction: number,
	source: Source?
)
	local stuns = if source then stunCount(source.effects) else 0
	local multiplier = if defense then defense(player, source) else 1
	if source then
		-- Une défense nulle sans parade (la parade étourdit la source) vient de l'esquive.
		if multiplier <= 0 and source.unavoidable and stunCount(source.effects) == stuns then
			multiplier = 1
		end
		complete(source.effects)
	end
	if multiplier <= 0 then
		armorVfx(humanoid, "block")
		return
	end
	fraction *= multiplier * (1 - ProgressionService.destinyBonus(player, "defense"))
	local effects = CombatService.effectsOf(player)
	local now = os.clock()
	local pool = CombatService.healthPool(player)
	local incoming = fraction * pool
	local hadShield = false
	for _, active in effects do
		if active.type == "shield" and active.amount > 0 and now < active.expiresAt then
			hadShield = true
		end
	end
	local taken = skills.mitigate(effects, incoming, now)
	-- TakeDamage respecte le champ de protection à la réapparition.
	humanoid:TakeDamage(SkillTargeting.toHealth(taken, pool, humanoid.MaxHealth))
	local event = "hit"
	if hadShield and taken > 0 then
		event = "break"
	elseif taken < incoming * 0.999 then
		event = "block"
	end
	armorVfx(humanoid, event)
end

Players.PlayerRemoving:Connect(function(player: Player)
	CombatService.forget(player)
end)

return CombatService
