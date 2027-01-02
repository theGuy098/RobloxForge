--!strict
-- Chasseurs de primes (PD §14.3). Un contrat pris au tableau, une capture, une paie au plus.
-- Aucun écu n'est créé : la part « de la ville » est saisie sur le criminel, la part des victimes était déjà
-- mise de côté. Logique pure ; `day` est le numéro du jour, `now` l'horloge du serveur.

local DataSchema = require("./DataSchema")
local Crime = require("./Crime")
local Prison = require("./Prison")
local CrimeData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.CrimeData else "../data/CrimeData"
)

export type Person = {
	userId: number,
	level: number,
	partyId: any,
	guildId: string?,
}

export type Entry = { userId: number, level: number, bounty: number }

local Bounty = {}

local finite = Crime.finite

local function key(userId: number): string
	return string.format("%.0f", userId)
end

-- Mémoire du chasseur, propre et bornée (les vieilles paies s'oublient).
local function huntOf(record: any, day: number)
	local raw: any = record.hunt or {}
	local hunt = {
		day = if finite(raw.day) then raw.day else day,
		count = if finite(raw.count) then math.max(0, raw.count) else 0,
		earned = if finite(raw.earned) then math.max(0, raw.earned) else 0,
		paid = {} :: { [string]: number },
		target = if finite(raw.target) then raw.target else nil,
		until_ = if finite(raw.until_) then raw.until_ else nil,
	}
	-- Une horloge qui recule ne rouvre pas le plafond du jour.
	if day > hunt.day or hunt.day > day + CrimeData.samePairDays then
		hunt.day, hunt.count, hunt.earned = day, 0, 0
	end
	if type(raw.paid) == "table" then
		for target, at in raw.paid do
			if
				type(target) == "string"
				and finite(at)
				and math.abs(day - at) < CrimeData.samePairDays
			then
				hunt.paid[target] = at
			end
		end
	end
	return hunt
end

local function accomplices(a: Person, b: Person): boolean
	return (a.partyId ~= nil and a.partyId == b.partyId)
		or (a.guildId ~= nil and a.guildId ~= "" and a.guildId == b.guildId)
end

-- Le tableau de la Tour : les criminels, les plus grosses primes d'abord.
function Bounty.board(criminals: { { userId: number, level: number, data: any } }): { Entry }
	local list: { Entry } = {}
	for _, person in criminals do
		local record = Crime.read(person.data)
		if record.state == "criminel" and record.bounty > 0 then
			table.insert(
				list,
				{ userId = person.userId, level = person.level, bounty = record.bounty }
			)
		end
	end
	table.sort(list, function(a, b)
		if a.bounty ~= b.bounty then
			return a.bounty > b.bounty
		end
		return a.userId < b.userId
	end)
	while #list > CrimeData.boardSize do
		table.remove(list)
	end
	return list
end

function Bounty.take(
	hunterData: any,
	hunter: Person,
	targetData: any,
	target: Person,
	now: number,
	day: number
): (boolean, string?)
	if not finite(now) or not finite(day) or not finite(target.userId) then
		return false, "invalid"
	end
	if hunter.userId == target.userId or hunterData == targetData then
		return false, "self"
	end
	if accomplices(hunter, target) then
		return false, "accomplice"
	end
	local record = Crime.read(hunterData)
	if record.state ~= "innocent" then
		return false, "not_innocent"
	end
	if Crime.read(targetData).state ~= "criminel" then
		return false, "not_criminal"
	end
	local hunt = huntOf(record, day)
	hunt.target, hunt.until_ = target.userId, now + CrimeData.contractSeconds
	record.hunt = hunt
	Crime.write(hunterData, record)
	return true, nil
end

function Bounty.hasContract(hunterData: any, targetId: number, now: number): boolean
	local hunt = Crime.read(hunterData).hunt
	return hunt ~= nil
		and hunt.target == targetId
		and finite(hunt.until_)
		and finite(now)
		and now < hunt.until_
end

export type Claim = { paid: number, sentence: number, refusal: string?, cut: number }

-- Le chasseur sous contrat a fait tomber sa cible. Elle va en prison ; il est payé si aucune protection ne
-- s'y oppose (`refusal` : pair, level_gap, daily_count, daily_ecus). Tout est calculé avant d'écrire.
function Bounty.claim(
	hunterData: any,
	hunter: Person,
	targetData: any,
	target: Person,
	now: number,
	day: number
): (Claim?, string?)
	if not finite(day) or not finite(hunter.level) or not finite(target.level) then
		return nil, "invalid"
	end
	if hunterData == targetData or hunter.userId == target.userId then
		return nil, "self"
	end
	if accomplices(hunter, target) then
		return nil, "accomplice"
	end
	if not Bounty.hasContract(hunterData, target.userId, now) then
		return nil, "no_contract"
	end
	local mine, theirs = Crime.read(hunterData), Crime.read(targetData)
	if mine.state ~= "innocent" then
		return nil, "not_innocent"
	end
	if theirs.state ~= "criminel" or theirs.bounty <= 0 then
		return nil, "not_criminal"
	end
	local myEcus, theirEcus = Crime.wallet(hunterData), Crime.wallet(targetData)
	if myEcus == nil or theirEcus == nil then
		return nil, "invalid"
	end

	local hunt = huntOf(mine, day)
	local room = math.floor(Crime.hourly(hunter.level) * CrimeData.ecusPerDayHours) - hunt.earned
	local refusal: string? = nil
	if hunt.paid[key(target.userId)] ~= nil then
		refusal = "pair"
	elseif hunter.level - target.level > CrimeData.maxLevelGap then
		refusal = "level_gap"
	elseif hunt.count >= CrimeData.paidPerDay then
		refusal = "daily_count"
	elseif room <= 0 then
		refusal = "daily_ecus"
	end
	local total, levy, cut = 0, 0, 0
	if refusal == nil then
		local seizable = math.min(theirs.bounty - theirs.deposit, math.floor(theirEcus))
		total = math.min(theirs.deposit + seizable, room)
		-- Prime = récompense sans « dû » : coupée à la place qui reste dans la bourse, et notée (`cut`).
		local space = math.max(0, DataSchema.LIMITS.counter - math.ceil(myEcus))
		cut = math.max(0, total - space)
		total -= cut
		levy = math.max(0, total - theirs.deposit)
	end

	-- Tout écrire. La prison efface la prime : la même ne sera jamais payée deux fois.
	targetData.ecus = theirEcus - levy
	hunterData.ecus = myEcus + total
	local seconds = Prison.jail(targetData, "capture")
	hunt.target, hunt.until_ = nil, nil
	if total > 0 then
		hunt.count += 1
		hunt.earned += total
		hunt.paid[key(target.userId)] = day
	end
	mine.hunt = hunt
	Crime.write(hunterData, mine)
	return { paid = total, sentence = seconds or 0, refusal = refusal, cut = cut }, nil
end

return Bounty
