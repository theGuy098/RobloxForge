-- Lecture hors ligne du kit de la version 92 (ServerStorage.Assets.Kit et Boutiques) avec Lune ; ecrit un extrait de pieces pour un essai visuel dans Studio.
-- Usage : lune run tools/monde_gen/14_kit_v92_lecture.luau (depuis la racine du depot).
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile(".claude/sauvegardes/place_v92.rbxl"))
local assets = place:GetService("ServerStorage"):FindFirstChild("Assets")
local Kit = require("../../src/shared/data/BuildingKit")
local Buildings = require("../../src/shared/logic/Buildings")
local Shop = require("../../src/shared/data/ShopfrontData")
local function rgb(c)
	return string.format("%d,%d,%d", c[1], c[2], c[3])
end
local out = {}
local function mesh(mod, slot, shop)
	local f = (shop and assets.Boutiques or assets.Kit):FindFirstChild(mod)
	local m = f and f:FindFirstChild(slot)
	return m and m.MeshId or ""
end
local tests = {
	{ "bat_001", 3, "ocre", 0 },
	{ "bat_003", 3, "brique", 1 },
	{ "bat_002", 4, "ardoise", 2 },
	{ "bat_004", 3, "sauge", 3 },
}
for _, t in tests do
	local b = Buildings.plan(Kit, t[1], t[2], t[3])
	local ground = b.parts[1].module
	table.insert(
		out,
		string.format("-- %s %d etages %s largeur %d module %s", t[1], t[2], t[3], b.width, ground)
	)
	for _, p in b.parts do
		table.insert(
			out,
			string.format(
				"P(%d,'%s',%s,%s,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,false)",
				t[4],
				mesh(p.module, p.slot),
				string.format("'%s'", p.slot),
				"'" .. rgb(p.color) .. "'",
				p.position[1],
				p.position[2],
				p.position[3],
				p.size[1],
				p.size[2],
				p.size[3]
			)
		)
	end
	if ground:match("^rdc_boutiques") or ground:match("^rdc_atelier") then
		for _, kind in Shop.kinds do
			local key = kind .. "_" .. b.width
			if Shop.shops[key] then
				table.insert(out, "-- boutique " .. key)
				for _, piece in Shop.shops[key] do
					table.insert(
						out,
						string.format(
							"P(%d,'%s','%s','%s',%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,true)",
							t[4],
							mesh(key, piece[1], true),
							piece[1],
							rgb(piece[4]),
							piece[2][1],
							piece[2][2],
							piece[2][3],
							piece[3][1],
							piece[3][2],
							piece[3][3]
						)
					)
				end
				break
			end
		end
	end
end
fs.writeFile(
	"C:/Users/Utilisateur/AppData/Local/Temp/claude/s/175846717053/scratchpad/kit_test.txt",
	table.concat(out, "\n")
)
print(#out, "lignes", #table.concat(out, "\n"), "octets")
