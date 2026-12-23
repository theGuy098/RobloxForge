--!nocheck
-- Niveau de détail des PNJ : triangles et MeshParts par PNJ complet et allégé (yeux du visage et accessoires masqués),
-- puis pour 20 PNJ visibles. Triangles par objet : art/export/pnj_tris_objets.json (lus dans modules.glb).
-- Usage : lune run tools/lune/detail_pnj
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Modules = require("../../src/shared/data/NpcModules")
local Composer = require("../../src/shared/logic/NpcComposer")

local json = serde.decode("json", fs.readFile("art/export/pnj_modules.json"))
local objectTris = serde.decode("json", fs.readFile("art/export/pnj_tris_objets.json"))
local CATEGORIES = {
	{ "outfit", "outfits" },
	{ "face", "faces" },
	{ "hair", "hairs" },
	{ "beard", "beards" },
	{ "hat", "hats" },
	{ "accessory", "accessories" },
}
local EYE_SLOTS = { blanc = true, yeux = true, pupille = true }

local jobs, jobSet = { "villageois" }, { villageois = true }
for _, group in { Modules.outfits, Modules.hats, Modules.accessories } do
	for _, entry in group do
		for _, job in entry.jobs or {} do
			if not jobSet[job] then
				jobSet[job] = true
				table.insert(jobs, job)
			end
		end
	end
end
table.sort(jobs)

local fullTris, lightTris, fullParts, lightParts = {}, {}, {}, {}
for i = 1, 2000 do
	local c = Composer.compose(Modules, "cout_" .. i * 7717, jobs[i % #jobs + 1], nil)
	local tf, tl, pf, pl = 0, 0, 0, 0
	for _, cat in CATEGORIES do
		local entry = c[cat[1]]
		if entry then
			for _, object in json.pieces[cat[2]][entry.id].objects do
				local t = objectTris[object] or 0
				local isEye = cat[1] == "face" and EYE_SLOTS[string.split(object, "__")[3]] == true
				local isAccessory = cat[1] == "accessory"
				tf += t
				pf += 1
				if not isEye and not isAccessory then
					tl += t
					pl += 1
				end
			end
		end
	end
	table.insert(fullTris, tf)
	table.insert(lightTris, tl)
	table.insert(fullParts, pf)
	table.insert(lightParts, pl)
end
local function mean(list)
	local sum = 0
	for _, v in list do
		sum += v
	end
	return sum / #list
end
local mf, ml, pf, pl = mean(fullTris), mean(lightTris), mean(fullParts), mean(lightParts)
print(string.format("PNJ complet  : %.0f triangles, %.1f MeshParts", mf, pf))
print(
	string.format(
		"PNJ allégé   : %.0f triangles, %.1f MeshParts (yeux et accessoires masqués)",
		ml,
		pl
	)
)
print(
	string.format(
		"économie par PNJ allégé : %.0f triangles (%.1f %%), %.1f MeshParts (%.1f %%)",
		mf - ml,
		(mf - ml) / mf * 100,
		pf - pl,
		(pf - pl) / pf * 100
	)
)
local function scenario(name, full, light)
	local tris = full * mf + light * ml
	local parts = full * pf + light * pl
	print(
		string.format(
			"%-44s %7.0f triangles, %5.0f MeshParts (+ autant de soudures)",
			name,
			tris,
			parts
		)
	)
end
scenario("20 PNJ visibles, avant (tous complets)", 20, 0)
scenario("20 PNJ visibles, téléphone (12 complets, 8 allégés)", 12, 8)
scenario("20 PNJ visibles, tous à plus de 60 studs", 0, 20)
scenario("40 PNJ visibles, avant", 40, 0)
scenario("40 PNJ visibles, téléphone (12 complets, 28 allégés)", 12, 28)
