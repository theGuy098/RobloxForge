--!nocheck
-- Plans des quartiers d'Auréval : VillePlan sur le relief de CarteRelief, rues nivelées, contrôles, export JSON.
-- Usage (racine du dépôt) : lune run tools/carte/villes/aureval_plan <dossier de sortie> [quartier à exporter]
-- Tous les lieux sont toujours calculés : chacun contourne ceux d'avant et partage leur sol.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local VilleGeo = require("../../../src/shared/logic/VilleGeo")
local VillePlan = require("../../../src/shared/logic/VillePlan")
local VilleControle = require("../../../src/shared/logic/VilleControle")
local CarteRelief = require("../../../src/shared/logic/CarteRelief")
local Catalogue = require("../../../src/shared/data/VilleCatalogue")
local carte = require("../../../src/shared/data/carte")
local Donnees = require("./aureval_donnees")
local Sol = require("./aureval_sol")

local GRILLE = 160 -- points de relief par côté de planche
local CHAMP = math.rad(50) -- demi-champ horizontal d'un téléphone en paysage
local ECART_DOUBLON = 45 -- studs : deux immeubles identiques plus proches se remarquent
local PENTE_CHARRETTE = 0.25 -- au-delà, il faut un escalier

local fonction = {}
for _, f in serde.decode("json", fs.readFile("art/export/premium/villes/ville.json")).batiments do
	fonction[f.id] = f.fonction
end
local lecteur = CarteRelief.new(carte)
local sortie, seul = process.args[1], process.args[2]
if process.args[3] == "vite" then -- essai d'un seul lieu : sans ses voisins, donc jamais pour une pose
	for i = #Donnees.lieux, 1, -1 do
		if Donnees.lieux[i].id ~= seul then
			table.remove(Donnees.lieux, i)
		end
	end
end
local sol = Sol.composer(Donnees.lieux, lecteur.height)

-- Ce que les lieux déjà tracés occupent : bâtiments, puis tronçons de rue. Un lieu voisin les contourne.
local batis, troncons = {}, {}
local function ajouterVoisins(cible, liste, lieu)
	for _, f in liste do
		if VilleGeo.dist(f.x, f.z, lieu.centre.x, lieu.centre.z) < lieu.rayon * 1.3 then
			table.insert(cible, f)
		end
	end
	return cible
end
-- Les routes figées du continent traversent les quartiers : rien ne se bâtit dessus.
for _, route in carte.routes do
	local a = nil
	for x, z, _, l in string.gmatch(route.points, "([^,;]+),([^,;]+),([^,;]+),([^,;]+)") do
		local c = { x = tonumber(x), z = tonumber(z) }
		if a then
			table.insert(troncons, {
				nom = route.id,
				x = (a.x + c.x) / 2,
				z = (a.z + c.z) / 2,
				w = tonumber(l) + 4,
				d = VilleGeo.dist(a.x, a.z, c.x, c.z),
				yaw = math.deg(math.atan2(c.x - a.x, c.z - a.z)),
			})
		end
		a = c
	end
end
local plans = {}
for _, lieu in Donnees.lieux do
	local catalogue = {}
	for _, m in Catalogue do
		if
			m.famille == "ville"
			and (m.role ~= "public" or table.find(lieu.publics, fonction[m.id]))
		then
			table.insert(catalogue, m)
		end
	end
	local propres = lieu.fixes
	local autres = ajouterVoisins(table.clone(propres), batis, lieu)
	lieu.fixes = ajouterVoisins(table.clone(autres), troncons, lieu)
	local plan = VillePlan.generer(lieu, catalogue, sol)
	lieu.fixes = propres
	table.insert(plans, { lieu = lieu, plan = plan, autres = autres })
	for _, b in plan.batiments do
		table.insert(
			batis,
			{ nom = b.modele, x = b.x, z = b.z, w = b.w, d = b.d, yaw = math.deg(b.yaw) }
		)
	end
	for _, rue in plan.rues do
		for i = 1, #rue.points - 3, 3 do
			local a, c = rue.points[i], rue.points[i + 3]
			table.insert(troncons, {
				nom = rue.nom,
				x = (a.x + c.x) / 2,
				z = (a.z + c.z) / 2,
				w = rue.largeur,
				d = VilleGeo.dist(a.x, a.z, c.x, c.z),
				yaw = math.deg(math.atan2(c.x - a.x, c.z - a.z)),
			})
		end
	end
