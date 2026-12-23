--!nocheck
-- Imprime les éléments de HudLayout sous forme de table Luau (à coller dans tools/studio/hud_essai.luau :
-- le module n'est pas toujours synchronisé dans Studio) : lune run tools/lune/hud_dump
local HudLayout = require("../../src/shared/logic/HudLayout")
local parts = {}
for _, e in HudLayout.elements do
	if e.group ~= "transient" then
		local ax, ay, _, ox, _, oy = HudLayout.placement(e)
		table.insert(parts, string.format('{"%s","%s","%s",%s,%s,%d,%d,%d,%d}', e.id, e.group, e.inset, ax, ay, ox, oy, e.w, e.h))
	end
end
print("{" .. table.concat(parts, ",") .. "}")
