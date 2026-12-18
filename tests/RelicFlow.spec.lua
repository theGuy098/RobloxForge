--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RelicFlow = Loader.load("logic", "RelicFlow")
local RelicData = Loader.load("data", "RelicData")

local flow = RelicFlow.new(RelicData)

-- Équipe les reliques une à une ; échoue bruyamment si une pose est refusée (le test doit alors être revu).
local function equipAll(state, ids)
	for _, id in ids do
		local nextState, reason = flow.equip(state, id)
		assert(nextState ~= nil, "équipement refusé pour " .. id .. " : " .. tostring(reason))
		state = nextState
	end
	return state
end

-- Renvoie un état au cycle demandé, sans relique équipée.
local function atCycle(cycle)
	local state, reason = flow.setCycle(flow.emptyState(), cycle)
	assert(state ~= nil, "cycle refusé : " .. tostring(reason))
	return state
end

return function()
	describe("catalogue des reliques", function()
		it("contient 24 reliques, six par emplacement", function()
			expect(#RelicData.relics).to.equal(24)
			local perSlot = {}
			for _, relic in RelicData.relics do
				perSlot[relic.slot] = (perSlot[relic.slot] or 0) + 1
			end
			for _, slot in RelicData.slots do
				expect(perSlot[slot]).to.equal(6)
			end
		end)

		it("a des identifiants uniques au format snake_case", function()
			local seen = {}
			for _, relic in RelicData.relics do
				expect(seen[relic.id]).to.equal(nil)
				expect(string.match(relic.id, "^[a-z_]+$")).to.be.ok()
				seen[relic.id] = true
			end
		end)

		it("donne à chaque relique une clé de nom dérivée de son identifiant", function()
			for _, relic in RelicData.relics do
				expect(relic.nameKey).to.equal("relique." .. relic.id)
			end
		end)

		it("place chaque relique dans un emplacement connu", function()
			local known = {}
			for _, slot in RelicData.slots do
				known[slot] = true
			end
			for _, relic in RelicData.relics do
				expect(known[relic.slot]).to.equal(true)
			end
		end)

		it("n'a aucun doublon d'effet (même type et même montant)", function()
			local seen = {}
			for _, relic in RelicData.relics do
				local key = relic.effect.kind .. "@" .. tostring(relic.effect.amount)
				expect(seen[key]).to.equal(nil)
				seen[key] = true
			end
		end)

		it("borne chaque effet entre 0 (exclu) et maxEffectAmount (inclus)", function()
			for _, relic in RelicData.relics do
				expect(relic.effect.amount).to.be.greaterThan(0)
				expect(relic.effect.amount <= RelicData.maxEffectAmount).to.equal(true)
			end
		end)

		it("n'utilise que des types d'effets déclarés", function()
			local known = {}
			for _, kind in RelicData.effectKinds do
				known[kind] = true
			end
			for _, relic in RelicData.relics do
				expect(known[relic.effect.kind]).to.equal(true)
			end
		end)

		it("exige des paliers entre 1 et le cycle maximal", function()
			for _, relic in RelicData.relics do
				expect(relic.requiredCycle).to.be.greaterThan(0)
				expect(relic.requiredCycle <= RelicData.cycle.maxCycle).to.equal(true)
			end
		end)

		it("garde l'endgame désactivé par défaut", function()
			expect(RelicData.endgameEnabled).to.equal(false)
		end)
	end)

	describe("équiper une relique", function()
		it("pose une relique dans un état vide", function()
			local state, reason = flow.equip(atCycle(1), "braise")
			expect(reason).to.equal(nil)
			expect(flow.serialize(state)).to.equal("c1:braise")
		end)

		it("ne modifie pas l'état reçu", function()
			local before = atCycle(1)
			flow.equip(before, "braise")
			expect(#before.equipped).to.equal(0)
		end)

		it("refuse une relique inconnue", function()
			local state, reason = flow.equip(atCycle(1), "relique_inexistante")
			expect(state).to.equal(nil)
			expect(reason).to.equal("unknown_relic")
		end)

		it("refuse une relique déjà équipée", function()
			local state = equipAll(atCycle(1), { "braise" })
			local _, reason = flow.equip(state, "braise")
			expect(reason).to.equal("already_equipped")
		end)

		it("refuse une relique dont le palier n'est pas atteint", function()
			local _, reason = flow.equip(atCycle(0), "braise")
			expect(reason).to.equal("tier_locked")
		end)

		it("accepte une relique dont le palier est exactement atteint", function()
			local state, reason = flow.equip(atCycle(2), "lame_du_veilleur")
			expect(reason).to.equal(nil)
			expect(state).to.be.ok()
		end)

		it("refuse une seconde relique sur un emplacement déjà occupé", function()
			local state = equipAll(atCycle(1), { "braise" })
			local _, reason = flow.equip(state, "garde_ferreuse")
			expect(reason).to.equal("slot_taken")
		end)

		it("remplit les quatre emplacements puis refuse toute relique supplémentaire", function()
			local state = equipAll(
				atCycle(5),
				{ "braise", "boussole_fendue", "marteau_patient", "piece_du_passeur" }
			)
			expect(#state.equipped).to.equal(4)
			for _, id in
				{ "lame_du_veilleur", "horizon_ouvert", "foyer_eternel", "bourse_profonde" }
			do
				local _, reason = flow.equip(state, id)
				expect(reason).to.equal("slot_taken")
			end
		end)

		it("refuse de travailler sur un état au cycle invalide", function()
			local _, reason = flow.equip({ cycle = 99, equipped = {} }, "braise")
			expect(reason).to.equal("invalid_cycle")
		end)

		it("refuse un état corrompu contenant une relique inconnue", function()
			local _, reason = flow.equip({ cycle = 1, equipped = { "fantome" } }, "braise")
			expect(reason).to.equal("unknown_relic")
		end)
	end)

	describe("retirer une relique", function()
		it("retire la relique demandée et garde les autres dans l'ordre", function()
			local state = equipAll(atCycle(3), { "braise", "boussole_fendue", "marteau_patient" })
			local nextState, reason = flow.unequip(state, "boussole_fendue")
			expect(reason).to.equal(nil)
			expect(flow.serialize(nextState)).to.equal("c3:braise,marteau_patient")
		end)

		it("libère l'emplacement pour une autre relique du même type", function()
			local state = equipAll(atCycle(2), { "braise" })
			state = flow.unequip(state, "braise")
			local _, reason = flow.equip(state, "garde_ferreuse")
			expect(reason).to.equal(nil)
		end)

		it("refuse de retirer une relique non équipée", function()
			local _, reason = flow.unequip(atCycle(1), "braise")
			expect(reason).to.equal("not_equipped")
		end)
	end)

	describe("paliers « new game plus »", function()
		it("passe au cycle supérieur valide", function()
			local state, reason = flow.setCycle(atCycle(1), 3)
			expect(reason).to.equal(nil)
			expect(flow.serialize(state)).to.equal("c3:")
		end)

		it("refuse un cycle au-delà du maximum", function()
			local _, reason = flow.setCycle(atCycle(0), RelicData.cycle.maxCycle + 1)
			expect(reason).to.equal("invalid_cycle")
		end)

		it("refuse un cycle non entier ou non fini", function()
			local _, fractional = flow.setCycle(atCycle(0), 1.5)
			local _, notANumber = flow.setCycle(atCycle(0), 0 / 0)
			expect(fractional).to.equal("invalid_cycle")
			expect(notANumber).to.equal("invalid_cycle")
		end)

		it("refuse de reculer et garde les reliques équipées valides", function()
			local state = equipAll(atCycle(4), { "cendre_vive" })
			local _, reason = flow.setCycle(state, 2)
			expect(reason).to.equal("cycle_backwards")
		end)

		it("donne des multiplicateurs neutres au cycle 0", function()
			local multiplier = flow.multipliers(0)
			expect(multiplier.monsters).to.equal(1)
			expect(multiplier.rewards).to.equal(1)
		end)

		it("calcule les multiplicateurs intermédiaires sans dérive", function()
			local multiplier = flow.multipliers(3)
			expect(multiplier.monsters).to.equal(1.6)
			expect(multiplier.rewards).to.equal(1.45)
		end)

		it("plafonne les multiplicateurs au cycle maximal", function()
			local multiplier = flow.multipliers(RelicData.cycle.maxCycle)
			expect(multiplier.monsters).to.equal(RelicData.cycle.monsterCap)
			expect(multiplier.rewards).to.equal(RelicData.cycle.rewardCap)
		end)

		it("n'a pas de multiplicateur pour un cycle invalide", function()
			expect(flow.multipliers(-1)).to.equal(nil)
			expect(flow.multipliers(RelicData.cycle.maxCycle + 1)).to.equal(nil)
		end)

		it("fait croître les multiplicateurs sans jamais dépasser les plafonds", function()
			local previousMonsters, previousRewards = 0, 0
			for cycle = 0, RelicData.cycle.maxCycle do
				local multiplier = flow.multipliers(cycle)
				expect(multiplier.monsters).to.be.greaterThan(previousMonsters - 1e-9)
				expect(multiplier.rewards).to.be.greaterThan(previousRewards - 1e-9)
				expect(multiplier.monsters <= RelicData.cycle.monsterCap).to.equal(true)
				expect(multiplier.rewards <= RelicData.cycle.rewardCap).to.equal(true)
				previousMonsters, previousRewards = multiplier.monsters, multiplier.rewards
			end
		end)
	end)

	describe("effets cumulés", function()
		it("additionne les effets du même type sur les reliques équipées", function()
			local state = equipAll(atCycle(5), { "braise", "sceau_de_chance" })
			expect(flow.totalEffect(state, "critique")).to.be.near(0.17, 1e-9)
		end)

		it("vaut zéro pour un type d'effet absent", function()
			local state = equipAll(atCycle(1), { "braise" })
			expect(flow.totalEffect(state, "soin")).to.equal(0)
		end)

		it("refuse de calculer sur un état invalide", function()
			expect(flow.totalEffect({ cycle = 0, equipped = { "braise" } }, "critique")).to.equal(
				nil
			)
		end)
	end)

	describe("sérialisation", function()
		it("écrit un état vide sous la forme compacte c0:", function()
			expect(flow.serialize(flow.emptyState())).to.equal("c0:")
		end)

		it("relit exactement ce qu'elle a écrit", function()
			local state = equipAll(atCycle(4), { "cendre_vive", "rameau_guide", "grimoire_frugal" })
			local text = flow.serialize(state)
			local restored, reason = flow.deserialize(text)
			expect(reason).to.equal(nil)
			expect(flow.serialize(restored)).to.equal(text)
		end)

		it("produit toujours le même texte pour le même état", function()
			local state = equipAll(atCycle(2), { "braise", "marteau_patient" })
			expect(flow.serialize(state)).to.equal(flow.serialize(state))
		end)

		it("refuse un texte qui ne suit pas le format", function()
			local _, reason = flow.deserialize("n'importe quoi")
			expect(reason).to.equal("malformed")
		end)

		it("refuse une sauvegarde contenant une relique inconnue", function()
			local _, reason = flow.deserialize("c3:braise,fantome")
			expect(reason).to.equal("unknown_relic")
		end)

		it("refuse une sauvegarde dont une relique n'a pas son palier", function()
			local _, reason = flow.deserialize("c0:braise")
			expect(reason).to.equal("tier_locked")
		end)

		it("refuse une sauvegarde qui équipe deux fois la même relique", function()
			local _, reason = flow.deserialize("c1:braise,braise")
			expect(reason).to.equal("already_equipped")
		end)

		it("refuse une sauvegarde qui occupe deux fois un emplacement", function()
			local _, reason = flow.deserialize("c1:braise,garde_ferreuse")
			expect(reason).to.equal("slot_taken")
		end)

		it("refuse une sauvegarde dont le cycle est hors bornes", function()
			local _, reason = flow.deserialize("c99:")
			expect(reason).to.equal("invalid_cycle")
		end)

		it("ne sérialise pas un état corrompu", function()
			local text, reason = flow.serialize({ cycle = 1, equipped = { "fantome" } })
			expect(text).to.equal(nil)
			expect(reason).to.equal("unknown_relic")
		end)
	end)
end
