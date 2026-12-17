--!strict
-- Transactions atomiques sur un état plat { [clé] = quantité entière positive ou nulle }.
-- Sert aux mouvements d'objets, de matériaux ou d'écus : une transaction est soit appliquée
-- entièrement, soit refusée sans rien changer. Logique pure, sans service Roblox.
--
-- Anti-duplication : l'état reçu n'est jamais modifié (on travaille sur une copie), et
-- `conserved` permet de vérifier après coup qu'aucune valeur n'est apparue ou disparue.

export type Op = { kind: string, key: string, amount: number }
export type State = { [string]: number }

local Transaction = {}

-- Plus grand entier représentable sans perte par un nombre flottant (2^53 - 1). Au-delà,
-- une somme peut arrondir en silence : une telle quantité est refusée.
Transaction.MAX_AMOUNT = 9007199254740991

local function isValidCount(value: any): boolean
	return type(value) == "number"
		and value == value
		and value >= 0
		and value <= Transaction.MAX_AMOUNT
		and math.floor(value) == value
end

-- Un montant de transaction doit être strictement positif : un montant nul ou négatif
-- inverserait l'opération sans qu'on le voie.
local function isValidAmount(value: any): boolean
	return isValidCount(value) and value > 0
end

-- Applique une opération à la copie `result`. Renvoie nil si elle réussit, sinon la raison.
local function applyOne(result: State, op: any, index: number): string?
	if type(op) ~= "table" then
		return string.format("opération %d : forme invalide", index)
	end
	if op.kind ~= "add" and op.kind ~= "remove" then
		return string.format("opération %d : type inconnu (%s)", index, tostring(op.kind))
	end
	if type(op.key) ~= "string" or op.key == "" then
		return string.format("opération %d : clé invalide", index)
	end
	if not isValidAmount(op.amount) then
		return string.format(
			"opération %d : montant invalide pour %s (%s)",
			index,
			op.key,
			tostring(op.amount)
		)
	end

	local current = result[op.key] or 0
	if op.kind == "remove" then
		-- Une quantité ne passe jamais sous 0 ; une clé absente vaut 0 et refuse donc tout retrait.
		if current < op.amount then
			return string.format(
				"opération %d : stock insuffisant pour %s (%d < %d)",
				index,
				op.key,
				current,
				op.amount
			)
		end
		result[op.key] = current - op.amount
	else
		local total = current + op.amount
		if total > Transaction.MAX_AMOUNT then
			return string.format("opération %d : dépassement pour %s", index, op.key)
		end
		result[op.key] = total
	end
	return nil
end

-- Applique `ops` dans l'ordre, tout ou rien. Renvoie (true, nouvel état) ou (false, raison).
-- L'état reçu n'est jamais modifié, même en cas de succès.
function Transaction.apply(state: State, ops: { Op }): (boolean, State | string)
	if type(state) ~= "table" then
		return false, "état invalide"
	end
	if type(ops) ~= "table" then
		return false, "liste d'opérations invalide"
	end
	-- Un état déjà corrompu n'est pas réparé ici : on refuse plutôt que de propager la corruption.
	for key, value in state do
		if type(key) ~= "string" or not isValidCount(value) then
			return false, string.format("état corrompu pour la clé %s", tostring(key))
		end
	end

	local result = table.clone(state)
	for index, op in ops do
		local reason = applyOne(result, op, index)
		if reason ~= nil then
			-- Rien n'a été écrit dans l'état d'origine : la copie abandonnée suffit au retour arrière.
			return false, reason
		end
	end
	return true, result
end

-- Vérifie l'invariant de conservation : après `ops`, chaque clé vaut exactement sa valeur d'avant
-- plus la somme nette des ajouts et retraits qui la concernent ; les autres clés sont inchangées.
function Transaction.conserved(before: State, after: State, ops: { Op }): boolean
	if type(before) ~= "table" or type(after) ~= "table" or type(ops) ~= "table" then
		return false
	end

	local net: { [string]: number } = {}
	for _, op in ops do
		if type(op) ~= "table" or type(op.key) ~= "string" or not isValidAmount(op.amount) then
			return false
		end
		if op.kind == "add" then
			net[op.key] = (net[op.key] or 0) + op.amount
		elseif op.kind == "remove" then
			net[op.key] = (net[op.key] or 0) - op.amount
		else
			return false
		end
	end

	local keys: { [string]: boolean } = {}
	for key in before do
		keys[key] = true
	end
	for key in after do
		keys[key] = true
	end
	for key in net do
		keys[key] = true
	end

	for key in keys do
		local previous = before[key] or 0
		local expected = previous + (net[key] or 0)
		-- Une valeur hors de l'intervalle sûr signale un état corrompu ou un arrondi possible.
		if expected < 0 or expected > Transaction.MAX_AMOUNT then
			return false
		end
		if (after[key] or 0) ~= expected then
			return false
		end
	end
	return true
end

return Transaction
