--!strict
-- Le crime (PD §14.3) : innocent, suspect, criminel, prison. Tout tient dans `data.crime`, qui peut être
-- absent ou abîmé. `state`, `bounty` et `sentence` sont les champs du schéma ; les autres sont à ce module.
-- Aucun écu n'est créé ici : une prime n'est qu'un chiffre, sauf la part déposée par des victimes.

local DataSchema = require("./DataSchema")
local CrimeData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.CrimeData else "../data/CrimeData"
)

export type Record = {
	state: string,
	-- Prime affichée, en écus, part déposée comprise.
	bounty: number,
	-- Peine restante, en secondes de jeu.
	sentence: number,
	-- Écus réellement déposés par des victimes, en attente d'un chasseur.
	deposit: number,
	suspectLeft: number,
	-- Niveau au dernier crime : règle la prime, l'amende et la baisse.
	level: number,
	-- Fractions de seconde et d'écu pas encore comptées.
	decay: number,
	-- Victimes : identifiant (texte) vers jour du dernier meurtre compté.
	victims: { [string]: number },
	-- Peine : durée de départ, part déjà gagnée par le travail, reste d'une évasion, fraction de seconde.
	sentenceTotal: number,
	worked: number,
	owed: number,
	frac: number,
	-- Chasseur : contrat en cours et paies passées.
	hunt: any,
	-- Dernière seconde (Unix) où le prisonnier a été vu : son absence compte dans la peine.
	seenAt: number,
	-- Objets tombés, pas encore ramassés (voir DeathDrops).
	fallen: any,
}

local Crime = {}

local STATES = { innocent = true, suspect = true, criminel = true, prison = true }
local MAX = 1000000000

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end
Crime.finite = finite

local function count(value: any): number
	return if finite(value) then math.clamp(math.floor(value), 0, MAX) else 0
end

local function part(value: any): number
	return if finite(value) then math.clamp(value, 0, 1) else 0
end

