--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DialogueTree = Loader.load("logic", "DialogueTree")
local DialogueTrees = Loader.load("data", "DialogueTrees")
local NpcData = Loader.load("data", "NpcData")
local MainQuestData = Loader.load("data", "MainQuestData")
local ReputationData = Loader.load("data", "ReputationData")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")

return function()
	-- Contexte joueur de référence : niveau 5, prologue en cours, réputation de Brèchemoulin à « Apprécié ».
	local function context(overrides)
		local base = {
			level = 5,
			quests = { prologue_port = "done", prologue_route = "active" },
			reputation = { brechemoulin = 300 },
			items = { fer_brut = 6 },
			flags = { indice_garde_brechemoulin = true },
		}
		for key, value in overrides or {} do
			base[key] = value
		end
		return base
	end

	-- Arbre minimal pour les tests de logique : un départ, une réponse conditionnelle, une sortie.
	local function smallTree(overrides)
		local tree = {
			npcId = "test_pnj",
			start = "start",
			nodes = {
				start = {
					id = "start",
					speaker = "Test",
					text = "Bonjour.",
					choices = {
						{ text = "Va plus loin.", next = "suite", requires = { "level>=10" } },
						{ text = "Au revoir." },
					},
				},
				suite = {
					id = "suite",
					speaker = "Test",
					text = "La suite.",
					choices = {
						{
							text = "Merci.",
							effects = { { kind = "giveXp", amount = 10 } },
						},
					},
				},
			},
		}
		for key, value in overrides or {} do
			tree[key] = value
		end
		return tree
	end

	-- Parcourt un arbre en suivant des indices de réponses ; renvoie l'état final et tous les effets.
	local function walk(tree, ctx, path)
		local state, effects = DialogueTree.start(tree)
		local collected = {}
		for _, effect in effects do
			table.insert(collected, effect)
		end
		for _, index in path do
			local reason
			local got
			state, got, reason = DialogueTree.choose(state, index, ctx)
			if reason ~= nil then
				return state, collected, reason
			end
			for _, effect in got do
				table.insert(collected, effect)
			end
		end
		return state, collected, nil
	end

	-- Une option de sortie est-elle proposée ?
	local function hasExit(options)
		for _, option in options do
			if option.exit then
				return true
			end
		end
		return false
	end

	describe("DialogueTree.parse", function()
		it("lit une condition de niveau", function()
			local condition = DialogueTree.parse("level>=12")
			expect(condition.kind).to.equal("level")
			expect(condition.value).to.equal(12)
		end)

		it("lit une condition de quête avec un état valide", function()
			local condition = DialogueTree.parse("quest:prologue_port=done")
			expect(condition.kind).to.equal("quest")
			expect(condition.key).to.equal("prologue_port")
			expect(condition.value).to.equal("done")
		end)

		it("refuse un état de quête inconnu", function()
			local condition, reason = DialogueTree.parse("quest:prologue_port=fini")
			expect(condition).to.equal(nil)
			expect(reason).to.be.ok()
		end)

		it("lit une condition de réputation avec un rang connu", function()
			local condition = DialogueTree.parse("reputation:aureval>=honore")
			expect(condition.kind).to.equal("reputation")
			expect(condition.key).to.equal("aureval")
			expect(condition.value).to.equal("honore")
		end)

		it("refuse un rang de réputation inconnu", function()
			local condition, reason = DialogueTree.parse("reputation:aureval>=roi")
			expect(condition).to.equal(nil)
			expect(reason).to.be.ok()
		end)

		it("lit un objet sans quantité comme un exemplaire", function()
			local condition = DialogueTree.parse("hasItem:fer_brut")
			expect(condition.kind).to.equal("hasItem")
			expect(condition.value).to.equal(1)
		end)

		it("lit un objet avec quantité sans la confondre avec l'identifiant", function()
			local condition = DialogueTree.parse("hasItem:fer_brut>=6")
			expect(condition.key).to.equal("fer_brut")
			expect(condition.value).to.equal(6)
		end)

		it("lit un drapeau", function()
			local condition = DialogueTree.parse("flag:indice_ours")
			expect(condition.kind).to.equal("flag")
			expect(condition.key).to.equal("indice_ours")
		end)

		it("refuse une condition illisible", function()
			local condition, reason = DialogueTree.parse("niveau = 3")
			expect(condition).to.equal(nil)
			expect(reason).to.be.ok()
		end)
	end)

	describe("DialogueTree.available", function()
		it("masque une réponse dont la condition de niveau n'est pas remplie", function()
			local options = DialogueTree.available(smallTree().nodes.start, context({ level = 3 }))
			expect(#options).to.equal(1)
			expect(options[1].text).to.equal("Au revoir.")
		end)

		it("affiche la réponse quand la condition est remplie", function()
			local options = DialogueTree.available(smallTree().nodes.start, context({ level = 10 }))
			expect(#options).to.equal(2)
			expect(options[1].index).to.equal(1)
		end)

		it("garde toujours une réponse sans condition", function()
			local options = DialogueTree.available(smallTree().nodes.start, context({ level = 0 }))
			local found = false
			for _, option in options do
				if option.text == "Au revoir." then
					found = true
				end
			end
			expect(found).to.be.ok()
		end)

		it("ajoute la sortie de secours quand aucune sortie n'est accessible", function()
			local node = {
				id = "piege",
				speaker = "Test",
				text = "Sans sortie.",
				choices = {
					{ text = "Plus haut.", next = "ailleurs", requires = { "level>=99" } },
				},
			}
			local options = DialogueTree.available(node, context())
			local last = options[#options]
			expect(last.index).to.equal(0)
			expect(last.text).to.equal(DialogueTree.FALLBACK_EXIT)
			expect(last.exit).to.equal(true)
		end)

		it("n'ajoute pas de sortie de secours quand une sortie est accessible", function()
			local node = {
				id = "ouvert",
				speaker = "Test",
				text = "Avec sortie.",
				choices = { { text = "Adieu." } },
			}
			local options = DialogueTree.available(node, context())
			expect(#options).to.equal(1)
			expect(options[1].index).to.equal(1)
		end)

		it("vérifie le rang de réputation par seuil de points", function()
			local node = {
				id = "rang",
				speaker = "Test",
				text = "Rang.",
				choices = {
					{
						text = "Allié seulement.",
						next = "x",
						requires = { "reputation:brechemoulin>=allie" },
					},
					{
						text = "Connu suffit.",
						next = "x",
						requires = { "reputation:brechemoulin>=connu" },
					},
					{ text = "Sortie.", next = nil },
				},
			}
			local options =
				DialogueTree.available(node, context({ reputation = { brechemoulin = 300 } }))
			local labels = {}
			for _, option in options do
				table.insert(labels, option.text)
			end
			expect(table.concat(labels, "|")).to.equal("Connu suffit.|Sortie.")
		end)

		it("traite une quête absente comme non commencée", function()
			local node = {
				id = "q",
				speaker = "Test",
				text = "Quête.",
				choices = {
					{ text = "Oui.", next = "x", requires = { "quest:prologue_lac=none" } },
				},
			}
			local options = DialogueTree.available(node, context({ quests = {} }))
			expect(options[1].text).to.equal("Oui.")
		end)

		it("refuse un objet en quantité insuffisante", function()
			local node = {
				id = "objet",
				speaker = "Test",
				text = "Objet.",
				choices = {
					{ text = "Six morceaux.", next = "x", requires = { "hasItem:fer_brut>=6" } },
				},
			}
			local options = DialogueTree.available(node, context({ items = { fer_brut = 5 } }))
			expect(hasExit(options)).to.equal(true)
			expect(options[1].text).to.never.equal("Six morceaux.")
		end)

		it("traite un drapeau absent comme faux", function()
			local node = {
				id = "drapeau",
				speaker = "Test",
				text = "Drapeau.",
				choices = { { text = "Indice.", next = "x", requires = { "flag:secret" } } },
			}
			local options = DialogueTree.available(node, context({ flags = {} }))
			expect(options[1].text).to.equal(DialogueTree.FALLBACK_EXIT)
		end)

		it("est déterministe : mêmes entrées, même liste", function()
			local node = smallTree().nodes.start
			local first = DialogueTree.available(node, context())
			local second = DialogueTree.available(node, context())
			expect(#first).to.equal(#second)
			expect(first[1].text).to.equal(second[1].text)
		end)
	end)

	describe("DialogueTree.start et DialogueTree.choose", function()
		it("démarre au nœud de départ et renvoie les effets d'entrée", function()
			local tree = smallTree({
				nodes = {
					start = {
						id = "start",
						speaker = "Test",
						text = "Bonjour.",
						onEnter = { { kind = "setFlag", flag = "entree" } },
						choices = { { text = "Adieu." } },
					},
				},
			})
			local state, effects = DialogueTree.start(tree)
			expect(state.nodeId).to.equal("start")
			expect(state.ended).to.equal(false)
			expect(effects[1].kind).to.equal("setFlag")
		end)

		it(
			"passe au nœud suivant et renvoie les effets de la réponse puis ceux de l'entrée",
			function()
				local tree = smallTree({
					nodes = {
						start = {
							id = "start",
							speaker = "Test",
							text = "Bonjour.",
							choices = {
								{
									text = "Continuer.",
									next = "suite",
									effects = {
										{ kind = "giveItem", item = "pain_cuit", count = 1 },
									},
								},
							},
						},
						suite = {
							id = "suite",
							speaker = "Test",
							text = "Suite.",
							onEnter = { { kind = "giveXp", amount = 5 } },
							choices = { { text = "Adieu." } },
						},
					},
				})
				local state, effects = walk(tree, context(), { 1 })
				expect(state.nodeId).to.equal("suite")
				expect(effects[1].kind).to.equal("giveItem")
				expect(effects[2].kind).to.equal("giveXp")
			end
		)

		it("termine la conversation sur une réponse de sortie", function()
			local state = walk(smallTree(), context(), { 2 })
			expect(state.ended).to.equal(true)
		end)

		it("ne modifie pas l'état reçu", function()
			local tree = smallTree()
			local state = DialogueTree.start(tree)
			local nextState = DialogueTree.choose(state, 2, context())
			expect(state.ended).to.equal(false)
			expect(nextState.ended).to.equal(true)
			expect(state.nodeId).to.equal("start")
		end)

		it("refuse un choix indisponible sans changer d'état", function()
			local tree = smallTree()
			local state = DialogueTree.start(tree)
			local same, effects, reason = DialogueTree.choose(state, 1, context({ level = 1 }))
			expect(same).to.equal(state)
			expect(#effects).to.equal(0)
			expect(reason).to.equal("choice_unavailable")
		end)

		it("refuse tout choix après la fin de la conversation", function()
			local tree = smallTree()
			local state = walk(tree, context(), { 2 })
			local _, _, reason = DialogueTree.choose(state, 2, context())
			expect(reason).to.equal("ended")
		end)

		it("la sortie de secours termine la conversation sans effet", function()
			local node = {
				id = "piege",
				speaker = "Test",
				text = "Sans sortie.",
				choices = { { text = "Plus haut.", next = "start", requires = { "level>=99" } } },
			}
			local tree = { npcId = "t", start = "piege", nodes = { piege = node } }
			local state = DialogueTree.start(tree)
			local nextState, effects, reason = DialogueTree.choose(state, 0, context())
			expect(reason).to.equal(nil)
			expect(nextState.ended).to.equal(true)
			expect(#effects).to.equal(0)
		end)

		it("signale une cible absente sans planter", function()
			local tree = smallTree()
			tree.nodes.start.choices[2] = { text = "Vers le vide.", next = "absent" }
			local state = DialogueTree.start(tree)
			local _, _, reason = DialogueTree.choose(state, 2, context())
			expect(reason).to.equal("node_missing")
		end)

		it("renvoie les effets comme données, sans les exécuter", function()
			local _, effects = walk(smallTree(), context({ level = 10 }), { 1, 1 })
			expect(#effects).to.equal(1)
			expect(effects[1].kind).to.equal("giveXp")
			expect(effects[1].amount).to.equal(10)
		end)
	end)

	describe("DialogueTree.view", function()
		it("décrit le locuteur, le texte et les réponses proposées", function()
			local state = DialogueTree.start(smallTree())
			local view = DialogueTree.view(state, context({ level = 1 }))
			expect(view.speaker).to.equal("Test")
			expect(view.text).to.equal("Bonjour.")
			expect(#view.options).to.equal(1)
		end)

		it("ne propose rien une fois la conversation terminée", function()
			local state = walk(smallTree(), context(), { 2 })
			local view = DialogueTree.view(state, context())
			expect(#view.options).to.equal(0)
		end)
	end)

	describe("DialogueTree.validate", function()
		it("accepte un arbre correct", function()
			expect(#DialogueTree.validate(smallTree())).to.equal(0)
		end)

		it("signale un nœud de départ absent", function()
			local problems = DialogueTree.validate(smallTree({ start = "inconnu" }))
			expect(#problems).to.equal(1)
		end)

		it("signale une cible absente", function()
			local tree = smallTree()
			tree.nodes.start.choices[2] = { text = "Vers le vide.", next = "absent" }
			expect(#DialogueTree.validate(tree)).to.never.equal(0)
		end)

		it("signale un nœud inaccessible", function()
			local tree = smallTree()
			tree.nodes.orphelin = {
				id = "orphelin",
				speaker = "Test",
				text = "Seul.",
				choices = { { text = "Ok." } },
			}
			expect(#DialogueTree.validate(tree)).to.never.equal(0)
		end)

		it("signale un texte de plus de 160 caractères", function()
			local tree = smallTree()
			tree.nodes.start.text = string.rep("a", DialogueTree.MAX_TEXT + 1)
			expect(#DialogueTree.validate(tree)).to.never.equal(0)
		end)

		it("signale plus de cinq réponses dans un nœud", function()
			local tree = smallTree()
			local choices = {}
			for index = 1, DialogueTree.MAX_CHOICES + 1 do
				table.insert(choices, { text = "Réponse " .. index })
			end
			tree.nodes.start.choices = choices
			expect(#DialogueTree.validate(tree)).to.never.equal(0)
		end)

		it("signale un cycle sans sortie", function()
			local tree = {
				npcId = "boucle",
				start = "a",
				nodes = {
					a = {
						id = "a",
						speaker = "T",
						text = "A.",
						choices = { { text = "B.", next = "b" } },
					},
					b = {
						id = "b",
						speaker = "T",
						text = "B.",
						choices = { { text = "A.", next = "a" } },
					},
				},
			}
			local problems = DialogueTree.validate(tree)
			expect(#problems).to.never.equal(0)
		end)

		it("accepte un cycle qui garde une sortie", function()
			local tree = {
				npcId = "boucle",
				start = "a",
				nodes = {
					a = {
						id = "a",
						speaker = "T",
						text = "A.",
						choices = { { text = "B.", next = "b" }, { text = "Fin." } },
					},
					b = {
						id = "b",
						speaker = "T",
						text = "B.",
						choices = { { text = "A.", next = "a" } },
					},
				},
			}
			expect(#DialogueTree.validate(tree)).to.equal(0)
		end)

		it("signale un effet inconnu", function()
			local tree = smallTree()
			tree.nodes.suite.choices[1].effects = { { kind = "donnerRoi", amount = 1 } }
			expect(#DialogueTree.validate(tree)).to.never.equal(0)
		end)

		it("signale une condition illisible", function()
			local tree = smallTree()
			tree.nodes.start.choices[1].requires = { "rien du tout" }
			expect(#DialogueTree.validate(tree)).to.never.equal(0)
		end)

		it("signale un identifiant interne incohérent", function()
			local tree = smallTree()
			tree.nodes.suite.id = "autre"
			expect(#DialogueTree.validate(tree)).to.never.equal(0)
		end)

		it("signale un objet offert en quantité nulle", function()
			local tree = smallTree()
			tree.nodes.suite.choices[1].effects =
				{ { kind = "giveItem", item = "pain_cuit", count = 0 } }
			expect(#DialogueTree.validate(tree)).to.never.equal(0)
		end)
	end)

	describe("arbres livrés (DialogueTrees)", function()
		local ids = {}
		for npcId in DialogueTrees.trees do
			table.insert(ids, npcId)
		end
		table.sort(ids)

		it("livre entre 8 et 12 PNJ clés", function()
			expect(#ids).to.be.greaterThan(7)
			expect(#ids).to.be.lessThan(13)
		end)

		it("valide chaque arbre livré sans aucun défaut", function()
			local failures = {}
			for _, npcId in ids do
				local problems = DialogueTree.validate(DialogueTrees.trees[npcId])
				if #problems > 0 then
					table.insert(failures, npcId .. " : " .. table.concat(problems, " ; "))
				end
			end
			expect(table.concat(failures, "\n")).to.equal("")
		end)

		it("relie chaque arbre à un PNJ réel dont le nom est celui du locuteur", function()
			local failures = {}
			for _, npcId in ids do
				local tree = DialogueTrees.trees[npcId]
				local npc = NpcData.byId[npcId]
				if npc == nil then
					table.insert(failures, npcId .. " : PNJ inconnu")
				elseif tree.npcId ~= npcId then
					table.insert(failures, npcId .. " : npcId incohérent")
				else
					for key, node in tree.nodes do
						if node.speaker ~= npc.name then
							table.insert(failures, npcId .. "/" .. key .. " : mauvais locuteur")
						end
					end
				end
			end
			expect(table.concat(failures, "\n")).to.equal("")
		end)

		it("n'utilise que des identifiants de quêtes, villes, objets et PNJ réels", function()
			local questIds, cityIds, itemIds, npcIds = {}, {}, {}, {}
			for _, quest in MainQuestData.quests do
				questIds[quest.id] = true
			end
			for _, city in ReputationData.cities do
				cityIds[city] = true
			end
			for _, material in MaterialData.materials do
				itemIds[material.id] = true
			end
			for _, consumable in ConsumableData.consumables do
				itemIds[consumable.id] = true
			end
			for npcId in NpcData.byId do
				npcIds[npcId] = true
			end

			local failures = {}
			local function checkRequire(text, where)
				local condition = DialogueTree.parse(text)
				if condition == nil then
					return
				end
				if condition.kind == "quest" and not questIds[condition.key] then
					table.insert(failures, where .. " : quête inconnue " .. condition.key)
				elseif condition.kind == "reputation" and not cityIds[condition.key] then
					table.insert(failures, where .. " : ville inconnue " .. condition.key)
				elseif condition.kind == "hasItem" and not itemIds[condition.key] then
					table.insert(failures, where .. " : objet inconnu " .. condition.key)
				end
			end
			local function checkEffect(effect, where)
				if effect.kind == "startQuest" and not questIds[effect.quest] then
					table.insert(failures, where .. " : quête inconnue " .. effect.quest)
				elseif effect.kind == "reputation" and not cityIds[effect.city] then
					table.insert(failures, where .. " : ville inconnue " .. effect.city)
				elseif effect.kind == "giveItem" and not itemIds[effect.item] then
					table.insert(failures, where .. " : objet inconnu " .. effect.item)
				elseif effect.kind == "openShop" and not npcIds[effect.npc] then
					table.insert(failures, where .. " : boutique inconnue " .. effect.npc)
				end
			end

			for _, npcId in ids do
				for key, node in DialogueTrees.trees[npcId].nodes do
					for _, effect in node.onEnter or {} do
						checkEffect(effect, npcId .. "/" .. key)
					end
					for index, choice in node.choices do
						for _, text in choice.requires or {} do
							checkRequire(text, npcId .. "/" .. key .. "#" .. index)
						end
						for _, effect in choice.effects or {} do
							checkEffect(effect, npcId .. "/" .. key .. "#" .. index)
						end
					end
				end
			end
			expect(table.concat(failures, "\n")).to.equal("")
		end)

		it("donne à chaque arbre entre 6 et 14 nœuds", function()
			local failures = {}
			for _, npcId in ids do
				local count = 0
				for _ in DialogueTrees.trees[npcId].nodes do
					count += 1
				end
				if count < 6 or count > 14 then
					table.insert(failures, npcId .. " : " .. count .. " nœuds")
				end
			end
			expect(table.concat(failures, "\n")).to.equal("")
		end)

		it(
			"offre au moins deux embranchements aux conséquences distinctes dans chaque arbre",
			function()
				local failures = {}
				for _, npcId in ids do
					local kinds = {}
					local branches = 0
					for _, node in DialogueTrees.trees[npcId].nodes do
						for _, choice in node.choices do
							if choice.effects ~= nil and #choice.effects > 0 then
								branches += 1
							end
							for _, effect in choice.effects or {} do
								kinds[effect.kind] = true
							end
						end
					end
					local distinct = 0
					for _ in kinds do
						distinct += 1
					end
					if branches < 2 or distinct < 2 then
						table.insert(
							failures,
							npcId
								.. " : "
								.. branches
								.. " embranchements, "
								.. distinct
								.. " effets"
						)
					end
				end
				expect(table.concat(failures, "\n")).to.equal("")
			end
		)

		it("propose toujours une sortie, même sans aucune condition remplie", function()
			local failures = {}
			for _, npcId in ids do
				for key, node in DialogueTrees.trees[npcId].nodes do
					if not hasExit(DialogueTree.available(node, {})) then
						table.insert(failures, npcId .. "/" .. key)
					end
				end
			end
			expect(table.concat(failures, "\n")).to.equal("")
		end)

		it("mène la quête de la guilde jusqu'à son lancement", function()
			local tree = DialogueTrees.trees.anse_aux_mouettes_maitre_guilde
			local _, effects, reason = walk(tree, context({ quests = {} }), { 1, 1, 1 })
			expect(reason).to.equal(nil)
			local started = false
			for _, effect in effects do
				if effect.kind == "startQuest" and effect.quest == "prologue_port" then
					started = true
				end
			end
			expect(started).to.equal(true)
		end)

		it("ouvre la boutique du marchand par une réponse de l'étal", function()
			local tree = DialogueTrees.trees.anse_aux_mouettes_marchand
			local _, effects = walk(tree, context(), { 1, 1 })
			expect(effects[1].kind).to.equal("openShop")
			expect(effects[1].npc).to.equal("anse_aux_mouettes_marchand")
		end)

		it("réserve les offres du Maître des Halles aux clients honorés", function()
			local tree = DialogueTrees.trees.aureval_marchand
			local start = DialogueTree.start(tree)
			local low = DialogueTree.view(start, context({ reputation = { aureval = 300 } }))
			local high = DialogueTree.view(start, context({ reputation = { aureval = 800 } }))
			expect(#high.options).to.be.greaterThan(#low.options)
		end)

		it("n'offre la remise du fer au sergent qu'avec six morceaux en poche", function()
			local node = DialogueTrees.trees.brechemoulin_donneur.nodes.mission
			local ctx = context({ quests = { prologue_fer = "active" } })

			local short = DialogueTree.available(
				node,
				context({ quests = ctx.quests, items = { fer_brut = 2 } })
			)
			local full = DialogueTree.available(
				node,
				context({ quests = ctx.quests, items = { fer_brut = 6 } })
			)
			local function offersDelivery(options)
				for _, option in options do
					if option.text == "J'ai les six morceaux." then
						return true
					end
				end
				return false
			end
			expect(offersDelivery(short)).to.equal(false)
			expect(offersDelivery(full)).to.equal(true)
		end)
	end)
end
