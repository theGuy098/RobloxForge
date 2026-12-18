--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local DialogueTrees = Loader.load("data", "DialogueTrees")

-- Arbre à boucle : A propose d'aller en B, B propose de revenir en A ; chacun a une sortie.
local function loopTree()
	return {
		npcId = "test_boucle",
		start = "a",
		nodes = {
			a = {
				id = "a",
				speaker = "Test",
				text = "Premier nœud.",
				choices = {
					{
						text = "Aller en b",
						next = "b",
						effects = { { kind = "setFlag", flag = "vu_a" } },
					},
					{ text = "Quitter" },
				},
			},
			b = {
				id = "b",
				speaker = "Test",
				text = "Second nœud.",
				onEnter = { { kind = "giveXp", amount = 5 } },
				choices = {
					{ text = "Retour en a", next = "a" },
					{ text = "Quitter" },
				},
			},
		},
	}
end

-- Arbre à réponse finale : une seule réponse, qui conclut la conversation avec un effet.
local function finalTree()
	return {
		npcId = "test_final",
		start = "s",
		nodes = {
			s = {
				id = "s",
				speaker = "Test",
				text = "Au revoir ou merci.",
				choices = {
					{ text = "Merci", effects = { { kind = "giveXp", amount = 10 } } },
				},
			},
		},
	}
end

-- Arbre à réponse conditionnée au niveau 10 : sans le niveau, seule la sortie reste.
local function conditionTree()
	return {
		npcId = "test_condition",
		start = "s",
		nodes = {
			s = {
				id = "s",
				speaker = "Test",
				text = "Choisis.",
				choices = {
					{ text = "Réservé", next = "x", requires = { "level>=10" } },
					{ text = "Bonjour" },
				},
			},
			x = {
				id = "x",
				speaker = "Test",
				text = "Accès accordé.",
				choices = { { text = "Fin" } },
			},
		},
	}
end

-- Point de référence : le joueur et le PNJ se tiennent au même endroit.
local HERE = { x = 0, y = 0, z = 0 }
local function at(x: number, y: number?, z: number?)
	return { x = x, y = y or 0, z = z or 0 }
end

