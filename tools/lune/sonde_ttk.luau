--!nocheck
local B = require("../../src/shared/logic/BalanceSim")
local D = require("../../src/shared/data/ReperesMonstresData")
for _, id in D.regions.val_d_aube.especes do
	local e = D.especes[id]
	for _, lv in { e.niveaux[1], e.niveaux[2] } do
		local p = B.playerProfile(lv, "epeiste")
		local m = B.monsterProfile(id, lv)
		local ttk = B.timeToKill(p, m)
		local die = B.timeToDie(m, p)
		print(id, lv, string.format("ttk %.1f mort %.1f ratio %.2f", ttk.realistic, die, die / ttk.realistic))
	end
end
