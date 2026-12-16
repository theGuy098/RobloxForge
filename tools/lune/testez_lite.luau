--!nocheck
-- Mini lanceur compatible avec la syntaxe TestEZ (describe / it / expect / beforeEach).
-- Sert à exécuter les specs de logique pure hors Studio, avec Lune.
-- API supportée : expect(v).to.equal(x), .to.be.ok(), .to.be.a("type"), .to.throw(sous-chaîne?),
-- .to.be.near(x, limite?), .to.be.greaterThan(x), .to.be.lessThan(x), .never.to...

local Lite = {}

local WORDS =
	{ to = true, be = true, been = true, have = true, was = true, at = true, deep = false }

local function describeValue(value)
	if type(value) == "string" then
		return string.format("%q", value)
	end
	return tostring(value)
end

local function makeExpectation(value, negate)
	local self = {}

	local function check(condition, message)
		local passed = condition
		if negate then
			passed = not passed
		end
		if not passed then
			error((if negate then "[never] " else "") .. message, 0)
		end
	end

	local assertions = {
		equal = function(expected)
			check(
				value == expected,
				string.format(
					"expected %s to equal %s",
					describeValue(value),
					describeValue(expected)
				)
			)
		end,
		ok = function()
			check(
				value ~= nil and value ~= false,
				string.format("expected %s to be ok", describeValue(value))
			)
		end,
		a = function(typeName)
			check(
				type(value) == typeName,
				string.format("expected %s to be a %s", describeValue(value), typeName)
			)
		end,
		an = function(typeName)
			check(
				type(value) == typeName,
				string.format("expected %s to be an %s", describeValue(value), typeName)
			)
		end,
		throw = function(fragment)
			local ok, err = pcall(value)
			local matches = not ok
				and (fragment == nil or string.find(tostring(err), fragment, 1, true) ~= nil)
			check(
				matches,
				string.format(
					"expected function to throw%s",
					if fragment then " '" .. fragment .. "'" else ""
				)
			)
		end,
		near = function(expected, limit)
			local tolerance = limit or 1e-7
			check(
				type(value) == "number" and math.abs(value - expected) <= tolerance,
				string.format(
					"expected %s to be near %s (±%s)",
					describeValue(value),
					describeValue(expected),
					tostring(tolerance)
				)
			)
		end,
		greaterThan = function(other)
			check(
				value > other,
				string.format(
					"expected %s to be greater than %s",
					describeValue(value),
					describeValue(other)
				)
			)
		end,
		lessThan = function(other)
			check(
				value < other,
				string.format(
					"expected %s to be less than %s",
					describeValue(value),
					describeValue(other)
				)
			)
		end,
	}

	return setmetatable(self, {
		__index = function(_, key)
			if WORDS[key] then
				return self
			end
			if key == "never" then
				return makeExpectation(value, not negate)
			end
			local assertion = assertions[key]
			if assertion == nil then
				error("unknown assertion: " .. tostring(key), 0)
			end
			return assertion
		end,
	})
end

-- Charge une spec (fonction retournée par le module) dans un environnement de test
-- et renvoie la liste des tests collectés : { name = string, run = function }.
function Lite.collect(specFunction, fileName)
	local tests = {}
	local path = {}
	local hooks = {}

	local env = setmetatable({}, { __index = getfenv(0) })

	env.describe = function(name, body)
		table.insert(path, name)
		table.insert(hooks, {})
		body()
		table.remove(hooks)
		table.remove(path)
	end

	env.beforeEach = function(hook)
		table.insert(hooks[#hooks], hook)
	end

	env.it = function(name, body)
		local fullName = fileName .. " > " .. table.concat(path, " > ") .. " > " .. name
		local captured = {}
		for _, level in hooks do
			for _, hook in level do
				table.insert(captured, hook)
			end
		end
		table.insert(tests, {
			name = fullName,
			run = function()
				for _, hook in captured do
					hook()
				end
				body()
			end,
		})
	end

	env.expect = function(value)
		return makeExpectation(value, false)
	end

	setfenv(specFunction, env)
	specFunction()
	return tests
end

function Lite.run(tests)
	local passed, failed = 0, 0
	local failures = {}
	for _, test in tests do
		local ok, err = pcall(test.run)
		if ok then
			passed += 1
		else
			failed += 1
			table.insert(failures, { name = test.name, message = tostring(err) })
		end
	end
	return { passed = passed, failed = failed, failures = failures }
end

return Lite
