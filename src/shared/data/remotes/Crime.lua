--!strict
-- Crime, chasseurs et prison. Le client ne demande que des gestes ; le serveur vérifie lieu, droit et prix.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

local MAX_USER = 9007199254740991
local MAX_ECUS = 1000000000

return function(validators: any): { Definition }
	local function userId()
		return validators.integer(-MAX_USER, MAX_USER)
	end
	local function ask(name: string, args: { Validator }): Definition
		return { name = name, kind = "function", args = args, rate = { capacity = 3, refill = 0.5 } }
	end
	local function push(name: string): Definition
		return { name = name, kind = "serverEvent", args = {}, rate = { capacity = 4, refill = 1 } }
	end
	return {
		ask("CrimeFine", {}),
		ask("CrimeSurrender", {}),
		ask("CrimeRepair", { userId(), validators.integer(1, MAX_ECUS) }),
		ask("CrimeDeposit", { userId(), validators.integer(1, MAX_ECUS) }),
		ask("BountyBoard", {}),
		ask("BountyTake", { userId() }),
		ask("PrisonWork", { validators.oneOf({ "casser_pierres", "coudre_bandages" }) }),
		ask("PrisonWorkDone", {}),
		ask("PrisonEscape", { validators.oneOf({ "grille", "egout", "porte" }) }),
		push("CrimeState"),
		push("PrisonState"),
	}
end
