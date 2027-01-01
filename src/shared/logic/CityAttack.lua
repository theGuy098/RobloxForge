--!strict
-- Ville attaquée : calendrier commun, signes, bataille d'un serveur, résultat unique. Logique pure.

local CityAttackData = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.CityAttackData else "../data/CityAttackData"
)
local RegionMap = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.RegionMap else "../data/RegionMap"
)
local Seeded = (require :: any)(if game ~= nil then script.Parent.Seeded else "./Seeded")

export type Attack = { id: string, town: string, start: number, service: string }
export type Verdict = { held: boolean, town: string, service: string, untilTime: number }
export type Battle = {
	players: number,
	elapsed: number,
	wave: number,
	gate: number,
	monsters: number,
	fires: number,
	wounded: number,
	saved: number,
	mealUntil: number,
	lost: boolean,
	lastAct: { [string]: number },
}

local CityAttack = {}

local WEEK = CityAttackData.WEEK

local towns = {}
for _, town in RegionMap.towns do
	-- Le camp du Dernier-Feu n'est pas une ville.
	if town.kind ~= "camp" then
		table.insert(towns, town)
	end
end

-- L'attaque de la semaine donnée (semaines comptées depuis 1970) : la même sur tous les serveurs.
function CityAttack.ofWeek(week: number): Attack
	local random = Seeded.new(`attaque|{week}`)
	local day = math.floor(random() * 7)
	local hours = CityAttackData.LAST_HOUR - CityAttackData.FIRST_HOUR
	local hour = CityAttackData.FIRST_HOUR + math.floor(random() * (hours + 1))
	local town = towns[1 + math.floor(random() * #towns)]
	local services = CityAttackData.SERVICES
	return {
		id = `atk{week}`,
		town = town.id,
		start = week * WEEK + day * CityAttackData.DAY + hour * 3600,
		service = services[1 + math.floor(random() * #services)],
	}
end

-- L'attaque qui compte à cet instant : en cours ou à régler, sinon la prochaine.
function CityAttack.current(now: number): Attack
	local week = math.floor(now / WEEK)
	for offset = -1, 1 do
		local attack = CityAttack.ofWeek(week + offset)
		if now < attack.start + CityAttackData.DURATION + CityAttackData.SETTLE_DEADLINE then
			return attack
		end
	end
	return CityAttack.ofWeek(week + 2)
end

-- "calme", "signes", "assaut", "reglement" ou "fini".
function CityAttack.phase(attack: Attack, now: number): string
	local since = now - attack.start
	if since < -CityAttackData.SIGNS[1].before then
		return "calme"
	elseif since < 0 then
		return "signes"
	elseif since < CityAttackData.DURATION then
		return "assaut"
	elseif since < CityAttackData.DURATION + CityAttackData.SETTLE_DEADLINE then
		return "reglement"
	end
	return "fini"
end

-- Signes déjà apparus avant l'assaut.
function CityAttack.signs(attack: Attack, now: number): { string }
	local out = {}
	if now >= attack.start then
		return out
	end
	for _, sign in CityAttackData.SIGNS do
		if now >= attack.start - sign.before then
			table.insert(out, sign.id)
		end
	end
	return out
end

function CityAttack.canSettle(attack: Attack, now: number): boolean
	local since = now - attack.start - CityAttackData.DURATION
	return since >= CityAttackData.SETTLE_DELAY and since < CityAttackData.SETTLE_DEADLINE
end

-- Un seul résultat à partir des totaux. Sans aucun serveur participant, la ville tient (on ne punit pas
-- une absence totale).
function CityAttack.verdict(attack: Attack, held: number, total: number): Verdict
	local good = total <= 0 or held * 100 >= total * CityAttackData.HELD_PERCENT
	return {
		held = good,
		town = attack.town,
		service = attack.service,
		untilTime = attack.start + CityAttackData.DURATION + CityAttackData.CLOSED_SECONDS,
	}
end

-- Le service est-il fermé par ce résultat, maintenant ?
function CityAttack.isClosed(verdict: any, town: string, service: string, now: number): boolean
	return type(verdict) == "table"
		and verdict.held == false
		and verdict.town == town
		and verdict.service == service
		and type(verdict.untilTime) == "number"
		and now < verdict.untilTime
end

----------------------------------------------------------------------------------------------------------
-- La bataille d'un serveur.

function CityAttack.newBattle(): Battle
	return {
		players = 1,
		elapsed = 0,
		wave = 0,
		gate = CityAttackData.GATE_HEALTH,
		monsters = 0,
		fires = 0,
		wounded = 0,
		saved = 0,
		mealUntil = 0,
		lost = false,
		lastAct = {},
	}
end

function CityAttack.over(battle: Battle): boolean
	return battle.lost or battle.elapsed >= CityAttackData.DURATION
end

-- Avance d'une seconde (ou `dt`). `players` = défenseurs présents, compté à chaque nouvelle vague.
function CityAttack.tick(battle: Battle, dt: number, players: number)
	if CityAttack.over(battle) or not (dt > 0 and dt <= 5) then
		return
	end
	battle.elapsed += dt
	local nextWave = battle.wave + 1
	local startsAt = CityAttackData.WAVE_STARTS[nextWave]
	if startsAt ~= nil and battle.elapsed >= startsAt then
		battle.wave = nextWave
		battle.players = math.max(1, math.floor(players))
		battle.monsters += CityAttackData.WAVE_POINTS[nextWave] * battle.players
		battle.fires = math.min(CityAttackData.MAX_FIRES, battle.fires + 1)
		battle.wounded += 1
	end
	local damage = battle.monsters / battle.players * CityAttackData.PRESSURE
	if battle.monsters > 0 then
		damage += battle.fires * CityAttackData.FIRE_DAMAGE
	end
	battle.gate = math.max(0, battle.gate - damage * dt)
	if battle.gate <= 0 then
		battle.lost = true
	end
end

-- Un monstre de l'assaut est tombé : la pression baisse d'autant (voir AssautVagues.points).
function CityAttack.slay(battle: Battle, points: number)
	if not CityAttack.over(battle) and points > 0 and points < math.huge then
		-- Les restes d'arrondi ne doivent pas garder une porte sous pression.
		local left = battle.monsters - points
		battle.monsters = if left > 1e-6 then left else 0
	end
end

-- Un geste d'un joueur. Faux s'il est refusé (rôle inconnu, trop tôt, rien à faire, bataille finie).
function CityAttack.act(battle: Battle, userId: string, role: string): boolean
	if CityAttack.over(battle) or table.find(CityAttackData.ROLES, role) == nil then
		return false
	end
	local last = battle.lastAct[userId]
	if last ~= nil and battle.elapsed - last < CityAttackData.COOLDOWN then
		return false
	end
	local fed = if battle.elapsed < battle.mealUntil then 1 + CityAttackData.MEAL_BONUS else 1
	if role == "combat" then
		if battle.monsters <= 0 then
			return false
		end
		-- Chaque blessé non soigné affaiblit un peu les combattants.
		local tired = math.max(0.5, 1 - 0.1 * battle.wounded / battle.players)
		battle.monsters = math.max(0, battle.monsters - CityAttackData.COMBAT_POINTS * fed * tired)
	elseif role == "reparer" then
		if battle.fires > 0 then
			battle.fires -= 1
		elseif battle.gate >= CityAttackData.GATE_HEALTH then
			return false
		end
		battle.gate = math.min(
			CityAttackData.GATE_HEALTH,
			battle.gate + CityAttackData.REPAIR * fed / battle.players
		)
	elseif role == "cuisiner" then
		battle.mealUntil = battle.elapsed + CityAttackData.MEAL_SECONDS
	elseif role == "soigner" then
		if battle.wounded <= 0 then
			return false
		end
		battle.wounded -= 1
	else
		battle.saved += 1
	end
	battle.lastAct[userId] = battle.elapsed
	return true
end

return CityAttack
