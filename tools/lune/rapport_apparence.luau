--!nocheck
-- Rapport de lisibilité des apparences (§3.5) : lune run tools/lune/rapport_apparence
-- Écrit docs/monstres/rapport_apparence.md et sort avec le code 1 si une règle n'est pas respectée.
-- Surfaces : champ area de art/export/monstres.json, à défaut tris.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Bestiary = require("../../src/shared/data/Bestiary")
local Apparence = require("../../src/shared/logic/monstres/Apparence")

local monstres = serde.decode("json", fs.readFile("art/export/monstres.json"))

local function decimal(valeur, chiffres)
	return (string.gsub(string.format("%." .. chiffres .. "f", valeur), "%.", ","))
end

local function pourcent(fraction)
	return decimal(fraction * 100, 1) .. " %"
end

local function nomEspece(membre)
	return membre.name .. (membre.boss and " (boss)" or "")
end

local erreurs = {}
local lignesRegions = {}
local nbCreatures = 0

for _, zone in Bestiary.zones do
	local solRgb = Apparence.sols[zone.region]
	local creatures = {}
	for _, species in zone.species do
		table.insert(creatures, { data = species, boss = false })
	end
	for _, boss in zone.bosses do
		table.insert(creatures, { data = boss, boss = true })
	end

	local membres = {}
	local lignes = {}
	if solRgb == nil then
		table.insert(erreurs, zone.region .. " : sol absent de Apparence.sols")
	end

	for _, entree in creatures do
		nbCreatures += 1
		local id = entree.data.id
		local entry = monstres[entree.data.model]
		local fiche = Apparence.get(id)
		if entry == nil then
			table.insert(
				erreurs,
				id .. " : modèle « " .. entree.data.model .. " » absent de monstres.json"
			)
		elseif fiche == nil then
			table.insert(erreurs, id .. " : aucune apparence dans data/monstres/apparences")
		else
			local surfaces = {}
			for role, part in entry.parts do
				surfaces[role] = part.area or part.tris
			end
			for _, message in Apparence.verifier(id, fiche, surfaces, solRgb or { 128, 128, 128 }) do
				table.insert(erreurs, message)
			end
			local dominante = fiche.roles[fiche.dominante]
			if dominante ~= nil then
				table.insert(membres, {
					id = id,
					name = entree.data.name,
					rgb = dominante.rgb,
					boss = entree.boss,
					fiche = fiche,
					surfaces = surfaces,
				})
			end
		end
	end

	for _, message in Apparence.verifierRegion(zone.region, membres) do
		table.insert(erreurs, message)
	end

	for index, membre in membres do
		local mesures = Apparence.mesures(membre.fiche, membre.surfaces)
		local _, _, valeur = Apparence.hsv(membre.rgb)
		local ecartLumSol = if solRgb
			then Apparence.ecartLuminance(mesures.lum, Apparence.luminance(solRgb))
			else 0
		local ecartTeinteSol = if solRgb then select(1, Apparence.ecarts(membre.rgb, solRgb)) else 0

		-- Voisin le plus proche en teinte, dans la même région.
		local voisin = "—"
		local meilleur = math.huge
		for other, autre in membres do
			if other ~= index then
				local teinte, lum = Apparence.ecarts(membre.rgb, autre.rgb)
				if teinte < meilleur then
					meilleur = teinte
					voisin = string.format(
						"%s : %s° / %s",
						autre.name,
						decimal(teinte, 0),
						pourcent(lum)
					)
				end
			end
		end

		table.insert(
			lignes,
			string.format(
				"| %s | %d ; %d ; %d (V %s) | %s | %s | %s | %s / %s° | %s |",
				nomEspece(membre),
				membre.rgb[1],
				membre.rgb[2],
				membre.rgb[3],
				decimal(valeur, 2),
				decimal(mesures.lum, 3),
				pourcent(mesures.sombre),
				pourcent(mesures.brillant),
				pourcent(ecartLumSol),
				decimal(ecartTeinteSol, 0),
				voisin
			)
		)
	end

	table.insert(lignesRegions, "## " .. zone.name .. " (" .. zone.region .. ")")
	table.insert(lignesRegions, "")
	if solRgb then
		table.insert(
			lignesRegions,
			string.format("Sol : %d ; %d ; %d.", solRgb[1], solRgb[2], solRgb[3])
		)
		table.insert(lignesRegions, "")
	end
	table.insert(
		lignesRegions,
		"| Espèce | Dominante (RGB) | Luminance moy. | % sombre | % brillant | Écart au sol (lum. / teinte) | Voisin le plus proche (teinte / lum.) |"
	)
	table.insert(lignesRegions, "|---|---|---|---|---|---|---|")
	for _, ligne in lignes do
		table.insert(lignesRegions, ligne)
	end
	table.insert(lignesRegions, "")
end

local statut = if #erreurs == 0 then "OK" else "ÉCHEC"
local sortie = {
	"# Rapport d'apparence des monstres",
	"",
	"> Fichier généré par `lune run tools/lune/rapport_apparence` : ne pas modifier à la main.",
	"",
	string.format(
		"Résultat : **%s** (%d créatures, %d violation(s)).",
		statut,
		nbCreatures,
		#erreurs
	),
	"",
	"Règles : dominante V entre 0,30 et 0,85 ; surface V < 0,15 à 15 % au plus ; matériaux brillants à 20 % au plus ;",
	"au moins 2 matériaux ; contraste avec le sol (luminance moyenne à 25 % d'écart relatif, ou teinte à 30°) ;",
	"entre espèces d'une même région, teinte à 30° d'écart ou luminance à 25 % d'écart relatif.",
	"",
}
for _, ligne in lignesRegions do
	table.insert(sortie, ligne)
end
table.insert(sortie, "## Violations")
table.insert(sortie, "")
if #erreurs == 0 then
	table.insert(sortie, "Aucune.")
else
	for _, message in erreurs do
		table.insert(sortie, "- " .. message)
	end
end
table.insert(sortie, "")

fs.writeDir("docs/monstres")
fs.writeFile("docs/monstres/rapport_apparence.md", table.concat(sortie, "\n"))

print(
	"Apparences : "
		.. statut
		.. " ("
		.. #erreurs
		.. " violation(s)), rapport : docs/monstres/rapport_apparence.md"
)
for _, message in erreurs do
	print("  " .. message)
end

if #erreurs > 0 then
	process.exit(1)
end
