--!nocheck
-- GÉNÉRÉ par tools/gen/gen_materiaux_uniques.py : ne pas modifier à la main.
-- Description de chaque matériau.

-- stylua: ignore
local parts = { require("./MaterialLore1"), require("./MaterialLore2"), require("./MaterialLore3") }
local out = {}
for _, part in parts do
	for key, value in part do
		out[key] = value
	end
end

out.eclat_de_felure =
	"Un morceau tombé du ciel pendant que la Fêlure s'ouvre. Il se forge tant qu'il est chaud."

return out
