--!nocheck
-- Démonstration de forge : 100 000 fabrications par niveau de forge (point d'arrêt de la phase 6).
-- Usage : lune run tools/lune/forge_demo
local Loader = (require :: any)("../../tests/support/Loader")
local Forge = Loader.load("logic", "Forge")
local EquipmentData = Loader.load("data", "EquipmentData")
local forge = Forge.new(EquipmentData)

local state = 12345
local function rng()
	state = (state * 1103515245 + 12345) % 2147483648
	return state / 2147483648
end

print("| Forge | Échecs | Commun | Rare | Épique | Légendaire |")
print("|---|---|---|---|---|---|")
for _, level in { 0, 25, 50, 100, 200, 400 } do
	local counts = { commun = 0, rare = 0, epique = 0, legendaire = 0 }
	local failures = 0
	local n = 100000
	for _ = 1, n do
		local effective = forge.effectiveForge(level, 0, 0)
		if rng() < forge.failureChance(effective, 1, 0, 1) then
			failures += 1
		else
			counts[forge.rollRarity(effective, rng)] += 1
		end
	end
	local ok = n - failures
	print(
		string.format(
			"| %d | %.1f %% | %.3f %% | %.3f %% | %.3f %% | %.4f %% |",
			level,
			failures / n * 100,
			counts.commun / ok * 100,
			counts.rare / ok * 100,
			counts.epique / ok * 100,
			counts.legendaire / ok * 100
		)
	)
end
