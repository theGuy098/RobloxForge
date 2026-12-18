--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Destiny = Loader.load("logic", "Destiny")
local DestinyBalance = Loader.load("logic", "DestinyBalance")
local DestinyData = Loader.load("data", "DestinyData")
local DestinyTuning = Loader.load("data", "DestinyTuning")

local destiny = Destiny.new(DestinyData)
-- Point d'entrée fusionné : mêmes branches, calcul de spécialisation délégué à DestinyBalance.
local balance = DestinyBalance.new(DestinyTuning)
local fused = Destiny.new(DestinyData, balance)

local EPSILON = 1e-9

local function approx(a: number, b: number): boolean
	return math.abs(a - b) < EPSILON
end

-- Profil minimal : les champs que lit la fusion, avec une arme légendaire et un casque rare.
local function profileWith(overrides: { [string]: any }): any
	local profile: any = {
		specialization = "guerrier",
		destiny = {},
		equippedWeaponId = "arme_1",
		equipment = { casque = "casque_1" },
		items = {
			arme_1 = { rarity = "legendaire" },
			casque_1 = { rarity = "rare" },
		},
	}
	for key, value in overrides do
		profile[key] = value
	end
	return profile
end

return function()
	describe("Destiny", function()
		it("démarre au niveau 0 et progresse avec l'XP", function()
			local need = destiny.xpForNext(1)
			expect((destiny.levelOf(0))).to.equal(0)
			expect((destiny.levelOf(need))).to.equal(1)
			expect((destiny.levelOf(need - 1))).to.equal(0)
		end)

		it("plafonne au niveau maximum", function()
			expect((destiny.levelOf(10 ^ 9))).to.equal(DestinyData.maxLevel)
		end)

		it("ajoute de l'XP et compte les niveaux gagnés", function()
			local store = {}
			expect(destiny.add(store, "chasse", destiny.xpForNext(1))).to.equal(1)
			expect(destiny.add(store, "inconnue", 50)).to.equal(0)
			expect(store.inconnue).to.equal(nil)
		end)

		it("cumule les bonus par type avec un plafond", function()
			local store = { chasse = 10 ^ 9, arme = 10 ^ 9 }
			local expected = math.min(DestinyData.bonusCap, 30 * 0.004 + 30 * 0.005)
			expect(math.abs(destiny.bonus(store, "degats") - expected) < 1e-9).to.equal(true)
			expect(destiny.bonus(nil, "degats")).to.equal(0)
		end)

		it("sépare les bonus généraux de ceux d'une catégorie d'arme", function()
			local store = { chasse = 10 ^ 9, maitrise_arcs = 10 ^ 9 }
			expect(math.abs(destiny.bonus(store, "degats") - 30 * 0.004) < 1e-9).to.equal(true)
			expect(math.abs(destiny.bonus(store, "degats", "arcs") - 30 * 0.006) < 1e-9).to.equal(
				true
			)
			expect(destiny.bonus(store, "degats", "epees")).to.equal(0)
		end)

		it("n'utilise que des types de bonus connus", function()
			for _, track in DestinyData.tracks do
				expect(table.find(DestinyData.bonusKinds, track.bonus) ~= nil).to.equal(true)
			end
		end)

		it(
			"garde les bonus de branche identiques avec ou sans calcul de spécialisation",
			function()
				local store = { chasse = 10 ^ 9, arme = 10 ^ 9, maitrise_arcs = 500 }
				for _, kind in DestinyData.bonusKinds do
					expect(approx(fused.bonus(store, kind), destiny.bonus(store, kind))).to.equal(
						true
					)
				end
				expect(
					approx(
						fused.bonus(store, "degats", "arcs"),
						destiny.bonus(store, "degats", "arcs")
					)
				).to.equal(true)
			end
		)

		describe("fusion : spécialisation calculée par DestinyBalance", function()
			it("ne calcule rien sans spécialisation choisie", function()
				local bonuses, reason =
					fused.specializationBonuses(profileWith({ specialization = "" }))
				expect(bonuses).to.equal(nil)
				expect(reason).to.equal("no_specialization")
				-- Un override à nil ne retire pas la clé (boucle sur les paires) : on retire explicitement.
				local noSpec = profileWith({})
				noSpec.specialization = nil
				local _, missing = fused.specializationBonuses(noSpec)
				expect(missing).to.equal("no_specialization")
			end)

			it("refuse de deviner des bonus quand aucun calcul n'est injecté", function()
				local bonuses, reason = destiny.specializationBonuses(profileWith({}))
				expect(bonuses).to.equal(nil)
				expect(reason).to.equal("no_balance")
			end)

			it("donne exactement les bonus de DestinyBalance pour les mêmes entrées", function()
				local profile = profileWith({ destiny = { chasse = 300 } })
				local bonuses = fused.specializationBonuses(profile)
				local expected = balance.compute(
					"guerrier",
					{ chasse = 300 },
					{ arme = "legendaire", casque = "rare" }
				)
				for kind in DestinyTuning.bonusCaps do
					-- Le bonus de chaque type doit égaler celui de DestinyBalance, pas une approximation.
					expect(approx(bonuses[kind], expected[kind])).to.equal(true)
				end
			end)

			it(
				"ne prend que les points d'activité, jamais la maîtrise ni l'équipement en XP",
				function()
					-- Les XP de maîtrise et d'équipement sont énormes : elles ne doivent compter pour rien ici.
					local profile = profileWith({
						destiny = {
							chasse = 100,
							maitrise_epees = 10 ^ 9,
							arme = 10 ^ 9,
							casque = 10 ^ 9,
						},
					})
					local bonuses = fused.specializationBonuses(profile)
					expect(
						approx(
							bonuses.degats,
							balance.compute(
								"guerrier",
								{ chasse = 100 },
								{ arme = "legendaire", casque = "rare" }
							).degats
						)
					).to.equal(true)
					expect(approx(bonuses.degats, balance.trackBonus(100) + 0.06)).to.equal(true)
				end
			)

			it("lit l'arme depuis equippedWeaponId et les armures depuis equipment", function()
				local worn = fused.wornRarities(profileWith({}))
				expect(worn.arme).to.equal("legendaire")
				expect(worn.casque).to.equal("rare")
				expect(worn.plastron).to.equal(nil)
			end)

			it(
				"n'accepte jamais l'arme venant de equipment : seul equippedWeaponId compte",
				function()
					-- Arme retirée de equippedWeaponId, mais présente dans equipment : elle ne doit pas compter.
					local noWeapon = profileWith({ equipment = { arme = "arme_1" } })
					noWeapon.equippedWeaponId = nil
					local worn = fused.wornRarities(noWeapon)
					expect(worn.arme).to.equal(nil)
				end
			)

			it("ignore un objet porté introuvable sans créer de bonus", function()
				local worn = fused.wornRarities(
					profileWith({ equipment = { plastron = "fantome" }, items = {} })
				)
				expect(next(worn)).to.equal(nil)
			end)

			it("propage la raison de refus de DestinyBalance, sans bonus partiel", function()
				local _, unknown =
					fused.specializationBonuses(profileWith({ specialization = "inconnue" }))
				expect(unknown).to.equal("unknown_specialization")
				local bonuses, invalid =
					fused.specializationBonuses(profileWith({ destiny = { chasse = 0 / 0 } }))
				expect(bonuses).to.equal(nil)
				expect(invalid).to.equal("invalid_input")
			end)

			it("refuse une rareté inconnue portée par le joueur", function()
				local profile = profileWith({
					items = { arme_1 = { rarity = "mythique" }, casque_1 = { rarity = "rare" } },
				})
				local bonuses, reason = fused.specializationBonuses(profile)
				expect(bonuses).to.equal(nil)
				expect(reason).to.equal("unknown_quality")
			end)

			it(
				"donne zéro sans erreur à une spécialisation sans activité ni pièce utile",
				function()
					local bonuses, reason = fused.specializationBonuses(profileWith({
						specialization = "explorateur",
						equipment = {},
						equippedWeaponId = nil,
						destiny = {},
					}))
					expect(reason).to.equal(nil)
					expect(bonuses.xp).to.equal(0)
				end
			)

			it("reste borné par les plafonds même avec un profil gonflé au maximum", function()
				local destinyMax = {}
				for _, track in DestinyData.tracks do
					destinyMax[track.id] = DestinyData.maxLevel * 10 ^ 6
				end
				local items = {
					arme_1 = { rarity = "legendaire" },
					casque_1 = { rarity = "legendaire" },
				}
				local bonuses = fused.specializationBonuses(profileWith({
					specialization = "gardien",
					destiny = destinyMax,
					equipment = { casque = "casque_1", plastron = "casque_1", bottes = "casque_1" },
					items = items,
				}))
				for kind, cap in DestinyTuning.bonusCaps do
					expect(bonuses[kind] <= cap + EPSILON).to.equal(true)
					expect(bonuses[kind] >= 0).to.equal(true)
				end
			end)

			it("ne modifie pas le profil fourni", function()
				local profile = profileWith({ destiny = { chasse = 120 } })
				fused.specializationBonuses(profile)
				expect(profile.destiny.chasse).to.equal(120)
				expect(profile.items.arme_1.rarity).to.equal("legendaire")
			end)
		end)
	end)
end
