--!nocheck
-- L'arbre côté serveur avec les vrais services sous Lune : achat, refus, échange en cours, réinitialisation, et les
-- effets réellement lus au combat. Ne tourne pas dans Studio.
local HORS_ROBLOX = game == nil

return function()
	if not HORS_ROBLOX then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local StatsAuto = require("../src/shared/logic/StatsAuto")

	local function avecArbre(essai)
		local avant = ServerConfig.features.arbreMarque
		ServerConfig.features.arbreMarque = true
		local ok, err = pcall(essai)
		ServerConfig.features.arbreMarque = avant
		assert(ok, err)
	end

	local function joueur(m, level, ecus)
		local data = Faux.profil(level)
		assert(StatsAuto.convertir(data))
		data.ecus = ecus
		return m.joueur(5, data), data
	end

	describe("ArbreService", function()
		it("achète un nœud, refuse le reste sans rien changer", function()
			avecArbre(function()
				local m = Faux.monde()
				m.service("ArbreService").start()
				local j, data = joueur(m, 2, 0)
				expect(m.appelle(j, "ArbreEtat").ok).to.equal(true)
				local r = m.appelle(j, "ArbreAcheter", "1.1.1")
				expect(r.ok).to.equal(true)
				expect(r.vue.noeuds[1]).to.equal("1.1.1")
				expect(m.appelle(j, "ArbreAcheter", "1.1.1").reason).to.equal("deja")
				expect(m.appelle(j, "ArbreAcheter", "9.1.1").reason).to.equal("pas_relie")
				expect(#data.arbre.noeuds).to.equal(1)
				expect(m.compte("arbre_achat")).to.equal(1)
			end)
		end)

		it("ne dépense pas des écus proposés dans un échange, puis réinitialise", function()
			avecArbre(function()
				local m = Faux.monde()
				local gele = 0
				m.service("TradeGel").brancher({
					frozenQuantity = function()
						return 0
					end,
					frozenEcus = function()
						return gele
					end,
				})
				m.service("ArbreService").start()
				local j, data = joueur(m, 5, 100000)
				m.appelle(j, "ArbreAcheter", "1.1.1")
				gele = 100000
				local refus = m.appelle(j, "ArbreReinitialiser", 0)
				expect(refus.reason).to.equal("in_trade")
				expect(data.ecus).to.equal(100000)
				expect(#data.arbre.noeuds).to.equal(1)
				gele = 0
				local fait = m.appelle(j, "ArbreReinitialiser", 0)
				expect(fait.ok).to.equal(true)
				expect(#data.arbre.noeuds).to.equal(0)
				expect(data.ecus).to.equal(100000 - refus.vue.prixTout)
				expect(m.appelle(j, "ArbreReinitialiser", 0).reason).to.equal("rien")
			end)
		end)

		it("rien sans le drapeau", function()
			local m = Faux.monde()
			m.service("ArbreService").start()
			expect(pcall(m.appelle, joueur(m, 2, 0), "ArbreEtat")).to.equal(false)
		end)
	end)

	describe("arbre : ce que le combat lit", function()
		it("Endurance et défaut d'une clef changent les coups reçus", function()
			local m = Faux.monde()
			local combat = m.service("CombatService")
			local function perte(attributs)
				local j = m.joueur(#m.players + 10, (Faux.profil(1)))
				for nom, v in attributs do
					j:SetAttribute(nom, v)
				end
				return combat.hitPlayer(j, j.Character:FindFirstChildOfClass("Humanoid"), 0.5)
			end
			local normal = perte({})
			expect(normal > 0).to.equal(true)
			expect(math.abs(perte({ ArbreEndurance = 0.03 }) - normal * 0.97) < 1e-6).to.equal(true)
			expect(math.abs(perte({ ArbreSubis = 0.1 }) - normal * 1.1) < 1e-6).to.equal(true)
		end)
	end)
end
