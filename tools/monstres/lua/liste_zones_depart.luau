--!nocheck
-- Liste les espèces des zones de départ (rives, champs de sel) avec silhouette, taille, morphotype et niveaux de zone.
-- Lecture seule. Lune : lune run tools/monstres/lua/liste_zones_depart.luau
local Loader = require("../../../tests/support/Loader")
local Bestiary = Loader.load("data", "Bestiary")
local Catalogue = require("../../../src/shared/data/monstres/catalogue")
for _, zone in Bestiary.zones do
	if zone.id == "zone_rives" or zone.id == "zone_champs_de_sel" then
		print(string.format("== %s niveaux %d-%d", zone.id, zone.minLevel, zone.maxLevel))
		for _, e in zone.species do
			local def = Catalogue[e.id]
			print(string.format("%-24s %-10s taille %.1f %s", e.id, e.silhouette, e.size, def and def.morphotype or "SANS CATALOGUE"))
		end
		for _, b in zone.bosses do
			print(string.format("BOSS %-20s %-10s taille %.1f variante de %s", b.id, b.silhouette, b.size or -1, tostring(b.variantOf)))
		end
	end
end
