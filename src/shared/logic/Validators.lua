--!strict
-- Validateurs d'arguments réseau. Logique pure, sans dépendance à Roblox.
-- Chaque validateur renvoie (true) ou (false, raison).

export type Validator = (value: any) -> (boolean, string?)

local Validators = {}

function Validators.number(min: number?, max: number?): Validator
	return function(value: any): (boolean, string?)
		if type(value) ~= "number" then
			return false, "expected number"
		end
		local n = value :: number
		if n ~= n or n == math.huge or n == -math.huge then
			return false, "number not finite"
		end
		if min ~= nil and n < min then
			return false, "below minimum"
		end
		if max ~= nil and n > max then
			return false, "above maximum"
		end
		return true, nil
	end
end

function Validators.integer(min: number?, max: number?): Validator
	local number = Validators.number(min, max)
	return function(value: any): (boolean, string?)
		local ok, reason = number(value)
		if not ok then
			return false, reason
		end
		if math.floor(value :: number) ~= value then
			return false, "expected integer"
		end
		return true, nil
	end
end

function Validators.string(minLength: number, maxLength: number): Validator
	return function(value: any): (boolean, string?)
		if type(value) ~= "string" then
			return false, "expected string"
		end
		local length = #(value :: string)
		if length < minLength then
			return false, "string too short"
		end
		if length > maxLength then
			return false, "string too long"
		end
		return true, nil
	end
end

function Validators.boolean(): Validator
	return function(value: any): (boolean, string?)
		if type(value) ~= "boolean" then
			return false, "expected boolean"
		end
		return true, nil
	end
end

function Validators.oneOf(options: { string }): Validator
	local allowed: { [string]: boolean } = {}
	for _, option in options do
		allowed[option] = true
	end
	return function(value: any): (boolean, string?)
		if type(value) ~= "string" or allowed[value :: string] ~= true then
			return false, "value not allowed"
		end
		return true, nil
	end
end

-- Identifiant unique serveur (UUID) : 36 caractères hexadécimaux et tirets.
function Validators.guid(): Validator
	return function(value: any): (boolean, string?)
		if type(value) ~= "string" then
			return false, "expected string"
		end
		local text = value :: string
		if #text < 32 or #text > 40 or string.find(text, "^[%x%-{}]+$") == nil then
			return false, "expected guid"
		end
		return true, nil
	end
end

function Validators.optional(inner: Validator): Validator
	return function(value: any): (boolean, string?)
		if value == nil then
			return true, nil
		end
		return inner(value)
	end
end

return Validators
