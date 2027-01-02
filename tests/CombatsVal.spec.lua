--!nocheck
-- Combats raccourcis des repaires et meute retenue (drapeau `combatsVal`).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CombatsVal = Loader.load("logic", "combat/CombatsVal")
local Equilibrage = Loader.load("data", "monstres/equilibrage")
local Stats = Loader.load("logic", "Stats")
local ProgressionData = Loader.load("data", "ProgressionData")
local CombatConfig = Loader.load("data", "CombatConfig")
local Balance = Loader.load("data", "combat/Balance")
local Bestiary = Loader.load("data", "Bestiary")
local Data = Loader.load("data", "ReperesMonstresData")
local Routes = Loader.load("data", "ReperesMonstresRoutes")

local reglage = Equilibrage.combatsVal

local healthFactors = {}
for _, zone in Bestiary.zones do
	for _, species in zone.species do
		healthFactors[species.id] = species.healthFactor
	end
end

return function()
	describe("CombatsVal", function()
		it(
			"dure 4 à 7 s à niveau égal à l'épée de départ, pour chaque bête des repaires",
			function()
				local stats = Stats.new(
					ProgressionData.stats,
					ProgressionData.advancements,
					ProgressionData.economy
				)
				local especes = table.clone(Data.regions.val_d_aube.especes)
				for _, zone in Routes.zones do
					for _, id in zone.especes do
						table.insert(especes, id)
					end
				end
				local crit = 1 + Balance.critical.chance * (Balance.critical.multiplier - 1)
				for _, id in especes do
					for level = 1, 30 do
						local damage = stats.statValue(
							level,
							math.floor(stats.totalPoints(level) / #ProgressionData.stats.names)
						)
						local health = damage
							* CombatConfig.killSecondsTarget
							/ CombatConfig.attackCooldown
							* CombatsVal.facteurVie(healthFactors[id], reglage)
						local dps = damage * crit / CombatConfig.autoAttack.epees.cooldown
						local seconds = health / dps / 0.6
						if seconds < 4 or seconds > 7 then
							error(`{id} niveau {level} : {seconds} s`)
						end
					end
				end
			end
		)

		it("ne laisse que deux bêtes frapper le même joueur", function()
			local meute = CombatsVal.nouvelleMeute()
			expect(CombatsVal.demander(meute, 1, "a", 0, 2, 4)).to.equal(true)
			expect(CombatsVal.demander(meute, 1, "b", 0, 2, 4)).to.equal(true)
			expect(CombatsVal.demander(meute, 1, "c", 1, 2, 4)).to.equal(false)
			expect(CombatsVal.demander(meute, 1, "a", 1, 2, 4)).to.equal(true)
			-- Un autre joueur a ses propres places.
			expect(CombatsVal.demander(meute, 2, "c", 1, 2, 4)).to.equal(true)
		end)

		it("libère la place d'une bête abattue ou qui ne frappe plus", function()
			local meute = CombatsVal.nouvelleMeute()
			CombatsVal.demander(meute, 1, "a", 0, 2, 4)
			CombatsVal.demander(meute, 1, "b", 2, 2, 4)
			CombatsVal.rendre(meute, "b")
			expect(CombatsVal.complete(meute, 1, "c", 3, 2)).to.equal(false)
			CombatsVal.demander(meute, 1, "b", 3, 2, 4)
			expect(CombatsVal.complete(meute, 1, "c", 3, 2)).to.equal(true)
			expect(CombatsVal.complete(meute, 1, "c", 4, 2)).to.equal(false)
		end)

		it("fait tourner les autres sur le cercle, à leur allure", function()
			local x, z = 20, 0
			for _ = 1, 40 do
				local nx, nz = CombatsVal.tourner(x, z, 0, 0, 10, 8, 0.1, 1)
				expect((nx - x) ^ 2 + (nz - z) ^ 2 <= 0.8 ^ 2 + 1e-6).to.equal(true)
				x, z = nx, nz
			end
			expect(math.sqrt(x * x + z * z)).to.be.near(10, 0.5)
			expect(z > 0).to.equal(true)
		end)
	end)
end
