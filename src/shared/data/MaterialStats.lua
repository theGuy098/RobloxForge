--!nocheck
-- GÉNÉRÉ par tools/gen/gen_materiaux_uniques.py : ne pas modifier à la main.
-- id = { rareté 1-4, élément, dureté, tranchant, souplesse, conduction, vitalité, poids, valeur en Écus, usages, provenance, nom corrigé }.

-- stylua: ignore
local parts = { require("./MaterialStats1"), require("./MaterialStats2") }
local out = {}
for _, part in parts do
	for key, value in part do
		out[key] = value
	end
end

return out
