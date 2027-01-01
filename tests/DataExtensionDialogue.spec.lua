--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DialogueTrees = Loader.load("data", "DialogueTrees")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local LIMITS = DataSchema.LIMITS

-- Profil écrit par la version 8 : le profil par défaut, sans le champ de la version 9.
local function legacyV8()
	local data = schema.default(1000)
	data.dialogueRewarded = nil
	data.schemaVersion = 8
	return data
end

-- Identifiant de récompense bien formé, comme ceux que produit DialogueFlow.claimRewards.
local function reward(index: number): string
	return "pnj_test/noeud/c1." .. tostring(index)
end

return function()
	describe("version 9 : récompenses de dialogue", function()
		it(
			"la version courante est 12 et un profil neuf n'a aucune récompense accordée",
			function()
				expect(schema.currentVersion).to.equal(12)
				local data = schema.default(1000)
				expect(#data.dialogueRewarded).to.equal(0)
				expect(schema.validate(data)).to.equal(true)
			end
		)

		it("ne partage pas la liste par défaut entre deux profils", function()
			local first = DataSchema.dialogueDefaults().dialogueRewarded
			local second = DataSchema.dialogueDefaults().dialogueRewarded
			expect(first ~= second).to.equal(true)
		end)

		it(
			"migre un profil v8 : étapes v8->v9 puis jusqu'à v11, liste vide ajoutée, reste inchangé",
			function()
				local v8 = legacyV8()
				v8.ecus = 421
				local result, steps, err = schema.migrate(v8, 2000)
				expect(err).to.equal(nil)
				expect(#steps).to.equal(4)
				expect(steps[1]).to.equal("v8->v9")
				expect(steps[2]).to.equal("v9->v10")
				expect(steps[3]).to.equal("v10->v11")
				expect(steps[4]).to.equal("v11->v12")
				expect(result.schemaVersion).to.equal(12)
				expect(#result.dialogueRewarded).to.equal(0)
				expect(result.ecus).to.equal(421)
				expect(result.house).to.equal("1")
				expect(schema.validate(result)).to.equal(true)
			end
		)

		it("ne réécrit jamais une liste déjà présente lors de la migration", function()
			local v8 = legacyV8()
			v8.dialogueRewarded = { reward(1), reward(2) }
			local result = schema.migrate(v8, 2000)
			expect(#result.dialogueRewarded).to.equal(2)
			expect(result.dialogueRewarded[1]).to.equal(reward(1))
			expect(result.dialogueRewarded[2]).to.equal(reward(2))
		end)

		it("donne un profil vide valide, avec la liste de récompenses vide", function()
			local result, steps, err = schema.migrate({}, 2000)
			expect(err).to.equal(nil)
			expect(#steps).to.equal(0)
			expect(#result.dialogueRewarded).to.equal(0)
			expect(schema.validate(result)).to.equal(true)
		end)

		it("refuse une liste qui n'est pas une table", function()
			local data = schema.default(1000)
			data.dialogueRewarded = "a/b/c1.1"
			expect(schema.validate(data)).to.equal(false)
		end)

		it("refuse un identifiant vide, non textuel ou trop long", function()
			local tooLong = string.rep("a", LIMITS.idLength + 1)
			for _, bad in { "", 7, tooLong } do
				local data = schema.default(1000)
				data.dialogueRewarded = { bad }
				expect(schema.validate(data)).to.equal(false)
			end
		end)

		it("accepte exactement le plafond d'identifiants et refuse un de plus", function()
			local data = schema.default(1000)
			data.dialogueRewarded = {}
			for index = 1, LIMITS.dialogueRewards do
				data.dialogueRewarded[index] = reward(index)
			end
			expect(schema.validate(data)).to.equal(true)
			table.insert(data.dialogueRewarded, reward(LIMITS.dialogueRewards + 1))
			expect(schema.validate(data)).to.equal(false)
		end)

		it("garde le plafond des récompenses assez haut pour tout le contenu livré", function()
			local count = 0
			for _, tree in DialogueTrees.trees do
				count += #DialogueFlow.rewardIdsOf(tree)
			end
			expect(count < LIMITS.dialogueRewards).to.equal(true)
		end)
	end)

	describe("réparation des récompenses de dialogue", function()
		it("ne signale rien pour une liste saine", function()
			local data = schema.default(1000)
			data.dialogueRewarded = { reward(1), reward(2) }
			expect(DataHealth.inspect(data).ok).to.equal(true)
			local _, repairs = DataHealth.repair(data)
			expect(#repairs).to.equal(0)
		end)

		it("retire les entrées illisibles et garde les autres dans l'ordre", function()
			local data = schema.default(1000)
			data.dialogueRewarded = {
				reward(1),
				7,
				"",
				string.rep("a", LIMITS.idLength + 1),
				reward(2),
			}
			local repaired, repairs = DataHealth.repair(data)
			expect(#repaired.dialogueRewarded).to.equal(2)
			expect(repaired.dialogueRewarded[1]).to.equal(reward(1))
			expect(repaired.dialogueRewarded[2]).to.equal(reward(2))
			expect(#repairs).to.equal(1)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("fusionne les doublons en gardant la première occurrence", function()
			local data = schema.default(1000)
			data.dialogueRewarded = { reward(1), reward(2), reward(1) }
			local repaired, repairs = DataHealth.repair(data)
			expect(#repaired.dialogueRewarded).to.equal(2)
			expect(repaired.dialogueRewarded[1]).to.equal(reward(1))
			expect(repaired.dialogueRewarded[2]).to.equal(reward(2))
			expect(#repairs).to.equal(1)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("retire les clés non numériques d'une liste", function()
			local data = schema.default(1000)
			data.dialogueRewarded = { reward(1), ["cle"] = reward(2) }
			local repaired = DataHealth.repair(data)
			expect(#repaired.dialogueRewarded).to.equal(1)
			expect(repaired.dialogueRewarded[1]).to.equal(reward(1))
		end)

		it("ramène une liste trop longue au plafond en gardant les premières entrées", function()
			local data = schema.default(1000)
			data.dialogueRewarded = {}
			for index = 1, LIMITS.dialogueRewards + 3 do
				data.dialogueRewarded[index] = reward(index)
			end
			local repaired, repairs = DataHealth.repair(data)
			expect(#repaired.dialogueRewarded).to.equal(LIMITS.dialogueRewards)
			expect(repaired.dialogueRewarded[1]).to.equal(reward(1))
			expect(#repairs).to.equal(1)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("signale une liste qui n'est pas une table sans la remplacer", function()
			local data = schema.default(1000)
			data.dialogueRewarded = "a/b/c1.1"
			expect(DataHealth.inspect(data).ok).to.equal(false)
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.dialogueRewarded).to.equal("a/b/c1.1")
			expect(#repairs).to.equal(0)
			expect(schema.validate(repaired)).to.equal(false)
		end)

		it("ne signale pas un champ absent : la migration l'ajoute", function()
			local data = schema.default(1000)
			data.dialogueRewarded = nil
			expect(DataHealth.inspect(data).ok).to.equal(true)
		end)
	end)
end
