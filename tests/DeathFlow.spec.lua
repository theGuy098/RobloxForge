--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DeathFlow = Loader.load("logic", "DeathFlow")

local NOW = 1000
local NAN = 0 / 0
local INF = math.huge

local function item(uid: string, maxDur: number, current: number): any
	return { uid = uid, maxDurability = maxDur, current = current }
end

return function()
	describe("DeathFlow", function()
		describe("morts récentes", function()
			it("compte les morts dans la fenêtre de 10 minutes", function()
				local history = { NOW - 10, NOW - 599, NOW - 600, NOW + 1 }
				-- NOW - 600 est hors fenêtre (exactement 10 minutes), NOW + 1 est dans le futur.
				expect(DeathFlow.recentDeaths(history, NOW)).to.equal(2)
			end)

			it("ignore les horodatages invalides", function()
				expect(DeathFlow.recentDeaths({ NAN, INF, NOW - 1 }, NOW)).to.equal(1)
			end)

			it("renvoie 0 sans horloge valide ou sans historique", function()
				expect(DeathFlow.recentDeaths({ NOW - 1 }, NAN)).to.equal(0)
				expect(DeathFlow.recentDeaths(nil :: any, NOW)).to.equal(0)
			end)
		end)

		describe("historique des morts", function()
			it("ajoute la mort et retire celles sorties de la fenêtre", function()
				local result = DeathFlow.recordDeath({ 300, 900 }, NOW)
				expect(#result).to.equal(2)
				expect(result[1]).to.equal(900)
				expect(result[2]).to.equal(NOW)
			end)

			it("borne l'historique à MAX_HISTORY en gardant les plus récentes", function()
				local history = {}
				for i = 1, 30 do
					table.insert(history, NOW - i)
				end
				local result = DeathFlow.recordDeath(history, NOW)
				expect(#result).to.equal(DeathFlow.MAX_HISTORY)
				expect(result[#result]).to.equal(NOW)
			end)

			it("ne modifie pas la table reçue", function()
				local history = { 900 }
				DeathFlow.recordDeath(history, NOW)
				expect(#history).to.equal(1)
				expect(history[1]).to.equal(900)
			end)

			it("sans horloge valide, conserve les entrées valides et n'ajoute rien", function()
				local result = DeathFlow.recordDeath({ 900, NAN }, NAN)
				expect(#result).to.equal(1)
				expect(result[1]).to.equal(900)
			end)
		end)

		describe("anti-boucle", function()
			it("autorise une première pénalité", function()
				local allowed, reason = DeathFlow.canPenalize(nil, NOW)
				expect(allowed).to.equal(true)
				expect(reason).to.equal(nil)
			end)

			it("refuse pendant le délai de 5 s", function()
				local allowed, reason = DeathFlow.canPenalize(NOW - 2, NOW)
				expect(allowed).to.equal(false)
				expect(reason).to.equal("cooldown")
			end)

			it("autorise exactement 5 s après la dernière pénalité", function()
				local allowed = DeathFlow.canPenalize(NOW - 5, NOW)
				expect(allowed).to.equal(true)
			end)

			it("refuse une horloge qui a reculé", function()
				local allowed, reason = DeathFlow.canPenalize(NOW + 1, NOW)
				expect(allowed).to.equal(false)
				expect(reason).to.equal("invalid_input")
			end)
		end)

		describe("pénalité d'une mort", function()
			it("ne prend rien dans la zone de départ (niveau 5 et moins)", function()
				local penalty = DeathFlow.planPenalty(5, 10000, {}, NOW, nil)
				expect(penalty.ecusLost).to.equal(0)
				expect(penalty.durabilityLossPct).to.equal(0)
				expect(penalty.xpDebt).to.equal(0)
			end)

			it("divise la pénalité par deux jusqu'au niveau 10", function()
				local penalty = DeathFlow.planPenalty(8, 10000, {}, NOW, nil)
				expect(penalty.ecusLost).to.equal(100)
				expect(penalty.durabilityLossPct).to.equal(2.5)
				expect(penalty.xpDebt).to.equal(80)
			end)

			it("applique la pénalité pleine au-delà du niveau 10", function()
				local penalty = DeathFlow.planPenalty(20, 10000, {}, NOW, nil)
				expect(penalty.ecusLost).to.equal(200)
				expect(penalty.durabilityLossPct).to.equal(5)
				expect(penalty.xpDebt).to.equal(400)
			end)

			it("alourdit la pénalité avec les morts récentes", function()
				local history = { NOW - 10, NOW - 20, NOW - 30, NOW - 40 }
				local penalty = DeathFlow.planPenalty(20, 10000, history, NOW, nil)
				local alone = DeathFlow.planPenalty(20, 10000, {}, NOW, nil)
				expect(penalty.ecusLost > alone.ecusLost).to.equal(true)
				expect(penalty.ecusLost <= 280).to.equal(true)
			end)

			it("plafonne le nombre de morts comptées", function()
				local few = {}
				local many = {}
				for i = 1, 4 do
					table.insert(few, NOW - i)
				end
				for i = 1, 50 do
					table.insert(many, NOW - i)
				end
				local capped = DeathFlow.planPenalty(20, 10000, many, NOW, nil)
				local four = DeathFlow.planPenalty(20, 10000, few, NOW, nil)
				expect(capped.ecusLost).to.equal(four.ecusLost)
				expect(capped.xpDebt).to.equal(four.xpDebt)
				expect(capped.durabilityLossPct).to.equal(four.durabilityLossPct)
			end)

			it("ignore les morts hors fenêtre", function()
				local old = DeathFlow.planPenalty(20, 10000, { NOW - 601 }, NOW, nil)
				local none = DeathFlow.planPenalty(20, 10000, {}, NOW, nil)
				expect(old.ecusLost).to.equal(none.ecusLost)
				expect(old.xpDebt).to.equal(none.xpDebt)
			end)

			it("plafonne les écus perdus", function()
				local penalty = DeathFlow.planPenalty(20, 1000000000, {}, NOW, nil)
				expect(penalty.ecusLost).to.equal(2000)
			end)

			it("ne perd rien en écus avec une bourse vide, mais garde la durabilité", function()
				local penalty = DeathFlow.planPenalty(20, 0, {}, NOW, nil)
				expect(penalty.ecusLost).to.equal(0)
				expect(penalty.durabilityLossPct).to.equal(5)
			end)

			it("refuse pendant le délai anti-boucle", function()
				local penalty, reason = DeathFlow.planPenalty(20, 10000, {}, NOW, NOW - 1)
				expect(penalty).to.equal(nil)
				expect(reason).to.equal("cooldown")
			end)

			it("refuse les entrées invalides", function()
				local _, reason1 = DeathFlow.planPenalty(NAN, 100, {}, NOW, nil)
				local _, reason2 = DeathFlow.planPenalty(20, -1, {}, NOW, nil)
				local _, reason3 = DeathFlow.planPenalty(20, 100, {}, INF, nil)
				local _, reason4 = DeathFlow.planPenalty(-1, 100, {}, NOW, nil)
				expect(reason1).to.equal("invalid_input")
				expect(reason2).to.equal("invalid_input")
				expect(reason3).to.equal("invalid_input")
				expect(reason4).to.equal("invalid_input")
			end)

			it("ignore les horodatages non numériques ou infinis de l'historique", function()
				local noisy = DeathFlow.planPenalty(20, 10000, { NAN, INF, -INF }, NOW, nil)
				local none = DeathFlow.planPenalty(20, 10000, {}, NOW, nil)
				expect(noisy.ecusLost).to.equal(none.ecusLost)
			end)

			it("est déterministe pour des entrées identiques", function()
				local history = { NOW - 50, NOW - 90 }
				local first = DeathFlow.planPenalty(14, 4321, history, NOW, nil)
				local second = DeathFlow.planPenalty(14, 4321, history, NOW, nil)
				expect(first.ecusLost).to.equal(second.ecusLost)
				expect(first.xpDebt).to.equal(second.xpDebt)
				expect(first.durabilityLossPct).to.equal(second.durabilityLossPct)
			end)
		end)

		describe("durabilité des objets équipés", function()
			it("renvoie une liste vide sans objet équipé", function()
				expect(#DeathFlow.wearEquipment({}, 5)).to.equal(0)
			end)

			it("retire la part demandée de la durabilité maximum", function()
				local changes = DeathFlow.wearEquipment({ item("a", 100, 80) }, 5)
				expect(changes[1].current).to.equal(75)
				expect(changes[1].lost).to.equal(5)
			end)

			it("ne descend jamais sous 0 et renvoie la perte réelle", function()
				local changes = DeathFlow.wearEquipment({ item("a", 100, 3) }, 10)
				expect(changes[1].current).to.equal(0)
				expect(changes[1].lost).to.equal(3)
			end)

			it("ne supprime aucun objet, même à durabilité nulle", function()
				local equipped = { item("a", 100, 0), item("b", 50, 20), item("c", 10, 1) }
				local changes = DeathFlow.wearEquipment(equipped, 100)
				expect(#changes).to.equal(3)
				for _, change in changes do
					expect(change.current).to.equal(0)
				end
			end)

			it("borne le pourcentage à 0..100", function()
				local none = DeathFlow.wearEquipment({ item("a", 100, 60) }, -20)
				expect(none[1].lost).to.equal(0)
				local all = DeathFlow.wearEquipment({ item("a", 100, 60) }, 500)
				expect(all[1].current).to.equal(0)
			end)

			it("n'use qu'une fois un uid qui apparaît deux fois", function()
				local changes =
					DeathFlow.wearEquipment({ item("a", 100, 80), item("a", 100, 80) }, 5)
				expect(#changes).to.equal(1)
			end)

			it("ignore les entrées invalides", function()
				local changes = DeathFlow.wearEquipment({
					item("", 100, 80),
					item("b", 0, 0),
					item("c", NAN, 10),
					item("d", 100, NAN),
					{ maxDurability = 100, current = 10 },
				}, 5)
				expect(#changes).to.equal(0)
			end)

			it("garde une durabilité entière parmi les objets sains", function()
				local changes = DeathFlow.wearEquipment({ item("a", 100, 80), item("b", 40, 5) }, 5)
				expect(#changes).to.equal(2)
				expect(changes[2].current).to.equal(3)
				expect(changes[2].lost).to.equal(2)
			end)
		end)

		describe("dette d'XP", function()
			it("rembourse la dette avant l'XP normale", function()
				local debt, xp = DeathFlow.payXpDebt(100, 30)
				expect(debt).to.equal(70)
				expect(xp).to.equal(0)
			end)

			it("renvoie l'excédent en XP normale une fois la dette soldée", function()
				local debt, xp = DeathFlow.payXpDebt(100, 250)
				expect(debt).to.equal(0)
				expect(xp).to.equal(150)
			end)

			it("sans dette, toute l'XP est versée", function()
				local debt, xp = DeathFlow.payXpDebt(0, 40)
				expect(debt).to.equal(0)
				expect(xp).to.equal(40)
			end)

			it("traite un gain négatif ou invalide comme zéro", function()
				local debt, xp = DeathFlow.payXpDebt(100, -5)
				expect(debt).to.equal(100)
				expect(xp).to.equal(0)
				local _, invalid = DeathFlow.payXpDebt(0, NAN)
				expect(invalid).to.equal(0)
			end)

			it("cumule la dette sans dépasser le plafond", function()
				expect(DeathFlow.addXpDebt(0, 400, 2000)).to.equal(400)
				expect(DeathFlow.addXpDebt(1900, 400, 2000)).to.equal(2000)
			end)

			it("ne réduit jamais une dette déjà au-dessus d'un plafond abaissé", function()
				expect(DeathFlow.addXpDebt(2500, 10, 2000)).to.equal(2500)
				expect(DeathFlow.addXpDebt(0, 100, -5)).to.equal(0)
			end)
		end)

		describe("point de réapparition", function()
			it("prend le dernier point sûr, en copie", function()
				local safe = { x = 1, y = 2, z = 3 }
				local point = DeathFlow.respawnPoint(safe, { x = 0, y = 0, z = 0 })
				expect(point).to.be.ok()
				expect(point.x).to.equal(1)
				expect(point.z).to.equal(3)
				expect(point == safe).to.equal(false)
			end)

			it("revient au point de repli sans dernier point sûr valide", function()
				local point = DeathFlow.respawnPoint(nil, { x = 9, y = 8, z = 7 })
				expect(point.x).to.equal(9)
				local bad = DeathFlow.respawnPoint(
					{ x = NAN, y = 0, z = 0 },
					{ x = 4, y = 4, z = 4 }
				)
				expect(bad.y).to.equal(4)
			end)

			it("renvoie nil si aucun point n'est valide", function()
				expect(DeathFlow.respawnPoint(nil, { x = INF, y = 0, z = 0 })).to.equal(nil)
			end)
		end)

		describe("résumé", function()
			it("compte les objets dont la durabilité a baissé, sans identifiant", function()
				local penalty = { ecusLost = 200, durabilityLossPct = 5, xpDebt = 400 }
				local changes = {
					{ uid = "a", current = 0, lost = 3 },
					{ uid = "b", current = 5, lost = 0 },
				}
				local summary = DeathFlow.summary(penalty, changes)
				expect(summary.ecusLost).to.equal(200)
				expect(summary.durabilityLossPct).to.equal(5)
				expect(summary.xpDebt).to.equal(400)
				expect(summary.damagedItems).to.equal(1)
				expect(summary.uid).to.equal(nil)
			end)
		end)
	end)
end
