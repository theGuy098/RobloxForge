--!strict
-- Machine d'état d'un boss multi-phases : changements de phase selon les PV, enrage, invocations
-- d'adds, invulnérabilité pendant la transition. Logique pure (aucune API Roblox) : le temps est
-- fourni par l'appelant (`now`, en secondes) et les données viennent de shared/data/BossPhaseData.lua.
--
-- Une seule direction : la phase ne revient jamais en arrière, même si le boss se soigne.

export type Adds = {
	species: string, -- identifiant d'espèce du bestiaire, de la même zone que le boss
	count: number, -- adds invoqués à chaque vague
	cap: number, -- nombre maximal d'adds vivants à la fois
	every: number, -- secondes entre deux vagues
}

export type Phase = {
	from: number, -- fraction de PV (0 à 1] à partir de laquelle la phase est active ; 1 pour la première
	attacks: { string }, -- attaques disponibles dans cette phase
	attackSpeed: number, -- multiplicateur de cadence (1 = normal)
	transition: number, -- secondes d'invulnérabilité à l'entrée dans la phase
	enrageAfter: number?, -- secondes après l'entrée dans la phase avant l'enrage ; nil = pas d'enrage
	enrageDamage: number?, -- multiplicateur des dégâts infligés une fois enragé
	adds: Adds?,
	announce: string?, -- annonce affichée à l'entrée dans la phase
}

export type Def = { id: string, phases: { Phase } }

-- "phase" : changement de phase ; "enrage" : bonus de dégâts ; "summon" : invocation d'adds.
export type Event = {
	kind: string,
	phase: number,
	text: string?,
	endsAt: number?,
	species: string?,
	count: number?,
}

export type Modifiers = {
	attackSpeed: number,
	damageTaken: number, -- 0 pendant la transition (invulnérable), 1 sinon
	damageDealt: number,
}

export type Snapshot = {
	index: number,
	phaseStart: number,
	transitionEnd: number,
	enraged: boolean,
	nextSummon: number?,
	lastNow: number,
	hp: number,
}

export type Machine = {
	def: Def,
	index: number,
	phaseStart: number,
	transitionEnd: number,
	enraged: boolean,
	nextSummon: number?,
	lastNow: number,
	hp: number,
	onHealth: (self: Machine, hpFraction: number, now: number) -> { Event },
	onTick: (self: Machine, now: number, addsAlive: number?) -> { Event },
	currentAttacks: (self: Machine) -> { string },
	modifiers: (self: Machine, now: number?) -> Modifiers,
	reset: (self: Machine) -> (),
	serialize: (self: Machine) -> Snapshot,
}

-- Au-delà, la lecture de la fiche devient difficile à suivre : on limite volontairement.
local MAX_PHASES = 4

local BossPhases = {}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

