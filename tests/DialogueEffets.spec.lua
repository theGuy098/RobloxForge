--!nocheck
-- Effets et conditions des conversations, appliqués à un vrai profil : tout ou rien, une seule fois.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local DialogueTrees = Loader.load("data", "DialogueTrees")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")
local ClassData = Loader.load("data", "ClassData")
local ProgressionData = Loader.load("data", "ProgressionData")
local ReputationData = Loader.load("data", "ReputationData")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local Books = Loader.load("logic", "Books")
local Classes = Loader.load("logic", "Classes")
local DataSchema = Loader.load("logic", "DataSchema")

local schema = DataSchema.new(PlayerDefaults)
local NOW = 1800000000

local function newEnv()
	local materials, consumables = {}, {}
	for _, material in MaterialData.materials do
		materials[material.id] = true
	end
	for _, consumable in ConsumableData.consumables do
		consumables[consumable.id] = true
	end
	local ids = 0
	return {
		now = NOW,
		isMaterial = function(id)
			return materials[id] == true
		end,
		isConsumable = function(id)
			return consumables[id] == true
		end,
		books = Books.new({
			changeCooldownSeconds = ClassData.changeCooldownSeconds,
			commonBookPrice = ClassData.commonBookPrice,
			maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
		}, Classes.new(ClassData, ProgressionData.stats.affinity)),
		newId = function()
			ids += 1
			return "livre_" .. ids
		end,
	}
end

-- Arbre d'une seule réplique portant ces effets.
local function treeWith(effects)
	return {
		npcId = "test",
		start = "s",
		nodes = {
			s = {
				id = "s",
				speaker = "Test",
				text = "Texte.",
				choices = {
					{ text = "Oui", effects = effects },
					{ text = "Plus tard", later = true },
				},
			},
		},
	}
end

local function apply(profile, effects, tree)
	return DialogueFlow.applyEffects(profile, tree or treeWith(effects), effects, newEnv())
end

-- Empreinte d'un profil : deux profils égaux donnent le même texte.
local function dump(value): string
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = {}
	for key in value do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	local parts = {}
	for _, key in keys do
		table.insert(parts, tostring(key) .. "=" .. dump(value[key]))
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

