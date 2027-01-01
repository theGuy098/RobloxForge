--!strict
-- Projets de guilde (logique pure) : `doc.projet = { w, n, paid }` et `doc.porte = { w, won, paid }` dans le document
-- de la guilde. `apply` sert de transformation à UpdateAsync : la récompense et sa marque sont écrites ensemble,
-- donc versées une seule fois même à plusieurs serveurs.

local function sibling(folder: string, name: string): any
	return (require :: any)(
		if game ~= nil
			then game:GetService("ReplicatedStorage")
				:WaitForChild("Shared")
				:WaitForChild(folder)
				:WaitForChild(name)
			else `../{folder}/{name}`
	)
end
local ProjetsData = sibling("data", "ProjetsGuildeData")
local SocialConfig = sibling("data", "SocialConfig")
local GuildeData = sibling("data", "GuildeJoueursData")
local DataSchema = sibling("logic", "DataSchema")

local WEEK = 7 * 86400

-- `adds[userId]` : avancée apportée par ce membre ; `winners[userId]` : a vaincu le boss de la semaine.
export type Gain = { week: number, adds: { [number]: number }, winners: { [number]: boolean } }

local ProjetsGuilde = {}

-- Le 1er janvier 1970 était un jeudi : trois jours de décalage pour commencer le lundi.
function ProjetsGuilde.week(now: number): number
	return math.floor((now + 3 * 86400) / WEEK)
end

function ProjetsGuilde.secondsLeft(now: number): number
	return WEEK - (now + 3 * 86400) % WEEK
end

function ProjetsGuilde.goal(week: number): any
	return ProjetsData.goals[week % #ProjetsData.goals + 1]
end

function ProjetsGuilde.boss(week: number): any
	return ProjetsData.bosses[week % #ProjetsData.bosses + 1]
end

-- État de la semaine `week` tel que le document le dit (remis à zéro si la semaine a changé).
function ProjetsGuilde.read(doc: any, week: number): (any, any)
	local project = { w = week, n = 0, paid = false }
	local door = { w = week, won = false, paid = false }
	if type(doc) == "table" then
		if type(doc.projet) == "table" and doc.projet.w == week then
			project.n, project.paid = doc.projet.n or 0, doc.projet.paid == true
		end
		if type(doc.porte) == "table" and doc.porte.w == week then
			door.won, door.paid = doc.porte.won == true, doc.porte.paid == true
		end
	end
	return project, door
end

-- Met les écus au coffre et le note au journal. Faux si le coffre ne peut pas les recevoir : la somme reste due.
local function pay(doc: any, userId: number, amount: number, kind: string, now: number): boolean
	local bank = table.clone(doc.bank or {})
	local used = 0
	for _ in bank do
		used += 1
	end
	if bank.ecus == nil then
		used += 1
	end
	local total = (bank.ecus or 0) + amount
	if used > GuildeData.bankSlots or total > DataSchema.LIMITS.counter then
		return false
	end
	bank.ecus = total
	doc.bank = bank
	local entries = table.clone(doc.journal or {})
	table.insert(entries, { at = now, actor = userId, kind = kind, text = tostring(amount) })
	while #entries > SocialConfig.guild.journalMaxEntries do
		table.remove(entries, 1)
	end
	doc.journal = entries
	return true
end

-- Renvoie le document à écrire, ou nil s'il n'y a rien à changer (guilde dissoute, semaine passée, déjà payé...).
function ProjetsGuilde.apply(raw: any, gain: Gain, now: number): any
	if type(raw) ~= "table" or raw.members == nil or raw.dead then
		return nil
	end
	local week = ProjetsGuilde.week(now)
	-- Une avancée d'une autre semaine ne compte pas ; un document en avance (horloge) n'est pas remis en arrière.
	if
		gain.week ~= week
		or (raw.projet ~= nil and raw.projet.w > week)
		or (raw.porte ~= nil and raw.porte.w > week)
	then
		return nil
	end
	local project, door = ProjetsGuilde.read(raw, week)
	local goal = ProjetsGuilde.goal(week)
	local changed = false
	local payer: number? = nil
	for userId, amount in gain.adds do
		if raw.members[tostring(userId)] ~= nil then
			payer = userId
			local n = math.min(goal.target, project.n + amount)
			changed = changed or n ~= project.n
			project.n = n
		end
	end
	for userId in gain.winners do
		if raw.members[tostring(userId)] ~= nil then
			payer = userId
			changed = changed or not door.won
			door.won = true
		end
	end
	if payer == nil then
		return nil
	end
	local doc = table.clone(raw)
	if not project.paid and project.n >= goal.target then
		project.paid = pay(doc, payer, goal.reward, "projet_paye", now)
		changed = changed or project.paid
	end
	if not door.paid and door.won then
		door.paid = pay(doc, payer, ProjetsData.bossReward, "porte_payee", now)
		changed = changed or door.paid
	end
	if not changed then
		return nil
	end
	doc.projet, doc.porte = project, door
	return doc
end

return ProjetsGuilde