-- Gain d'une heure au niveau donné (PD §16.2), entre les repères.
function Crime.hourly(level: number): number
	local points = CrimeData.hourly
	local at = if finite(level) then level else 1
	if at <= points[1].level then
		return points[1].ecus
	end
	for i = 2, #points do
		local low, high = points[i - 1], points[i]
		if at <= high.level then
			local t = (at - low.level) / (high.level - low.level)
			return math.floor(low.ecus + (high.ecus - low.ecus) * t)
		end
	end
	return points[#points].ecus
end

-- Copie propre de `data.crime`. N'écrit rien.
function Crime.read(data: any): Record
	local raw: any = if type(data) == "table" and type(data.crime) == "table"
		then data.crime
		else {}
	local victims: { [string]: number } = {}
	if type(raw.victims) == "table" then
		local kept = 0
		for key, day in raw.victims do
			if
				type(key) == "string"
				and #key <= 24
				and finite(day)
				and kept < CrimeData.victimsKept
			then
				victims[key] = day
				kept += 1
			end
		end
	end
	local bounty = count(raw.bounty)
	return {
		state = if STATES[raw.state] then raw.state else "innocent",
		bounty = bounty,
		sentence = count(raw.sentence),
		deposit = math.min(count(raw.deposit), bounty),
		suspectLeft = count(raw.suspectLeft),
		level = math.max(1, count(raw.level)),
		decay = part(raw.decay),
		victims = victims,
		sentenceTotal = count(raw.sentenceTotal),
		worked = count(raw.worked),
		owed = count(raw.owed),
		frac = part(raw.frac),
		hunt = if type(raw.hunt) == "table" then raw.hunt else nil,
		seenAt = if finite(raw.seenAt) then math.max(0, raw.seenAt) else 0,
		fallen = if type(raw.fallen) == "table" then raw.fallen else nil,
	}
end

function Crime.write(data: any, record: Record)
	if type(data) == "table" then
		data.crime = record
	end
end

-- Efface le mandat (la mémoire du chasseur et les objets tombés restent).
function Crime.clear(record: Record)
	record.state = "innocent"
	record.bounty, record.deposit, record.sentence = 0, 0, 0
	record.suspectLeft, record.decay, record.sentenceTotal = 0, 0, 0
	record.worked, record.owed, record.frac, record.seenAt = 0, 0, 0, 0
end

export type Witness = {
	userId: number,
	x: number,
	z: number,
	alive: boolean?,
	partyId: any,
	guildId: string?,
}

-- Qui a vu, en plus de la victime. Les complices (groupe, guilde) ne témoignent pas.
function Crime.witnesses(attacker: Witness, victim: Witness, others: { Witness }): { number }
	local seen: { number } = {}
	for _, other in others do
		local accomplice = (attacker.partyId ~= nil and other.partyId == attacker.partyId)
			or (
				attacker.guildId ~= nil
				and attacker.guildId ~= ""
				and other.guildId == attacker.guildId
			)
		local dx, dz = other.x - victim.x, other.z - victim.z
		if
			other.userId ~= attacker.userId
			and other.userId ~= victim.userId
			and other.alive ~= false
			and not accomplice
			and dx * dx + dz * dz <= CrimeData.witnessRadius ^ 2
		then
			table.insert(seen, other.userId)
		end
	end
	return seen
end

-- Une agression qui est un crime (voir Pvp.canHit) : l'innocent devient suspect.
function Crime.aggression(data: any, level: number): string
	local record = Crime.read(data)
	if record.state == "innocent" or record.state == "suspect" then
		record.state = "suspect"
		record.suspectLeft = CrimeData.suspectSeconds
		record.level = math.max(1, count(level))
		Crime.write(data, record)
	end
	return record.state
end

export type Murder = { victimId: number, level: number, witnesses: number?, day: number }

-- Un meurtre qui est un crime. Renvoie l'écart de prime. Tuer deux fois la même personne le même jour
-- n'ajoute rien (comptes doubles).
function Crime.murder(data: any, event: Murder): number
	local record = Crime.read(data)
	if record.state == "prison" or not finite(event.victimId) or not finite(event.day) then
		return 0
	end
	local level = math.max(1, count(event.level))
	record.state = "criminel"
	record.suspectLeft = 0
	record.level = level
	local key = string.format("%.0f", event.victimId)
	local added = 0
	local last = record.victims[key]
	-- Une prime déjà payée ne rend pas la victime « gratuite » : sans prime en cours, le meurtre compte.
	if last == nil or event.day > last or record.bounty == 0 then
		local seen = math.min(count(event.witnesses), CrimeData.witnessMax)
		local hourly = Crime.hourly(level)
		local raw =
			math.floor(hourly * CrimeData.murderHours * (1 + CrimeData.witnessBonus * seen) + 0.5)
		local room = math.max(0, hourly * CrimeData.bountyMaxHours + record.deposit - record.bounty)
		added = math.min(raw, room)
		record.bounty += added
		record.victims[key] = event.day
		local size, oldest = 0, nil :: string?
		for other, day in record.victims do
			size += 1
			if other ~= key and (oldest == nil or day < record.victims[oldest]) then
				oldest = other
			end
		end
		if size > CrimeData.victimsKept and oldest ~= nil then
			record.victims[oldest] = nil
		end
	end
	Crime.write(data, record)
	return added
end

-- Fait passer `seconds` de jeu (hors prison : voir Prison.tick). Renvoie vrai si l'état a changé.
function Crime.tick(data: any, seconds: number): boolean
	local record = Crime.read(data)
	if not finite(seconds) or seconds <= 0 then
		return false
	end
	if record.state == "suspect" then
		local due = record.decay + seconds
		local whole = math.floor(due)
		record.decay = due - whole
		record.suspectLeft = math.max(0, record.suspectLeft - whole)
		if record.suspectLeft == 0 then
			Crime.clear(record)
			Crime.write(data, record)
			return true
		end
	elseif record.state == "criminel" then
		local rate = Crime.hourly(record.level) * CrimeData.decayHoursPerHour / 3600
		local due = record.decay + rate * seconds
		local whole = math.floor(due)
		record.decay = due - whole
		-- La part de la ville baisse d'abord, celle des victimes ensuite.
		record.bounty = math.max(0, record.bounty - whole)
		record.deposit = math.min(record.deposit, record.bounty)
		if record.bounty == 0 then
			Crime.clear(record)
			Crime.write(data, record)
			return true
		end
	else
		return false
	end
	Crime.write(data, record)
	return false
end

function Crime.quoteFine(data: any): (number?, string?)
	local record = Crime.read(data)
	if record.state == "suspect" then
		return math.ceil(Crime.hourly(record.level) * CrimeData.suspectFineHours), nil
	end
	if record.state == "criminel" then
		return math.ceil(record.bounty * CrimeData.fineFactor), nil
	end
	return nil, if record.state == "prison" then "prison" else "nothing_due"
end

local function wallet(data: any): number?
	local ecus = type(data) == "table" and data.ecus
	return if finite(ecus) and ecus >= 0 then ecus else nil
end
Crime.wallet = wallet

-- L'amende efface tout. L'argent sort du jeu. Atomique.
function Crime.payFine(data: any): (number?, string?)
	local price, reason = Crime.quoteFine(data)
	if price == nil then
		return nil, reason
	end
	local ecus = wallet(data)
	if ecus == nil or ecus < price then
		return nil, "not_enough"
	end
	local record = Crime.read(data)
	Crime.clear(record)
	data.ecus = ecus - price
	Crime.write(data, record)
	return price, nil
end

local function amountOk(amount: any): boolean
	return finite(amount) and amount >= 1 and amount <= MAX and math.floor(amount) == amount
end

-- Le criminel dédommage une de ses victimes : la prime baisse d'autant, la victime en reçoit une part.
function Crime.repair(
	data: any,
	victimData: any,
	victimId: number,
	amount: number
): (number?, string?)
	local record = Crime.read(data)
	if record.state ~= "criminel" then
		return nil, "not_criminal"
	end
	if not amountOk(amount) or not finite(victimId) then
		return nil, "invalid"
	end
	if data == victimData or record.victims[string.format("%.0f", victimId)] == nil then
		return nil, "not_victim"
	end
	local ecus, theirs = wallet(data), wallet(victimData)
	if ecus == nil or theirs == nil then
		return nil, "invalid"
	end
	local paid = math.min(amount, record.bounty)
	if paid == 0 or ecus < paid then
		return nil, "not_enough"
	end
	local share = math.floor(paid * CrimeData.repairVictimShare)
	if share > 0 and theirs + share > DataSchema.LIMITS.counter then
		return nil, "victim_wallet_full"
	end
	record.bounty -= paid
	record.deposit = math.min(record.deposit, record.bounty)
	if record.bounty == 0 then
		Crime.clear(record)
	end
	data.ecus = ecus - paid
	victimData.ecus = theirs + share
	Crime.write(data, record)
	return paid, nil
end

-- Une victime ajoute de sa poche à la prime.
function Crime.deposit(
	criminalData: any,
	victimData: any,
	victimId: number,
	amount: number
): (number?, string?)
	local record = Crime.read(criminalData)
	if record.state ~= "criminel" then
		return nil, "not_criminal"
	end
	if not amountOk(amount) or amount < CrimeData.depositMin or not finite(victimId) then
		return nil, "invalid"
	end
	if criminalData == victimData or record.victims[string.format("%.0f", victimId)] == nil then
		return nil, "not_victim"
	end
	if record.deposit + amount > Crime.hourly(record.level) * CrimeData.depositMaxHours then
		return nil, "too_much"
	end
	local ecus = wallet(victimData)
	if ecus == nil or ecus < amount then
		return nil, "not_enough"
	end
	victimData.ecus = ecus - amount
	record.bounty += amount
	record.deposit += amount
	Crime.write(criminalData, record)
	return amount, nil
end

-- Ce que le monde fait de cet état : gardes, boutiques, prix.
function Crime.effects(
	data: any
): { guardsWatch: boolean, guardsHostile: boolean, pricesRefused: boolean }
	local state = Crime.read(data).state
	return {
		guardsWatch = state == "suspect",
		guardsHostile = state == "criminel",
		pricesRefused = state == "criminel",
	}
end

return Crime
