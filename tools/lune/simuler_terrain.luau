--!nocheck
-- Simulation du terrain écrit autour des joueurs : N cavaliers dispersés sur les 18 routes, au galop, sans pause.
-- Usage : lune run tools/lune/simuler_terrain [joueurs] [minutes] [ms par morceau]
-- Le coût d'un morceau vient de la mesure dans Studio ; sans argument, il est mesuré ici.
local process = require("@lune/process")
local CarteRelief = require("../../src/shared/logic/CarteRelief")
local CarteSols = require("../../src/shared/logic/CarteSols")
local Carte = require("../../src/shared/data/carte")
local Data = require("../../src/shared/data/TerrainContinentData")
local File = require("../../src/shared/logic/TerrainContinentFile")
local Morceau = require("../../src/shared/logic/TerrainContinentMorceau")

local joueursN, minutes = tonumber(process.args[1]) or 50, tonumber(process.args[2]) or 15
local debut = os.clock()
local reader = CarteRelief.new(Carte)
print(string.format("carte lue en %.2f s", os.clock() - debut))

local routes = {}
for _, r in Carte.routes do
	local pts = {}
	for x, z in string.gmatch(r.points, "([^,;]+),([^,;]+),[^,;]+,[^,;]+") do
		table.insert(pts, { tonumber(x), tonumber(z) })
	end
	table.insert(routes, pts)
end

local outils = {
	lecteur = reader,
	sols = CarteSols,
	matieres = setmetatable({}, { __index = function(_, n) return n end }),
	air = "Air", voxel = Data.voxel, epaisseur = Data.epaisseur, vides = {},
}
local cout = tonumber(process.args[3])
if not cout then
	local n, t, cases = 0, os.clock(), 0
	for index, r in routes do
		for q = 1, 3 do
			local p = r[math.max(1, #r * q // 4)]
			local x0, z0 = p[1] // 128 * 128, p[2] // 128 * 128
			local c = Morceau.ouvrir(outils, { x0 = x0, x1 = x0 + 128, z0 = z0, z1 = z0 + 128 })
			while not Morceau.avancer(c) do end
			n += 1
			cases += c.resultat.hauteur * 1024
		end
	end
	cout = (os.clock() - t) / n * 1000
	print(string.format("calcul mesuré sur %d morceaux : %.1f ms, %.0f cases en moyenne", n, cout, cases / n))
end

local IMAGE = 1 / 60
local file = File.new(Data)
local joueurs = {}
for index = 1, joueursN do
	local r = routes[(index - 1) % #routes + 1]
	local rang = math.max(1, math.floor(#r * ((index * 0.618) % 1)))
	table.insert(joueurs, { route = r, rang = rang, sens = if index % 2 == 0 then 1 else -1, x = r[rang][1], z = r[rang][2], vx = 0, vz = 0 })
end
local demandes, suivante, travail = {}, 1, 0
local temps, plan = 0, math.huge
local pireRetard, retards, images, occupe, pic, ecrits, retires = 0, 0, 0, 0, 0, 0, 0
local depuisSansSol, premierPret = 0, nil
local rayonMin, attenteMax = math.huge, 0
while temps < minutes * 60 do
	if plan >= Data.replanifier then
		plan = 0
		demandes, suivante = File.classer(file, joueurs, {}, temps), 1
		local attente = #demandes * cout / 1000 / (Data.budgetLointain * 60)
		attenteMax = math.max(attenteMax, if temps > 120 then attente else 0)
		File.ajuster(file, attente)
		for index, m in File.perimes(file, joueurs, {}, temps) do
			if index > Data.retraitsParPlan then break end
			File.oter(file, m.i, m.k)
			retires += 1
		end
		if temps > 120 then rayonMin = math.min(rayonMin, file.rayon) end
	end
	-- Comme le service : tout le budget pour un sol nécessaire, moins pour le lointain.
	local tete = demandes[suivante]
	travail += (if tete and File.pressant(tete) then Data.budget else Data.budgetLointain) * 1000
	while travail >= cout do
		local d = demandes[suivante]
		if not d then travail = 0 break end
		suivante += 1
		File.poser(file, d.i, d.k, temps)
		travail -= cout
		ecrits += 1
		occupe += cout / 1000
	end
	pic = math.max(pic, file.nombre)
	local tousPrets = true
	for _, j in joueurs do
		local cible = j.route[j.rang]
		local dx, dz = cible[1] - j.x, cible[2] - j.z
		local d = math.sqrt(dx * dx + dz * dz)
		-- Un joueur dont le sol manque est tenu sur place par le service.
		if File.pret(file, j.x, j.z, 8) then
			if d < 1 then
				j.rang += j.sens
				if not j.route[j.rang] then
					j.sens = -j.sens
					j.rang += 2 * j.sens
				end
			else
				local pas = math.min(d, 35 * IMAGE)
				j.x += dx / d * pas
				j.z += dz / d * pas
				j.vx, j.vz = dx / d * 35, dz / d * 35
			end
		else
			tousPrets = false
			if premierPret then retards += 1 end
		end
	end
	if tousPrets and not premierPret then premierPret = temps end
	temps += IMAGE
	plan += IMAGE
	images += 1
end
print(string.format("%d joueurs, %d min, %.1f ms par morceau", joueursN, minutes, cout))
print(string.format("tous les joueurs ont un sol après %.1f s ; ensuite %d images-joueur sans sol", premierPret or -1, retards))
print(string.format("portée la plus basse après 2 min : %.0f studs ; à la fin %.0f ; attente max %.1f s", rayonMin, file.rayon, attenteMax))
print(string.format("morceaux écrits %d (%.1f par seconde), retirés %d, présents au plus %d (%.0f km2)", ecrits, ecrits / temps, retires, pic, pic * 0.016384))
print(string.format("temps du serveur : %.1f %% d'une image à 60 Hz en moyenne", occupe / temps * 100))
