--!nocheck
-- Suivi serveur de l'ouverture : rien n'est accepté sans preuve, rien ne bloque, rien ne s'écrit deux fois.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Session = Loader.load("logic", "OuvertureSession")
local Data = Loader.load("data", "OuvertureData")

local function genres(effets)
	local noms = {}
	for _, effet in effets do
		table.insert(noms, effet.genre)
	end
	return table.concat(noms, ",")
end

return function()
	describe("OuvertureSession", function()
		it("suit une partie normale jusqu'à la fin, une seule fois", function()
			local s = Session.nouvelle(100, 1)
			expect(genres((Session.recevoir(s, "pret", nil, 105)))).to.equal("deplacer,partir")
			expect(select(2, Session.recevoir(s, "ruban", "ami", 160))).to.equal(nil)
			expect(genres((Session.recevoir(s, "rejoindre", "devant_forge", 350)))).to.equal(
				"deplacer"
			)
			expect(s.lieu).to.equal("devant_forge")
			expect(genres((Session.recevoir(s, "fin", nil, 380)))).to.equal("terminer,liberer")
			expect(s.ruban).to.equal("ami")
			local rien, raison = Session.recevoir(s, "fin", nil, 381)
			expect(#rien).to.equal(0)
			expect(raison).to.equal("déjà finie")
		end)

		it(
			"refuse un client qui triche : fin sans ruban, trop tôt, ruban ou lieu inventé",
			function()
				local s = Session.nouvelle(0, 1)
				expect(select(2, Session.recevoir(s, "fin", nil, 999))).to.equal("pas commencée")
				Session.recevoir(s, "pret", nil, 0)
				expect(select(2, Session.recevoir(s, "fin", nil, 999))).to.equal("sans ruban")
				expect(select(2, Session.recevoir(s, "ruban", "royaume", 10))).to.equal(
					"ruban inconnu"
				)
				expect(select(2, Session.recevoir(s, "ruban", nil, 10))).to.equal("ruban inconnu")
				Session.recevoir(s, "ruban", "animal", 10)
				expect(select(2, Session.recevoir(s, "ruban", "ami", 11))).to.equal(
					"ruban déjà choisi"
				)
				expect(select(2, Session.recevoir(s, "fin", nil, Data.serveur.finMin - 1))).to.equal(
					"trop tôt"
				)
				expect(select(2, Session.recevoir(s, "rejoindre", "colline", 20))).to.equal(
					"lieu refusé"
				)
				expect(select(2, Session.recevoir(s, "rejoindre", nil, 20))).to.equal(
					"lieu refusé"
				)
				expect(select(2, Session.recevoir(s, "passer", nil, 20))).to.equal("jamais vue")
				expect(s.phase).to.equal("jeu")
			end
		)

		it("rend une scène neuve à qui recommence, ruban compris", function()
			local s = Session.nouvelle(0, 1)
			Session.recevoir(s, "pret", nil, 0)
			Session.recevoir(s, "ruban", "famille", 60)
			Session.recevoir(s, "pret", nil, 90)
			expect(s.ruban).to.equal(nil)
			expect(s.lieu).to.equal("arrivee")
			expect(s.debut).to.equal(90)
		end)

		it("laisse passer une scène rejouée, sans rien écrire", function()
			local s = Session.nouvelle(0, 1, true)
			Session.recevoir(s, "pret", nil, 0)
			expect(genres((Session.recevoir(s, "passer", nil, 3)))).to.equal("liberer")
		end)

		it("libère le joueur si sa scène échoue, s'il s'éloigne ou s'il s'attarde", function()
			local s = Session.nouvelle(0, 1)
			Session.recevoir(s, "pret", nil, 0)
			expect(genres((Session.recevoir(s, "echec", nil, 5)))).to.equal("liberer")
			s = Session.nouvelle(0, 1)
			Session.recevoir(s, "pret", nil, 0)
			expect(#Session.surveiller(s, 10, 200)).to.equal(0)
			expect(genres(Session.surveiller(s, 10, Data.serveur.protectionRayon + 1))).to.equal(
				"liberer"
			)
			expect(#Session.surveiller(s, 12, 9999)).to.equal(0)
			-- La protection est partie, mais le ruban et la fin comptent encore.
			Session.recevoir(s, "ruban", "ami", 60)
			expect(genres((Session.recevoir(s, "fin", nil, 400)))).to.equal("terminer,liberer")
			s = Session.nouvelle(0, 1)
			expect(genres(Session.surveiller(s, Data.serveur.protectionMax + 1, nil))).to.equal(
				"liberer"
			)
		end)

		it("libère un client qui abandonne avant d'avoir reçu le départ", function()
			local s = Session.nouvelle(0, 1)
			local effets, raison = Session.recevoir(s, "echec", nil, 30)
			expect(raison).to.equal(nil)
			expect(genres(effets)).to.equal("liberer")
			expect(s.phase).to.equal("finie")
		end)

		it("donne une place à chacun, de un à douze arrivants", function()
			local prises = {}
			for i = 1, 8 do
				local place = Session.place(prises, i - 1)
				expect(prises[place]).to.equal(nil)
				prises[place] = true
			end
			prises[3] = nil
			expect(Session.place(prises, 7)).to.equal(3)
			prises[3] = true
			for i = 9, 12 do
				local place = Session.place(prises, i - 1)
				expect(place >= 1 and place <= 8).to.equal(true)
			end
		end)
	end)
end
