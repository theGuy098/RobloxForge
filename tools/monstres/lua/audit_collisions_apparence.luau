-- Paires d espèces d une même zone dont les couleurs dominantes se confondent (règle de tests/Apparence.spec.lua), et part de même silhouette.
-- Lancer : lune run tools/monstres/lua/audit_collisions_apparence
local Bestiary = require("../../../src/shared/data/Bestiary")
local Apparence = require("../../../src/shared/logic/monstres/Apparence")
local total, same, zonesN = 0, 0, 0
for _, zone in Bestiary.zones do
	local m = {}
	for _, l in { zone.species, zone.bosses } do
		for _, s in l do
			local f = Apparence.get(s.id)
			if f and f.roles[f.dominante] then table.insert(m, { id = s.id, sil = s.silhouette, rgb = f.roles[f.dominante].rgb }) end
		end
	end
	zonesN += #m
	for i = 1, #m do
		for j = i + 1, #m do
			local dh, dl = Apparence.ecarts(m[i].rgb, m[j].rgb)
			if dh < 30 and dl < 0.25 then
				total += 1
				if m[i].sil == m[j].sil then same += 1 end
			end
		end
	end
end
print("especes", zonesN, "paires en collision", total, "dont meme silhouette", same)
