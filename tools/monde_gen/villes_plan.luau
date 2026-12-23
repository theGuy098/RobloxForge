--!nocheck
-- Calcule les plans de ville hors de Studio, les contrôle et les écrit en JSON pour villes_apercu.py.
-- Usage (racine du dépôt) : lune run tools/monde_gen/villes_plan [dossier de sortie]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local VilleGeo = require("../../src/shared/logic/VilleGeo")
local VillePlan = require("../../src/shared/logic/VillePlan")
local VilleControle = require("../../src/shared/logic/VilleControle")
local ReliefLocal = require("../../src/shared/logic/ReliefLocal")
local Data = require("../../src/shared/data/VillePlanData")
local Catalogue = require("../../src/shared/data/VilleCatalogue")

local GRILLE = 96 -- points de relief par côté, pour le fond de l'aperçu
local CHAMP = math.rad(50) -- demi-champ horizontal d'un téléphone en paysage

local sortie = process.args[1] or "art/preview/premium/villes"
for _, lieu in Data.lieux do
	local debut = os.clock()
	local sol = VilleGeo.solDe(lieu, ReliefLocal.hauteur)
	local plan = VillePlan.generer(lieu, Catalogue, sol)
	local duree = os.clock() - debut
	local defauts, mesures = VilleControle.controler(plan, lieu, sol)
	print(
		string.format(
			"== %s : %.2f s, empreinte %s, %d défaut(s)",
			lieu.id,
			duree,
			VillePlan.empreinte(plan),
			#defauts
		)
	)
	for i = 1, math.min(8, #defauts) do
		print("   - " .. defauts[i])
	end
	local texte = {}
	for cle, valeur in mesures do
		table.insert(texte, string.format("%s=%.4g", cle, valeur))
	end
	table.sort(texte)
	print("   " .. table.concat(texte, "  "))
	-- Budget : pire point parmi les rues (un sur douze), pire regard, bâtiments seuls.
	for _, proche in { 90, 130, 180, 240, 10000 } do
		local pire, pieces, ou = 0, 0, lieu.place
		for _, rue in plan.rues do
			for i = 1, #rue.points, 12 do
				local p = rue.points[i]
				local tris, n = VilleControle.charge(plan, p.x, p.z, proche, 1000, CHAMP)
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
	local relief = {}
	local R = lieu.rayon * 1.75
	for k = 0, GRILLE - 1 do
		for i = 0, GRILLE - 1 do
			local x = lieu.centre.x - R + i / (GRILLE - 1) * 2 * R
			local z = lieu.centre.z - R + k / (GRILLE - 1) * 2 * R
			table.insert(relief, math.round(sol(x, z) * 10) / 10)
		end
	end
	fs.writeFile(
		`{sortie}/plan_{lieu.id}.json`,
		serde.encode(
			"json",
			{ plan = plan, lieu = lieu, relief = relief, demi = R, defauts = defauts }
		)
	)
end
