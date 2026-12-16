--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local VfxRules = Loader.load("logic", "VfxRules")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")

return function()
	describe("budget", function()
		it("réduit les particules sur mobile sans les supprimer", function()
			local mobile = VfxRules.quality(true)
			expect(VfxRules.scaleCount(20, mobile.particleScale)).to.equal(10)
			expect(VfxRules.scaleCount(1, mobile.particleScale)).to.equal(1)
			expect(VfxRules.scaleCount(0, mobile.particleScale)).to.equal(0)
			expect(VfxRules.scaleCount(nil, 1)).to.equal(0)
		end)

		it("refuse un effet trop loin ou quand le budget est plein", function()
			local q = VfxRules.quality(false)
			expect(VfxRules.canPlay(q, 10, 0, false)).to.equal(true)
			expect(VfxRules.canPlay(q, q.maxDistance + 1, 0, true)).to.equal(false)
			expect(VfxRules.canPlay(q, 10, q.maxActive, false)).to.equal(false)
			expect(VfxRules.canPlay(q, 10, q.maxActive, true)).to.equal(true)
		end)
	end)

	describe("durées", function()
		it("garde la préparation et l'impact courts", function()
			local windup, tempo = VfxRules.timing(0.8, 2, false)
			expect(windup).to.equal(VfxRules.windupLimit)
			expect(tempo).to.equal(VfxRules.impactLimit)
			windup, tempo = VfxRules.timing(0.4, 2, true)
			expect(windup + tempo <= VfxRules.ultimateLimit + 1e-9).to.equal(true)
		end)

		it("raccourcit une couche trop longue", function()
			local delay, duration = VfxRules.clampLayer(0.3, 6, 0.8)
			expect(delay + duration <= 0.8 + 1e-9).to.equal(true)
			delay = VfxRules.clampLayer(3, 1, 0.8)
			expect(delay < 0.8).to.equal(true)
		end)
	end)

	describe("clés", function()
		it("compose les clés d'arme, d'armure et de monstre", function()
			expect(VfxRules.weaponStrike("arcs", false)).to.equal("attack_arcs")
			expect(VfxRules.weaponStrike("arcs", true)).to.equal("critical_arcs")
			expect(VfxRules.weaponAura("arcs", "commun")).to.equal(nil)
			expect(VfxRules.weaponAura("arcs", "epique")).to.equal("aura_arcs_epique")
			expect(VfxRules.armorAura("lourd", "rare")).to.equal("aura_lourd_rare")
			expect(VfxRules.armorAura(nil, "rare")).to.equal(nil)
			expect(VfxRules.armorEvent("hit", nil)).to.equal("hit_moyen")
			expect(VfxRules.monster("death", "gelatin")).to.equal("death_gelatin")
		end)
	end)

	describe("équipement montré", function()
		it("prend une épée commune par défaut", function()
			local category, rarity = VfxRules.pickWeapon({}, WeaponCatalog.weapons, nil)
			expect(category).to.equal("epees")
			expect(rarity).to.equal("commun")
		end)

		it("préfère la meilleure arme de la catégorie de la classe", function()
			local items = {
				a = { defId = "arcs_001", rarity = "rare", power = 10 },
				b = { defId = "epees_001", rarity = "legendaire", power = 90 },
			}
			local category, rarity = VfxRules.pickWeapon(items, WeaponCatalog.weapons, "arcs")
			expect(category).to.equal("arcs")
			expect(rarity).to.equal("rare")
		end)

		it("montre l'arme de la classe même sans en posséder", function()
			local category = VfxRules.pickWeapon({}, WeaponCatalog.weapons, "masses")
			expect(category).to.equal("masses")
		end)

		it("montre l'arme possédée quand la classe n'a pas de catégorie", function()
			local items = { a = { defId = "dagues_001", rarity = "epique", power = 5 } }
			local category, rarity = VfxRules.pickWeapon(items, WeaponCatalog.weapons, nil)
			expect(category).to.equal("dagues")
			expect(rarity).to.equal("epique")
		end)

		it("ne trouve une armure que si le joueur en possède une", function()
			expect(VfxRules.pickArmor({})).to.equal(nil)
			local kind, rarity =
				VfxRules.pickArmor({ a = { defId = "armure_lourd_001", rarity = "rare" } })
			expect(kind).to.equal("lourd")
			expect(rarity).to.equal("rare")
		end)
	end)

	describe("effets permanents", function()
		it("exige que toutes les couches bouclent", function()
			expect(VfxRules.isLooping({ layers = { { loop = true } } })).to.equal(true)
			expect(VfxRules.isLooping({ layers = { { loop = true }, {} } })).to.equal(false)
			expect(VfxRules.isLooping(nil)).to.equal(false)
		end)
	end)
end
