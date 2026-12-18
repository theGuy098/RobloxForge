--!strict
-- Puits d'écus proportionnels à la rareté (logique pure) : coût des réparations et frais de craft.
-- Coût final = coût normal × multiplicateur de rareté (SinkTuning), arrondi au supérieur : un joueur ne
-- paie jamais moins que le montant théorique, et un coût non nul ne tombe jamais à zéro par arrondi.
-- Aucun service Roblox, aucune horloge, aucun hasard : la même entrée donne toujours la même sortie.

local SinkTuning = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("data")
			:WaitForChild("SinkTuning")
		else "../data/SinkTuning"
)

local SinkCosts = {}

-- Un coût de base doit être un nombre fini, positif ou nul, sous le plafond de sécurité. Le plafond
-- évite qu'une donnée erronée produise un montant aberrant ; NaN est refusé car NaN ~= NaN.
local function isValidBase(value: any): boolean
	return type(value) == "number"
		and value == value
		and value >= 0
		and value <= SinkTuning.maxBaseCost
end

-- Multiplicateur de la rareté donnée, ou nil si elle n'est pas dans la table (rareté inconnue ou non texte).
function SinkCosts.rarityMultiplier(rarity: any): number?
	if type(rarity) ~= "string" then
		return nil
	end
	return SinkTuning.rarityMultiplier[rarity]
end

-- Coût normal × multiplicateur, arrondi au supérieur. Renvoie (montant, nil) ou (nil, raison).
local function scale(baseCost: any, rarity: any): (number?, string?)
	if not isValidBase(baseCost) then
		return nil, "invalid_base"
	end
	local multiplier = SinkCosts.rarityMultiplier(rarity)
	if multiplier == nil then
		return nil, "unknown_rarity"
	end
	return math.ceil(baseCost * multiplier), nil
end

-- Coût en écus d'une réparation dont `baseCost` est le coût normal (déjà fonction des points et du
-- niveau), pour un objet de rareté `rarity`. Renvoie (montant, nil) ou (nil, raison).
function SinkCosts.repairCost(baseCost: number, rarity: string): (number?, string?)
	return scale(baseCost, rarity)
end

-- Frais de fabrication pour un objet de rareté `rarity`, à partir de la base `baseFee`.
-- Renvoie (montant, nil) ou (nil, raison).
function SinkCosts.craftFee(baseFee: number, rarity: string): (number?, string?)
	return scale(baseFee, rarity)
end

return SinkCosts
