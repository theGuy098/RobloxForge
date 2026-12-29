--!nocheck
-- Comportements d'espèce : curieux, peureux, meute, territorial, embuscade ; heure, feu, fuite, appel, calme.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local C = Loader.load("logic", "MonsterAIComportements")
local Data = Loader.load("data", "ReperesMonstresData")
local Reapparition = Loader.load("logic", "MonsterAIReapparition")

local function ctx(valeurs)
	local base = {
		now = 100,
		hour = 12,
		distance = nil,
		vie = 1,
		feuProche = false,
		bandeAlertee = false,
		poursuite = false,
		pacifique = false,
	}
	for k, v in valeurs do
		base[k] = v
	end
	return base
end
local function fiche(id)
	return Data.especes[id].comportement, Data.especes[id].heures
end

return function()
	describe("fiches des 8 monstres", function()
		it("annoncent chaque attaque 0,5 s au moins, et ont un cri ou une fuite", function()
			local n = 0
			for _id, e in Data.especes do
				n += 1
				expect(C.dureeAnnonce(e.comportement) >= 0.5).to.equal(true)
				expect(e.comportement.annonce.signe ~= "").to.equal(true)
				expect(e.comportement.calme > 0).to.equal(true)
				expect(e.comportement.fuite ~= nil or e.comportement.appel ~= nil).to.equal(true)
			end
			expect(n).to.equal(8)
		end)
		it("couvrent les cinq comportements", function()
			local vus = {}
			for _, e in Data.especes do
				vus[e.comportement.archetype] = true
			end
			for _, a in { "curieux", "peureux", "meute", "territorial", "embuscade" } do
				expect(vus[a]).to.equal(true)
			end
		end)
	end)

	describe("comportements", function()
		it("curieux : s'approche sans attaquer, puis ne frappe que de près", function()
			local p, h = fiche("gelatin")
			local etat = C.nouvelEtat(0)
			local d = C.decider(p, h, etat, ctx({ distance = 12 }))
			expect(d.phase).to.equal("curieux")
			expect(d.approche).to.be.ok()
			expect(d.rayonRepere <= p.alerte * 0.5).to.equal(true)
			local loin = C.decider(p, h, etat, ctx({ distance = 60 }))
			expect(loin.approche).to.equal(nil)
		end)

		it("peureux : fuit, crie une seule fois, ne se bat que s'il est frappé", function()
			local p, h = fiche("rainette_perlee")
			local etat = C.nouvelEtat(0)
			local d = C.decider(p, h, etat, ctx({ distance = 10, hour = 21 }))
			expect(d.phase).to.equal("fuit")
			expect(d.fuite.vitesse > 1).to.equal(true)
			expect(d.appel).to.be.ok()
			local d2 = C.decider(p, h, etat, ctx({ distance = 10, hour = 21 }))
			expect(d2.appel).to.equal(nil)
			local frappe =
				C.decider(p, h, etat, ctx({ distance = 3, hour = 21, poursuite = true, vie = 1 }))
			expect(frappe.phase).to.equal("combat")
		end)

		it("peureux : fuit aussi au cri des siens", function()
			local p, h = fiche("rainette_perlee")
			local d = C.decider(
				p,
				h,
				C.nouvelEtat(0),
				ctx({ distance = 40, hour = 21, bandeAlertee = true })
			)
			expect(d.phase).to.equal("fuit")
		end)

		it(
			"meute : le loup appelle les siens une fois, la bande répond, puis il fuit blessé",
			function()
				local p, h = fiche("loup_gris")
				local etat = C.nouvelEtat(0)
				local d = C.decider(p, h, etat, ctx({ distance = 20, hour = 22, poursuite = true }))
				expect(d.phase).to.equal("combat")
				expect(d.appel.signe).to.equal("hurlement")
				expect(
					C.decider(p, h, etat, ctx({ distance = 20, hour = 22, poursuite = true })).appel
				).to.equal(nil)
				local bande = C.decider(
					p,
					h,
					C.nouvelEtat(0),
					ctx({ distance = 50, hour = 22, bandeAlertee = true })
				)
				expect(bande.phase).to.equal("appelle")
				expect(bande.agressif).to.equal(true)
				local blesse = C.decider(
					p,
					h,
					etat,
					ctx({ distance = 5, hour = 22, poursuite = true, vie = 0.1 })
				)
				expect(blesse.phase).to.equal("fuit")
			end
		)

		it(
			"territorial : prévient d'abord, attaque seulement celui qui reste, se calme quand on s'éloigne",
			function()
				local p, h = fiche("herisson_des_digues")
				local etat = C.nouvelEtat(0)
				local a = C.decider(p, h, etat, ctx({ now = 10, distance = 10, hour = 22 }))
				expect(a.phase).to.equal("prevenu")
				expect(a.immobile).to.equal(true)
				expect(a.annonce).to.be.ok()
				expect(a.agressif).to.equal(false)
				expect(etat.annonceFin - 10 >= 0.5).to.equal(true)
				local b = C.decider(p, h, etat, ctx({ now = 11.2, distance = 10, hour = 22 }))
				expect(b.agressif).to.equal(true)
				local c = C.decider(p, h, etat, ctx({ now = 12, distance = 60, hour = 22 }))
				expect(c.agressif).to.equal(false)
			end
		)

		it("embuscade : immobile, annonce, puis bondit plus vite", function()
			local p, h = fiche("faucon_des_digues")
			local etat = C.nouvelEtat(0)
			local guet = C.decider(p, h, etat, ctx({ now = 5, distance = 50 }))
			expect(guet.phase).to.equal("embuscade")
			expect(guet.immobile).to.equal(true)
			local pre = C.decider(p, h, etat, ctx({ now = 6, distance = 8 }))
			expect(pre.annonce).to.be.ok()
			expect(pre.rayonRepere).to.equal(0) -- il se fige, rien ne part pendant l'annonce
			local bond = C.decider(p, h, etat, ctx({ now = 6.8, distance = 8 }))
			expect(bond.rayonRepere > 0).to.equal(true)
			local enChasse = C.decider(p, h, etat, ctx({ now = 7, distance = 5, poursuite = true }))
			expect(enChasse.vitesse > 1).to.equal(true)
		end)

		it("jour et nuit : un monstre de nuit dort le jour et ne remarque presque rien", function()
			local p, h = fiche("loup_gris")
			local jour = C.decider(p, h, C.nouvelEtat(0), ctx({ hour = 13, distance = 20 }))
			expect(jour.phase).to.equal("dort")
			expect(jour.immobile).to.equal(true)
			expect(jour.rayonRepere <= 5).to.equal(true)
			local nuit = C.decider(p, h, C.nouvelEtat(0), ctx({ hour = 23, distance = 20 }))
			expect(nuit.phase ~= "dort").to.equal(true)
			expect(nuit.rayonRepere > 20).to.equal(true)
			local pj, hj = fiche("faucon_des_digues")
			expect(C.decider(pj, hj, C.nouvelEtat(0), ctx({ hour = 2, distance = 20 })).phase).to.equal(
				"dort"
			)
		end)

		it("feu : le loup s'écarte sans attaquer, l'épouvantail brûle plus fort", function()
			local p, h = fiche("loup_gris")
			local d = C.decider(
				p,
				h,
				C.nouvelEtat(0),
				ctx({ hour = 23, distance = 8, feuProche = true, poursuite = true })
			)
			expect(d.phase).to.equal("fuit")
			expect(d.agressif).to.equal(false)
			local pe, he = fiche("epouvantail_cendre")
			local e = C.decider(
				pe,
				he,
				C.nouvelEtat(0),
				ctx({ hour = 23, distance = 8, feuProche = true })
			)
			expect(e.vulnerableFeu > 1).to.equal(true)
			local g, hg = fiche("gelatin")
			expect(
				C.decider(g, hg, C.nouvelEtat(0), ctx({ distance = 8, feuProche = true })).phase
					~= "fuit"
			).to.equal(true)
		end)

		it("retour au calme : plus de joueur proche depuis la durée de calme", function()
			local p, h = fiche("loup_gris")
			local etat = C.nouvelEtat(0)
			local vu = C.decider(p, h, etat, ctx({ now = 50, hour = 23, distance = 30 }))
			expect(vu.phase).to.equal("veille")
			local seul =
				C.decider(p, h, etat, ctx({ now = 50 + p.calme + 1, hour = 23, distance = nil }))
			expect(seul.phase).to.equal("calme")
		end)

		it("fuite : s'éloigne de la menace, et s'arrête à la distance voulue", function()
			local x, _z, fini = C.positionFuite(0, 0, 5, 0, 0, 0, 10, 0.5, 40)
			expect(x < 0).to.equal(true)
			expect(fini).to.equal(false)
			local _, _, fini2 = C.positionFuite(-50, 0, 0, 0, 0, 0, 10, 0.5, 40)
			expect(fini2).to.equal(true)
		end)

		it("approche : ne s'approche pas plus près que la distance de curiosité", function()
			local x = C.positionApproche(0, 0, 20, 0, 7, 100, 1)
			expect(math.abs(x - 13) < 0.01).to.equal(true)
		end)
	end)

	describe("réapparition", function()
		it(
			"jamais sous les yeux : un joueur proche l'empêche, un joueur lointain sans vue non",
			function()
				local R = Reapparition.regles
				local point = { x = 0, z = 0 }
				expect(Reapparition.invisible(point, { { x = 50, z = 0 } }, R, function()
					return false
				end)).to.equal(false)
				expect(Reapparition.invisible(point, { { x = 150, z = 0 } }, R, function()
					return true
				end)).to.equal(false)
				expect(Reapparition.invisible(point, { { x = 150, z = 0 } }, R, function()
					return false
				end)).to.equal(true)
				expect(Reapparition.invisible(point, { { x = 150, z = 0 } }, R, nil)).to.equal(
					false
				)
				expect(Reapparition.invisible(point, { { x = 900, z = 0 } }, R, nil)).to.equal(true)
				expect(Reapparition.invisible(point, {}, R, nil)).to.equal(true)
			end
		)
		it("délai de boss lu dans la table des boss", function()
			local T = { default = 900, bosses = { a = 1200 } }
			expect(Reapparition.delai("a", true, 30, T)).to.equal(1200)
			expect(Reapparition.delai("b", true, 30, T)).to.equal(900)
			expect(Reapparition.delai("c", false, 30, T)).to.equal(30)
		end)
	end)
end
