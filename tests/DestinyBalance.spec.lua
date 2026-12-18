--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DestinyBalance = Loader.load("logic", "DestinyBalance")
local DestinyTuning = Loader.load("data", "DestinyTuning")

local balance = DestinyBalance.new(DestinyTuning)

local EPSILON = 1e-9

-- Copie superficielle des réglages, avec des plafonds de type remplacés (pour tester le plafond).
local function tuningWith(overrides: { [string]: any }): any
	local copy: any = table.clone(DestinyTuning)
	for key, value in overrides do
		copy[key] = value
	end
	return copy
end

local function approx(a: number, b: number): boolean
	return math.abs(a - b) < EPSILON
end

local function allKinds(): { string }
	local kinds = {}
	for kind in DestinyTuning.bonusCaps do
		table.insert(kinds, kind)
	end
	return kinds
end

return function()
	describe("DestinyBalance", function()
		describe("paliers d'activité", function()
			it("ne rapporte rien sans points", function()
				expect(balance.effectivePoints(0)).to.equal(0)
				expect(balance.trackBonus(0)).to.equal(0)
			end)

			it("compte les premiers points à plein rendement", function()
				expect(balance.effectivePoints(100)).to.equal(100)
			end)

			it("applique le deuxième palier à moitié", function()
				-- 200 points au premier palier (200), puis 100 points au deuxième à 0,5 (50).
				expect(balance.effectivePoints(300)).to.equal(250)
			end)

			it("applique le troisième palier au quart", function()
				-- 200 + 200 (400 points à 0,5) + 100 points à 0,25 (25) = 425.
				expect(balance.effectivePoints(700)).to.equal(425)
			end)

			it("ne rapporte plus rien au-delà du dernier palier", function()
				local cap = 200 + 200 + 200
				expect(balance.effectivePoints(1400)).to.equal(cap)
				expect(balance.effectivePoints(10 ^ 9)).to.equal(cap)
			end)

			it(
				"rend moins chaque point qu'au palier précédent (rendement décroissant)",
				function()
					local firstTier = balance.effectivePoints(200) - balance.effectivePoints(0)
					local secondTier = balance.effectivePoints(600) - balance.effectivePoints(400)
					local thirdTier = balance.effectivePoints(1200) - balance.effectivePoints(1000)
					expect(firstTier > secondTier).to.equal(true)
					expect(secondTier > thirdTier).to.equal(true)
				end
			)

			it("ne diminue jamais quand les points augmentent", function()
				local previous = -1
				for points = 0, 1600, 25 do
					local value = balance.effectivePoints(points)
					expect(value >= previous).to.equal(true)
					previous = value
				end
			end)

			it("traite les points invalides comme nuls", function()
				expect(balance.effectivePoints(-50)).to.equal(0)
				expect(balance.effectivePoints(0 / 0)).to.equal(0)
				expect(balance.effectivePoints(math.huge)).to.equal(0)
				expect(balance.effectivePoints(-math.huge)).to.equal(0)
			end)
		end)

		describe("bonus d'une branche", function()
			it("est plafonné par trackCap", function()
				expect(balance.trackBonus(10 ^ 9)).to.equal(DestinyTuning.trackCap)
			end)

			it("croît avec les points tant que le plafond n'est pas atteint", function()
				expect(balance.trackBonus(100) < balance.trackBonus(200)).to.equal(true)
				expect(approx(balance.trackBonus(100), 100 * DestinyTuning.perEffectivePoint)).to.equal(
					true
				)
			end)
		end)

		describe("calcul par spécialisation", function()
			it("refuse une spécialisation inconnue", function()
				local result, reason = balance.compute("inconnue", nil, nil)
				expect(result).to.equal(nil)
				expect(reason).to.equal("unknown_specialization")
			end)

			it("donne zéro partout sans activité ni équipement", function()
				local bonuses = balance.compute("guerrier", nil, nil)
				for _, kind in allKinds() do
					expect(bonuses[kind]).to.equal(0)
				end
			end)

			it(
				"refuse une activité négative, même dans une branche hors spécialisation",
				function()
					local result, reason = balance.compute("guerrier", { chasse = -1 }, nil)
					expect(result).to.equal(nil)
					expect(reason).to.equal("negative_points")
					local _, otherReason = balance.compute("guerrier", { exploration = -5 }, nil)
					expect(otherReason).to.equal("negative_points")
				end
			)

			it("refuse une activité non finie ou non numérique", function()
				local _, nanReason = balance.compute("guerrier", { chasse = 0 / 0 }, nil)
				local _, infReason = balance.compute("guerrier", { chasse = math.huge }, nil)
				local _, textReason = balance.compute("guerrier", { chasse = "x" :: any }, nil)
				expect(nanReason).to.equal("invalid_input")
				expect(infReason).to.equal("invalid_input")
				expect(textReason).to.equal("invalid_input")
			end)

			it("refuse une rareté inconnue sur un emplacement connu", function()
				local result, reason = balance.compute("guerrier", nil, { arme = "mythique" })
				expect(result).to.equal(nil)
				expect(reason).to.equal("unknown_quality")
			end)

			it(
				"refuse une rareté inconnue même si l'emplacement n'est pas dans la spécialisation",
				function()
					local _, reason = balance.compute("guerrier", nil, { bottes = "mythique" })
					expect(reason).to.equal("unknown_quality")
				end
			)

			it("ignore un emplacement inconnu sans erreur", function()
				local bonuses, reason = balance.compute("guerrier", nil, { anneau = "legendaire" })
				expect(reason).to.equal(nil)
				expect(bonuses.degats).to.equal(0)
			end)

			it("donne le bonus d'une arme légendaire au guerrier", function()
				-- Arme : 0,03 de dégâts, multiplié par 2 pour la rareté légendaire.
				local bonuses = balance.compute("guerrier", nil, { arme = "legendaire" })
				expect(approx(bonuses.degats, 0.06)).to.equal(true)
			end)

			it("applique le multiplicateur de rareté rare", function()
				local bonuses = balance.compute("guerrier", nil, { arme = "rare" })
				expect(approx(bonuses.degats, 0.03 * 1.25)).to.equal(true)
			end)

			it("n'utilise pas une pièce hors des emplacements de la spécialisation", function()
				-- Le casque n'appartient pas au guerrier : il ne donne aucune défense.
				local bonuses = balance.compute("guerrier", nil, { casque = "legendaire" })
				expect(bonuses.defense).to.equal(0)
			end)

			it("pondère la défense du guerrier à moitié", function()
				-- Plastron commun : 0,02 de défense, pondéré à 0,5 pour le guerrier.
				local bonuses = balance.compute("guerrier", nil, { plastron = "commun" })
				expect(approx(bonuses.defense, 0.01)).to.equal(true)
			end)

			it("n'utilise pas une branche d'activité hors spécialisation", function()
				local bonuses = balance.compute("guerrier", { exploration = 10 ^ 6 }, nil)
				expect(bonuses.xp).to.equal(0)
			end)

			it("compte les branches d'activité de la spécialisation", function()
				-- Le guerrier compte la chasse : 100 points donnent 0,01 de dégâts.
				local bonuses = balance.compute("guerrier", { chasse = 100 }, nil)
				expect(approx(bonuses.degats, 100 * DestinyTuning.perEffectivePoint)).to.equal(true)
			end)

			it("plafonne chaque branche d'activité", function()
				local bonuses = balance.compute("guerrier", { chasse = 10 ^ 9 }, nil)
				expect(approx(bonuses.degats, DestinyTuning.trackCap)).to.equal(true)
			end)

			it("plafonne chaque type de bonus, toutes sources cumulées", function()
				local tuning = tuningWith({
					bonusCaps = { degats = 0.01, defense = 0.2, xp = 0.3, ecus = 0.3 },
				})
				local capped = DestinyBalance.new(tuning)
				-- Sans plafond spécifique, l'arme légendaire donnerait 0,06 de dégâts.
				local bonuses = capped.compute(
					"guerrier",
					{ chasse = 10 ^ 9 },
					{ arme = "legendaire" }
				)
				expect(approx(bonuses.degats, 0.01)).to.equal(true)
			end)

			it("ne dépasse jamais les plafonds, même avec tout au maximum", function()
				for _, specId in balance.specializationIds() do
					local activity = {}
					for trackId in DestinyTuning.activityKind do
						activity[trackId] = 10 ^ 9
					end
					local equipment = {}
					for slot in DestinyTuning.equipmentSlots do
						equipment[slot] = "legendaire"
					end
					local bonuses = balance.compute(specId, activity, equipment)
					for kind, cap in DestinyTuning.bonusCaps do
						expect(bonuses[kind] <= cap + EPSILON).to.equal(true)
						expect(bonuses[kind] >= 0).to.equal(true)
					end
				end
			end)

			it("est monotone : plus de points ne réduit jamais le bonus", function()
				local previous = -1
				for points = 0, 1600, 50 do
					local bonuses = balance.compute("guerrier", { chasse = points }, nil)
					expect(bonuses.degats >= previous).to.equal(true)
					previous = bonuses.degats
				end
			end)

			it("est monotone : une rareté supérieure ne réduit jamais le bonus", function()
				local order = { "commun", "rare", "epique", "legendaire" }
				local previous = -1
				for _, quality in order do
					local bonuses = balance.compute("guerrier", nil, { arme = quality })
					expect(bonuses.degats >= previous).to.equal(true)
					previous = bonuses.degats
				end
			end)

			it("est déterministe pour les mêmes entrées", function()
				local first = balance.compute("gardien", { chasse = 300 }, { plastron = "epique" })
				local second = balance.compute("gardien", { chasse = 300 }, { plastron = "epique" })
				for _, kind in allKinds() do
					expect(first[kind]).to.equal(second[kind])
				end
			end)

			it("ne modifie pas les tables fournies", function()
				local activity = { chasse = 120 }
				local equipment = { arme = "rare" }
				balance.compute("guerrier", activity, equipment)
				expect(activity.chasse).to.equal(120)
				expect(equipment.arme).to.equal("rare")
			end)
		end)

		describe("spécialisations et données", function()
			it("liste les spécialisations triées", function()
				local ids = balance.specializationIds()
				expect(#ids).to.equal(5)
				for index = 2, #ids do
					expect(ids[index - 1] < ids[index]).to.equal(true)
				end
			end)

			it("reconnaît les spécialisations connues seulement", function()
				expect(balance.hasSpecialization("guerrier")).to.equal(true)
				expect(balance.hasSpecialization("inconnue")).to.equal(false)
			end)

			it("ne référence que des branches d'activité connues", function()
				for _, spec in DestinyTuning.specializations do
					for _, trackId in spec.activity do
						expect(DestinyTuning.activityKind[trackId] ~= nil).to.equal(true)
					end
					expect(#spec.activity > 0).to.equal(true)
				end
			end)

			it("ne référence que des emplacements et des types de bonus connus", function()
				for _, spec in DestinyTuning.specializations do
					for _, slot in spec.slots do
						expect(DestinyTuning.equipmentSlots[slot] ~= nil).to.equal(true)
					end
					for kind, weight in spec.weights do
						expect(DestinyTuning.bonusCaps[kind] ~= nil).to.equal(true)
						expect(weight >= 0 and weight <= 1).to.equal(true)
					end
				end
			end)

			it("garde des paliers valides dont le rendement ne remonte jamais", function()
				local previousFactor = math.huge
				for _, tier in DestinyTuning.activityTiers do
					expect(tier.size > 0).to.equal(true)
					expect(tier.factor > 0 and tier.factor <= 1).to.equal(true)
					expect(tier.factor <= previousFactor).to.equal(true)
					previousFactor = tier.factor
				end
			end)
		end)
	end)
end
