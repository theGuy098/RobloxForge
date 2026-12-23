--!nocheck
-- Effets de dialogue : tout ou rien, et conditions lues dans le profil.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DialogueEffects = Loader.load("logic", "DialogueEffects")
local DialogueTree = Loader.load("logic", "DialogueTree")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local NOW = 1800000000
local schema = DataSchema.new(PlayerDefaults)

local function options(tree)
	local n = 0
	return {
		now = NOW,
		newId = function()
			n += 1
			return "livre-" .. n
		end,
		tree = tree,
	}
end

local function apply(data, effects, tree)
	local plan, reason = DialogueEffects.plan(data, effects, options(tree))
	if plan ~= nil then
		DialogueEffects.commit(data, plan)
	end
	return plan, reason
end

local function sword()
	return {
		defId = "epees_001",
		itemLevel = 1,
		rarity = "commun",
		power = 5,
		damaged = false,
	}
end

return function()
	describe("DialogueEffects.plan", function()
		it("un effet impossible annule tous les autres, et le profil reste valide", function()
			local data = schema.default(NOW)
			data.materials.fer_brut = 1
			local plan, reason = apply(data, {
				{ kind = "giveItem", item = "fil_lin", count = 4 },
				{ kind = "setFlag", flag = "essai" },
				{ kind = "takeItem", item = "fer_brut", count = 2 },
			})
			expect(plan).to.equal(nil)
			expect(reason).to.equal("not_enough")
			expect(data.materials.fil_lin).to.equal(nil)
			expect(data.materials.fer_brut).to.equal(1)
			expect(data.storyFlags.essai).to.equal(nil)
		end)

		it("prend un matériau quelle que soit sa rareté, le commun d'abord", function()
			local data = schema.default(NOW)
			data.materials.fer_brut = 1
			data.materials["fer_brut@rare"] = 3
			expect(apply(data, { { kind = "takeItem", item = "fer_brut", count = 2 } })).to.be.ok()
			expect(data.materials.fer_brut).to.equal(0)
			expect(data.materials["fer_brut@rare"]).to.equal(2)
		end)

		it("range un plat dans les consommables et refuse un objet inconnu", function()
			local data = schema.default(NOW)
			apply(data, { { kind = "giveItem", item = "pain_cuit", count = 1 } })
			expect(data.consumables.pain_cuit).to.equal(1)
			local _, reason = apply(data, { { kind = "giveItem", item = "rien", count = 1 } })
			expect(reason).to.equal("unknown_item")
		end)

		it("un choix d'histoire est définitif", function()
			local data = schema.default(NOW)
			local plan = apply(data, { { kind = "choice", flag = "essai", value = "a" } })
			expect(plan.choices[1].value).to.equal("a")
			local _, reason = apply(data, { { kind = "choice", flag = "essai", value = "b" } })
			expect(reason).to.equal("already_chosen")
			expect(data.storyFlags.essai).to.equal("a")
		end)

		it("borne les drapeaux et l'amitié comme le profil", function()
			local data = schema.default(NOW)
			for i = 1, DataSchema.LIMITS.storyFlags do
				data.storyFlags["f" .. i] = "oui"
			end
			local _, reason = apply(data, { { kind = "setFlag", flag = "un_de_trop" } })
			expect(reason).to.equal("too_many_flags")
			apply(data, { { kind = "friendship", npc = "x", amount = 9 } })
			expect(data.friendship.x).to.equal(DataSchema.LIMITS.friendTier)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("donne et équipe le premier livre, sans jamais le doubler", function()
			local data = schema.default(NOW)
			data.classId = nil
			apply(data, { { kind = "giveBook", class = "archer" } })
			expect(data.classId).to.equal("archer")
			apply(data, { { kind = "giveBook", class = "archer" } })
			local count = 0
			for _, book in data.books do
				count += if book.classId == "archer" then 1 else 0
			end
			expect(count).to.equal(1)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("nomme la première arme forgée, et n'échoue pas s'il n'y en a plus", function()
			local data = schema.default(NOW)
			expect(apply(data, { { kind = "nameWeapon", name = "Dernière Lueur" } })).to.be.ok()
			local WeaponCatalog = Loader.load("data", "WeaponCatalog")
			local item = sword()
			item.defId = WeaponCatalog.weapons[1].id
			item.smithName = "Kaïn"
			data.items.epee = item
			apply(data, { { kind = "nameWeapon", name = "Dernière Lueur" } })
			expect(data.items.epee.givenName).to.equal("Dernière Lueur")
			-- L'objet d'origine n'est pas touché : le plan travaille sur des copies.
			expect(item.givenName).to.equal(nil)
			expect(schema.validate(data)).to.equal(true)
		end)
	end)

	describe("DialogueEffects.contextOf", function()
		it("fait voir aux conditions drapeau, quête, réputation, amitié et sac", function()
			local data = schema.default(NOW)
			data.storyFlags.ruban = "ami"
			data.friendship.nell = 2
			data.materials["fer_brut@rare"] = 3
			data.mainQuest.done.q1 = true
			data.quests = { active = { q2 = 0 }, done = {} }
			data.reputation.aureval = { points = 750, day = 1, gained = 0, lost = 0 }
			local context = DialogueEffects.contextOf(data)
			for _, text in
				{
					"flag:ruban",
					"flag:ruban=ami",
					"!flag:ruban=famille",
					"!flag:absent",
					"friendship:nell>=2",
					"!friendship:nell>=3",
					"hasItem:fer_brut>=3",
					"quest:q1=done",
					"quest:q2=active",
					"quest:q3=none",
					"reputation:aureval>=honore",
				}
			do
				assert(DialogueTree.met({ text }, context), text)
			end
			for _, text in { "flag:ruban=famille", "flag:absent", "!flag:ruban", "!!flag:absent" } do
				assert(not DialogueTree.met({ text }, context), text)
			end
		end)

		it("supporte un profil absent ou incomplet", function()
			expect(DialogueEffects.contextOf(nil).level).to.equal(0)
			expect(DialogueEffects.contextOf({ level = 3 }).level).to.equal(3)
		end)
	end)
end
