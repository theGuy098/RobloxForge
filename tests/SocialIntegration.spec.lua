--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SocialFlow = Loader.load("logic", "SocialFlow")
local SocialConfig = Loader.load("data", "SocialConfig")

-- Faux environnement serveur : une horloge pilotée par le test et une liste de joueurs connectés.
-- Chaque opération du faux serveur applique la règle de SocialFlow et garde le nouvel état,
-- comme le fait PartyService, sans aucun appel Roblox.
local function fakeServer()
	local server = {
		clock = 0,
		flow = SocialFlow.new(),
		online = {} :: { [number]: boolean },
	}

	function server.connect(...: number)
		for _, userId in { ... } do
			server.online[userId] = true
		end
	end

	function server.advance(seconds: number)
		server.clock += seconds
	end

	-- Applique une opération : si elle réussit, l'état du serveur avance ; sinon il ne bouge pas.
	function server.apply(ok: boolean, result: any): (boolean, string?)
		if ok then
			server.flow = result
			return true, nil
		end
		return false, result
	end

	function server.invite(from: number, target: number): (boolean, string?)
		return server.apply(SocialFlow.invite(server.flow, from, target, server.clock))
	end

	function server.respond(userId: number, accept: boolean): (boolean, string?)
		return server.apply(SocialFlow.respond(server.flow, userId, accept, server.clock))
	end

	function server.leave(userId: number): (boolean, string?)
		return server.apply(SocialFlow.leave(server.flow, userId, server.clock))
	end

	function server.kick(kickerId: number, targetId: number): (boolean, string?)
		return server.apply(SocialFlow.kick(server.flow, kickerId, targetId, server.clock))
	end

	function server.members(userId: number): string
		local party = SocialFlow.partyOf(server.flow, userId)
		if party == nil then
			return ""
		end
		return table.concat(party.members, ",")
	end

	return server
end

