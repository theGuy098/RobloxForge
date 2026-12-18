--!nocheck
-- Tests d'intégration « social » : groupes, guildes (coffre commun adossé à Transaction) et chat
-- (routage, cadence, anti-spam). Chaque test enchaîne les VRAIS modules purs (Party, Guild,
-- ChatChannels, RateLimiter, Transaction) sur la VRAIE configuration (SocialConfig). Rien n'est
-- simulé : le « service » (qui connaît les autres groupes et guildes) est seulement reproduit par
-- une table de test quand le module le demande explicitement. Le temps est injecté en secondes,
-- et les séquences aléatoires sont seedées (générateur Park-Miller) : tout est déterministe.

local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Party = Loader.load("logic", "Party")
local Guild = Loader.load("logic", "Guild")
local ChatChannels = Loader.load("logic", "ChatChannels")
local RateLimiter = Loader.load("logic", "RateLimiter")
local SocialConfig = Loader.load("data", "SocialConfig")

local DAY = 86400

-- Générateur pseudo-aléatoire Park-Miller : renvoie une fonction qui donne un entier dans [0, n).
local function seededRandom(seed: number)
	local state = seed
	return function(n: number): number
		state = (state * 48271) % 2147483647
		return state % n
	end
end

-- Table des joueurs d'un groupe (membres) sous forme d'ensemble, pour les invariants.
local function membersSet(party)
	local set = {}
	for _, userId in party.members do
		set[userId] = true
	end
	return set
end

