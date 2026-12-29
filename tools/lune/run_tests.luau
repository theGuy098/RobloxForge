--!nocheck
-- Lance toutes les specs de tests/ avec Lune :  lune run tools/lune/run_tests
-- Code de sortie 1 si au moins un test échoue.

local fs = require("@lune/fs")
local process = require("@lune/process")
local Lite = require("./testez_lite")

-- Filtre facultatif : `lune run tools/lune/run_tests Npc` ne lance que les specs contenant « Npc ».
local filter = process.args[1]
-- Partage facultatif : `lune run tools/lune/run_tests --part 2/4` ne lance que la deuxième part sur quatre,
-- pour lancer plusieurs parts en même temps (voir tools/verifier.sh).
local part, parts = 1, 1
if filter == "--part" then
	local a, b = string.match(process.args[2] or "", "^(%d+)/(%d+)$")
	assert(a ~= nil and b ~= nil, "usage : --part i/n")
	part, parts = tonumber(a) :: number, tonumber(b) :: number
	assert(part >= 1 and part <= parts, "part hors limites")
	filter = nil
end

-- Liste exacte facultative : `lune run tools/lune/run_tests --seulement DataHealth Classes` (voir tools/tests_paralleles.sh).
local only: { [string]: boolean }? = nil
if filter == "--seulement" then
	local wanted: { [string]: boolean } = {}
	for index = 2, #process.args do
		wanted[process.args[index]] = true
	end
	only = wanted
	filter = nil
end

local names = {}
for _, entry in fs.readDir("tests") do
	local base = string.match(entry, "^(.+)%.spec%.lua$")
	if
		base ~= nil
		and (filter == nil or string.find(base, filter, 1, true) ~= nil)
		and (only == nil or only[base])
	then
		table.insert(names, base)
	end
end
table.sort(names)
if parts > 1 then
	local kept = {}
	for index, name in names do
		if (index - 1) % parts == part - 1 then
			table.insert(kept, name)
		end
	end
	names = kept
end

local total = { passed = 0, failed = 0 }
local failures = {}

for _, base in names do
	local specFunction = require("../../tests/" .. base .. ".spec")
	local tests = Lite.collect(specFunction, base)
	local result = Lite.run(tests)
	total.passed += result.passed
	total.failed += result.failed
	for _, failure in result.failures do
		table.insert(failures, failure)
	end
	print(string.format("%-28s %3d passés, %d échoués", base, result.passed, result.failed))
end

print(string.rep("-", 52))
print(
	string.format(
		"Total : %d passés, %d échoués (%d fichiers)",
		total.passed,
		total.failed,
		#names
	)
)
for _, failure in failures do
	print("ÉCHEC  " .. failure.name)
	print("       " .. failure.message)
end

if total.failed > 0 or #names == 0 then
	process.exit(1)
end
