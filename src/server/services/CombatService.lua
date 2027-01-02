--!strict
-- Point de rencontre du combat : les mondes déclarent leurs monstres, les compétences posent des
-- effets sur les joueurs, et tout coup reçu par un joueur passe ici (esquive, garde, armure, bouclier).
-- Les coups reçus par les monstres y sont signalés (interruption de leurs attaques).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArmorData = require(Shared.data.ArmorData)
local CombatConfig = require(Shared.data.CombatConfig)
local ArmorDefense = require(Shared.logic.ArmorDefense)
local Attaques = require(Shared.logic.monstres.Attaques)
local SkillData = require(Shared.data.SkillData)
local SkillTargeting = require(Shared.logic.SkillTargeting)
local Soin = require(Shared.logic.combat.Soin)
local Skills = require(Shared.logic.Skills)
local VfxRules = require(Shared.logic.VfxRules)
local ProgressionService = require(script.Parent.ProgressionService)
local VfxService = require(script.Parent.VfxService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

export type Foe = {
	-- Identité stable du monstre (sert à suivre les effets dans la durée).
	key: any,
	part: BasePart,
	effects: Skills.Effects,
	alive: () -> boolean,
	damage: (amount: number, player: Player) -> (),
	-- Faux si le monstre n'a pas encore engagé le combat (attaque surprise à distance).
	engaged: (() -> boolean)?,
	-- Cible humaine (PvpService) : ni recul ni étourdissement posés de l'extérieur, `struck` décide de tout.
	player: Player?,
	-- Remplace `damage` quand la cible doit connaître la nature du coup.
	struck: ((amount: number, player: Player, kind: HitKind) -> ())?,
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

-- Dernier coup reçu par chaque joueur : la mort lit ici sa cause.
export type Blow = { kind: "monster" | "player", userId: number?, at: number, lethal: boolean }
local lastBlows: { [Player]: Blow } = {}

type PlayerFoes = (attacker: Player, position: Vector3, radius: number) -> { Foe }
local playerFoes: PlayerFoes? = nil

function CombatService.registerFoes(provider: () -> { Foe })
	table.insert(providers, provider)
end

-- Cibles humaines, fournies par PvpService et seulement par lui : sans fournisseur, aucun joueur n'en touche un autre.
function CombatService.setPlayerFoes(provider: PlayerFoes?)
	playerFoes = provider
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
		local struck = foe.struck
		if struck then
			struck(amount, player, kind)
		else
			foe.damage(amount, player)
		end
	end
	return copy
end

-- Annonce que le prochain dégât sur cette cible vient d'un effet dans la durée, pas d'un coup :
-- il n'interrompt pas l'attaque du monstre.
function CombatService.pulse(foe: Foe)
	pulses[foe.effects] = "pulsation"
end

-- `attacker` : le joueur qui frappe. Sans lui, seuls les monstres sont renvoyés.
function CombatService.foesNear(position: Vector3, radius: number, attacker: Player?): { Foe }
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
	if attacker and playerFoes then
		-- Une panne du combat entre joueurs ne doit pas empêcher de frapper un monstre.
		local ok, foes = pcall(playerFoes, attacker, position, radius)
		if ok then
			for _, foe in foes do
				table.insert(list, signalled(foe))
			end
		else
			warn("[CombatService] cibles joueurs : " .. tostring(foes))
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
	lastBlows[player] = nil
end

function CombatService.lastBlow(player: Player): Blow?
	return lastBlows[player]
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
	humanoid.Health = Soin.vie(humanoid.Health, humanoid.MaxHealth, amount)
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

-- `unavoidable` est ignoré depuis le blocage 10 du plan : l'esquive protège de toutes les attaques.
type Source = { part: BasePart, effects: Skills.Effects, unavoidable: boolean? }
local defense: ((player: Player, source: Source?) -> number)? = nil

-- Part des dégâts reçus après esquive, parade ou garde (0 à 1).
function CombatService.setDefense(callback: (player: Player, source: Source?) -> number)
	defense = callback
end

-- Part des dégâts retirée par l'armure portée (0 à ArmorDefense.MAX).
function CombatService.armorOf(player: Player): number
	return ArmorDefense.reduction(DataService.get(player), ArmorData.piece)
end

export type HitOptions = {
	-- Points de vie au-dessous desquels ce coup ne descend pas (duel, arrestation).
	floor: number?,
	-- Le joueur qui frappe ; absent pour un monstre.
	attacker: Player?,
}

-- Tout coup reçu par un joueur : `fraction` des points de vie maximum, avant esquive, garde, armure et bouclier.
-- Renvoie les points de vie réellement perdus (0 : esquivé, paré, absorbé ou refusé).
function CombatService.hitPlayer(
	player: Player,
	humanoid: Humanoid,
	fraction: number,
	source: Source?,
	options: HitOptions?
): number
	-- Un mort ne meurt pas deux fois, et un nombre abîmé ne vide pas une barre de vie.
	if humanoid.Health <= 0 or fraction ~= fraction or fraction <= 0 or fraction == math.huge then
		return 0
	end
	local multiplier = if defense then defense(player, source) else 1
	if source then
		complete(source.effects)
	end
	if multiplier <= 0 then
		armorVfx(humanoid, "block")
		return 0
	end
	fraction *= multiplier * (1 - ProgressionService.destinyBonus(player, "defense"))
	fraction *= 1 - CombatService.armorOf(player)
	fraction *= 1 - (tonumber(player:GetAttribute("RepasEndurance")) or 0)
	-- Arbre de la marque : Endurance des nœuds, et défaut de certaines clefs (ArbreEffets).
	fraction *= 1 - (tonumber(player:GetAttribute("ArbreEndurance")) or 0)
	fraction *= 1 + (tonumber(player:GetAttribute("ArbreSubis")) or 0)
	-- Éveil (drapeau `eveil`) : coups des monstres seulement, avec une arme du groupe en main.
	local character = humanoid.Parent
	if character and not (options and options.attacker) then
		local held = tostring(character:GetAttribute("WeaponCategory"))
		fraction *= 1 - (tonumber(player:GetAttribute("EveilGarde_" .. held)) or 0)
	end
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
	local before = humanoid.Health
	local loss = SkillTargeting.toHealth(taken, pool, humanoid.MaxHealth)
	local floor = options and options.floor
	if floor then
		loss = math.min(loss, math.max(0, before - floor))
	end
	-- TakeDamage respecte le champ de protection à la réapparition.
	humanoid:TakeDamage(loss)
	local attacker = options and options.attacker
	lastBlows[player] = {
		kind = if attacker then "player" else "monster",
		userId = attacker and attacker.UserId,
		at = now,
		lethal = humanoid.Health <= 0,
	}
	local event = "hit"
	if hadShield and taken > 0 then
		event = "break"
	elseif taken < incoming * 0.999 then
		event = "block"
	end
	armorVfx(humanoid, event)
	local lost = math.max(0, before - humanoid.Health)
	pcall(SuccesEnvois.subi, player, lost / humanoid.MaxHealth * pool, source, attacker)
	return lost
end

Players.PlayerRemoving:Connect(function(player: Player)
	CombatService.forget(player)
end)

return CombatService