-- Liste des défauts d'une définition (vide si elle est valide). Messages en français.
function BossPhases.problems(def: Def): { string }
	local problems: { string } = {}
	if type(def.id) ~= "string" or def.id == "" then
		table.insert(problems, "identifiant de boss manquant")
	end
	local count = #def.phases
	if count < 1 or count > MAX_PHASES then
		table.insert(problems, `{count} phases : il en faut entre 1 et {MAX_PHASES}`)
		return problems
	end

	-- Chaque seuil doit être strictement plus bas que le précédent, la première commence à 100 %.
	local previous = math.huge
	for index, phase in def.phases do
		local prefix = `phase {index} : `
		if not isFinite(phase.from) or phase.from <= 0 or phase.from > 1 then
			table.insert(problems, prefix .. "seuil de PV hors de ]0 ; 1]")
		elseif index == 1 and phase.from ~= 1 then
			table.insert(problems, prefix .. "la première phase doit commencer à 100 %")
		elseif phase.from >= previous then
			table.insert(problems, prefix .. "seuil pas strictement inférieur au précédent")
		end
		if isFinite(phase.from) then
			previous = phase.from
		end

		if #phase.attacks == 0 then
			table.insert(problems, prefix .. "aucune attaque disponible")
		end
		for _, attack in phase.attacks do
			if type(attack) ~= "string" or attack == "" then
				table.insert(problems, prefix .. "identifiant d'attaque vide")
			end
		end
		if not isFinite(phase.attackSpeed) or phase.attackSpeed <= 0 then
			table.insert(problems, prefix .. "cadence d'attaque non positive")
		end
		if not isFinite(phase.transition) or phase.transition < 0 then
			table.insert(problems, prefix .. "transition négative")
		end
		if
			phase.enrageAfter ~= nil and (not isFinite(phase.enrageAfter) or phase.enrageAfter <= 0)
		then
			table.insert(problems, prefix .. "délai d'enrage non positif")
		end
		if
			phase.enrageDamage ~= nil
			and (not isFinite(phase.enrageDamage) or phase.enrageDamage < 1)
		then
			table.insert(problems, prefix .. "bonus d'enrage inférieur à 1")
		end

		local adds = phase.adds
		if adds ~= nil then
			if type(adds.species) ~= "string" or adds.species == "" then
				table.insert(problems, prefix .. "espèce d'add manquante")
			end
			if
				not isFinite(adds.count)
				or adds.count < 1
				or math.floor(adds.count) ~= adds.count
			then
				table.insert(problems, prefix .. "nombre d'adds par vague : entier d'au moins 1")
			elseif not isFinite(adds.cap) or adds.cap < adds.count then
				table.insert(problems, prefix .. "plafond d'adds inférieur à une vague")
			end
			if not isFinite(adds.every) or adds.every <= 0 then
				table.insert(problems, prefix .. "délai entre vagues non positif")
			end
		end

		if phase.announce ~= nil and (type(phase.announce) ~= "string" or phase.announce == "") then
			table.insert(problems, prefix .. "annonce vide")
		end
	end
	return problems
end

local function build(def: Def, state: Snapshot): Machine
	return {
		def = def,
		index = state.index,
		phaseStart = state.phaseStart,
		transitionEnd = state.transitionEnd,
		enraged = state.enraged,
		nextSummon = state.nextSummon,
		lastNow = state.lastNow,
		hp = state.hp,
		onHealth = BossPhases.onHealth,
		onTick = BossPhases.onTick,
		currentAttacks = BossPhases.currentAttacks,
		modifiers = BossPhases.modifiers,
		reset = BossPhases.reset,
		serialize = BossPhases.serialize,
	}
end

local FRESH: Snapshot = {
	index = 1,
	phaseStart = 0,
	transitionEnd = 0,
	enraged = false,
	nextSummon = nil,
	lastNow = 0,
	hp = 1,
}

