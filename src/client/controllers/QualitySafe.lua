--!strict
-- Accès protégé à QualityController : si ce module échoue au chargement (cas imprévu non testé en
-- Studio), les contrôleurs qui s'en servent continuent avec des valeurs neutres au lieu de s'arrêter.

local Safe = {
	densityScale = function(): number
		return 1
	end,
	particleScale = function(): number
		return 1
	end,
	maxNpcAnimated = function(): number
		return math.huge
	end,
}

local ok, real = pcall(function()
	return require(script.Parent.QualityController)
end)
if ok and type(real) == "table" then
	return real :: any
end
warn("[Qualité] QualityController indisponible, valeurs neutres : " .. tostring(real))
return Safe
