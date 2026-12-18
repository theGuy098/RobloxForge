--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Leaderboard = Loader.load("logic", "Leaderboard")

-- Construit une entrée valide, en échouant bruyamment si la fabrique refuse (le test serait faux sinon).
local function make(userId, score, reachedAt)
	local entry, reason = Leaderboard.entry(userId, score, reachedAt)
	assert(entry ~= nil, reason)
	return entry
end

return function()
	describe("entry", function()
		it("crée une entrée avec identifiant, score et instant", function()
			local e = make(42, 1500, 100)
			expect(e.userId).to.equal(42)
			expect(e.score).to.equal(1500)
			expect(e.reachedAt).to.equal(100)
		end)

		it("prend 0 comme instant par défaut", function()
			local e = make(42, 10)
			expect(e.reachedAt).to.equal(0)
		end)

		it("refuse un identifiant nul, négatif, décimal ou absent", function()
			for _, bad in { 0, -3, 1.5, 0 / 0, "12", nil } do
				local e, reason = Leaderboard.entry(bad, 10)
				expect(e).to.equal(nil)
				expect(reason).to.equal("user_id_invalid")
			end
		end)

		it("refuse un score négatif, décimal ou infini", function()
			for _, bad in { -1, 2.5, math.huge, "10" } do
				local e, reason = Leaderboard.entry(7, bad)
				expect(e).to.equal(nil)
				expect(reason).to.equal("score_invalid")
			end
		end)

		it("refuse un instant invalide", function()
			local e, reason = Leaderboard.entry(7, 10, -5)
			expect(e).to.equal(nil)
			expect(reason).to.equal("time_invalid")
		end)
	end)

	describe("merge", function()
		it("garde le meilleur score d'un joueur qui apparaît deux fois", function()
			local list = { make(1, 100, 10) }
			local merged = Leaderboard.merge(list, make(1, 250, 50))
			expect(#merged).to.equal(1)
			expect(merged[1].score).to.equal(250)
		end)

		it("ne remplace pas un meilleur score existant", function()
			local list = { make(1, 300, 10) }
			local merged = Leaderboard.merge(list, make(1, 40, 50))
			expect(merged[1].score).to.equal(300)
		end)

		it("garde l'instant le plus ancien à score égal", function()
			local list = { make(1, 300, 90) }
			local merged = Leaderboard.merge(list, make(1, 300, 20))
			expect(merged[1].reachedAt).to.equal(20)
		end)

		it("ajoute un joueur absent de la liste", function()
			local merged = Leaderboard.merge({ make(1, 5, 1) }, make(2, 9, 2))
			expect(#merged).to.equal(2)
		end)

		it("ne modifie jamais la liste reçue", function()
			local list = { make(1, 100, 10) }
			Leaderboard.merge(list, make(1, 250, 50))
			expect(list[1].score).to.equal(100)
		end)
	end)

	describe("top", function()
		it("trie par score décroissant", function()
			local list = { make(1, 10, 1), make(2, 30, 1), make(3, 20, 1) }
			local top = Leaderboard.top(list, 3)
			expect(top[1].userId).to.equal(2)
			expect(top[2].userId).to.equal(3)
			expect(top[3].userId).to.equal(1)
		end)

		it("départage les égalités par ancienneté puis par identifiant", function()
			local list = {
				make(9, 50, 30),
				make(4, 50, 10),
				make(2, 50, 10),
			}
			local top = Leaderboard.top(list, 3)
			expect(top[1].userId).to.equal(2)
			expect(top[2].userId).to.equal(4)
			expect(top[3].userId).to.equal(9)
		end)

		it("donne le même ordre quel que soit l'ordre d'entrée", function()
			local a = { make(1, 5, 1), make(2, 5, 2), make(3, 9, 3) }
			local b = { make(3, 9, 3), make(2, 5, 2), make(1, 5, 1) }
			local ta = Leaderboard.top(a, 3)
			local tb = Leaderboard.top(b, 3)
			for i = 1, 3 do
				expect(ta[i].userId).to.equal(tb[i].userId)
			end
		end)

		it("ne renvoie que n entrées", function()
			local list = { make(1, 1, 1), make(2, 2, 1), make(3, 3, 1) }
			expect(#Leaderboard.top(list, 2)).to.equal(2)
		end)

		it("borne n à la taille de la liste", function()
			expect(#Leaderboard.top({ make(1, 1, 1) }, 50)).to.equal(1)
		end)

		it("renvoie une liste vide pour n négatif ou invalide", function()
			expect(#Leaderboard.top({ make(1, 1, 1) }, -2)).to.equal(0)
			expect(#Leaderboard.top({ make(1, 1, 1) }, 0 / 0)).to.equal(0)
		end)

		it("ne modifie pas la liste reçue", function()
			local list = { make(1, 1, 1), make(2, 9, 1) }
			Leaderboard.top(list, 2)
			expect(list[1].userId).to.equal(1)
		end)
	end)

	describe("rankOf", function()
		it("donne le rang à partir de 1", function()
			local list = { make(1, 10, 1), make(2, 30, 1) }
			expect(Leaderboard.rankOf(list, 2)).to.equal(1)
			expect(Leaderboard.rankOf(list, 1)).to.equal(2)
		end)

		it("renvoie nil pour un joueur absent", function()
			expect(Leaderboard.rankOf({ make(1, 10, 1) }, 99)).to.equal(nil)
		end)

		it("donne des rangs distincts même à égalité de score", function()
			local list = { make(5, 10, 2), make(6, 10, 1) }
			expect(Leaderboard.rankOf(list, 6)).to.equal(1)
			expect(Leaderboard.rankOf(list, 5)).to.equal(2)
		end)
	end)

	describe("weekKey", function()
		it("donne la semaine 1 de 1970 au 1er janvier 1970", function()
			expect(Leaderboard.weekKey(0)).to.equal("1970-S01")
		end)

		it("range le dimanche 3 janvier 2021 dans la semaine 53 de 2020", function()
			expect(Leaderboard.weekKey(1609718399)).to.equal("2020-S53")
		end)

		it("commence une nouvelle semaine le lundi 4 janvier 2021 à 00:00 UTC", function()
			expect(Leaderboard.weekKey(1609718400)).to.equal("2021-S01")
		end)

		it("range le 31 décembre 2020 dans la semaine 53 de 2020", function()
			expect(Leaderboard.weekKey(1609416000)).to.equal("2020-S53")
		end)

		it("range le 30 décembre 2024 dans la semaine 1 de 2025", function()
			expect(Leaderboard.weekKey(1735516800)).to.equal("2025-S01")
		end)

		it("range le 1er janvier 2027 dans la semaine 53 de 2026", function()
			expect(Leaderboard.weekKey(1798761600)).to.equal("2026-S53")
		end)

		it("donne la semaine 51 de 2026 pour le 17 décembre 2026 à midi", function()
			expect(Leaderboard.weekKey(1797508800)).to.equal("2026-S51")
		end)

		it("garde la même semaine du lundi au dimanche", function()
			local monday = 1609718400
			expect(Leaderboard.weekKey(monday + 6 * 86400 + 86399)).to.equal("2021-S01")
		end)

		it("renvoie nil pour un instant non fini", function()
			expect(Leaderboard.weekKey(0 / 0)).to.equal(nil)
			expect(Leaderboard.weekKey(math.huge)).to.equal(nil)
			expect(Leaderboard.weekKey("12")).to.equal(nil)
		end)
	end)

	describe("shouldRefresh", function()
		it("rafraîchit tout de suite quand rien n'a encore été chargé", function()
			expect(Leaderboard.shouldRefresh(nil, 1000)).to.equal(true)
		end)

		it("ne rafraîchit pas avant la fin de l'intervalle", function()
			expect(Leaderboard.shouldRefresh(1000, 1059, 60)).to.equal(false)
		end)

		it("rafraîchit exactement à la fin de l'intervalle", function()
			expect(Leaderboard.shouldRefresh(1000, 1060, 60)).to.equal(true)
		end)

		it("utilise un intervalle par défaut de 60 secondes", function()
			expect(Leaderboard.shouldRefresh(1000, 1030)).to.equal(false)
			expect(Leaderboard.shouldRefresh(1000, 1061)).to.equal(true)
		end)

		it("rafraîchit si l'horloge a reculé", function()
			expect(Leaderboard.shouldRefresh(5000, 4000, 60)).to.equal(true)
		end)
	end)

	describe("applyGain", function()
		it("accepte un gain sous le plafond horaire", function()
			local score, accepted, refused = Leaderboard.applyGain(100, 50, 3600, 5000)
			expect(score).to.equal(150)
			expect(accepted).to.equal(50)
			expect(refused).to.equal(0)
		end)

		it("ramène un gain excessif au plafond et compte le refus", function()
			local score, accepted, refused = Leaderboard.applyGain(0, 9000, 3600, 5000)
			expect(accepted).to.equal(5000)
			expect(refused).to.equal(4000)
			expect(score).to.equal(5000)
		end)

		it("applique un plancher d'une minute à l'élargissement de la fenêtre", function()
			-- Un gain envoyé deux fois en 0 s ne doit pas doubler la limite horaire.
			local _, accepted = Leaderboard.applyGain(0, 9000, 0, 5000)
			expect(accepted).to.equal(83)
		end)

		it("accorde davantage après un long délai, dans la limite horaire", function()
			local _, accepted = Leaderboard.applyGain(0, 9000, 7200, 5000)
			expect(accepted).to.equal(9000)
		end)

		it("refuse un gain négatif, décimal ou infini sans rien ajouter", function()
			for _, bad in { -10, 2.5, math.huge, "5" } do
				local score, accepted, _, reason = Leaderboard.applyGain(100, bad, 3600)
				expect(score).to.equal(nil)
				expect(accepted).to.equal(0)
				expect(reason).to.equal("gain_invalid")
			end
		end)

		it("refuse un score de départ invalide", function()
			local score, _, _, reason = Leaderboard.applyGain(-1, 5, 3600)
			expect(score).to.equal(nil)
			expect(reason).to.equal("score_invalid")
		end)

		it("refuse un temps écoulé négatif", function()
			local _, _, _, reason = Leaderboard.applyGain(10, 5, -1)
			expect(reason).to.equal("time_invalid")
		end)
	end)
end