return function()
	describe("effets appliqués au profil", function()
		it("applique objet, drapeau, réputation et expérience ensemble", function()
			local profile = schema.default(NOW)
			local applied = apply(profile, {
				{ kind = "giveXp", amount = 40 },
				{ kind = "giveItem", item = "fer_brut", count = 3 },
				{ kind = "giveItem", item = "potion_soin", count = 1 },
				{ kind = "setFlag", flag = "lanterne", value = "ami" },
				{ kind = "reputation", city = "brechemoulin", amount = 20 },
			})
			expect(applied.xp).to.equal(40)
			expect(applied.flags.lanterne).to.equal("ami")
			expect(profile.materials.fer_brut).to.equal(3)
			expect(profile.consumables.potion_soin).to.equal(1)
			expect(profile.storyFlags.lanterne).to.equal("ami")
			expect(profile.reputation.brechemoulin.points).to.equal(20)
			expect(#profile.dialogueRewarded).to.equal(4)
			expect(schema.validate(profile)).to.equal(true)
		end)

		it("rejouer la même réplique ne donne et ne prend rien de plus", function()
			local profile = schema.default(NOW)
			profile.materials.bois_cendre = 10
			local effects = {
				{ kind = "takeItem", item = "bois_cendre", count = 4 },
				{ kind = "giveXp", amount = 40 },
				{ kind = "setFlag", flag = "toit" },
			}
			local tree = treeWith(effects)
			expect(apply(profile, effects, tree).xp).to.equal(40)
			local before = dump(profile)
			expect(apply(profile, effects, tree).xp).to.equal(0)
			expect(dump(profile)).to.equal(before)
			expect(profile.materials.bois_cendre).to.equal(6)
		end)

		it("un seul effet impossible, et le profil reste identique", function()
			local gift = { kind = "giveItem", item = "fer_brut", count = 3 }
			local broken = {
				not_enough_items = { kind = "takeItem", item = "bois_cendre", count = 99 },
				unknown_item = { kind = "giveItem", item = "rien_de_connu", count = 1 },
				unknown_city = { kind = "reputation", city = "nulle_part", amount = 5 },
				choice_locked = { kind = "setFlag", flag = "dormeur", value = "tue" },
				unknown_effect = { kind = "voler_la_lune" },
				unknown_class = { kind = "giveBook", class = "dompteur_de_lune" },
			}
			for reason, effect in broken do
				local profile = schema.default(NOW)
				profile.storyFlags.dormeur = "libre"
				local before = dump(profile)
				local applied, refused = apply(profile, {
					gift,
					{ kind = "setFlag", flag = "autre" },
					effect,
				})
				expect(applied).to.never.be.ok()
				expect(refused).to.equal(reason)
				expect(dump(profile)).to.equal(before)
			end
		end)

		it("un choix d'histoire ne se réécrit pas, mais se confirme", function()
			local profile = schema.default(NOW)
			expect(apply(profile, { { kind = "setFlag", flag = "cachette", value = "dite" } })).to.be.ok()
			expect(apply(profile, { { kind = "setFlag", flag = "cachette", value = "dite" } })).to.be.ok()
			expect(apply(profile, { { kind = "setFlag", flag = "cachette", value = "tue" } })).to.never.be.ok()
			expect(profile.storyFlags.cachette).to.equal("dite")
		end)

		it("un profil ancien, sans les champs récents, est accepté", function()
			local profile = { level = 3 }
			local applied = apply(profile, {
				{ kind = "setFlag", flag = "lanterne", value = "famille" },
				{ kind = "giveItem", item = "fer_brut", count = 1 },
			})
			expect(applied).to.be.ok()
			expect(profile.storyFlags.lanterne).to.equal("famille")
			local _, reason = apply(nil, {})
			expect(reason).to.equal("profile_missing")
		end)

		it("un livre au choix : un seul, ouvert tout de suite si c'est le premier", function()
			local profile = schema.default(NOW)
			local tree = treeWith({ { kind = "giveBook", class = "epeiste", claim = "livre" } })
			tree.nodes.s.choices[2] = {
				text = "Autre",
				effects = { { kind = "giveBook", class = "archer", claim = "livre" } },
			}
			expect(apply(profile, tree.nodes.s.choices[1].effects, tree).book).to.equal("epeiste")
			expect(profile.classId).to.equal("epeiste")
			expect(apply(profile, tree.nodes.s.choices[2].effects, tree).book).to.never.be.ok()
			local count = 0
			for _ in profile.books do
				count += 1
			end
			expect(count).to.equal(1)
			expect(schema.validate(profile)).to.equal(true)
		end)

		it("prend d'abord les exemplaires communs, puis les rares", function()
			local profile = schema.default(NOW)
			profile.materials = { bois_cendre = 2, ["bois_cendre@rare"] = 3 }
			expect(apply(profile, { { kind = "takeItem", item = "bois_cendre", count = 4 } })).to.be.ok()
			expect(profile.materials.bois_cendre).to.never.be.ok()
			expect(profile.materials["bois_cendre@rare"]).to.equal(1)
		end)

		it("le plafond journalier de réputation tient, même par les dialogues", function()
			local profile = schema.default(NOW)
			for _, city in { "brechemoulin", "hautepine" } do
				for index = 1, 20 do
					local tree = treeWith({ { kind = "reputation", city = city, amount = 50 } })
					tree.id = city .. "_" .. index
					apply(profile, tree.nodes.s.choices[1].effects, tree)
				end
				expect(profile.reputation[city].gained).to.equal(ReputationData.dailyGainCap)
				-- Une ville méfiante au départ (ReputationData.towns) : le gain du jour efface d'abord sa
				-- rancune, seul le reste devient des points.
				local grudge = math.max(0, -ReputationData.towns[city].start)
				expect(profile.reputation[city].points).to.equal(
					ReputationData.dailyGainCap - grudge
				)
				expect(profile.reputation[city].grudge).to.equal(nil)
			end
		end)

		it("tous les effets des arbres livrés s'appliquent vraiment", function()
			for id, tree in DialogueTrees.trees do
				local profile = schema.default(NOW)
				for _, node in tree.nodes do
					local lists = { node.onEnter or {} }
					for _, choice in node.choices do
						table.insert(lists, choice.effects or {})
					end
					for _, effects in lists do
						local applied, reason = apply(profile, effects, tree)
						assert(applied ~= nil, id .. "/" .. node.id .. " : " .. tostring(reason))
					end
				end
				local ok, reason = schema.validate(profile)
				assert(ok, id .. " : " .. tostring(reason))
			end
		end)
	end)

	describe("contexte lu dans le profil", function()
		it("voit niveau, objets, quêtes, réputation, classe et drapeaux", function()
			local profile = schema.default(NOW)
			profile.level = 12
			profile.materials = { fer_brut = 2, ["fer_brut@rare"] = 1 }
			profile.consumables = { potion_soin = 4 }
			profile.quests = { active = { q1 = 2 }, done = { q2 = true } }
			profile.mainQuest = { current = "c0_02", index = 1, count = 0, done = { c0_01 = true } }
			profile.reputation = { brechemoulin = { points = 320, day = 1, gained = 0, lost = 0 } }
			profile.storyFlags = { dormeur = "libre" }
			profile.classId = "archer"
			local context = DialogueFlow.contextOf(profile, { c9 = "active" }, { secret = "3" })
			local yes = {
				"level>=12",
				"hasItem:fer_brut>=3",
				"hasItem:potion_soin>=4",
				"quest:q1=active",
				"quest:q2=done",
				"quest:c0_01=done",
				"quest:c0_02=active",
				"quest:c0_03=none",
				"quest:c9=active",
				"reputation:brechemoulin>=apprecie",
				"flag:dormeur",
				"flag:dormeur=libre",
				"flag:secret=3",
				"hasClass",
				"!level>=13",
				"!flag:dormeur=tue",
				"!flag:lanterne",
				"!quest:q2=active",
			}
			for _, text in yes do
				assert(DialogueTree.meets({ text }, context), text)
				local opposite = if string.sub(text, 1, 1) == "!"
					then string.sub(text, 2)
					else "!" .. text
				assert(not DialogueTree.meets({ opposite }, context), opposite)
			end
			expect(context.flags.secret).to.equal("3")
			expect(profile.storyFlags.secret).to.never.be.ok()
		end)

		it("un profil absent ou abîmé donne un contexte vide, jamais une erreur", function()
			for _, bad in { "texte", 3, { materials = 4, quests = "x", storyFlags = false } } do
				local context = DialogueFlow.contextOf(bad)
				expect(DialogueTree.meets({ "flag:x" }, context)).to.equal(false)
				expect(context.level).to.equal(1)
			end
			expect(DialogueFlow.contextOf(nil).level).to.equal(1)
		end)

		it("une condition illisible, même inversée, n'est jamais remplie", function()
			expect(DialogueTree.meets({ "!nimporte" }, {})).to.equal(false)
			expect(DialogueTree.meets({ "!!level>=1" }, { level = 5 })).to.equal(false)
			expect(DialogueTree.meets({ "flag:a=b c" }, {})).to.equal(false)
		end)
	end)

	describe("conversation et effets ensemble", function()
		local function request(profile, tree)
			local point = { x = 0, y = 0, z = 0 }
			return {
				now = 1,
				player = point,
				npc = point,
				context = DialogueFlow.contextOf(profile),
				commit = function(_, effects)
					local applied, reason =
						DialogueFlow.applyEffects(profile, tree, effects, newEnv())
					return applied ~= nil, reason
				end,
				refresh = function()
					return DialogueFlow.contextOf(profile)
				end,
			}
		end

		it(
			"un effet refusé garde la même réplique et le joueur peut répondre autre chose",
			function()
				local profile = schema.default(NOW)
				local tree = treeWith({ { kind = "takeItem", item = "bois_cendre", count = 5 } })
				local sessions = DialogueFlow.newSessions()
				expect(DialogueFlow.open(sessions, 1, tree, request(profile, tree)).ok).to.equal(
					true
				)
				local refused = DialogueFlow.choose(sessions, 1, 1, request(profile, tree))
				expect(refused.ok).to.equal(false)
				expect(refused.ended).to.equal(false)
				expect(refused.reason).to.equal("not_enough_items")
				expect(#refused.view.options).to.equal(2)
				local later = DialogueFlow.choose(sessions, 1, 2, request(profile, tree))
				expect(later.ended).to.equal(true)
				expect(later.completed).to.equal(false)
			end
		)

		it("une vraie fin est « complète », la sortie de secours ne l'est pas", function()
			local profile = schema.default(NOW)
			profile.materials.bois_cendre = 5
			local tree = treeWith({ { kind = "takeItem", item = "bois_cendre", count = 5 } })
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, tree, request(profile, tree))
			expect(DialogueFlow.choose(sessions, 1, 1, request(profile, tree)).completed).to.equal(
				true
			)

			local closed = treeWith(nil)
			closed.nodes.s.choices = { { text = "Fermé", requires = { "level>=90" } } }
			DialogueFlow.open(sessions, 1, closed, request(profile, closed))
			local out = DialogueFlow.choose(sessions, 1, 0, request(profile, closed))
			expect(out.ended).to.equal(true)
			expect(out.completed).to.equal(false)
		end)

		it("la réplique suivante voit le drapeau qui vient d'être posé", function()
			local profile = schema.default(NOW)
			local tree = treeWith({ { kind = "setFlag", flag = "lanterne", value = "animal" } })
			tree.nodes.s.choices[1].next = "t"
			tree.nodes.t = {
				id = "t",
				speaker = "Test",
				text = "Suite.",
				choices = {
					{ text = "Animal", requires = { "flag:lanterne=animal" } },
					{ text = "Ami", requires = { "flag:lanterne=ami" } },
				},
			}
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, tree, request(profile, tree))
			local result = DialogueFlow.choose(sessions, 1, 1, request(profile, tree))
			expect(#result.view.options).to.equal(1)
			expect(result.view.options[1].text).to.equal("Animal")
		end)

		it("un départ conditionnel remplace le départ ordinaire", function()
			local tree = treeWith(nil)
			tree.nodes.autre = { id = "autre", speaker = "Test", text = "Autre.", choices = {} }
			tree.openings = { { requires = { "flag:lanterne=ami" }, node = "autre" } }
			expect(#DialogueTree.validate(tree)).to.equal(0)
			expect(DialogueTree.start(tree, {}).nodeId).to.equal("s")
			expect(DialogueTree.start(tree, { flags = { lanterne = "ami" } }).nodeId).to.equal(
				"autre"
			)
			tree.openings[1].node = "perdu"
			expect(#DialogueTree.validate(tree) > 0).to.equal(true)
		end)
	end)
end
