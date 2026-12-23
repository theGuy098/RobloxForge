--!nocheck
-- Coût des PNJ assemblés : pièces (MeshParts), triangles et instances, d'après art/export/pnj_modules.json.
-- Usage : lune run tools/lune/cout_pnj
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local Modules = require("../../src/shared/data/NpcModules")
local Composer = require("../../src/shared/logic/NpcComposer")

local json = serde.decode("json", fs.readFile("art/export/pnj_modules.json"))
local CATEGORIES = {
	{ "outfit", "outfits" },
	{ "face", "faces" },
	{ "hair", "hairs" },
	{ "beard", "beards" },
	{ "hat", "hats" },
	{ "accessory", "accessories" },
}
-- Corps R15 caché (17 pièces : 15 membres, racine, tête) + 15 Motor6D + 14 soudures par pièce de tenue.
local BASE_PARTS = 16
local BASE_INSTANCES = 16 + 15 + 15 * 3 + 6 -- parts + Motor6D + attachments (3 en moyenne) + humanoïde, animator, etc.

local jobs = { "villageois" }
local jobSet = { villageois = true }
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

local function statistics(list)
	table.sort(list)
	local sum = 0
	for _, v in list do
		sum += v
	end
	return sum / #list, list[#list // 2], list[math.floor(#list * 0.95)], list[#list]
end

local tris, pieces, instances = {}, {}, {}
local worst = { tris = 0 }
for i = 1, 2000 do
	local c = Composer.compose(Modules, "cout_" .. i * 7717, jobs[i % #jobs + 1], nil)
	local t, p = 0, 0
	local detail = {}
	for _, cat in CATEGORIES do
		local entry = c[cat[1]]
		if entry then
			local info = json.pieces[cat[2]][entry.id]
			t += info.tris
			p += #info.objects
			detail[cat[1]] = entry.id .. ":" .. info.tris
		end
	end
	table.insert(tris, t)
	table.insert(pieces, p)
	table.insert(instances, BASE_INSTANCES + p * 2) -- MeshPart + Weld par pièce
	if t > worst.tris then
		worst = { tris = t, d = detail }
	end
end
local function show(name, list, unit)
	local mean, median, p95, max = statistics(list)
	print(
		string.format(
			"%-10s moyenne %.0f, médiane %.0f, p95 %.0f, max %.0f %s",
			name,
			mean,
			median,
			p95,
			max,
			unit
		)
	)
end
show("triangles", tris, "triangles par PNJ")
show("pièces", pieces, "MeshParts par PNJ (+16 membres R15 invisibles)")
show("instances", instances, "instances par PNJ (estimation)")
local over = 0
for _, t in tris do
	if t > 9000 then
		over += 1
	end
end
print(
	string.format(
		"Au-dessus du budget de 9000 triangles : %d sur %d (%.1f%%)",
		over,
		#tris,
		over / #tris * 100
	)
)
local mean = statistics(tris)
print(
	string.format(
		"20 PNJ visibles : %.0f triangles en moyenne, %.0f si les 20 étaient du p95",
		mean * 20,
		select(3, statistics(tris)) * 20
	)
)
print("Pire cas : " .. tostring(worst.tris) .. " " .. serde.encode("json", worst.d))
-- Plus gros morceaux du catalogue
for _, cat in { "outfits", "faces", "hairs", "hats", "accessories" } do
	local big, bigId = 0, ""
	for id, info in json.pieces[cat] do
		if info.tris > big then
			big, bigId = info.tris, id
		end
	end
	print(string.format("plus lourd %-12s %s %d triangles", cat, bigId, big))
end
