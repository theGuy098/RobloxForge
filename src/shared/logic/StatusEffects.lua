--!strict
-- Altérations d'état d'une entité (joueur ou monstre) : brûlure, gel, poison, étourdissement...
-- Logique pure : le temps (`now`, en secondes) est toujours fourni par l'appelant et le tirage de
-- chance est déjà fait en amont (`opts.lands`). Aucune horloge ni hasard ici : mêmes entrées, mêmes
-- sorties, donc tout est testable sous Lune. Le catalogue (shared/data/StatusData.lua) est lu ici.
-- Ce conteneur est indépendant de Skills.Effects : il ne lui est pas branché (voir le rapport).

local StatusData = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("StatusData")
		else "../data/StatusData"
)

export type Resistances = { [string]: number }

export type ApplyOptions = {
	-- Faux si le jet de chance a échoué (tiré par l'appelant). Absent = l'application réussit.
	lands: boolean?,
	-- Vrai si la cible est un boss : applique la règle `boss` du statut.
	boss: boolean?,
}

-- Une altération active : une seule par identifiant de statut dans un conteneur.
export type Instance = {
	id: string,
	source: any,
	appliedAt: number,
	expiresAt: number,
	-- Durée effective (après résistance, règle de boss et rendements décroissants).
	duration: number,
	stacks: number,
	nextTickAt: number,
}

-- Chaîne d'étourdissements successifs d'un statut à rendements décroissants.
export type Chain = {
	count: number,
	lastAt: number,
	immuneUntil: number,
}

export type Container = {
	items: { Instance },
	chains: { [string]: Chain },
	resistances: Resistances,
}

-- Événement périodique : `fraction` (de la vie maximum) et `flat` (points de vie) à appliquer
-- à la cible ; `kind` vaut "degats" ou "soin". La cible calcule fraction * vie max + flat.
export type TickEvent = {
	statusId: string,
	kind: string,
	fraction: number,
	flat: number,
	source: any,
}

export type Modifiers = {
	speedMul: number,
	damageTakenMul: number,
	canCast: boolean,
	canMove: boolean,
}

export type Listed = {
	id: string,
	name: string,
	category: string,
	remaining: number,
	stacks: number,
	dispellable: boolean,
}

local StatusEffects = {}

-- Facteur de durée des étourdissements successifs : 100 %, 50 %, puis 25 % pour tous les suivants.
StatusEffects.DIMINISHING = { 1, 0.5, 0.25 }
-- Au-delà de ce délai sans nouvel étourdissement, la chaîne repart à zéro.
StatusEffects.DIMINISHING_RESET = 15
-- Immunité aux étourdissements après une application réduite au rang 3 (et plus).
StatusEffects.DIMINISHING_IMMUNITY = 8
-- Une résistance ne peut pas dépasser 75 % : un personnage ne devient jamais totalement invulnérable.
StatusEffects.RESISTANCE_CAP = 0.75
-- Les boss subissent la moitié de la durée d'un statut à règle "halve".
StatusEffects.BOSS_HALVE = 0.5

-- Tolérance sur les comparaisons de temps flottant (évite de perdre un tick à la frontière).
local EPSILON = 1e-9

local byId: { [string]: any } = {}
for _, def in StatusData.list do
	-- Garde-fous de données : un statut invalide casse le chargement plutôt que de bloquer le combat.
	assert(byId[def.id] == nil, "statut en double : " .. def.id)
	assert(def.duration > 0, "durée invalide : " .. def.id)
	if def.tick ~= nil then
		assert(def.tick.interval > 0, "intervalle de tick invalide : " .. def.id)
	end
	byId[def.id] = def
end

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Résistances nettoyées : nombres finis, bornés entre 0 et le plafond ; le reste est ignoré.
local function sanitizeResistances(raw: Resistances?): Resistances
	local clean: Resistances = {}
	if raw == nil then
		return clean
	end
	for school, value in raw do
		if isFinite(value) then
			clean[school] = math.clamp(value, 0, StatusEffects.RESISTANCE_CAP)
		end
	end
	return clean
end

-- Instance active (non expirée) d'un statut, ou nil.
local function findActive(self: Container, statusId: string, now: number): Instance?
	for _, instance in self.items do
		if instance.id == statusId and now < instance.expiresAt then
			return instance
		end
	end
	return nil
end

-- Retire toutes les instances d'un statut (actives ou périmées).
local function removeId(self: Container, statusId: string)
	for index = #self.items, 1, -1 do
		if self.items[index].id == statusId then
			table.remove(self.items, index)
		end
	end
end

-- Modificateurs d'une instance au temps `now`, phase courante incluse.
local function resolve(def: any, instance: Instance, now: number): Modifiers
	local base = def.modifiers
	local result: Modifiers = {
		speedMul = base.speedMul or 1,
		damageTakenMul = base.damageTakenMul or 1,
		canCast = base.canCast ~= false,
		canMove = base.canMove ~= false,
	}
	if def.phases ~= nil and instance.duration > 0 then
		-- Part de durée écoulée : la première phase dont la borne n'est pas dépassée s'applique.
		local fraction = (now - instance.appliedAt) / instance.duration
		for _, phase in def.phases do
			if fraction < phase.untilFraction then
				if phase.speedMul ~= nil then
					result.speedMul = phase.speedMul
				end
				if phase.canMove ~= nil then
					result.canMove = phase.canMove
				end
				if phase.canCast ~= nil then
					result.canCast = phase.canCast
				end
				break
			end
		end
	end
	return result
end

-- Correspondance d'un filtre de nettoyage : nil = nocifs, texte = identifiant ou catégorie,
-- fonction = prédicat sur la définition du statut.
local function matches(def: any, filter: any): boolean
	if filter == nil then
		return def.category == "nocif"
	end
	if type(filter) == "string" then
		return def.id == filter or def.category == filter
	end
	if type(filter) == "function" then
		return filter(def) == true
	end
	return false
end

-- Les méthodes (apply, tick, modifiers, cleanse, list) sont celles du module : `conteneur:apply(...)`.
StatusEffects.__index = StatusEffects

function StatusEffects.new(resistances: Resistances?): Container
	local container = {
		items = {},
		chains = {},
		resistances = sanitizeResistances(resistances),
	}
	return setmetatable(container, StatusEffects) :: any
end

-- Définition d'un statut du catalogue, ou nil.
function StatusEffects.definition(statusId: any): any?
	if type(statusId) ~= "string" then
		return nil
	end
	return byId[statusId]
end

-- Applique un statut. Renvoie (true) ou (false, raison). Raisons possibles : "invalid_input",
-- "unknown_status", "missed", "boss_immune", "already_active", "immune_dr", "resisted".
-- Aucune modification de l'état en cas de refus.
function StatusEffects.apply(
	self: Container,
	statusId: any,
	source: any,
	now: any,
	opts: ApplyOptions?
): (boolean, string?)
	if type(statusId) ~= "string" or not isFinite(now) then
		return false, "invalid_input"
	end
	local def = byId[statusId]
	if def == nil then
		return false, "unknown_status"
	end
	local options: ApplyOptions = opts or {}
	if options.lands == false then
		return false, "missed"
	end
	local bossRule = if options.boss == true then def.boss else nil
	if bossRule ~= nil and bossRule.mode == "immune" then
		return false, "boss_immune"
	end

	local active = findActive(self, statusId, now)
	local policy = def.stacking.policy
	-- "ignore" : un statut déjà actif n'est jamais ré-appliqué (pas de cumul de contrôle).
	if active ~= nil and policy == "ignore" then
		return false, "already_active"
	end

	local duration: number = def.duration
	if bossRule ~= nil and bossRule.mode == "halve" then
		duration *= StatusEffects.BOSS_HALVE
	end
	-- Les bénéfiques ne sont jamais résistés : seul le nocif subit la résistance de son type.
	if def.category == "nocif" then
		duration *= 1 - (self.resistances[def.school] or 0)
	end

	local chain: Chain? = nil
	if def.diminishing then
		chain = self.chains[statusId]
		-- Une chaîne trop ancienne est oubliée : le prochain étourdissement repart à 100 %.
		if chain ~= nil and now - chain.lastAt > StatusEffects.DIMINISHING_RESET then
			self.chains[statusId] = nil
			chain = nil
		end
		if chain ~= nil and now < chain.immuneUntil then
			return false, "immune_dr"
		end
		local rank = if chain ~= nil then chain.count + 1 else 1
		duration *= StatusEffects.DIMINISHING[math.min(rank, #StatusEffects.DIMINISHING)]
	end

	if duration <= 0 then
		return false, "resisted"
	end

	-- Application : une charge de plus en "stack", sinon une seule charge.
	local stacks = 1
	if policy == "stack" and active ~= nil then
		stacks = math.min(def.stacking.max, active.stacks + 1)
	end

	if def.diminishing then
		local updated: Chain = chain or { count = 0, lastAt = now, immuneUntil = -math.huge }
		updated.count += 1
		updated.lastAt = now
		if updated.count >= 3 then
			-- Immunité une fois l'étourdissement réduit terminé, puis pendant 8 s.
			updated.immuneUntil = now + duration + StatusEffects.DIMINISHING_IMMUNITY
		end
		self.chains[statusId] = updated
	end

	if active ~= nil then
		-- Relancer conserve le rythme des ticks déjà en cours : la prochaine pulsation n'est pas repoussée.
		active.source = source
		active.appliedAt = now
		active.expiresAt = now + duration
		active.duration = duration
		active.stacks = stacks
	else
		-- Une instance périmée (non nettoyée par tick) ne doit pas survivre à la nouvelle.
		removeId(self, statusId)
		local interval = if def.tick ~= nil then def.tick.interval else 0
		local instance: Instance = {
			id = statusId,
			source = source,
			appliedAt = now,
			expiresAt = now + duration,
			duration = duration,
			stacks = stacks,
			nextTickAt = if def.tick ~= nil then now + interval else math.huge,
		}
		table.insert(self.items, instance)
	end
	return true, nil
end

-- Fait avancer le temps : renvoie les événements périodiques dus jusqu'à `now` (dans l'ordre) et
-- retire les statuts expirés. Idempotent : rappeler avec le même `now` ne renvoie rien de neuf.
function StatusEffects.tick(self: Container, now: any): { TickEvent }
	local events: { TickEvent } = {}
	if not isFinite(now) then
		return events
	end
	local index = 1
	while index <= #self.items do
		local instance = self.items[index]
		local def = byId[instance.id]
		if def.tick ~= nil then
			local limit = math.min(now, instance.expiresAt)
			while instance.nextTickAt <= limit + EPSILON do
				table.insert(events, {
					statusId = instance.id,
					kind = if def.tick.heal then "soin" else "degats",
					fraction = (def.tick.maxHealthFraction or 0) * instance.stacks,
					flat = (def.tick.flat or 0) * instance.stacks,
					source = instance.source,
				})
				instance.nextTickAt += def.tick.interval
			end
		end
		if now >= instance.expiresAt then
			table.remove(self.items, index)
		else
			index += 1
		end
	end
	return events
end

-- Modificateurs cumulés au temps `now`. Vitesse et dégâts reçus se multiplient ; une charge
-- supplémentaire accentue le malus (1 - (1 - m) x charges), sans jamais devenir négatif.
function StatusEffects.modifiers(self: Container, now: any): Modifiers
	local result: Modifiers = { speedMul = 1, damageTakenMul = 1, canCast = true, canMove = true }
	if not isFinite(now) then
		return result
	end
	for _, instance in self.items do
		if now < instance.expiresAt then
			local effect = resolve(byId[instance.id], instance, now)
			local stacks = instance.stacks
			result.speedMul *= math.max(0, 1 - (1 - effect.speedMul) * stacks)
			result.damageTakenMul *= math.max(0, 1 + (effect.damageTakenMul - 1) * stacks)
			if not effect.canCast then
				result.canCast = false
			end
			if not effect.canMove then
				result.canMove = false
			end
		end
	end
	return result
end

-- Retire les statuts dissipables correspondant au filtre (voir `matches`). Sans `now`, tous les
-- statuts présents sont considérés ; avec `now`, les statuts expirés sont ignorés. Renvoie les
-- identifiants retirés.
function StatusEffects.cleanse(self: Container, filter: any?, now: any?): { string }
	local removed: { string } = {}
	for index = #self.items, 1, -1 do
		local instance = self.items[index]
		local def = byId[instance.id]
		local live = now == nil or (isFinite(now) and now < instance.expiresAt)
		if live and def.dispellable and matches(def, filter) then
			table.insert(removed, 1, instance.id)
			table.remove(self.items, index)
		end
	end
	return removed
end

-- Statuts actifs au temps `now`, du plus ancien au plus récent, avec le temps restant (secondes).
function StatusEffects.list(self: Container, now: any): { Listed }
	local result: { Listed } = {}
	if not isFinite(now) then
		return result
	end
	for _, instance in self.items do
		if now < instance.expiresAt then
			local def = byId[instance.id]
			table.insert(result, {
				id = def.id,
				name = def.name,
				category = def.category,
				remaining = instance.expiresAt - now,
				stacks = instance.stacks,
				dispellable = def.dispellable,
			})
		end
	end
	return result
end

return StatusEffects
