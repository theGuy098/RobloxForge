--!strict
-- Vie après un soin : jamais plus que les PV max ; un montant abîmé ne change rien.

local Soin = {}

function Soin.vie(health: number, maxHealth: number, amount: number): number
	-- `x ~= x` : NaN.
	if
		amount ~= amount
		or amount <= 0
		or amount == math.huge
		or maxHealth ~= maxHealth
		or health <= 0
	then
		return health
	end
	return math.min(maxHealth, health + amount)
end

return Soin
