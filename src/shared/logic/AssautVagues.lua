--!strict
-- Vagues de monstres d'une ville attaquée (PD §19.1) : quelles espèces, combien, quel niveau, à quelle porte, et
-- quand les faire apparaître puis les retirer. Logique pure : la liste des espèces prêtes est donnée par
-- l'appelant (les mêmes sur tous les serveurs, tirage par graine sur l'identifiant de l'attaque).

local CityAttackData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.CityAttackData else "../data/CityAttackData"
)
local Seeded = (require :: any)(if game ~= nil then script.Parent.Seeded else "./Seeded")

local AssautVagues = {}

-- Plafond de monstres apparus pendant tout un assaut.
AssautVagues.MAX_MONSTERS = 24
-- Taille d'une vague : base pour un défenseur, +1 tous les deux défenseurs de plus, jusqu'au plafond.
AssautVagues.BASE = { 4, 5, 6 }
AssautVagues.CAP = { 6, 8, 10 }
-- Espèces différentes dans une vague.
AssautVagues.SPECIES_PER_WAVE = 2
-- Distance de la porte au-delà du rayon de la ville (hors de la zone sûre, en deçà de REACH_EXTRA).
AssautVagues.GATE_OUT = 80

-- Portes : -Z est le nord de la carte.
local GATES = {
	{ id = "nord", x = 0, z = -1 },
	{ id = "est", x = 1, z = 0 },
	{ id = "sud", x = 0, z = 1 },
	{ id = "ouest", x = -1, z = 0 },
}

export type Gate = { id: string, x: number, z: number }
export type Member = { species: string, level: number }

function AssautVagues.size(wave: number, players: number): number
	local base = AssautVagues.BASE[wave]
	if base == nil then
		return 0
	end
	local extra = math.floor((math.max(1, math.floor(players)) - 1) / 2)
	return math.min(AssautVagues.CAP[wave], base + extra)
end

-- Niveau d'une vague : la moyenne des défenseurs, bornée par la région, puis +1 par vague.
function AssautVagues.level(
	wave: number,
	levels: { number },
	minLevel: number,
	maxLevel: number
): number
	local sum, count = 0, 0
	for _, level in levels do
		sum += level
		count += 1
	end
	local average = if count > 0 then math.floor(sum / count) else minLevel
	return math.clamp(average, minLevel, maxLevel) + wave - 1
end

-- Les monstres d'une vague. `ready` = espèces dont le modèle est prêt ; vide : aucun monstre.
-- `already` = monstres déjà apparus pendant cet assaut.
function AssautVagues.members(
	attackId: string,
	wave: number,
	players: number,
	level: number,
	ready: { string },
	already: number
): { Member }
	local out: { Member } = {}
	local count = math.min(AssautVagues.size(wave, players), AssautVagues.MAX_MONSTERS - already)
	if count <= 0 or #ready == 0 then
		return out
	end
	local random = Seeded.new(`vague|{attackId}|{wave}`)
	local pool = table.clone(ready)
	local chosen: { string } = {}
	while #chosen < AssautVagues.SPECIES_PER_WAVE and #pool > 0 do
		table.insert(chosen, table.remove(pool, 1 + math.floor(random() * #pool)) :: string)
	end
	for index = 1, count do
		table.insert(out, { species = chosen[1 + (index - 1) % #chosen], level = level })
	end
	return out
end

-- La porte attaquée : la même sur tous les serveurs. `dry` écarte une porte sans sol (mer, lac) : on passe
-- alors à la suivante.
function AssautVagues.gate(
	attackId: string,
	townX: number,
	townZ: number,
	radius: number,
	dry: ((x: number, z: number) -> boolean)?
): Gate
	local random = Seeded.new(`porte|{attackId}`)
	local first = math.floor(random() * #GATES)
	local reach = radius + AssautVagues.GATE_OUT
	local function at(offset: number): Gate
		local side = GATES[1 + (first + offset) % #GATES]
		return { id = side.id, x = townX + side.x * reach, z = townZ + side.z * reach }
	end
	if dry ~= nil then
		for offset = 0, #GATES - 1 do
			local gate = at(offset)
			if dry(gate.x, gate.z) then
				return gate
			end
		end
	end
	return at(0)
end

-- Place du monstre numéro `index` autour de la porte : en rangs de six, 6 studs d'écart.
function AssautVagues.spot(gate: Gate, index: number): (number, number)
	local column = (index - 1) % 6
	local row = math.floor((index - 1) / 6)
	return gate.x + (column - 2.5) * 6, gate.z + (row - 0.5) * 6
end

-- Points de la bataille que vaut un monstre abattu : la vague entière vaut tous ses points.
function AssautVagues.points(wave: number, players: number, count: number): number
	local base = CityAttackData.WAVE_POINTS[wave]
	if base == nil or count <= 0 then
		return 0
	end
	return base * math.max(1, math.floor(players)) / count
end

----------------------------------------------------------------------------------------------------------
-- Suivi d'un assaut sur un serveur : quand poser une vague, quand tout retirer.

export type Tracker = { id: string, wave: number, spawned: number, open: boolean }
export type Order = { clear: boolean, wave: number? }

function AssautVagues.newTracker(): Tracker
	return { id = "", wave = 0, spawned = 0, open = false }
end

-- `battle` : { wave, lost } de CityAttack, ou nil hors de l'assaut. Modifie le suivi et dit quoi faire ;
-- `clear` s'exécute avant `wave`.
function AssautVagues.follow(tracker: Tracker, attackId: string, battle: any): Order
	local order: Order = { clear = false, wave = nil }
	if battle == nil or battle.lost then
		order.clear = tracker.open
		tracker.open = false
		return order
	end
	if tracker.id ~= attackId then
		order.clear = tracker.open
		tracker.id, tracker.wave, tracker.spawned, tracker.open = attackId, 0, 0, false
	end
	if battle.wave > tracker.wave then
		-- Un serveur en retard ne pose que la vague en cours.
		tracker.wave = battle.wave
		tracker.open = true
		order.wave = battle.wave
	end
	return order
end

return AssautVagues
