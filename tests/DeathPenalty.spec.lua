--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DeathPenalty = Loader.load("logic", "DeathPenalty")

local function countKeys(tbl: any): number
	local count = 0
	for _ in tbl do
		count += 1
	end
	return count
end

return function()
	describe("DeathPenalty", function()
		describe("calcul de la pénalité", function()
			it("ne prend rien dans la zone de départ (niveau 5 et moins)", function()
				local p = DeathPenalty.compute(3, 100000, 3)
				expect(p.ecusLost).to.equal(0)
				expect(p.durabilityLossPct).to.equal(0)
				expect(p.xpDebt).to.equal(0)
				expect(DeathPenalty.compute(5, 100000, 0).ecusLost).to.equal(0)
			end)
			it("commence à prendre juste au-dessus de la zone de départ", function()
				expect(DeathPenalty.compute(6, 100000, 0).ecusLost > 0).to.equal(true)
			end)
			it("divise la perte d'écus par deux jusqu'au niveau 10", function()
				expect(DeathPenalty.compute(8, 10000, 0).ecusLost).to.equal(100)
				expect(DeathPenalty.compute(10, 10000, 0).ecusLost).to.equal(100)
				expect(DeathPenalty.compute(11, 10000, 0).ecusLost).to.equal(200)
			end)
			it("prend 2 % des écus à partir du niveau 11 sans mort récente", function()
				expect(DeathPenalty.compute(20, 10000, 0).ecusLost).to.equal(200)
			end)
			it(
				"arrondit les écus à l'inférieur et ne prend rien sur une bourse trop petite",
				function()
					expect(DeathPenalty.compute(20, 19, 0).ecusLost).to.equal(0)
					expect(DeathPenalty.compute(20, 51, 0).ecusLost).to.equal(1)
				end
			)
			it(
				"plafonne la perte d'écus à 5 % de la bourse, même avec des morts répétées",
				function()
					local config = table.clone(DeathPenalty.DEFAULT_CONFIG)
					config.ecusPct = 0.04
					config.repeatStep = 0.5
					local p = DeathPenalty.compute(20, 10000, 50, config)
					expect(p.ecusLost).to.equal(500)
				end
			)
			it("plafonne la perte d'écus au plafond absolu configuré", function()
				expect(DeathPenalty.compute(20, 1000000000, 0).ecusLost).to.equal(2000)
			end)
			it(
				"la pénalité augmente légèrement avec les morts répétées, puis se stabilise",
				function()
					-- Bourse de 10 000 : sous le plafond absolu, on voit bien la progression.
					local none = DeathPenalty.compute(20, 10000, 0).ecusLost
					local two = DeathPenalty.compute(20, 10000, 2).ecusLost
					local four = DeathPenalty.compute(20, 10000, 4).ecusLost
					local many = DeathPenalty.compute(20, 10000, 40).ecusLost
					expect(two > none).to.equal(true)
					expect(four > two).to.equal(true)
					expect(many).to.equal(four)
				end
			)
			it("la durabilité perdue suit le même coefficient et reste plafonnée", function()
				expect(DeathPenalty.compute(20, 0, 0).durabilityLossPct).to.equal(5)
				expect(DeathPenalty.compute(20, 0, 4).durabilityLossPct).to.be.near(7, 1e-9)
				expect(DeathPenalty.compute(20, 0, 40).durabilityLossPct <= 10).to.equal(true)
			end)
			it("la dette d'XP croît avec le niveau et est plafonnée", function()
				expect(DeathPenalty.compute(20, 0, 0).xpDebt).to.equal(400)
				expect(DeathPenalty.compute(1000, 0, 0).xpDebt).to.equal(2000)
			end)
			it(
				"ne produit jamais de valeur négative ou non finie, même avec des entrées absurdes",
				function()
					local p = DeathPenalty.compute(20, -5, 0 / 0)
					expect(p.ecusLost).to.equal(0)
					expect(p.durabilityLossPct >= 0).to.equal(true)
					local q = DeathPenalty.compute(0 / 0, 1000, -3)
					expect(q.ecusLost).to.equal(0)
				end
			)
			it(
				"ne renvoie que les trois champs de pénalité : aucun objet ni niveau n'est touché",
				function()
					local p = DeathPenalty.compute(30, 5000, 2)
					expect(countKeys(p)).to.equal(3)
					expect(p.level).to.equal(nil)
					expect(p.items).to.equal(nil)
				end
			)
			it("est déterministe : mêmes entrées, même résultat", function()
				local a = DeathPenalty.compute(42, 123456, 3)
				local b = DeathPenalty.compute(42, 123456, 3)
				expect(a.ecusLost).to.equal(b.ecusLost)
				expect(a.durabilityLossPct).to.equal(b.durabilityLossPct)
				expect(a.xpDebt).to.equal(b.xpDebt)
			end)
		end)

		describe("tombe", function()
			local position = { x = 10, y = 4, z = -3 }

			it("crée une tombe avec les écus perdus et 10 minutes de délai", function()
				local grave = DeathPenalty.graveReward(200, position, 1000)
				expect(grave ~= nil).to.equal(true)
				expect(grave.ecus).to.equal(200)
				expect(grave.expiresAt).to.equal(1600)
				expect(grave.position.x).to.equal(10)
			end)
			it("ne crée pas de tombe sans écus perdus", function()
				expect(DeathPenalty.graveReward(0, position, 1000)).to.equal(nil)
			end)
			it("ne crée pas de tombe pour une position ou un temps invalides", function()
				expect(DeathPenalty.graveReward(200, { x = 0 / 0, y = 0, z = 0 }, 1000)).to.equal(
					nil
				)
				expect(DeathPenalty.graveReward(200, position, 0 / 0)).to.equal(nil)
			end)
			it("recopie la position pour ne pas partager la table de l'appelant", function()
				local mutable = { x = 1, y = 2, z = 3 }
				local grave = DeathPenalty.graveReward(50, mutable, 0)
				mutable.x = 999
				expect(grave.position.x).to.equal(1)
			end)
			it("accepte une durée personnalisée", function()
				local grave = DeathPenalty.graveReward(50, position, 100, 30)
				expect(grave.expiresAt).to.equal(130)
			end)
			it("ignore une durée nulle ou négative et garde les 10 minutes", function()
				expect(DeathPenalty.graveReward(50, position, 100, 0).expiresAt).to.equal(700)
				expect(DeathPenalty.graveReward(50, position, 100, -4).expiresAt).to.equal(700)
			end)
			it("le propriétaire récupère ses écus avant l'expiration", function()
				local grave = DeathPenalty.graveReward(200, position, 1000)
				local ecus, reason = DeathPenalty.claimGrave(grave, 1500, 77, 77)
				expect(ecus).to.equal(200)
				expect(reason).to.equal(nil)
			end)
			it("un autre joueur ne peut pas réclamer la tombe", function()
				local grave = DeathPenalty.graveReward(200, position, 1000)
				local ecus, reason = DeathPenalty.claimGrave(grave, 1500, 88, 77)
				expect(ecus).to.equal(0)
				expect(reason).to.equal("not_owner")
			end)
			it("la tombe expire exactement à l'échéance", function()
				local grave = DeathPenalty.graveReward(200, position, 1000)
				local before, reasonBefore = DeathPenalty.claimGrave(grave, 1599.5, 77, 77)
				expect(before).to.equal(200)
				expect(reasonBefore).to.equal(nil)
				local ecus, reason = DeathPenalty.claimGrave(grave, 1600, 77, 77)
				expect(ecus).to.equal(0)
				expect(reason).to.equal("expired")
			end)
			it("signale l'absence de tombe", function()
				local ecus, reason = DeathPenalty.claimGrave(nil, 1000, 77, 77)
				expect(ecus).to.equal(0)
				expect(reason).to.equal("no_grave")
			end)
			it("refuse un temps ou un identifiant non fini", function()
				local grave = DeathPenalty.graveReward(200, position, 1000)
				local ecus, reason = DeathPenalty.claimGrave(grave, 0 / 0, 77, 77)
				expect(ecus).to.equal(0)
				expect(reason).to.equal("invalid_input")
			end)
		end)
	end)
end
