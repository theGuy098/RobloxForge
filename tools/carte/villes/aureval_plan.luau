--!nocheck
-- Plans des quartiers d'Auréval : VillePlan sur le relief de CarteRelief, contrôles, export JSON pour la planche.
-- Usage (racine du dépôt) : lune run tools/carte/villes/aureval_plan <dossier de sortie> [quartier]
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
local fiches = serde.decode("json", fs.readFile("art/export/premium/villes/ville.json")).batiments
local fonction = {}
for _, f in fiches do
	fonction[f.id] = f.fonction
end

local lecteur = CarteRelief.new(carte)
local sortie, seul = process.args[1], process.args[2]
local sol = Sol.composer(Donnees.lieux, lecteur.height)

-- Ce que les lieux déjà tracés occupent : bâtiments, puis tronçons de rue. Un lieu voisin les contourne.
local batis, troncons = {}, {}
local function voisins(liste, lieu)
	local sortie = table.clone(lieu.fixes)
	for _, f in liste do
		if VilleGeo.dist(f.x, f.z, lieu.centre.x, lieu.centre.z) < lieu.rayon * 1.3 then
			table.insert(sortie, f)
		end
	end
	return sortie
end
local function retenir(plan)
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
	local propres, autres = lieu.fixes, voisins(batis, lieu)
	lieu.fixes = table.move(
		voisins(troncons, lieu),
		#propres + 1,
		#troncons + #propres,
		#autres + 1,
		table.clone(autres)
	)
	local plan = VillePlan.generer(lieu, catalogue, sol)
	lieu.fixes = autres
	local defauts, mesures = {}, {}
	if not seul or seul == lieu.id then
		defauts, mesures = VilleControle.controler(plan, lieu, sol)
	end
	lieu.fixes = propres
	retenir(plan)
	if seul and seul ~= lieu.id then
		continue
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
	local texte = {}
	for cle, v in mesures do
		table.insert(texte, string.format("%s=%.3g", cle, v))
	end
	table.sort(texte)
	print("   " .. table.concat(texte, "  "))
	local modeles, uniques = {}, 0
	for _, b in plan.batiments do
		if not modeles[b.modele] then
			modeles[b.modele] = true
			uniques += 1
		end
	end
	for _, proche in { 130, 240, 10000 } do
		local pire, pieces, ou = 0, 0, lieu.place
		for _, rue in plan.rues do
			for i = 1, #rue.points, 12 do
				local p = rue.points[i]
				local tris, n = VilleControle.charge(plan, p.x, p.z, proche, 1100, CHAMP)
				if tris > pire then
					pire, pieces, ou = tris, n, p
				end
			end
		end
		print(
			string.format(
				"   proche %d : %d triangles, %d pièces au pire (%d, %d)",
				proche,
				pire,
				pieces,
				ou.x,
				ou.z
			)
		)
	end
	print("   modèles différents : " .. uniques)
	local relief, brut, R = {}, {}, lieu.rayon * 1.35
	for k = 0, GRILLE - 1 do
		for i = 0, GRILLE - 1 do
			local x = lieu.centre.x - R + i / (GRILLE - 1) * 2 * R
			local z = lieu.centre.z - R + k / (GRILLE - 1) * 2 * R
			table.insert(relief, math.round(sol(x, z) * 10) / 10)
			table.insert(brut, math.round(lecteur.height(x, z) * 10) / 10)
		end
	end
	fs.writeFile(
		`{sortie}/plan_{lieu.id}.json`,
		serde.encode(
			"json",
			{
				plan = plan,
				lieu = lieu,
				relief = relief,
				brut = brut,
				grille = GRILLE,
				demi = R,
				defauts = defauts,
				mesures = mesures,
			}
		)
	)
end
