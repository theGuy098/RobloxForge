--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ModelLoadPlan = Loader.load("logic", "ModelLoadPlan")

-- Budget de référence : 2 modèles, 30 Mo, 12 Mo par modèle, 60 s avant de recharger un modèle déchargé.
local function budget(maxModeles, maxMb, maxModeleMb, delaiReprise)
	return {
		maxModeles = maxModeles or 2,
		maxMb = maxMb or 30,
		maxModeleMb = maxModeleMb or 12,
		delaiReprise = delaiReprise or 60,
	}
end

local function demande(cle, joueurs, tailleMb)
	return { cle = cle, joueurs = joueurs, tailleMb = tailleMb or 10 }
end

local function etat(charges, dechargeLe)
	return { charges = charges or {}, dechargeLe = dechargeLe or {} }
end

local function contient(liste, valeur)
	for _, element in liste do
		if element == valeur then
			return true
		end
	end
	return false
end

local function compte(liste)
	return #liste
end

return function()
	describe("Plan de chargement des modèles de monstres", function()
		it("ne charge rien sans demande ni modèle présent", function()
			local plan = ModelLoadPlan.decide({}, etat(), budget(), 100)
			expect(compte(plan.charger)).to.equal(0)
			expect(compte(plan.conserver)).to.equal(0)
			expect(compte(plan.decharger)).to.equal(0)
			expect(compte(plan.differer)).to.equal(0)
			expect(compte(plan.rejetes)).to.equal(0)
		end)

		it("charge une demande qui tient dans le budget", function()
			local plan = ModelLoadPlan.decide({ demande("zone:rives", 1) }, etat(), budget(), 100)
			expect(compte(plan.charger)).to.equal(1)
			expect(plan.charger[1]).to.equal("zone:rives")
		end)

		it("respecte le nombre maximal de modèles et reporte le reste", function()
			local demandes = {
				demande("zone:a", 3),
				demande("zone:b", 2),
				demande("zone:c", 1),
			}
			local plan = ModelLoadPlan.decide(demandes, etat(), budget(2), 100)
			expect(compte(plan.charger)).to.equal(2)
			expect(compte(plan.differer)).to.equal(1)
			expect(plan.differer[1]).to.equal("zone:c")
		end)

		it("classe par nombre de joueurs décroissant", function()
			local demandes = {
				demande("zone:petite", 1),
				demande("zone:grosse", 5),
				demande("zone:moyenne", 3),
			}
			local plan = ModelLoadPlan.decide(demandes, etat(), budget(2), 100)
			expect(plan.charger[1]).to.equal("zone:grosse")
			expect(plan.charger[2]).to.equal("zone:moyenne")
		end)

		it("à égalité de joueurs, un modèle déjà chargé passe avant un nouveau", function()
			local demandes = { demande("zone:nouvelle", 2), demande("zone:connue", 2) }
			local plan =
				ModelLoadPlan.decide(demandes, etat({ ["zone:connue"] = 10 }), budget(1), 100)
			expect(plan.conserver[1]).to.equal("zone:connue")
			expect(compte(plan.charger)).to.equal(0)
			expect(contient(plan.differer, "zone:nouvelle")).to.equal(true)
		end)

		it("LRU : à égalité, le modèle le moins récemment utilisé est déchargé", function()
			local demandes = { demande("zone:ancienne", 1), demande("zone:recente", 1) }
			local etatCourant = etat({ ["zone:ancienne"] = 10, ["zone:recente"] = 50 })
			local plan = ModelLoadPlan.decide(demandes, etatCourant, budget(1), 100)
			expect(plan.conserver[1]).to.equal("zone:recente")
			expect(plan.decharger[1]).to.equal("zone:ancienne")
		end)

		it("décharge un modèle chargé qui n'est plus demandé", function()
			local plan = ModelLoadPlan.decide({}, etat({ ["zone:rives"] = 10 }), budget(), 100)
			expect(plan.decharger[1]).to.equal("zone:rives")
		end)

		it("conserve un modèle chargé qui reste demandé, sans le recharger", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:rives", 2) },
				etat({ ["zone:rives"] = 10 }),
				budget(),
				100
			)
			expect(plan.conserver[1]).to.equal("zone:rives")
			expect(compte(plan.charger)).to.equal(0)
			expect(compte(plan.decharger)).to.equal(0)
		end)

		it("respecte le plafond de taille totale", function()
			local demandes =
				{ demande("zone:a", 3, 10), demande("zone:b", 2, 10), demande("zone:c", 1, 10) }
			local plan = ModelLoadPlan.decide(demandes, etat(), budget(5, 25), 100)
			expect(compte(plan.charger)).to.equal(2)
			expect(contient(plan.differer, "zone:c")).to.equal(true)
		end)

		it("un modèle plus gros que maxModeleMb est rejeté et jamais chargé", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:geante", 9, 13) },
				etat(),
				budget(2, 30, 12),
				100
			)
			expect(compte(plan.charger)).to.equal(0)
			expect(plan.rejetes[1]).to.equal("zone:geante")
		end)

		it("une taille invalide (nulle, négative, NaN, infinie) est rejetée", function()
			local demandes = {
				demande("zone:nulle", 1, 0),
				demande("zone:negative", 1, -4),
				demande("zone:nan", 1, 0 / 0),
				demande("zone:infinie", 1, math.huge),
			}
			local plan = ModelLoadPlan.decide(demandes, etat(), budget(), 100)
			expect(compte(plan.charger)).to.equal(0)
			expect(compte(plan.rejetes)).to.equal(4)
		end)

		it(
			"une clé répétée n'est comptée qu'une fois, avec le plus grand nombre de joueurs",
			function()
				local demandes =
					{ demande("zone:rives", 1), demande("zone:rives", 4), demande("zone:autre", 2) }
				local plan = ModelLoadPlan.decide(demandes, etat(), budget(1), 100)
				expect(compte(plan.charger)).to.equal(1)
				expect(plan.charger[1]).to.equal("zone:rives")
				expect(compte(plan.differer)).to.equal(1)
			end
		)

		it("ignore les demandes sans joueur positif ou avec un nombre invalide", function()
			local demandes = {
				demande("zone:vide", 0),
				demande("zone:negatif", -2),
				demande("zone:nan", 0 / 0),
				demande("zone:infini", math.huge),
			}
			local plan = ModelLoadPlan.decide(demandes, etat(), budget(), 100)
			expect(compte(plan.charger)).to.equal(0)
			expect(compte(plan.differer)).to.equal(0)
			expect(compte(plan.rejetes)).to.equal(0)
		end)

		it("ignore une demande sans clé", function()
			local plan = ModelLoadPlan.decide({ demande("", 1) }, etat(), budget(), 100)
			expect(compte(plan.charger)).to.equal(0)
			expect(compte(plan.rejetes)).to.equal(0)
		end)

		it("anti-pompage : un modèle déchargé il y a peu ne se recharge pas", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:rives", 1) },
				etat({}, { ["zone:rives"] = 100 }),
				budget(2, 30, 12, 60),
				130
			)
			expect(compte(plan.charger)).to.equal(0)
			expect(plan.differer[1]).to.equal("zone:rives")
		end)

		it("anti-pompage : le délai écoulé autorise le rechargement", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:rives", 1) },
				etat({}, { ["zone:rives"] = 100 }),
				budget(2, 30, 12, 60),
				160
			)
			expect(plan.charger[1]).to.equal("zone:rives")
		end)

		it("un modèle en délai ne prend pas de place dans le budget", function()
			local demandes = { demande("zone:bloque", 5), demande("zone:libre", 1) }
			local plan = ModelLoadPlan.decide(
				demandes,
				etat({}, { ["zone:bloque"] = 100 }),
				budget(1, 30, 12, 60),
				110
			)
			expect(compte(plan.charger)).to.equal(1)
			expect(plan.charger[1]).to.equal("zone:libre")
		end)

		it("un délai de reprise nul ne retient jamais un rechargement", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:rives", 1) },
				etat({}, { ["zone:rives"] = 100 }),
				budget(2, 30, 12, 0),
				100
			)
			expect(plan.charger[1]).to.equal("zone:rives")
		end)

		it("un modèle chargé n'est pas soumis au délai de reprise", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:rives", 1) },
				etat({ ["zone:rives"] = 99 }, { ["zone:rives"] = 100 }),
				budget(2, 30, 12, 60),
				101
			)
			expect(plan.conserver[1]).to.equal("zone:rives")
		end)

		it("un budget invalide ne charge rien (repli sûr)", function()
			local demandes = { demande("zone:a", 1) }
			expect(compte(ModelLoadPlan.decide(demandes, etat(), budget(-1), 100).charger)).to.equal(
				0
			)
			expect(compte(ModelLoadPlan.decide(demandes, etat(), budget(0 / 0), 100).charger)).to.equal(
				0
			)
			expect(
				compte(ModelLoadPlan.decide(demandes, etat(), budget(2, math.huge), 100).charger)
			).to.equal(0)
		end)

		it("un budget de zéro modèle reporte toutes les demandes", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:a", 1), demande("zone:b", 1) },
				etat(),
				budget(0),
				100
			)
			expect(compte(plan.charger)).to.equal(0)
			expect(compte(plan.differer)).to.equal(2)
		end)

		it("une horloge invalide ne change rien : rien ne se charge ni ne se décharge", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:nouvelle", 1), demande("zone:connue", 1) },
				etat({ ["zone:connue"] = 10, ["zone:oubliee"] = 10 }),
				budget(2),
				0 / 0
			)
			expect(compte(plan.charger)).to.equal(0)
			expect(compte(plan.decharger)).to.equal(0)
			expect(plan.conserver[1]).to.equal("zone:connue")
			expect(plan.differer[1]).to.equal("zone:nouvelle")
		end)

		it("le résultat est déterministe : l'ordre des demandes ne change pas le plan", function()
			local a = { demande("zone:a", 2), demande("zone:b", 2), demande("zone:c", 1) }
			local b = { demande("zone:c", 1), demande("zone:b", 2), demande("zone:a", 2) }
			local planA = ModelLoadPlan.decide(a, etat(), budget(2), 100)
			local planB = ModelLoadPlan.decide(b, etat(), budget(2), 100)
			expect(#planA.charger).to.equal(#planB.charger)
			for i, cle in planA.charger do
				expect(planB.charger[i]).to.equal(cle)
			end
			expect(planA.differer[1]).to.equal(planB.differer[1])
		end)

		it("ne modifie ni les demandes ni l'état reçus", function()
			local demandes = { demande("zone:a", 2), demande("zone:a", 5) }
			local etatCourant = etat({ ["zone:b"] = 1 })
			ModelLoadPlan.decide(demandes, etatCourant, budget(), 100)
			expect(demandes[1].joueurs).to.equal(2)
			expect(demandes[2].joueurs).to.equal(5)
			expect(etatCourant.charges["zone:b"]).to.equal(1)
			expect(etatCourant.charges["zone:a"]).to.equal(nil)
		end)

		it("un modèle chargé et évincé par le budget est déchargé", function()
			local plan = ModelLoadPlan.decide(
				{ demande("zone:forte", 9), demande("zone:faible", 1) },
				etat({ ["zone:faible"] = 50 }),
				budget(1),
				100
			)
			expect(plan.charger[1]).to.equal("zone:forte")
			expect(plan.decharger[1]).to.equal("zone:faible")
		end)

		it("appliquer : un modèle chargé reçoit son instant d'utilisation", function()
			local plan = {
				conserver = {},
				charger = { "zone:a" },
				decharger = {},
				differer = {},
				rejetes = {},
			}
			local suite = ModelLoadPlan.appliquer(etat(), plan, 42)
			expect(suite.charges["zone:a"]).to.equal(42)
		end)

		it(
			"appliquer : un modèle déchargé sort de l'état et garde son instant de déchargement",
			function()
				local plan = {
					conserver = {},
					charger = {},
					decharger = { "zone:a" },
					differer = {},
					rejetes = {},
				}
				local suite = ModelLoadPlan.appliquer(etat({ ["zone:a"] = 1 }), plan, 42)
				expect(suite.charges["zone:a"]).to.equal(nil)
				expect(suite.dechargeLe["zone:a"]).to.equal(42)
			end
		)

		it("appliquer : un modèle conservé voit son instant d'utilisation rafraîchi", function()
			local plan = {
				conserver = { "zone:a" },
				charger = {},
				decharger = {},
				differer = {},
				rejetes = {},
			}
			local suite = ModelLoadPlan.appliquer(etat({ ["zone:a"] = 1 }), plan, 42)
			expect(suite.charges["zone:a"]).to.equal(42)
		end)

		it("appliquer ne modifie pas l'état reçu", function()
			local avant = etat({ ["zone:a"] = 1 })
			local plan = {
				conserver = {},
				charger = { "zone:b" },
				decharger = { "zone:a" },
				differer = {},
				rejetes = {},
			}
			ModelLoadPlan.appliquer(avant, plan, 42)
			expect(avant.charges["zone:a"]).to.equal(1)
			expect(avant.charges["zone:b"]).to.equal(nil)
		end)

		it("appliquer : une horloge invalide n'écrit aucun horodatage", function()
			local plan = {
				conserver = {},
				charger = { "zone:b" },
				decharger = {},
				differer = {},
				rejetes = {},
			}
			local suite = ModelLoadPlan.appliquer(etat({ ["zone:a"] = 1 }), plan, 0 / 0)
			expect(suite.charges["zone:b"]).to.equal(nil)
			expect(suite.charges["zone:a"]).to.equal(1)
		end)

		it(
			"cycle complet : charge, perd le joueur, puis ne recharge qu'après le délai",
			function()
				local etatCourant = etat()
				local avec = { demande("zone:rives", 1) }

				local tour1 = ModelLoadPlan.decide(avec, etatCourant, budget(2, 30, 12, 60), 0)
				expect(tour1.charger[1]).to.equal("zone:rives")
				etatCourant = ModelLoadPlan.appliquer(etatCourant, tour1, 0)

				local tour2 = ModelLoadPlan.decide({}, etatCourant, budget(2, 30, 12, 60), 10)
				expect(tour2.decharger[1]).to.equal("zone:rives")
				etatCourant = ModelLoadPlan.appliquer(etatCourant, tour2, 10)

				local tour3 = ModelLoadPlan.decide(avec, etatCourant, budget(2, 30, 12, 60), 30)
				expect(compte(tour3.charger)).to.equal(0)
				expect(tour3.differer[1]).to.equal("zone:rives")

				local tour4 = ModelLoadPlan.decide(avec, etatCourant, budget(2, 30, 12, 60), 70)
				expect(tour4.charger[1]).to.equal("zone:rives")
			end
		)
	end)
end
