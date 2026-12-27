--!nocheck
-- Pente réelle du sol des villes (CarteRelief, tous les 12 studs, mesurée sur 8 studs), hors de l'eau et des routes.
-- Usage : lune run tools/lune/pentes_villes
local R = require("../../src/shared/logic/CarteRelief").new(require("../../src/shared/data/carte"))
local VILLES = {
	{ "aureval", -1000, -1000, 4000 }, { "brechemoulin", -2950, 5050, 600 }, { "hautepine", -1000, -10750, 1700 },
	{ "port_de_mareval", -27450, 1000, 1700 }, { "anse_aux_mouettes", -25300, 11950, 600 },
	{ "vigile_sur_neige", 5850, -21900, 1600 }, { "cathedrale", 9500, -16500, 1100 },
	{ "brasillon", 13700, 8350, 1300 }, { "cruxmont", 16700, -4850, 1400 },
}
for _, v in VILLES do
	local n, douces, moyennes, pires = 0, 0, 0, {}
	local pas = if v[4] > 2000 then 24 else 12
	for x = v[2] - v[4], v[2] + v[4], pas do
		for z = v[3] - v[4], v[3] + v[4], pas do
			if (x - v[2]) ^ 2 + (z - v[3]) ^ 2 < (v[4] * 0.92) ^ 2 and z < (if v[1] == "aureval" then 1640 else 1e9) then
				local h, eau, _, _, rive = R.sample(x, z)
				if eau == nil and rive > 30 then
					local a, b = R.height(x + 8, z), R.height(x, z + 8)
					local p = math.sqrt((a - h) ^ 2 + (b - h) ^ 2) / 8
					n += 1
					if p <= 0.15 then douces += 1 end
					if p <= 0.35 then moyennes += 1 else table.insert(pires, { p, x, z }) end
				end
			end
		end
	end
	table.sort(pires, function(a, b) return a[1] > b[1] end)
	local p = pires[1]
	print(string.format("%-18s %5.1f %% du sol à 0,15 ou moins, %5.1f %% à 0,35 ou moins%s", v[1], douces / n * 100, moyennes / n * 100,
		if p then string.format(" ; pire %.2f en (%d, %d)", p[1], p[2], p[3]) else ""))
end