local function request(overrides)
	local base = {
		now = 1000,
		context = { level = 1 },
		player = HERE,
		npc = HERE,
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base
end

return function()
	describe("ouverture", function()
		it("renvoie le nœud de départ : locuteur, texte et réponses", function()
			local sessions = DialogueFlow.newSessions()
			local result = DialogueFlow.open(sessions, 1, loopTree(), request())
			expect(result.ok).to.equal(true)
			expect(result.view.speaker).to.equal("Test")
			expect(result.view.text).to.equal("Premier nœud.")
			expect(#result.view.options).to.equal(2)
		end)

		it("ne renvoie que les champs d'affichage des réponses", function()
			local sessions = DialogueFlow.newSessions()
			local result = DialogueFlow.open(sessions, 1, loopTree(), request())
			for _, option in result.view.options do
				expect(option.next).to.equal(nil)
				expect(option.requires).to.equal(nil)
				expect(option.effects).to.equal(nil)
			end
		end)

		it("refuse un arbre absent ou sans nœud de départ", function()
			local sessions = DialogueFlow.newSessions()
			expect(DialogueFlow.open(sessions, 1, nil, request()).reason).to.equal("unknown_npc")
			local broken = loopTree()
			broken.start = "absent"
			expect(DialogueFlow.open(sessions, 1, broken, request()).reason).to.equal("unknown_npc")
		end)

		it("refuse un joueur hors de portée et ne crée aucune session", function()
			local sessions = DialogueFlow.newSessions()
			local result = DialogueFlow.open(sessions, 1, loopTree(), request({ player = at(100) }))
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("too_far")
			expect(sessions[1]).to.equal(nil)
		end)

		it("accepte la distance limite exacte et refuse juste au-delà", function()
			local limit = DialogueFlow.MAX_DISTANCE
			local sessions = DialogueFlow.newSessions()
			local atLimit =
				DialogueFlow.open(sessions, 1, loopTree(), request({ player = at(limit) }))
			expect(atLimit.ok).to.equal(true)
			local beyond =
				DialogueFlow.open(sessions, 2, loopTree(), request({ player = at(limit + 0.5) }))
			expect(beyond.reason).to.equal("too_far")
		end)

		it("refuse une horloge invalide", function()
			local sessions = DialogueFlow.newSessions()
			local result = DialogueFlow.open(sessions, 1, loopTree(), request({ now = 0 / 0 }))
			expect(result.reason).to.equal("bad_clock")
		end)

		it("remplace la conversation précédente du même joueur", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request())
			DialogueFlow.open(sessions, 1, finalTree(), request())
			expect(DialogueFlow.npcOf(sessions, 1)).to.equal("test_final")
		end)

		it("ouvre sans erreur chacun des arbres livrés pour un joueur présent", function()
			for npcId, tree in DialogueTrees.trees do
				local sessions = DialogueFlow.newSessions()
				local result =
					DialogueFlow.open(sessions, 1, tree, request({ context = { level = 50 } }))
				expect(result.ok).to.equal(true)
				expect(DialogueFlow.npcOf(sessions, 1)).to.equal(npcId)
			end
		end)
	end)

	describe("choix", function()
		it(
			"refuse un index non entier, négatif ou hors bornes, sans toucher à la session",
			function()
				local sessions = DialogueFlow.newSessions()
				DialogueFlow.open(sessions, 1, loopTree(), request())
				local before = sessions[1].lastSeen
				for _, index in { 1.5, -1, DialogueTree.MAX_CHOICES + 1, 0 / 0, "1" } do
					local result = DialogueFlow.choose(sessions, 1, index, request({ now = 1010 }))
					expect(result.ok).to.equal(false)
				end
				expect(sessions[1].lastSeen).to.equal(before)
				expect(sessions[1].state.nodeId).to.equal("a")
			end
		)

		it(
			"refuse une réponse non proposée sans modifier l'état ni le délai d'inactivité",
			function()
				local sessions = DialogueFlow.newSessions()
				DialogueFlow.open(
					sessions,
					1,
					conditionTree(),
					request({ context = { level = 1 } })
				)
				-- Le niveau 1 ne remplit pas « level>=10 » : la réponse 1 existe mais n'est pas accessible.
				local result = DialogueFlow.choose(
					sessions,
					1,
					1,
					request({ now = 1010, context = { level = 1 } })
				)
				expect(result.ok).to.equal(false)
				expect(result.reason).to.equal("choice_unavailable")
				expect(result.ended).to.equal(false)
				expect(sessions[1].state.nodeId).to.equal("s")
				expect(sessions[1].lastSeen).to.equal(1000)
			end
		)

		it("refuse un choix sans session ouverte", function()
			local sessions = DialogueFlow.newSessions()
			expect(DialogueFlow.choose(sessions, 9, 1, request()).reason).to.equal("no_session")
		end)

		it("conclut la conversation sur une réponse finale et renvoie ses effets", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, finalTree(), request())
			local result = DialogueFlow.choose(sessions, 1, 1, request({ now = 1005 }))
			expect(result.ok).to.equal(true)
			expect(result.ended).to.equal(true)
			expect(result.view).to.equal(nil)
			expect(result.effects[1].kind).to.equal("giveXp")
			expect(result.effects[1].amount).to.equal(10)
			expect(sessions[1]).to.equal(nil)
		end)

		it("refuse toute action après la fin de la conversation", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, finalTree(), request())
			DialogueFlow.choose(sessions, 1, 1, request({ now = 1005 }))
			expect(DialogueFlow.choose(sessions, 1, 1, request({ now = 1006 })).reason).to.equal(
				"no_session"
			)
		end)

		it("ne renvoie pas les effets d'une réponse refusée", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request())
			local result = DialogueFlow.choose(sessions, 1, 0, request({ now = 1001 }))
			expect(result.ok).to.equal(false)
			expect(#result.effects).to.equal(0)
		end)

		it("accepte la sortie de secours quand elle est proposée", function()
			local sessions = DialogueFlow.newSessions()
			local locked = conditionTree()
			locked.nodes.s.choices =
				{ { text = "Réservé", next = "x", requires = { "level>=10" } } }
			DialogueFlow.open(sessions, 1, locked, request({ context = { level = 1 } }))
			local result = DialogueFlow.choose(
				sessions,
				1,
				0,
				request({ now = 1001, context = { level = 1 } })
			)
			expect(result.ok).to.equal(true)
			expect(result.ended).to.equal(true)
		end)

		it(
			"suit une boucle sans fin forcée : le nœud revient et ses effets d'entrée repartent",
			function()
				local sessions = DialogueFlow.newSessions()
				DialogueFlow.open(sessions, 1, loopTree(), request())
				local now = 1000
				local xp = 0
				for _ = 1, 6 do
					now += 1
					local toB = DialogueFlow.choose(sessions, 1, 1, request({ now = now }))
					expect(toB.ok).to.equal(true)
					expect(toB.ended).to.equal(false)
					for _, effect in toB.effects do
						if effect.kind == "giveXp" then
							xp += effect.amount
						end
					end
					now += 1
					local backToA = DialogueFlow.choose(sessions, 1, 1, request({ now = now }))
					expect(backToA.view.text).to.equal("Premier nœud.")
				end
				-- Six allers-retours : l'effet d'entrée de B (5 XP) est remis à chaque passage.
				expect(xp).to.equal(30)
				expect(sessions[1]).to.never.equal(nil)
			end
		)
	end)

	describe("état expiré et portée", function()
		it("expire une conversation inactive depuis plus de IDLE_SECONDS", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request({ now = 1000 }))
			local late = 1000 + DialogueFlow.IDLE_SECONDS + 1
			local result = DialogueFlow.choose(sessions, 1, 1, request({ now = late }))
			expect(result.ok).to.equal(false)
			expect(result.reason).to.equal("expired")
			expect(sessions[1]).to.equal(nil)
		end)

		it("garde une conversation encore fraîche à la limite exacte d'inactivité", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request({ now = 1000 }))
			local edge = 1000 + DialogueFlow.IDLE_SECONDS
			local result = DialogueFlow.choose(sessions, 1, 1, request({ now = edge }))
			expect(result.ok).to.equal(true)
		end)

		it("renouvelle le délai d'inactivité à chaque choix accepté", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request({ now = 1000 }))
			local step = DialogueFlow.IDLE_SECONDS
			DialogueFlow.choose(sessions, 1, 1, request({ now = 1000 + step }))
			local result = DialogueFlow.choose(sessions, 1, 1, request({ now = 1000 + 2 * step }))
			expect(result.ok).to.equal(true)
		end)

		it("retire la conversation si le joueur s'éloigne avant de choisir", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request())
			local result =
				DialogueFlow.choose(sessions, 1, 1, request({ now = 1002, player = at(80) }))
			expect(result.reason).to.equal("too_far")
			expect(sessions[1]).to.equal(nil)
		end)

		it("sweep retire les sessions expirées et garde les récentes", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request({ now = 1000 }))
			DialogueFlow.open(sessions, 2, loopTree(), request({ now = 1200 }))
			local removed = DialogueFlow.sweep(sessions, 1000 + DialogueFlow.IDLE_SECONDS + 10)
			expect(removed).to.equal(1)
			expect(sessions[1]).to.equal(nil)
			expect(sessions[2]).to.be.ok()
		end)
	end)

	describe("conversations concurrentes et fermeture", function()
		it("garde indépendantes les conversations de deux joueurs avec le même PNJ", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request())
			DialogueFlow.open(sessions, 2, loopTree(), request())
			DialogueFlow.choose(sessions, 1, 1, request({ now = 1001 }))
			expect(sessions[1].state.nodeId).to.equal("b")
			expect(sessions[2].state.nodeId).to.equal("a")
		end)

		it("ferme la conversation d'un joueur sans toucher aux autres", function()
			local sessions = DialogueFlow.newSessions()
			DialogueFlow.open(sessions, 1, loopTree(), request())
			DialogueFlow.open(sessions, 2, loopTree(), request())
			DialogueFlow.close(sessions, 1)
			expect(sessions[1]).to.equal(nil)
			expect(sessions[2]).to.be.ok()
			expect(DialogueFlow.close(sessions, 42)).to.equal(nil)
		end)
	end)

	describe("distance et déterminisme", function()
		it("compte la distance en trois dimensions", function()
			expect(DialogueFlow.inRange(at(3, 4, 0), HERE, 5)).to.equal(true)
			expect(DialogueFlow.inRange(at(3, 4, 1), HERE, 5)).to.equal(false)
		end)

		it("refuse une distance maximale négative ou non finie, et un point incomplet", function()
			expect(DialogueFlow.inRange(HERE, HERE, -1)).to.equal(false)
			expect(DialogueFlow.inRange(HERE, HERE, 0 / 0)).to.equal(false)
			expect(DialogueFlow.inRange({ x = 0, y = 0 } :: any, HERE, 5)).to.equal(false)
			expect(DialogueFlow.inRange(nil :: any, HERE, 5)).to.equal(false)
		end)

		it("produit la même vue pour les mêmes entrées", function()
			local first = DialogueFlow.open(DialogueFlow.newSessions(), 1, loopTree(), request())
			local second = DialogueFlow.open(DialogueFlow.newSessions(), 1, loopTree(), request())
			expect(first.view.text).to.equal(second.view.text)
			expect(#first.view.options).to.equal(#second.view.options)
			expect(first.view.options[1].text).to.equal(second.view.options[1].text)
		end)
	end)
end
