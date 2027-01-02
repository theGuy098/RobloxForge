--!nocheck
-- Tout le récit avec des services qui changent, des départs au milieu d'une scène et des déconnexions à chaque
-- profondeur (tests/support/JoueurComplet).
local J = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.JoueurComplet else "./support/JoueurComplet"
)

return function()
	describe("reprises au long de toute l'histoire", function()
		it("supporte des services qui s'allument et s'éteignent entre deux gestes", function()
			for index = 1, 48 do
				J.play(J.planOf(index * 5, { shuffle = true }), expect)
			end
		end)

		it("reprend après une déconnexion à chaque profondeur de chaque scène", function()
			for index = 1, 36 do
				J.play(J.planOf(index * 7, { cut = true }), expect)
			end
		end)

		it("supporte les départs au milieu d'une scène et les faits parasites", function()
			for index = 1, 36 do
				J.play(J.planOf(index * 11, { restless = true, noise = true }), expect)
			end
		end)
	end)
end
