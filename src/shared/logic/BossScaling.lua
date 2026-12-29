--!strict
-- Adaptation des boss au nombre de joueurs et partage du butin. Logique pure (aucune API Roblox),
-- déterministe : mêmes entrées, mêmes sorties, quel que soit le serveur.

local BossScaling = {}

-- Au-delà de ce nombre, un boss ne grossit plus : évite les combats injouables en groupe.
BossScaling.MAX_PLAYERS = 10

-- 5 joueurs donnent ×3,2 de PV. L'exposant est choisi pour que la courbe passe exactement par ce point :
-- puissance douce, donc chaque joueur de plus ajoute moins que le précédent, sans saut.
local HP_AT_FIVE = 3.2
local HP_EXPONENT = math.log(HP_AT_FIVE) / math.log(5)

-- Dégâts et invocations croissent linéairement, par petits pas ; un joueur de plus n'est jamais une baisse.
local DAMAGE_PER_EXTRA_PLAYER = 0.05
local ADDS_PER_EXTRA_PLAYER = 0.15

-- Part minimale des dégâts totaux du boss pour être éligible au butin (5 %), pour éviter de partager
-- entre des joueurs qui n'ont fait que passer.
local MIN_DAMAGE_SHARE = 0.05

export type Factors = { hpMul: number, damageMul: number, addsMul: number }

-- Nombre de joueurs ramené à un entier de [1 ; MAX_PLAYERS]. Nil, NaN ou valeur absurde : 1 joueur.
local function clampCount(playerCount: number?): number
	if playerCount == nil or playerCount ~= playerCount then
		return 1
	end
	return math.clamp(math.floor(playerCount), 1, BossScaling.MAX_PLAYERS)
end

-- Multiplicateurs à appliquer au boss pour `playerCount` joueurs. À 1 joueur, tout vaut 1.
function BossScaling.factors(playerCount: number?): Factors
	local count = clampCount(playerCount)
	return {
		hpMul = count ^ HP_EXPONENT,
		damageMul = 1 + DAMAGE_PER_EXTRA_PLAYER * (count - 1),
		addsMul = 1 + ADDS_PER_EXTRA_PLAYER * (count - 1),
	}
end

local function isPositiveNumber(value: any): boolean
	return type(value) == "number" and value == value and value > 0 and value < math.huge
end

-- Parts de butin des joueurs éligibles, en fractions dont la somme vaut 1.
-- `participants` : liste ordonnée des identifiants présents au combat (doublons ignorés).
-- `damageDealt` : dégâts infligés au boss par identifiant (tous les contributeurs, présents ou non).
-- Éligible : au moins 5 % des dégâts totaux du boss. Si personne n'atteint ce seuil, le meilleur
-- contributeur présent reçoit tout : un boss tué doit toujours produire un butin.
-- L'ordre de `participants` départage les ex æquo : le résultat est déterministe.
function BossScaling.lootShare(
	participants: { any },
	damageDealt: { [any]: number }
): { [any]: number }
	local total = 0
	for _, damage in damageDealt do
		if isPositiveNumber(damage) then
			total += damage
		end
	end

	local seen: { [any]: boolean } = {}
	local eligible: { any } = {}
	local best: any = nil
	local bestDamage = 0
	for _, id in participants do
		local damage = damageDealt[id]
		if not seen[id] and isPositiveNumber(damage) then
			seen[id] = true
			if total > 0 and damage >= MIN_DAMAGE_SHARE * total then
				table.insert(eligible, id)
			end
			if damage > bestDamage then
				best, bestDamage = id, damage
			end
		end
	end
	if #eligible == 0 and best ~= nil then
		table.insert(eligible, best)
	end

	local sum = 0
	for _, id in eligible do
		sum += damageDealt[id]
	end

	local shares: { [any]: number } = {}
	if sum > 0 then
		for _, id in eligible do
			shares[id] = damageDealt[id] / sum
		end
	end
	return shares
end

-- Découpe un total entier selon des parts (somme 1) : plus forts restes, l'ordre de la liste départage.
-- La somme rendue vaut toujours `total` : un partage ne crée ni ne perd rien.
function BossScaling.split(total: number, shares: { number }): { number }
	local amounts, rests = {}, {}
	local given = 0
	for index, share in shares do
		local exact = total * share
		amounts[index] = math.floor(exact + 1e-9)
		given += amounts[index]
		table.insert(rests, { index = index, rest = exact - amounts[index] })
	end
	table.sort(rests, function(a, b)
		if math.abs(a.rest - b.rest) > 1e-9 then
			return a.rest > b.rest
		end
		return a.index < b.index
	end)
	for rank = 1, math.min(total - given, #rests) do
		amounts[rests[rank].index] += 1
	end
	return amounts
end

return BossScaling