return function()
	describe("orchestration sociale (faux serveur)", function()
		it("crée un groupe dont l'invitant devient chef, la cible restant en attente", function()
			local server = fakeServer()
			server.connect(1, 2)
			expect(server.invite(1, 2)).to.equal(true)
			local party = SocialFlow.partyOf(server.flow, 1)
			expect(party.leaderId).to.equal(1)
			expect(party.invites[2].fromId).to.equal(1)
			-- Tant qu'elle n'a pas répondu, la cible n'a encore aucun groupe.
			expect(SocialFlow.partyIdOf(server.flow, 2)).to.equal(nil)
		end)

		it("fait entrer la cible dans le groupe quand elle accepte", function()
			local server = fakeServer()
			server.connect(1, 2)
			server.invite(1, 2)
			expect(server.respond(2, true)).to.equal(true)
			expect(server.members(2)).to.equal("1,2")
			expect(SocialFlow.partyIdOf(server.flow, 2)).to.equal(
				SocialFlow.partyIdOf(server.flow, 1)
			)
		end)

		it("refuse une acceptation après l'expiration de l'invitation", function()
			local server = fakeServer()
			server.connect(1, 2)
			server.invite(1, 2)
			server.advance(SocialConfig.invite.ttlSeconds)
			local ok = server.respond(2, true)
			expect(ok).to.equal(false)
			expect(server.members(2)).to.equal("")
		end)

		it("refuse de s'inviter soi-même et ne change alors rien", function()
			local server = fakeServer()
			server.connect(1)
			local before = server.flow
			expect(server.invite(1, 1)).to.equal(false)
			expect(server.flow).to.equal(before)
		end)

		it("refuse d'inviter une cible déjà dans un autre groupe", function()
			local server = fakeServer()
			server.connect(1, 2, 3)
			server.invite(1, 2)
			server.respond(2, true)
			-- Le joueur 2 est dans le groupe du joueur 1 : le joueur 3 ne peut pas l'inviter.
			expect(server.invite(3, 2)).to.equal(false)
			expect(server.members(2)).to.equal("1,2")
			expect(SocialFlow.partyIdOf(server.flow, 3)).to.equal(nil)
		end)

		it(
			"limite le groupe à SocialConfig.party.maxSize, invitations en attente comprises",
			function()
				local server = fakeServer()
				local maxSize = SocialConfig.party.maxSize
				server.connect(1, 2, 3, 4, 5, 6, 7)
				for target = 2, maxSize do
					server.invite(1, target)
					server.respond(target, true)
				end
				-- Le groupe est plein : une invitation de plus est refusée.
				local ok, reason = server.invite(1, maxSize + 1)
				expect(ok).to.equal(false)
				expect(reason).to.be.ok()
				expect(#SocialFlow.partyOf(server.flow, 1).members).to.equal(maxSize)
			end
		)

		it("limite le nombre d'invitations envoyées par fenêtre glissante", function()
			local server = fakeServer()
			server.connect(1, 2, 3, 4, 5, 6, 7, 8)
			-- Cinq invitations passent (refusées ensuite par le joueur, pour libérer les places du groupe).
			-- Une sixième dans la même fenêtre est refusée.
			for target = 2, 6 do
				expect(server.invite(1, target)).to.equal(true)
				server.respond(target, false)
			end
			expect(server.invite(1, 7)).to.equal(false)
			-- Après la fenêtre, les invitations précédentes ne comptent plus.
			server.advance(31)
			expect(server.invite(1, 7)).to.equal(true)
		end)

		it("exclut un membre seulement pour le chef", function()
			local server = fakeServer()
			server.connect(1, 2, 3)
			server.invite(1, 2)
			server.respond(2, true)
			server.invite(1, 3)
			server.respond(3, true)
			expect(server.kick(2, 3)).to.equal(false)
			expect(server.kick(1, 3)).to.equal(true)
			expect(SocialFlow.partyIdOf(server.flow, 3)).to.equal(nil)
			expect(server.members(1)).to.equal("1,2")
		end)

		it("transmet la direction au membre le plus ancien quand le chef part", function()
			local server = fakeServer()
			server.connect(1, 2, 3)
			server.invite(1, 2)
			server.respond(2, true)
			server.invite(1, 3)
			server.respond(3, true)
			expect(server.leave(1)).to.equal(true)
			local party = SocialFlow.partyOf(server.flow, 2)
			expect(party.leaderId).to.equal(2)
			expect(server.members(3)).to.equal("2,3")
		end)

		it("dissout le groupe quand son dernier membre part", function()
			local server = fakeServer()
			server.connect(1, 2)
			server.invite(1, 2)
			server.respond(2, true)
			server.leave(2)
			server.leave(1)
			expect(next(server.flow.parties)).to.equal(nil)
			expect(next(server.flow.partyOf)).to.equal(nil)
		end)

		it("accepte une seule invitation et retire les autres invitations du joueur", function()
			local server = fakeServer()
			server.connect(1, 2, 3, 4)
			server.invite(1, 4)
			server.advance(1)
			server.invite(3, 4)
			-- Le joueur 4 a deux invitations ouvertes. Il accepte la plus récente (groupe du joueur 3) :
			-- l'autre invitation, celle du joueur 1, disparaît.
			expect(server.respond(4, true)).to.equal(true)
			expect(server.members(4)).to.equal("3,4")
			local otherParty = SocialFlow.partyOf(server.flow, 1)
			expect(otherParty.invites[4]).to.equal(nil)
		end)

		it("ne modifie jamais l'état reçu quand une opération échoue", function()
			local server = fakeServer()
			server.connect(1, 2)
			server.invite(1, 2)
			local snapshot = server.flow
			expect(server.leave(2)).to.equal(false)
			expect(server.kick(2, 1)).to.equal(false)
			expect(server.flow).to.equal(snapshot)
		end)

		it("rejette les instants non finis sans toucher à l'état", function()
			local flow = SocialFlow.new()
			local ok = SocialFlow.invite(flow, 1, 2, 0 / 0)
			expect(ok).to.equal(false)
			local ok2 = SocialFlow.respond(flow, 2, true, math.huge)
			expect(ok2).to.equal(false)
			expect(next(flow.parties)).to.equal(nil)
		end)

		it(
			"produit le même résultat pour la même suite d'opérations (déterminisme)",
			function()
				local function run(): string
					local server = fakeServer()
					server.connect(1, 2, 3)
					server.invite(1, 2)
					server.advance(10)
					server.respond(2, true)
					server.invite(1, 3)
					server.advance(10)
					server.respond(3, true)
					return server.members(1)
						.. "|"
						.. tostring(SocialFlow.partyOf(server.flow, 1).leaderId)
				end
				expect(run()).to.equal(run())
				expect(run()).to.equal("1,2,3|1")
			end
		)
	end)
end
