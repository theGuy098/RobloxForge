--!strict
-- Raccourcis d'écriture pour data/combat/fx/*.lua. Aucune logique : L construit une couche,
-- P une phase. Les noms d'effets et les bornes sont dans FxSpec ; le test tests/FxSpec.spec.lua
-- refuse toute valeur hors bornes.
--
--   L("flash", 0, { at = "target", size = 6, c = "glow", c2 = "primary" })
--   P("net", { L(...), L(...) })        -- arc : "net" | "onde" | "eclats" | "dechire" (coups de mêlée)

local FxDsl = {}

function FxDsl.L(fx: string, t: number, params: { [string]: any }?): { [string]: any }
	local layer: { [string]: any } = { fx = fx, t = t }
	if params then
		for key, value in params do
			layer[key] = value
		end
	end
	return layer
end

function FxDsl.P(
	arc: string?,
	layers: { { [string]: any } }
): { arc: string?, layers: { { [string]: any } } }
	return { arc = arc, layers = layers }
end

return FxDsl