-- Crée la machine d'un boss au premier tour de combat (PV pleins, phase 1).
-- Lève une erreur si la définition est invalide : c'est une donnée à corriger, pas un cas normal.
function BossPhases.new(def: Def): Machine
	local problems = BossPhases.problems(def)
	assert(#problems == 0, `boss {tostring(def.id)} : {problems[1]}`)
	return build(def, table.clone(FRESH))
end

-- Entre dans la phase `index` à l'instant `now` : transition, enrage et premières invocations datés.
local function enter(self: Machine, index: number, now: number, events: { Event })
	local phase = self.def.phases[index]
	self.index = index
	self.phaseStart = now
	self.transitionEnd = now + phase.transition
	self.enraged = false
	self.nextSummon = if phase.adds then self.transitionEnd + phase.adds.every else nil
	table.insert(events, {
		kind = "phase",
		phase = index,
		text = phase.announce,
		endsAt = self.transitionEnd,
	})
end

-- Appelé à chaque changement de PV. Renvoie les événements produits (phase atteinte, au plus une).
-- Si les dégâts font sauter deux seuils d'un coup, on passe directement à la phase la plus basse
-- atteinte : une seule annonce, et les phases intermédiaires ne sont pas jouées.
function BossPhases.onHealth(self: Machine, hpFraction: number, now: number): { Event }
	local events: { Event } = {}
	if not isFinite(hpFraction) or not isFinite(now) then
		return events
	end
	self.hp = math.clamp(hpFraction, 0, 1)
	self.lastNow = math.max(self.lastNow, now)

	local target = self.index
	for index = self.index + 1, #self.def.phases do
		if self.hp <= self.def.phases[index].from then
			target = index
		end
	end
	if target > self.index then
		enter(self, target, now, events)
	end
	return events
end

-- Appelé à chaque tick serveur. Produit l'enrage (une fois par phase) et les vagues d'adds.
-- `addsAlive` : adds encore vivants de ce boss, pour respecter le plafond (0 par défaut).
function BossPhases.onTick(self: Machine, now: number, addsAlive: number?): { Event }
	local events: { Event } = {}
	if not isFinite(now) then
		return events
	end
	self.lastNow = math.max(self.lastNow, now)
	local phase = self.def.phases[self.index]

	local enrageAfter = phase.enrageAfter
	if enrageAfter ~= nil and not self.enraged and now >= self.phaseStart + enrageAfter then
		self.enraged = true
		table.insert(events, { kind = "enrage", phase = self.index })
	end

	local adds = phase.adds
	local nextSummon = self.nextSummon
	-- Pas de vague pendant la transition : le boss est invulnérable et annonce sa phase.
	if adds ~= nil and nextSummon ~= nil and now >= nextSummon and now >= self.transitionEnd then
		-- Pas de rattrapage : après un long trou (boss hors zone), une seule vague est jouée.
		self.nextSummon = now + adds.every
		local alive = math.max(0, addsAlive or 0)
		local count = math.min(adds.count, adds.cap - alive)
		if count > 0 then
			table.insert(events, {
				kind = "summon",
				phase = self.index,
				species = adds.species,
				count = count,
			})
		end
	end
	return events
end

-- Attaques disponibles dans la phase courante (copie, on peut la modifier sans effet de bord).
function BossPhases.currentAttacks(self: Machine): { string }
	return table.clone(self.def.phases[self.index].attacks)
end

-- Multiplicateurs de la phase courante. `now` absent : on prend le dernier instant connu.
function BossPhases.modifiers(self: Machine, now: number?): Modifiers
	local phase = self.def.phases[self.index]
	local moment = if now ~= nil and isFinite(now) then now else self.lastNow
	local invulnerable = moment < self.transitionEnd
	return {
		attackSpeed = phase.attackSpeed,
		damageTaken = if invulnerable then 0 else 1,
		damageDealt = if self.enraged then (phase.enrageDamage or 1) else 1,
	}
end

-- Remet le boss dans son état initial (wipe, respawn).
function BossPhases.reset(self: Machine)
	local fresh = table.clone(FRESH)
	self.index = fresh.index
	self.phaseStart = fresh.phaseStart
	self.transitionEnd = fresh.transitionEnd
	self.enraged = fresh.enraged
	self.nextSummon = fresh.nextSummon
	self.lastNow = fresh.lastNow
	self.hp = fresh.hp
end

-- État sérialisable (que des nombres, booléens et nil), à sauvegarder ou transmettre.
function BossPhases.serialize(self: Machine): Snapshot
	return {
		index = self.index,
		phaseStart = self.phaseStart,
		transitionEnd = self.transitionEnd,
		enraged = self.enraged,
		nextSummon = self.nextSummon,
		lastNow = self.lastNow,
		hp = self.hp,
	}
end

-- Recrée une machine à partir d'un état sauvegardé. Renvoie nil et la raison si l'état ne
-- correspond pas à la définition (phase inexistante, valeur non finie) : on ne devine rien.
function BossPhases.restore(def: Def, data: Snapshot): (Machine?, string?)
	local problems = BossPhases.problems(def)
	if #problems > 0 then
		return nil, problems[1]
	end
	if type(data) ~= "table" then
		return nil, "état absent"
	end
	if not isFinite(data.index) or math.floor(data.index) ~= data.index then
		return nil, "numéro de phase invalide"
	end
	if data.index < 1 or data.index > #def.phases then
		return nil, "phase inexistante pour ce boss"
	end
	if
		not isFinite(data.phaseStart)
		or not isFinite(data.transitionEnd)
		or not isFinite(data.lastNow)
	then
		return nil, "instants non finis"
	end
	if not isFinite(data.hp) or data.hp < 0 or data.hp > 1 then
		return nil, "PV hors de [0 ; 1]"
	end
	if type(data.enraged) ~= "boolean" then
		return nil, "état d'enrage invalide"
	end
	if data.nextSummon ~= nil and not isFinite(data.nextSummon) then
		return nil, "prochaine invocation non finie"
	end
	return build(def, table.clone(data)), nil
end

return BossPhases
