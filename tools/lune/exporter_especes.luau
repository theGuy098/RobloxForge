-- Écrit especes.json et inventaire.json pour la rédaction des matériaux : lune run tools/lune/exporter_especes
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local R = "../../src/shared/data/"
local B = require(R .. "Bestiary")
local W = require(R .. "WildlifeData")
local M = require(R .. "MaterialData")
local L = require(R .. "MaterialLore")
local e = {}
for _, z in B.zones do
	for g, l in { monstre = z.species, boss = z.bosses } do
		for _, s in l do
			table.insert(
				e,
				{
					id = s.id,
					nom = s.name,
					genre = g,
					fichier = z.region,
					silhouette = s.silhouette,
					features = s.features,
					couleurs = s.colors,
					taille = s.size,
					niveau = (z.minLevel + z.maxLevel) // 2,
				}
			)
		end
	end
end
local par = {}
for _, m in M.materials do
	if m.source == "chasse" and m.animal then
		par[m.animal] = par[m.animal] or {}
		table.insert(par[m.animal], m.id)
	end
end
for _, s in W.species do
	table.insert(
		e,
		{
			id = s.id,
			nom = s.name,
			genre = "faune",
			fichier = "faune",
			silhouette = s.silhouette,
			features = s.features,
			couleurs = s.colors,
			taille = s.size,
			niveau = s.minLevel,
			animal = s.animal,
			deja = par[s.animal] or {},
		}
	)
end
local inv = {}
for _, m in M.materials do
	-- Les drops uniques sont du contenu (contenu/monstres), pas de l'inventaire de départ.
	if m.source == "creature" then
		continue
	end
	table.insert(
		inv,
		{
			id = m.id,
			nom = m.name or m.id,
			famille = m.family,
			niveau = m.level,
			source = m.source or "origine",
			region = m.region,
			animal = m.animal,
		}
	)
end
fs.writeFile("tools/gen/contenu/especes.json", serde.encode("json", e, false))
fs.writeFile("tools/gen/contenu/inventaire.json", serde.encode("json", inv, false))
print(#e, #inv)