end
local final = Sol.niveler(plans, sol)

for _, e in plans do
	local lieu, plan, propres = e.lieu, e.plan, e.lieu.fixes
	if seul and seul ~= lieu.id then
		continue
	end
	-- Le seuil suit la rue nivelée ; le dénivelé restant sous l'emprise se règle au terrain (dalle et raccord).
	for _, b in plan.batiments do
		local x, z = VilleGeo.versMonde(b, b.porte, -b.d / 2 - 3)
		b.y = final(x, z)
	end
	lieu.fixes = e.autres
	local defauts, mesures = VilleControle.controler(plan, lieu, final)
	lieu.fixes = propres
	for i, a in plan.batiments do
		for k = i + 1, #plan.batiments do
			local b = plan.batiments[k]
			if a.modele == b.modele and VilleGeo.dist(a.x, a.z, b.x, b.z) < ECART_DOUBLON then
				table.insert(
					defauts,
					string.format("doublon proche %s en %d,%d", a.modele, a.x, a.z)
				)
			end
		end
	end
	print(
		string.format(
			"== %s : empreinte %s, %d défaut(s)",
			lieu.id,
			VillePlan.empreinte(plan),
			#defauts
		)
	)
	for i = 1, math.min(10, #defauts) do
		print("   - " .. defauts[i])
	end
	-- Pente réelle de chaque rue, mesurée sur 12 studs ; escaliers = tronçons trop raides pour une charrette.
	plan.escaliers = {}
	local raides = {}
	for _, rue in plan.rues do
		local pire, ou = 0, rue.points[1]
		for i = 1, #rue.points - 3 do
			local p, q = rue.points[i], rue.points[i + 3]
			local g = math.abs(final(p.x, p.z) - final(q.x, q.z))
				/ math.max(VilleGeo.dist(p.x, p.z, q.x, q.z), 6)
			if g > PENTE_CHARRETTE then
				table.insert(
					plan.escaliers,
					{ x = p.x, z = p.z, x2 = q.x, z2 = q.z, l = rue.largeur }
				)
			end
			if g > pire then
				pire, ou = g, p
			end
		end
		table.insert(raides, { nom = rue.nom, rang = rue.rang, pente = pire, x = ou.x, z = ou.z })
	end
	table.sort(raides, function(a, b)
		return a.pente > b.pente
	end)
	local liste = {}
	for i = 1, 5 do
		local r = raides[i]
		table.insert(liste, string.format("%s %.0f %% (%d, %d)", r.nom, r.pente * 100, r.x, r.z))
	end
	print("   rues les plus raides : " .. table.concat(liste, " ; "))
	local texte = {}
	for cle, v in mesures do
		table.insert(texte, string.format("%s=%.3g", cle, v))
	end
	table.sort(texte)
	print("   " .. table.concat(texte, "  "))
	local vus, uniques = {}, 0
	for _, b in plan.batiments do
		if not vus[b.modele] then
			vus[b.modele] = true
			uniques += 1
		end
	end
	local pire, pieces, ou = 0, 0, lieu.place
	for _, rue in plan.rues do
		for i = 1, #rue.points, 16 do
			local p = rue.points[i]
			local tris, n = VilleControle.charge(plan, p.x, p.z, 10000, 1100, CHAMP)
			if tris > pire then
				pire, pieces, ou = tris, n, p
			end
		end
	end
	print(
		string.format(
			"   %d modèles ; au pire %d triangles et %d pièces en (%d, %d)",
			uniques,
			pire,
			pieces,
			ou.x,
			ou.z
		)
	)
	local relief, R = {}, lieu.rayon * 1.35
	for k = 0, GRILLE - 1 do
		for i = 0, GRILLE - 1 do
			local x = lieu.centre.x - R + i / (GRILLE - 1) * 2 * R
			local z = lieu.centre.z - R + k / (GRILLE - 1) * 2 * R
			table.insert(relief, math.round(final(x, z) * 10) / 10)
		end
	end
	fs.writeFile(
		`{sortie}/plan_{lieu.id}.json`,
		serde.encode("json", {
			plan = plan,
			lieu = lieu,
			relief = relief,
			grille = GRILLE,
			demi = R,
			defauts = defauts,
			mesures = mesures,
		})
	)
end
