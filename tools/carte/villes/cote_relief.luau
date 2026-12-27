-- Relief naturel d'un rectangle (CarteRelief) au pas du terrain, pour cote_plan.py. Hors de Studio :
--   lune run tools/carte/villes/cote_relief.luau -- <x0> <x1> <z0> <z1> <sortie.json>
-- Sortie : hauteur au centre de chaque case de 4 studs (dixièmes de stud), niveau d'eau, matière voulue.
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local CarteRelief = require("../../../src/shared/logic/CarteRelief") :: any
local CarteSols = require("../../../src/shared/logic/CarteSols") :: any
local carte = require("../../../src/shared/data/carte") :: any

local PAS = 4
local a = table.clone(process.args)
if a[1] == "--" then
	table.remove(a, 1)
end
local x0, x1, z0, z1 =
	tonumber(a[1]) :: number,
	tonumber(a[2]) :: number,
	tonumber(a[3]) :: number,
	tonumber(a[4]) :: number
local lecteur = CarteRelief.new(carte)
local w, d = (x1 - x0) / PAS, (z1 - z0) / PAS
local hauteurs, eaux, sols, noms, rang =
	table.create(w * d), table.create(w * d), table.create(w * d), {}, {}
for b = 0, d - 1 do
	for c = 0, w - 1 do
		local x, z = x0 + (c + 0.5) * PAS, z0 + (b + 0.5) * PAS
		local h, niveau, _, _, rive, axe, demi, voie = lecteur.sample(x, z)
		local dx = (lecteur.height(x + PAS, z) - lecteur.height(x - PAS, z)) / (2 * PAS)
		local dz = (lecteur.height(x, z + PAS) - lecteur.height(x, z - PAS)) / (2 * PAS)
		local m = CarteSols.pick(
			lecteur.biome(x, z),
			x,
			z,
			dx,
			dz,
			rive,
			niveau ~= nil and niveau > h,
			axe,
			demi,
			voie
		)
		if not rang[m] then
			table.insert(noms, m)
			rang[m] = #noms - 1
		end
		table.insert(hauteurs, math.round(h * 10))
		table.insert(eaux, if niveau then math.round(niveau * 10) else -99999)
		table.insert(sols, rang[m])
	end
end
local routes = {}
for _, r in carte.routes do
	local points, dedans = {}, false
	for x, z, y, l in string.gmatch(r.points, "(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)") do
		local px, pz = tonumber(x) :: number, tonumber(z) :: number
		dedans = dedans or (px > x0 and px < x1 and pz > z0 and pz < z1)
		table.insert(points, { px, pz, tonumber(y), tonumber(l) })
	end
	if dedans then
		table.insert(routes, { id = r.id, type = r.type, points = points })
	end
end
local rivieres = {}
for _, r in carte.eaux.rivieres do
	local ligne = {}
	for x, z, y, l in string.gmatch(r.points, "(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+),(%-?[%d%.]+)") do
		table.insert(ligne, { tonumber(x), tonumber(z), tonumber(y), tonumber(l) })
	end
	table.insert(rivieres, ligne)
end
fs.writeFile(
	a[5],
	serde.encode("json", {
		w = w,
		d = d,
		x0 = x0,
		z0 = z0,
		hauteurs = hauteurs,
		eaux = eaux,
		sols = sols,
		noms = noms,
		routes = routes,
		rivieres = rivieres,
	})
)
print(w, d, table.concat(noms, " "), #routes)
