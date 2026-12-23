--!nocheck
-- Tableau des rectangles de l'interface tactile permanente : lune run tools/lune/hud_rects
local HudLayout = require("../../src/shared/logic/HudLayout")

for _, screen in HudLayout.screens do
	local i = screen.insets
	print(
		string.format(
			"== %s (barre %d, gauche %d, droite %d, bas %d) ==",
			screen.name,
			i.top,
			i.left,
			i.right,
			i.bottom
		)
	)
	for _, element in HudLayout.elements do
		local r = HudLayout.rect(screen, element)
		print(
			string.format(
				"%-10s %-9s x %4d..%4d  y %4d..%4d  (%dx%d)",
				element.id,
				element.group,
				r.x0,
				r.x1,
				r.y0,
				r.y1,
				element.w,
				element.h
			)
		)
	end
	local conflicts = HudLayout.conflicts(screen)
	print(`chevauchements : {#conflicts}`)
end
