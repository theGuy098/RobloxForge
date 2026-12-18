--!strict
-- Mannequin d'entraînement : compte les dégâts reçus, calcule le DPS glissant (5 s et 15 s), la durée
-- du combat et le record d'un coup, puis se réinitialise seul après une période d'inactivité.
-- Il ne meurt jamais : la barre de vie est purement cosmétique (elle se vide puis se remplit en boucle).
-- Logique pure : l'horloge est injectée en secondes, sans lecture de Roblox.

local ItemCompare = require("./ItemCompare")

local TrainingDummy = {}

local formatNumber = ItemCompare.formatNumber

export type Config = {
	resetAfter: number, -- secondes sans coup avant réinitialisation automatique
	shortWindow: number, -- fenêtre du DPS court (secondes)
	longWindow: number, -- fenêtre du DPS long (secondes)
	barHealth: number, -- valeur fictive de la barre de vie (cosmétique)
}

export type Event = {
	kind: string, -- "hit" | "record" | "reset" | "invalid"
	damage: number?,
	total: number?,
	report: string?,
	reason: string?,
}

export type Snapshot = {
	total: number,
	hits: number,
	maxHit: number,
	dps5: number,
	dps15: number,
	combatSeconds: number,
	barPercent: number,
}

export type Dummy = {
	config: Config,
	total: number,
	hits: number,
	maxHit: number,
	startedAt: number?,
	lastHitAt: number?,
	log: { { time: number, damage: number } },
	hit: (self: Dummy, damage: number, now: number) -> { Event },
	tick: (self: Dummy, now: number) -> { Event },
	snapshot: (self: Dummy, now: number) -> Snapshot,
}

TrainingDummy.DEFAULTS = {
	resetAfter = 8,
	shortWindow = 5,
	longWindow = 15,
	barHealth = 1000,
}

local function isFinite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- Valeur de configuration valide, sinon la valeur par défaut.
local function positiveOr(value: any, fallback: number): number
	if isFinite(value) and value > 0 then
		return value
	end
	return fallback
end

-- Crée un mannequin. Les valeurs absentes ou invalides de `config` reprennent les valeurs par défaut.
function TrainingDummy.new(config: any?): Dummy
	local source = if type(config) == "table" then config else {}
	local shortWindow = positiveOr(source.shortWindow, TrainingDummy.DEFAULTS.shortWindow)
	local longWindow = positiveOr(source.longWindow, TrainingDummy.DEFAULTS.longWindow)
	-- Une fenêtre longue plus courte que la courte n'aurait pas de sens : on l'aligne.
	longWindow = math.max(longWindow, shortWindow)
	local resolved: Config = {
		resetAfter = positiveOr(source.resetAfter, TrainingDummy.DEFAULTS.resetAfter),
		shortWindow = shortWindow,
		longWindow = longWindow,
		barHealth = positiveOr(source.barHealth, TrainingDummy.DEFAULTS.barHealth),
	}

	local dummy = {
		config = resolved,
		total = 0,
		hits = 0,
		maxHit = 0,
		startedAt = nil,
		lastHitAt = nil,
		log = {},
	} :: Dummy

	local function clear(self: Dummy)
		self.total = 0
		self.hits = 0
		self.maxHit = 0
		self.startedAt = nil
		self.lastHitAt = nil
		table.clear(self.log)
	end

	-- DPS sur une fenêtre : dégâts des coups de la fenêtre divisés par la durée écoulée, bornée par la
	-- fenêtre et d'au moins 1 s (évite un DPS énorme sur le tout premier coup).
	local function windowDps(self: Dummy, now: number, window: number): number
		if self.startedAt == nil then
			return 0
		end
		local sum = 0
		for _, entry in self.log do
			if entry.time > now - window and entry.time <= now then
				sum += entry.damage
			end
		end
		local elapsed = math.min(window, math.max(1, now - self.startedAt))
		return sum / elapsed
	end

	function dummy.tick(self: Dummy, now: number): { Event }
		if not isFinite(now) then
			return { { kind = "invalid", reason = "time" } }
		end
		if self.lastHitAt ~= nil and now - self.lastHitAt >= self.config.resetAfter then
			local report = TrainingDummy.report(self)
			clear(self)
			return { { kind = "reset", report = report } }
		end
		return {}
	end

	function dummy.hit(self: Dummy, damage: number, now: number): { Event }
		if not isFinite(damage) or damage < 0 or not isFinite(now) then
			return { { kind = "invalid", reason = "value" } }
		end
		if self.lastHitAt ~= nil and now < self.lastHitAt then
			return { { kind = "invalid", reason = "time_backwards" } }
		end

		-- Réinitialisation d'abord : un coup après une longue pause commence un nouveau combat.
		local events = self:tick(now)

		self.startedAt = self.startedAt or now
		self.lastHitAt = now
		self.total += damage
		self.hits += 1
		table.insert(self.log, { time = now, damage = damage })
		-- Seules les entrées de la plus longue fenêtre servent encore : on élague le reste.
		while #self.log > 0 and self.log[1].time <= now - self.config.longWindow do
			table.remove(self.log, 1)
		end

		table.insert(events, { kind = "hit", damage = damage, total = self.total })
		if damage > self.maxHit then
			self.maxHit = damage
			table.insert(events, { kind = "record", damage = damage })
		end
		return events
	end

	function dummy.snapshot(self: Dummy, now: number): Snapshot
		local at = if isFinite(now) then now else (self.lastHitAt or 0)
		local start = self.startedAt
		local combat = if start ~= nil and self.lastHitAt ~= nil then self.lastHitAt - start else 0
		-- Barre cosmétique : elle se vide au fil des dégâts et se remplit à chaque multiple de barHealth.
		local barHealth = self.config.barHealth
		local remainder = self.total % barHealth
		return {
			total = self.total,
			hits = self.hits,
			maxHit = self.maxHit,
			dps5 = windowDps(self, at, self.config.shortWindow),
			dps15 = windowDps(self, at, self.config.longWindow),
			combatSeconds = combat,
			barPercent = (barHealth - remainder) / barHealth * 100,
		}
	end

	return dummy
end

-- Texte en français du combat en cours (ou du dernier combat, avant réinitialisation).
function TrainingDummy.report(dummy: Dummy): string
	if dummy.hits == 0 or dummy.lastHitAt == nil then
		return "Mannequin : aucun coup reçu."
	end
	local snapshot = dummy:snapshot(dummy.lastHitAt)
	return `Mannequin : {snapshot.hits} coup(s), {formatNumber(snapshot.total, 0)} dégâts en {formatNumber(
		snapshot.combatSeconds,
		0
	)} s. ` .. `Maximum : {formatNumber(snapshot.maxHit, 0)}. ` .. `DPS sur {formatNumber(
		dummy.config.shortWindow,
		0
	)} s : {formatNumber(snapshot.dps5)}, ` .. `sur {formatNumber(dummy.config.longWindow, 0)} s : {formatNumber(
		snapshot.dps15
	)}.`
end

return TrainingDummy