return function()
	describe("Intégration social : groupes", function()
		it(
			"un groupe se forme par invitation puis acceptation, et l'invitation est consommée",
			function()
				local ok, party = Party.new(1)
				expect(ok).to.equal(true)
				ok, party = Party.invite(party, 1, 2, 0)
				expect(ok).to.equal(true)
				ok, party = Party.accept(party, 2, 10)
				expect(ok).to.equal(true)
				expect(Party.size(party)).to.equal(2)
				expect(Party.isMember(party, 2)).to.be.ok()
				local again, reason = Party.accept(party, 2, 11)
				expect(again).to.equal(false)
				expect(reason).to.equal("aucune invitation valable")
			end
		)

		it("une invitation expire après 60 s (acceptée à 59 s, refusée à 60 s)", function()
			local _, party = Party.new(1)
			local ok, sent = Party.invite(party, 1, 2, 0)
			expect(ok).to.equal(true)
			local early, earlyParty = Party.accept(sent, 2, 59)
			expect(early).to.equal(true)
			expect(Party.isMember(earlyParty, 2)).to.be.ok()
			local late, reason = Party.accept(sent, 2, 60)
			expect(late).to.equal(false)
			expect(reason).to.equal("aucune invitation valable")
		end)

		it("la taille est plafonnée à 5, invitations en attente comprises", function()
			expect(SocialConfig.party.maxSize).to.equal(5)
			local _, party = Party.new(1)
			for target = 2, 5 do
				local ok, next = Party.invite(party, 1, target, 0)
				expect(ok).to.equal(true)
				party = next
			end
			expect(Party.isFull(party)).to.be.ok()
			local refused, reason = Party.invite(party, 1, 6, 0)
			expect(refused).to.equal(false)
			expect(reason).to.equal("groupe complet")
			for target = 2, 5 do
				local ok, next = Party.accept(party, target, 1)
				expect(ok).to.equal(true)
				party = next
			end
			expect(Party.size(party)).to.equal(5)
			local full, fullReason = Party.accept(party, 6, 2)
			expect(full).to.equal(false)
			expect(fullReason).to.equal("aucune invitation valable")
		end)

		it(
			"refuse les invitations incohérentes : auto-invitation, invitant absent, déjà dans un groupe",
			function()
				local _, party = Party.new(1)
				local selfOk, selfReason = Party.invite(party, 1, 1, 0)
				expect(selfOk).to.equal(false)
				expect(selfReason).to.equal("impossible de s'inviter soi-même")
				local absentOk, absentReason = Party.invite(party, 9, 2, 0)
				expect(absentOk).to.equal(false)
				expect(absentReason).to.equal("l'invitant n'est pas dans le groupe")
				local otherOk, otherReason = Party.invite(party, 1, 2, 0, true)
				expect(otherOk).to.equal(false)
				expect(otherReason).to.equal("déjà dans un autre groupe")
				local ok, sent = Party.invite(party, 1, 2, 0)
				expect(ok).to.equal(true)
				local dupOk, dupReason = Party.invite(sent, 1, 2, 1)
				expect(dupOk).to.equal(false)
				expect(dupReason).to.equal("invitation déjà en attente")
			end
		)

		it(
			"le départ du chef confie la direction au plus ancien membre, la dernière sortie dissout",
			function()
				local _, party = Party.new(1)
				for target = 2, 3 do
					local _, sent = Party.invite(party, 1, target, 0)
					local _, joined = Party.accept(sent, target, 1)
					party = joined
				end
				local _, pending = Party.invite(party, 1, 9, 2)
				party = pending
				local _, afterLeader = Party.leave(party, 1, 3)
				expect(afterLeader.leaderId).to.equal(2)
				expect(Party.isMember(afterLeader, 1)).to.equal(false)
				local _, afterThird = Party.leave(afterLeader, 3, 4)
				expect(afterThird.leaderId).to.equal(2)
				expect(Party.size(afterThird)).to.equal(1)
				local _, empty = Party.leave(afterThird, 2, 5)
				expect(Party.isDissolved(empty)).to.be.ok()
				expect(next(empty.invites)).to.equal(nil)
			end
		)

		it("seul le chef exclut, et il ne peut pas s'exclure lui-même", function()
			local _, party = Party.new(1)
			for target = 2, 3 do
				local _, sent = Party.invite(party, 1, target, 0)
				local _, joined = Party.accept(sent, target, 1)
				party = joined
			end
			local notLeader, reasonA = Party.kick(party, 2, 3, 2)
			expect(notLeader).to.equal(false)
			expect(reasonA).to.equal("seul le chef peut exclure")
			local selfKick, reasonB = Party.kick(party, 1, 1, 2)
			expect(selfKick).to.equal(false)
			expect(reasonB).to.equal("le chef ne peut pas s'exclure lui-même")
			local _, notMember = Party.kick(party, 1, 7, 2)
			expect(notMember).to.be.a("string")
			local ok, kicked = Party.kick(party, 1, 3, 2)
			expect(ok).to.equal(true)
			expect(Party.isMember(kicked, 3)).to.equal(false)
			expect(Party.size(kicked)).to.equal(2)
		end)

		it("la promotion change le chef sans toucher à l'ordre d'arrivée des membres", function()
			local _, party = Party.new(1)
			for target = 2, 3 do
				local _, sent = Party.invite(party, 1, target, 0)
				local _, joined = Party.accept(sent, target, 1)
				party = joined
			end
			local refused = Party.promote(party, 2, 3, 2)
			expect(refused).to.equal(false)
			local ok, promoted = Party.promote(party, 1, 3, 2)
			expect(ok).to.equal(true)
			expect(promoted.leaderId).to.equal(3)
			expect(promoted.members[1]).to.equal(1)
			expect(promoted.members[2]).to.equal(2)
			expect(promoted.members[3]).to.equal(3)
			local _, mode = Party.setLootMode(promoted, 3, "roundRobin")
			expect(mode.lootMode).to.equal("roundRobin")
			local notLeader = Party.setLootMode(mode, 1, "free")
			expect(notLeader).to.equal(false)
		end)

		it(
			"200 actions de groupe seedées sur 12 joueurs : un joueur, un groupe, invariants tenus",
			function()
				local random = seededRandom(4242)
				local parties: { any } = {}
				local partyOf: { [number]: number } = {}
				local now = 0
				local successes = 0
				local refusals = 0
				for _ = 1, 200 do
					now += random(30)
					local actor = random(12) + 1
					local target = random(12) + 1
					local action = random(6)
					local ok, result
					if action == 0 or action == 1 then
						-- Création d'un groupe par un joueur hors groupe, puis invitation.
						if partyOf[actor] == nil then
							local created, fresh = Party.new(actor)
							if created then
								table.insert(parties, fresh)
								partyOf[actor] = #parties
							end
						end
						local index = partyOf[actor]
						if index ~= nil then
							ok, result = Party.invite(
								parties[index],
								actor,
								target,
								now,
								partyOf[target] ~= nil
							)
							if ok then
								parties[index] = result
							end
						end
					elseif action == 2 then
						-- Acceptation par la cible d'une invitation éventuelle, dans chaque groupe.
						for index, party in parties do
							if party.invites[target] ~= nil and partyOf[target] == nil then
								ok, result = Party.accept(party, target, now)
								if ok then
									parties[index] = result
									partyOf[target] = index
								end
								break
							end
						end
					elseif action == 3 then
						local index = partyOf[actor]
						if index ~= nil then
							ok, result = Party.leave(parties[index], actor, now)
							if ok then
								parties[index] = result
								partyOf[actor] = nil
							end
						end
					elseif action == 4 then
						local index = partyOf[actor]
						if index ~= nil then
							ok, result = Party.kick(parties[index], actor, target, now)
							if ok then
								parties[index] = result
								partyOf[target] = nil
							end
						end
					elseif action == 5 then
						local index = partyOf[actor]
						if index ~= nil then
							ok, result = Party.promote(parties[index], actor, target, now)
							if ok then
								parties[index] = result
							end
						end
					end
					if ok then
						successes += 1
					else
						refusals += 1
					end
					-- Invariants après chaque action.
					for index, party in parties do
						local members = membersSet(party)
						expect(#party.members <= SocialConfig.party.maxSize).to.be.ok()
						for userId in members do
							expect(partyOf[userId]).to.equal(index)
						end
						if not Party.isDissolved(party) then
							expect(members[party.leaderId] == true).to.be.ok()
						end
						for invitee in party.invites do
							expect(members[invitee] == nil).to.be.ok()
						end
					end
				end
				expect(successes > 0).to.be.ok()
				expect(refusals > 0).to.be.ok()
			end
		)
	end)

	describe("Intégration social : guildes et coffre", function()
		it(
			"le nom de guilde est validé : longueur, caractères, espaces, accents ignorés",
			function()
				expect(Guild.validateName("Les Loups")).to.equal(true)
				expect(Guild.validateName("Élan Vert")).to.equal(true)
				local short, shortReason = Guild.validateName("ab")
				expect(short).to.equal(false)
				expect(shortReason).to.equal("longueur du nom hors limites")
				local tooLong = Guild.validateName(string.rep("a", 21))
				expect(tooLong).to.equal(false)
				local doubled, doubledReason = Guild.validateName("Loups  Noirs")
				expect(doubled).to.equal(false)
				expect(doubledReason).to.equal("caractères ou espaces non autorisés")
				local symbol = Guild.validateName("Loups!")
				expect(symbol).to.equal(false)
				local banned, bannedReason = Guild.validateName("Admin Corps")
				expect(banned).to.equal(false)
				expect(bannedReason).to.equal("nom interdit")
				local leet = Guild.validateName("Adm1n Club")
				expect(leet).to.equal(false)
			end
		)

		it(
			"accepte « Badminton Club » : le filtre de mots interdits compare des mots entiers",
			function()
				-- « admin » est contenu dans « Badminton » mais n'en est pas un mot : le nom reste valide.
				local ok, reason = Guild.validateName("Badminton Club")
				expect(ok).to.equal(true)
				expect(reason).to.equal(nil)
			end
		)

		it("invitation puis adhésion en recrue ; seul un rang avec canInvite invite", function()
			local ok, guild = Guild.create("Les Loups", 1, 0)
			expect(ok).to.equal(true)
			expect(Guild.leaderId(guild)).to.equal(1)
			ok, guild = Guild.invite(guild, 1, 2, 0)
			expect(ok).to.equal(true)
			ok, guild = Guild.acceptInvite(guild, 2, 10)
			expect(ok).to.equal(true)
			expect(Guild.rankOf(guild, 2)).to.equal("recrue")
			local refused, reason = Guild.invite(guild, 2, 3, 11)
			expect(refused).to.equal(false)
			expect(reason).to.equal("permission d'inviter refusée")
			local again, againReason = Guild.acceptInvite(guild, 2, 12)
			expect(again).to.equal(false)
			expect(againReason).to.equal("aucune invitation valable")
		end)

		it(
			"coffre : dépôt libre, retrait interdit aux recrues, plafonds journaliers par rang",
			function()
				local _, guild = Guild.create("Les Loups", 1, 0)
				local _, invited = Guild.invite(guild, 1, 2, 0)
				guild = select(2, Guild.acceptInvite(invited, 2, 1))
				local _, invitedThree = Guild.invite(guild, 1, 3, 0)
				guild = select(2, Guild.acceptInvite(invitedThree, 3, 2))
				-- Le chef dépose des écus et des objets, la recrue dépose aussi.
				local ok
				ok, guild = Guild.deposit(guild, 1, { ecus = 5000, items = { cuir = 8 } }, 3)
				expect(ok).to.equal(true)
				expect(guild.bank.ecus).to.equal(5000)
				expect(guild.bank["item:cuir"]).to.equal(8)
				ok, guild = Guild.deposit(guild, 3, { ecus = 100 }, 4)
				expect(ok).to.equal(true)
				expect(guild.bank.ecus).to.equal(5100)
				-- La recrue ne peut pas retirer.
				local recruitOk, recruitReason = Guild.withdraw(guild, 3, { ecus = 1 }, 5)
				expect(recruitOk).to.equal(false)
				expect(recruitReason).to.equal("permission de retrait refusée")
				-- Le chef promeut 2 jusqu'à « membre » (plafond 2000 écus, 5 objets par jour).
				ok, guild = Guild.promote(guild, 1, 2, 6)
				expect(ok).to.equal(true)
				expect(Guild.rankOf(guild, 2)).to.equal("membre")
				ok, guild = Guild.withdraw(guild, 2, { ecus = 1500 }, 7)
				expect(ok).to.equal(true)
				local capOk, capReason = Guild.withdraw(guild, 2, { ecus = 600 }, 8)
				expect(capOk).to.equal(false)
				expect(capReason).to.equal("plafond journalier d'écus dépassé")
				local itemOk, itemReason = Guild.withdraw(guild, 2, { items = { cuir = 6 } }, 9)
				expect(itemOk).to.equal(false)
				expect(itemReason).to.equal("plafond journalier d'objets dépassé")
				ok, guild = Guild.withdraw(guild, 2, { items = { cuir = 5 } }, 10)
				expect(ok).to.equal(true)
				expect(guild.bank["item:cuir"]).to.equal(3)
				-- Retrait supérieur au coffre : refusé par Transaction, rien ne bouge.
				local before = guild.bank.ecus
				local chefOk, chefReason = Guild.withdraw(guild, 1, { ecus = 99999 }, 11)
				expect(chefOk).to.equal(false)
				expect(chefReason).to.be.a("string")
				expect(guild.bank.ecus).to.equal(before)
				-- Le lendemain, le plafond repart de zéro.
				ok, guild = Guild.withdraw(guild, 2, { ecus = 600 }, DAY + 10)
				expect(ok).to.equal(true)
				expect(guild.bank.ecus).to.equal(before - 600)
			end
		)

		it(
			"hiérarchie : promotion bornée au rang du promoteur, exclusion vers le bas, transmission",
			function()
				local _, guild = Guild.create("Les Loups", 1, 0)
				local _, inv = Guild.invite(guild, 1, 2, 0)
				guild = select(2, Guild.acceptInvite(inv, 2, 1))
				local _, inv3 = Guild.invite(guild, 1, 3, 0)
				guild = select(2, Guild.acceptInvite(inv3, 3, 2))
				local ok
				ok, guild = Guild.promote(guild, 1, 2, 3)
				ok, guild = Guild.promote(guild, 1, 2, 4)
				expect(Guild.rankOf(guild, 2)).to.equal("officier")
				-- Un officier ne peut pas promouvoir (canPromote absent) ni exclure le chef.
				local promoteOk = Guild.promote(guild, 2, 3, 5)
				expect(promoteOk).to.equal(false)
				local kickChief, kickReason = Guild.kick(guild, 2, 1, 5)
				expect(kickChief).to.equal(false)
				expect(kickReason).to.equal("rang égal ou supérieur, exclusion refusée")
				-- Le chef ne peut pas promouvoir un officier au rang de chef (rang supérieur au sien : égal).
				local chiefPromote, chiefReason = Guild.promote(guild, 1, 2, 6)
				expect(chiefPromote).to.equal(false)
				expect(chiefReason).to.equal("rang supérieur au vôtre, promotion refusée")
				-- L'officier exclut la recrue.
				ok, guild = Guild.kick(guild, 2, 3, 7)
				expect(ok).to.equal(true)
				expect(guild.members[3]).to.equal(nil)
				-- Transmission : le chef devient officier, l'officier devient chef, l'ancien chef peut partir.
				ok, guild = Guild.transferLeadership(guild, 1, 2, 8)
				expect(ok).to.equal(true)
				expect(Guild.leaderId(guild)).to.equal(2)
				expect(Guild.rankOf(guild, 1)).to.equal("officier")
				ok, guild = Guild.leave(guild, 1, 9)
				expect(ok).to.equal(true)
				expect(guild.members[1]).to.equal(nil)
				local lastOk, emptied = Guild.leave(guild, 2, 10)
				expect(lastOk).to.equal(true)
				expect(Guild.isDisbanded(emptied)).to.be.ok()
			end
		)

		it(
			"succession : un chef inactif 14 jours cède la direction au membre actif le plus gradé",
			function()
				local _, guild = Guild.create("Les Loups", 1, 0)
				local _, inv = Guild.invite(guild, 1, 2, 0)
				guild = select(2, Guild.acceptInvite(inv, 2, 1))
				guild = select(2, Guild.promote(guild, 1, 2, 2))
				guild = select(2, Guild.promote(guild, 1, 2, 3))
				local _, inv3 = Guild.invite(guild, 1, 3, 4)
				guild = select(2, Guild.acceptInvite(inv3, 3, 5))
				-- Le membre 2 (officier) s'est connecté au jour 10 ; le chef n'a plus donné signe depuis le jour 0.
				guild = select(2, Guild.touch(guild, 2, 10 * DAY))
				local ok, heir = Guild.succession(guild, 15 * DAY)
				expect(ok).to.equal(true)
				expect(Guild.leaderId(heir)).to.equal(2)
				expect(Guild.rankOf(heir, 1)).to.equal("officier")
				-- Pas d'héritier actif : la guilde reste inchangée.
				local _, stale = Guild.succession(guild, 40 * DAY)
				expect(Guild.leaderId(stale)).to.equal(1)
				-- Un chef actif garde la direction.
				local _, active = Guild.touch(guild, 1, 14 * DAY)
				local _, kept = Guild.succession(active, 15 * DAY)
				expect(Guild.leaderId(kept)).to.equal(1)
			end
		)

		it("niveau de guilde, capacité et journal borné à 100 entrées", function()
			local _, guild = Guild.create("Les Loups", 1, 0)
			expect(Guild.level(guild)).to.equal(1)
			expect(Guild.maxMembers(guild)).to.equal(50)
			local _, leveled = Guild.addXp(guild, 1000, 1)
			expect(Guild.level(leveled)).to.equal(2)
			expect(Guild.maxMembers(leveled)).to.equal(55)
			local _, bigger = Guild.addXp(leveled, 2000, 2)
			expect(Guild.level(bigger)).to.equal(3)
			expect(Guild.maxMembers(bigger)).to.equal(60)
			local levelUps = 0
			for _, entry in bigger.journal do
				if entry.kind == "niveau" and entry.actorId == 0 then
					levelUps += 1
				end
			end
			expect(levelUps).to.equal(2)
			local motdTooLong = Guild.setMotd(bigger, 1, string.rep("a", 141), 3)
			expect(motdTooLong).to.equal(false)
			local _, trimmed = Guild.setMotd(bigger, 1, "   Bonjour  ", 3)
			expect(trimmed.motd).to.equal("Bonjour")
			local churn = bigger
			for step = 1, 150 do
				_, churn = Guild.setMotd(churn, 1, "message " .. step, 10 + step)
			end
			expect(#churn.journal <= SocialConfig.guild.journalMaxEntries).to.be.ok()
			expect(#churn.journal).to.equal(SocialConfig.guild.journalMaxEntries)
		end)

		it("entrées du coffre invalides refusées avant toute opération", function()
			local ops, reason = Guild.toOps("add", { ecus = -5 })
			expect(ops).to.equal(nil)
			expect(reason).to.equal("quantité d'écus invalide")
			ops, reason = Guild.toOps("add", { items = { [""] = 1 } })
			expect(ops).to.equal(nil)
			expect(reason).to.equal("identifiant d'objet invalide")
			ops, reason = Guild.toOps("add", { items = { cuir = 1.5 } })
			expect(ops).to.equal(nil)
			expect(reason).to.equal("quantité d'objet invalide")
			ops, reason = Guild.toOps("remove", {})
			expect(ops).to.equal(nil)
			expect(reason).to.equal("lot vide")
			local valid = Guild.toOps("remove", { ecus = 10, items = { cuir = 2 } })
			expect(#valid).to.equal(2)
			expect(valid[1].key).to.equal("ecus")
			expect(valid[2].key).to.equal("item:cuir")
		end)

		it(
			"200 actions de guilde seedées : un seul chef, coffre cohérent, capacité respectée",
			function()
				local random = seededRandom(9001)
				local _, guild = Guild.create("Les Loups", 1, 0)
				local now = 0
				local expectedEcus = 0
				local applied = 0
				for _ = 1, 200 do
					now += random(7200)
					local actor = random(8) + 1
					local target = random(8) + 1
					local action = random(9)
					local ok, result
					if action == 0 then
						ok, result = Guild.invite(guild, actor, target, now)
					elseif action == 1 then
						ok, result = Guild.acceptInvite(guild, target, now)
					elseif action == 2 then
						ok, result = Guild.leave(guild, actor, now)
					elseif action == 3 then
						ok, result = Guild.kick(guild, actor, target, now)
					elseif action == 4 then
						ok, result = Guild.promote(guild, actor, target, now)
					elseif action == 5 then
						ok, result = Guild.transferLeadership(guild, actor, target, now)
					elseif action == 6 then
						local amount = random(300)
						ok, result = Guild.deposit(guild, actor, { ecus = amount }, now)
						if ok then
							expectedEcus += amount
						end
					elseif action == 7 then
						local amount = random(400)
						ok, result = Guild.withdraw(guild, actor, { ecus = amount }, now)
						if ok then
							expectedEcus -= amount
						end
					else
						ok, result = Guild.touch(guild, actor, now)
					end
					if ok then
						guild = result
						applied += 1
					end
					-- Invariants : un seul chef, capacité, coffre cohérent, pas d'invitation pour un membre.
					if not Guild.isDisbanded(guild) then
						local chiefs = 0
						local members = 0
						for userId, member in guild.members do
							members += 1
							if member.rank == "chef" then
								chiefs += 1
							end
							expect(guild.invites[userId] == nil).to.be.ok()
						end
						expect(chiefs).to.equal(1)
						expect(members <= Guild.maxMembers(guild)).to.be.ok()
					end
					expect(guild.bank.ecus or 0).to.equal(expectedEcus)
					expect((guild.bank.ecus or 0) >= 0).to.be.ok()
				end
				expect(applied > 0).to.be.ok()
			end
		)
	end)

	describe("Intégration social : chat", function()
		it("normalisation des espaces et reconnaissance des commandes de canal", function()
			expect(ChatChannels.normalize("  Bonjour\t  le   monde \n ")).to.equal(
				"Bonjour le monde"
			)
			local channel, body = ChatChannels.parse("/g salut")
			expect(channel).to.equal("guild")
			-- parse ne nettoie pas le reste : l'espace de tête part à la normalisation, dans route.
			expect(body).to.equal(" salut")
			local upper, upperBody = ChatChannels.parse("/P  test")
			expect(upper).to.equal("group")
			expect(upperBody).to.equal("  test")
			local none, raw = ChatChannels.parse("/z hi")
			expect(none).to.equal(nil)
			expect(raw).to.equal("/z hi")
			local bare, bareBody = ChatChannels.parse("/t")
			expect(bare).to.equal("trade")
			expect(bareBody).to.equal("")
		end)

		it("canal local : portée de 120 studs, expéditeur exclu", function()
			local state = ChatChannels.newState(0)
			local recipients = {
				{ userId = 1, distance = 0 },
				{ userId = 2, distance = 10 },
				{ userId = 3, distance = 120 },
				{ userId = 4, distance = 121 },
				{ userId = 5 },
			}
			local delivered, reason = ChatChannels.route(
				{ senderId = 1, text = "bonjour", sentAt = 0 },
				state,
				recipients
			)
			expect(reason).to.equal(nil)
			expect(#delivered).to.equal(2)
			expect(delivered[1]).to.equal(2)
			expect(delivered[2]).to.equal(3)
		end)

		it("canaux groupe et guilde : diffusion ciblée, refus sans groupe ni guilde", function()
			local state = ChatChannels.newState(0)
			local recipients = {
				{ userId = 2, groupId = "g1" },
				{ userId = 3, groupId = "g2" },
				{ userId = 4 },
			}
			local noGroup, noGroupReason =
				ChatChannels.route({ senderId = 1, text = "/p hi", sentAt = 0 }, state, recipients)
			expect(#noGroup).to.equal(0)
			expect(noGroupReason).to.equal("pas de groupe")
			local grouped, groupReason = ChatChannels.route(
				{ senderId = 1, text = "/p hi", sentAt = 0, groupId = "g1" },
				state,
				recipients
			)
			expect(groupReason).to.equal(nil)
			expect(#grouped).to.equal(1)
			expect(grouped[1]).to.equal(2)
			local noGuild, noGuildReason =
				ChatChannels.route({ senderId = 1, text = "/g hi", sentAt = 0 }, state, recipients)
			expect(#noGuild).to.equal(0)
			expect(noGuildReason).to.equal("pas de guilde")
		end)

		it("canal commerce : tout le serveur, joueurs bloqués exclus", function()
			local state = ChatChannels.newState(0)
			local recipients = {
				{ userId = 2, blockList = { [1] = true } },
				{ userId = 3, blockList = { [7] = true } },
				{ userId = 4 },
			}
			local delivered, reason = ChatChannels.route(
				{ senderId = 1, text = "/t vente", sentAt = 0 },
				state,
				recipients
			)
			expect(reason).to.equal(nil)
			expect(#delivered).to.equal(2)
			expect(delivered[1]).to.equal(3)
			expect(delivered[2]).to.equal(4)
			expect(ChatChannels.isBlocked(nil, 1)).to.equal(false)
			expect(ChatChannels.isBlocked({ [1] = true }, 1)).to.be.ok()
		end)

		it(
			"cadence : rafale de 4, puis un message toutes les 1,5 s ; un refus ne consomme pas de jeton",
			function()
				local recipients = { { userId = 2, distance = 1 } }
				local state = ChatChannels.newState(0)
				for index = 1, 4 do
					local delivered, reason, nextState = ChatChannels.route(
						{ senderId = 1, text = "m" .. index, sentAt = 0 },
						state,
						recipients
					)
					expect(reason).to.equal(nil)
					expect(#delivered).to.equal(1)
					state = nextState
				end
				local refused, reason, refusedState =
					ChatChannels.route({ senderId = 1, text = "m5", sentAt = 0 }, state, recipients)
				expect(#refused).to.equal(0)
				expect(reason).to.equal("envoi trop rapide")
				expect(refusedState.tokens).to.equal(0)
				local stillRefused, stillReason = ChatChannels.route(
					{ senderId = 1, text = "m6", sentAt = 1.4 },
					refusedState,
					recipients
				)
				expect(#stillRefused).to.equal(0)
				expect(stillReason).to.equal("envoi trop rapide")
				local allowed, allowedReason = ChatChannels.route(
					{ senderId = 1, text = "m6", sentAt = 1.5 },
					refusedState,
					recipients
				)
				expect(allowedReason).to.equal(nil)
				expect(#allowed).to.equal(1)
			end
		)

		it(
			"anti-spam : trois messages identiques d'affilée mutent 30 s, sans tenir compte de la casse",
			function()
				local recipients = { { userId = 2, distance = 1 } }
				local state = ChatChannels.newState(0)
				local _, _, first =
					ChatChannels.route({ senderId = 1, text = "gg", sentAt = 0 }, state, recipients)
				local _, _, second = ChatChannels.route(
					{ senderId = 1, text = "GG", sentAt = 10 },
					first,
					recipients
				)
				local delivered, reason, muted = ChatChannels.route(
					{ senderId = 1, text = "gg", sentAt = 20 },
					second,
					recipients
				)
				expect(#delivered).to.equal(0)
				expect(reason).to.equal("messages répétés : muet pendant 30 s")
				expect(muted.mutedUntil).to.equal(50)
				local during, duringReason = ChatChannels.route(
					{ senderId = 1, text = "autre", sentAt = 35 },
					muted,
					recipients
				)
				expect(#during).to.equal(0)
				expect(duringReason).to.equal("muet temporairement")
				local after, afterReason = ChatChannels.route(
					{ senderId = 1, text = "autre", sentAt = 50 },
					muted,
					recipients
				)
				expect(afterReason).to.equal(nil)
				expect(#after).to.equal(1)
			end
		)

		it(
			"longueurs : vide refusé, 200 caractères acceptés, 201 refusés (caractères UTF-8, pas octets)",
			function()
				local recipients = { { userId = 2, distance = 1 } }
				local state = ChatChannels.newState(0)
				local _, blank = ChatChannels.route(
					{ senderId = 1, text = "   ", sentAt = 0 },
					state,
					recipients
				)
				expect(blank).to.equal("message vide")
				local _, bare =
					ChatChannels.route({ senderId = 1, text = "/g", sentAt = 0 }, state, recipients)
				expect(bare).to.equal("message vide")
				local _, empty =
					ChatChannels.route({ senderId = 1, text = "/t", sentAt = 0 }, state, recipients)
				expect(empty).to.equal("message vide")
				local accented, accentedReason = ChatChannels.route(
					{ senderId = 1, text = string.rep("é", 200), sentAt = 0 },
					state,
					recipients
				)
				expect(accentedReason).to.equal(nil)
				expect(#accented).to.equal(1)
				local _, tooLong = ChatChannels.route(
					{ senderId = 1, text = string.rep("a", 201), sentAt = 100 },
					state,
					recipients
				)
				expect(tooLong).to.equal("message trop long")
			end
		)

		it("le canal système atteint tous les joueurs connectés (annonces serveur)", function()
			local message = { senderId = 0, text = "maintenance", sentAt = 0 }
			expect(ChatChannels.reaches("system", message, { userId = 2, distance = 1 })).to.equal(
				true
			)
		end)

		it("RateLimiter : seau par clé, recharge proportionnelle, oubli d'une clé", function()
			local limiter = RateLimiter.new(3, 1)
			for _ = 1, 3 do
				expect(limiter:allow("a", 0)).to.equal(true)
			end
			expect(limiter:allow("a", 0)).to.equal(false)
			expect(limiter:allow("b", 0)).to.equal(true)
			expect(limiter:allow("a", 0.5)).to.equal(false)
			expect(limiter:allow("a", 1.0)).to.equal(true)
			limiter:forget("a")
			for _ = 1, 3 do
				expect(limiter:allow("a", 1.0)).to.equal(true)
			end
			expect(limiter:allow("a", 1.0)).to.equal(false)
			local slow = RateLimiter.new(2, 0.5)
			expect(slow:allow("k", 0)).to.equal(true)
			expect(slow:allow("k", 0)).to.equal(true)
			expect(slow:allow("k", 0)).to.equal(false)
			expect(slow:allow("k", 2.0)).to.equal(true)
			expect(slow:allow("k", 2.0)).to.equal(false)
		end)

		it(
			"200 messages seedés sur 6 joueurs : refus sans livraison, blocages et portées respectés",
			function()
				local random = seededRandom(777)
				local ids = { 1, 2, 3, 4, 5, 6 }
				local states: { [number]: any } = {}
				local groupOf: { [number]: string? } = {}
				local guildOf: { [number]: string? } = {}
				local blocks: { [number]: { [number]: boolean } } = {}
				local distanceOf: { [number]: number } = {}
				for _, userId in ids do
					states[userId] = ChatChannels.newState(0)
					groupOf[userId] = if random(2) == 0 then "A" else "B"
					guildOf[userId] = if random(3) == 0 then nil else "G1"
					blocks[userId] = {}
					distanceOf[userId] = random(200)
				end
				-- Chaque joueur bloque au plus un autre joueur.
				for _, userId in ids do
					local target = random(6) + 1
					if target ~= userId then
						blocks[userId][target] = true
					end
				end
				local texts = {
					"salut",
					"bonjour",
					"/g coucou",
					"/p team",
					"/t vente",
					"   ",
					"gg",
					"gg",
					"/l zone",
				}
				local now = 0
				local delivered = 0
				local refused = 0
				for _ = 1, 200 do
					now += random(3)
					local sender = ids[random(6) + 1]
					local text = texts[random(#texts) + 1]
					local recipients = {}
					for _, userId in ids do
						table.insert(recipients, {
							userId = userId,
							distance = distanceOf[userId],
							groupId = groupOf[userId],
							guildId = guildOf[userId],
							blockList = blocks[userId],
						})
					end
					local message = {
						senderId = sender,
						text = text,
						sentAt = now,
						groupId = groupOf[sender],
						guildId = guildOf[sender],
					}
					local receivers, reason, nextState =
						ChatChannels.route(message, states[sender], recipients)
					states[sender] = nextState
					expect(nextState.tokens >= 0).to.be.ok()
					expect(nextState.tokens <= SocialConfig.chat.burst).to.be.ok()
					if reason ~= nil then
						refused += 1
						expect(#receivers).to.equal(0)
					else
						delivered += 1
					end
					for _, receiver in receivers do
						expect(receiver ~= sender).to.be.ok()
						expect(blocks[receiver][sender] == true).to.equal(false)
					end
				end
				expect(delivered > 0).to.be.ok()
				expect(refused > 0).to.be.ok()
			end
		)
	end)
end
