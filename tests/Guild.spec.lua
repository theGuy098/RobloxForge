--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Guild = Loader.load("logic", "Guild")
local SocialConfig = Loader.load("data", "SocialConfig")

local NOW = 1000000
local DAY = 86400

-- Valeur d'une opération réussie ; une opération refusée fait échouer le test avec sa raison.
local function unwrap(ok, value)
	if not ok then
		error("opération refusée : " .. tostring(value), 0)
	end
	return value
end

-- Guilde de référence : chef 1, officier 2, membre 3, recrue 4.
local function squad()
	local g = unwrap(Guild.create("Lames", 1, NOW))
	g = unwrap(Guild.invite(g, 1, 2, NOW))
	g = unwrap(Guild.acceptInvite(g, 2, NOW))
	g = unwrap(Guild.promote(g, 1, 2, NOW)) -- recrue -> membre
	g = unwrap(Guild.promote(g, 1, 2, NOW)) -- membre -> officier
	g = unwrap(Guild.invite(g, 1, 3, NOW))
	g = unwrap(Guild.acceptInvite(g, 3, NOW))
	g = unwrap(Guild.promote(g, 1, 3, NOW)) -- recrue -> membre
	g = unwrap(Guild.invite(g, 1, 4, NOW))
	g = unwrap(Guild.acceptInvite(g, 4, NOW))
	return g
end

return function()
	describe("noms de guilde", function()
		it("accepte un nom simple", function()
			expect((Guild.validateName("Lames"))).to.equal(true)
		end)

		it("accepte les accents, les chiffres et les tirets", function()
			expect((Guild.validateName("Éclair-Noir 7"))).to.equal(true)
		end)

		it("accepte les longueurs limites de 3 et 20 caractères", function()
			expect((Guild.validateName("abc"))).to.equal(true)
			expect((Guild.validateName("abcdefghijklmnopqrst"))).to.equal(true)
		end)

		it("refuse un nom de moins de 3 caractères", function()
			expect((Guild.validateName("ab"))).to.equal(false)
		end)

		it("refuse un nom de plus de 20 caractères", function()
			expect((Guild.validateName("abcdefghijklmnopqrstu"))).to.equal(false)
		end)

		it("refuse les espaces doubles, en début et en fin", function()
			expect((Guild.validateName("Les  Lames"))).to.equal(false)
			expect((Guild.validateName(" Lames"))).to.equal(false)
			expect((Guild.validateName("Lames "))).to.equal(false)
		end)

		it("refuse les caractères spéciaux", function()
			expect((Guild.validateName("Lames_!"))).to.equal(false)
			expect((Guild.validateName("Lames@"))).to.equal(false)
		end)

		it("refuse un type de nom non textuel", function()
			local ok = Guild.validateName(42)
			expect(ok).to.equal(false)
		end)

		it("refuse un mot interdit", function()
			local ok, reason = Guild.validateName("Club Admin")
			expect(ok).to.equal(false)
			expect(reason).to.equal("nom interdit")
		end)

		it("refuse un mot interdit écrit en leetspeak", function()
			expect((Guild.validateName("Les 4dm1ns"))).to.equal(false)
		end)

		it("refuse un mot interdit avec des lettres répétées", function()
			expect((Guild.validateName("Moddoo"))).to.equal(false)
		end)

		it("accepte un nom qui contient un terme interdit dans un mot plus long", function()
			expect(Guild.validateName("Badminton Club")).to.equal(true)
			expect(Guild.validateName("Passadmiration")).to.equal(true)
		end)

		it("refuse « Admin » seul, quelle que soit la casse", function()
			local ok, reason = Guild.validateName("Admin")
			expect(ok).to.equal(false)
			expect(reason).to.equal("nom interdit")
			expect((Guild.validateName("ADMIN"))).to.equal(false)
		end)

		it("refuse un terme interdit comme mot d'un nom composé", function()
			expect((Guild.validateName("ADMIN guild"))).to.equal(false)
			expect((Guild.validateName("admin-team"))).to.equal(false)
			expect((Guild.validateName("Le Modérateur"))).to.equal(false)
		end)

		it("refuse le pluriel d'un terme interdit", function()
			expect((Guild.validateName("Les Admins"))).to.equal(false)
		end)

		it(
			"sépare les mots aux tirets : « Club-Modo » est refusé, « Modo-Club » aussi",
			function()
				expect((Guild.validateName("Club-Modo"))).to.equal(false)
				expect((Guild.validateName("Modo-Club"))).to.equal(false)
			end
		)

		it("compare sans tenir compte de la casse ni des accents", function()
			expect(Guild.comparisonKey("Éclair")).to.equal(Guild.comparisonKey("eclair"))
		end)

		it("rend la même clé pour une lettre répétée et une lettre seule", function()
			expect(Guild.comparisonKey("aaddmmiinn")).to.equal("admin")
		end)
	end)

	describe("création", function()
		it("crée une guilde dont le fondateur est chef", function()
			local g = unwrap(Guild.create("Lames", 7, NOW))
			expect(Guild.rankOf(g, 7)).to.equal("chef")
			expect(Guild.leaderId(g)).to.equal(7)
		end)

		it("journalise la création", function()
			local g = unwrap(Guild.create("Lames", 7, NOW))
			expect(g.journal[1].kind).to.equal("creation")
			expect(g.journal[1].actorId).to.equal(7)
		end)

		it("refuse un fondateur invalide", function()
			expect((Guild.create("Lames", 0, NOW))).to.equal(false)
		end)

		it("refuse un nom invalide", function()
			local ok, reason = Guild.create("Admin", 7, NOW)
			expect(ok).to.equal(false)
			expect(reason).to.equal("nom interdit")
		end)
	end)

	describe("niveau et taille", function()
		it("démarre au niveau 1 avec 50 places", function()
			local g = unwrap(Guild.create("Lames", 7, NOW))
			expect(Guild.level(g)).to.equal(1)
			expect(Guild.maxMembers(g)).to.equal(50)
		end)

		it("passe au niveau 2 à 1000 XP", function()
			local g = unwrap(Guild.create("Lames", 7, NOW))
			g = unwrap(Guild.addXp(g, 999, NOW))
			expect(Guild.level(g)).to.equal(1)
			g = unwrap(Guild.addXp(g, 1, NOW))
			expect(Guild.level(g)).to.equal(2)
		end)

		it("ajoute 5 places par niveau", function()
			local g = unwrap(Guild.create("Lames", 7, NOW))
			g = unwrap(Guild.addXp(g, 1000, NOW))
			expect(Guild.maxMembers(g)).to.equal(55)
		end)

		it("plafonne le nombre de places", function()
			local saved = SocialConfig.guild.maxMembersCap
			SocialConfig.guild.maxMembersCap = 52
			local g = unwrap(Guild.create("Lames", 7, NOW))
			g = unwrap(Guild.addXp(g, 1000, NOW))
			local cap = Guild.maxMembers(g)
			SocialConfig.guild.maxMembersCap = saved
			expect(cap).to.equal(52)
		end)

		it("journalise le passage de niveau", function()
			local g = unwrap(Guild.create("Lames", 7, NOW))
			g = unwrap(Guild.addXp(g, 1500, NOW))
			expect(g.journal[#g.journal].kind).to.equal("niveau")
		end)

		it("refuse un gain d'XP nul ou fractionnaire", function()
			local g = unwrap(Guild.create("Lames", 7, NOW))
			expect((Guild.addXp(g, 0, NOW))).to.equal(false)
			expect((Guild.addXp(g, 2.5, NOW))).to.equal(false)
		end)
	end)

	describe("invitations", function()
		it("permet au chef et à l'officier d'inviter", function()
			local g = squad()
			expect((Guild.invite(g, 1, 9, NOW))).to.equal(true)
			expect((Guild.invite(g, 2, 9, NOW))).to.equal(true)
		end)

		it("refuse l'invitation par un membre sans permission", function()
			local g = squad()
			expect((Guild.invite(g, 3, 9, NOW))).to.equal(false)
		end)

		it("refuse d'inviter un joueur déjà membre", function()
			local g = squad()
			expect((Guild.invite(g, 1, 3, NOW))).to.equal(false)
		end)

		it("refuse d'inviter un joueur déjà dans une autre guilde", function()
			local g = squad()
			expect((Guild.invite(g, 1, 9, NOW, true))).to.equal(false)
		end)

		it("refuse une seconde invitation en attente", function()
			local g = squad()
			local withInvite = unwrap(Guild.invite(g, 1, 9, NOW))
			expect((Guild.invite(withInvite, 1, 9, NOW + 5))).to.equal(false)
		end)

		it("refuse quand la guilde est complète, invitations comprises", function()
			local saved = SocialConfig.guild.baseMaxMembers
			SocialConfig.guild.baseMaxMembers = 2
			local g = unwrap(Guild.create("Lames", 1, NOW))
			g = unwrap(Guild.invite(g, 1, 2, NOW))
			local refused = Guild.invite(g, 1, 3, NOW)
			SocialConfig.guild.baseMaxMembers = saved
			expect(refused).to.equal(false)
		end)

		it("fait entrer le joueur comme recrue", function()
			local g = unwrap(Guild.create("Lames", 1, NOW))
			g = unwrap(Guild.invite(g, 1, 2, NOW))
			g = unwrap(Guild.acceptInvite(g, 2, NOW + 10))
			expect(Guild.rankOf(g, 2)).to.equal("recrue")
			expect(g.journal[#g.journal].kind).to.equal("adhesion")
		end)

		it("refuse l'acceptation après 60 s", function()
			local g = unwrap(Guild.create("Lames", 1, NOW))
			g = unwrap(Guild.invite(g, 1, 2, NOW))
			expect((Guild.acceptInvite(g, 2, NOW + 60))).to.equal(false)
		end)

		it("retire l'invitation après refus", function()
			local g = unwrap(Guild.create("Lames", 1, NOW))
			g = unwrap(Guild.invite(g, 1, 2, NOW))
			g = unwrap(Guild.declineInvite(g, 2, NOW + 1))
			expect(g.invites[2]).to.equal(nil)
		end)
	end)

	describe("exclusion", function()
		it("permet à l'officier d'exclure un membre", function()
			local g = squad()
			g = unwrap(Guild.kick(g, 2, 4, NOW))
			expect(Guild.rankOf(g, 4)).to.equal(nil)
		end)

		it("refuse d'exclure un rang égal", function()
			local g = squad()
			-- Deux officiers : aucun ne peut exclure l'autre.
			g = unwrap(Guild.promote(g, 1, 3, NOW))
			expect(Guild.rankOf(g, 3)).to.equal("officier")
			expect((Guild.kick(g, 2, 3, NOW))).to.equal(false)
		end)

		it("refuse d'exclure le chef", function()
			local g = squad()
			expect((Guild.kick(g, 2, 1, NOW))).to.equal(false)
		end)

		it("refuse l'exclusion par un membre sans permission", function()
			local g = squad()
			expect((Guild.kick(g, 3, 4, NOW))).to.equal(false)
		end)

		it("refuse de s'exclure soi-même", function()
			local g = squad()
			expect((Guild.kick(g, 2, 2, NOW))).to.equal(false)
		end)
	end)

	describe("promotion", function()
		it("fait monter une recrue en membre", function()
			local g = squad()
			expect(Guild.rankOf(g, 4)).to.equal("recrue")
			g = unwrap(Guild.promote(g, 1, 4, NOW))
			expect(Guild.rankOf(g, 4)).to.equal("membre")
		end)

		it("refuse la promotion par un officier", function()
			local g = squad()
			expect((Guild.promote(g, 2, 4, NOW))).to.equal(false)
		end)

		it("refuse de promouvoir à un rang égal ou supérieur au sien", function()
			local g = squad()
			-- L'officier promu chef d'un autre passage : le chef ne peut pas être promu sans transfert.
			expect((Guild.promote(g, 1, 2, NOW))).to.equal(false)
		end)

		it("refuse de promouvoir au-delà du rang maximal", function()
			local g = squad()
			local ok, reason = Guild.promote(g, 1, 1, NOW)
			expect(ok).to.equal(false)
			expect(reason).to.equal("rang maximal atteint")
		end)
	end)

	describe("départ et transmission", function()
		it("refuse au chef de quitter sans transmettre la guilde", function()
			local g = squad()
			expect((Guild.leave(g, 1, NOW))).to.equal(false)
		end)

		it("laisse un membre quitter la guilde", function()
			local g = squad()
			g = unwrap(Guild.leave(g, 4, NOW))
			expect(Guild.rankOf(g, 4)).to.equal(nil)
			expect(Guild.isDisbanded(g)).to.equal(false)
		end)

		it("dissout la guilde quand le chef seul la quitte", function()
			local g = unwrap(Guild.create("Lames", 1, NOW))
			g = unwrap(Guild.leave(g, 1, NOW))
			expect(Guild.isDisbanded(g)).to.equal(true)
		end)

		it("transmet la direction et fait du chef un officier", function()
			local g = squad()
			g = unwrap(Guild.transferLeadership(g, 1, 3, NOW))
			expect(Guild.leaderId(g)).to.equal(3)
			expect(Guild.rankOf(g, 1)).to.equal("officier")
		end)

		it("refuse le transfert par un non-chef", function()
			local g = squad()
			expect((Guild.transferLeadership(g, 2, 3, NOW))).to.equal(false)
		end)
	end)

	describe("message du jour", function()
		it("enregistre le message sans espaces superflus", function()
			local g = squad()
			g = unwrap(Guild.setMotd(g, 2, "  Raid ce soir  ", NOW))
			expect(g.motd).to.equal("Raid ce soir")
		end)

		it("refuse la modification par un membre sans permission", function()
			local g = squad()
			expect((Guild.setMotd(g, 3, "Bonjour", NOW))).to.equal(false)
		end)

		it("accepte exactement 140 caractères et refuse le 141e", function()
			local g = squad()
			expect((Guild.setMotd(g, 1, string.rep("a", 140), NOW))).to.equal(true)
			expect((Guild.setMotd(g, 1, string.rep("a", 141), NOW))).to.equal(false)
		end)

		it("compte les caractères accentués pour ce qu'ils sont", function()
			local g = squad()
			expect((Guild.setMotd(g, 1, string.rep("é", 140), NOW))).to.equal(true)
		end)
	end)

	describe("coffre", function()
		it("laisse tout membre déposer écus et objets", function()
			local g = squad()
			g = unwrap(Guild.deposit(g, 4, { ecus = 500, items = { sword = 2 } }, NOW))
			expect(g.bank.ecus).to.equal(500)
			expect(g.bank["item:sword"]).to.equal(2)
		end)

		it("refuse le dépôt d'un non-membre", function()
			local g = squad()
			expect((Guild.deposit(g, 9, { ecus = 1 }, NOW))).to.equal(false)
		end)

		it("refuse un lot vide ou une quantité invalide", function()
			local g = squad()
			expect((Guild.deposit(g, 4, {}, NOW))).to.equal(false)
			expect((Guild.deposit(g, 4, { ecus = -1 }, NOW))).to.equal(false)
			expect((Guild.deposit(g, 4, { ecus = 0.5 }, NOW))).to.equal(false)
		end)

		it("interdit le retrait à une recrue", function()
			local g = squad()
			g = unwrap(Guild.deposit(g, 1, { ecus = 100 }, NOW))
			expect((Guild.withdraw(g, 4, { ecus = 10 }, NOW))).to.equal(false)
		end)

		it("autorise le membre à retirer dans la limite de son rang", function()
			local g = squad()
			g = unwrap(Guild.deposit(g, 1, { ecus = 10000 }, NOW))
			g = unwrap(Guild.withdraw(g, 3, { ecus = 2000 }, NOW))
			expect(g.bank.ecus).to.equal(8000)
		end)

		it("refuse un retrait qui dépasse le plafond journalier d'écus", function()
			local g = squad()
			g = unwrap(Guild.deposit(g, 1, { ecus = 10000 }, NOW))
			g = unwrap(Guild.withdraw(g, 3, { ecus = 2000 }, NOW))
			local ok, reason = Guild.withdraw(g, 3, { ecus = 1 }, NOW + 60)
			expect(ok).to.equal(false)
			expect(string.find(reason, "plafond", 1, true)).to.be.ok()
		end)

		it("remet le plafond à zéro le lendemain", function()
			local g = squad()
			g = unwrap(Guild.deposit(g, 1, { ecus = 10000 }, NOW))
			g = unwrap(Guild.withdraw(g, 3, { ecus = 2000 }, NOW))
			g = unwrap(Guild.withdraw(g, 3, { ecus = 2000 }, NOW + DAY))
			expect(g.bank.ecus).to.equal(6000)
		end)

		it("applique le plafond journalier d'objets", function()
			local g = squad()
			g = unwrap(Guild.deposit(g, 1, { items = { sword = 10, potion = 10 } }, NOW))
			g = unwrap(Guild.withdraw(g, 3, { items = { sword = 3 } }, NOW))
			expect((Guild.withdraw(g, 3, { items = { potion = 3 } }, NOW))).to.equal(false)
		end)

		it("refuse un retrait supérieur au stock sans rien modifier", function()
			local g = squad()
			g = unwrap(Guild.deposit(g, 1, { ecus = 100 }, NOW))
			local ok, reason = Guild.withdraw(g, 1, { ecus = 500 }, NOW)
			expect(ok).to.equal(false)
			expect(string.find(reason, "stock insuffisant", 1, true)).to.be.ok()
			expect(g.bank.ecus).to.equal(100)
		end)

		it("ne modifie jamais l'état reçu", function()
			local g = squad()
			g = unwrap(Guild.deposit(g, 1, { ecus = 100 }, NOW))
			Guild.withdraw(g, 1, { ecus = 40 }, NOW)
			expect(g.bank.ecus).to.equal(100)
		end)
	end)

	describe("journal", function()
		it("reste borné à 100 entrées", function()
			local g = squad()
			for _ = 1, 120 do
				g = unwrap(Guild.deposit(g, 1, { ecus = 1 }, NOW))
			end
			expect(#g.journal).to.equal(SocialConfig.guild.journalMaxEntries)
		end)

		it("garde les entrées les plus récentes", function()
			local g = squad()
			for _ = 1, 120 do
				g = unwrap(Guild.deposit(g, 1, { ecus = 1 }, NOW))
			end
			expect(g.journal[#g.journal].kind).to.equal("depot")
		end)
	end)

	describe("succession du chef", function()
		it("transmet la direction au membre actif le plus gradé", function()
			local g = squad()
			local later = NOW + 15 * DAY
			g = unwrap(Guild.touch(g, 2, NOW + 10 * DAY))
			g = unwrap(Guild.touch(g, 3, NOW + 10 * DAY))
			g = unwrap(Guild.succession(g, later))
			expect(Guild.leaderId(g)).to.equal(2)
			expect(Guild.rankOf(g, 1)).to.equal("officier")
		end)

		it("ne fait rien tant que le chef est dans le délai", function()
			local g = squad()
			g = unwrap(Guild.succession(g, NOW + 13 * DAY))
			expect(Guild.leaderId(g)).to.equal(1)
		end)

		it("ne transmet pas si aucun membre n'est actif", function()
			local g = squad()
			g = unwrap(Guild.succession(g, NOW + 20 * DAY))
			expect(Guild.leaderId(g)).to.equal(1)
		end)

		it("départage à grade égal par l'ancienneté", function()
			local g = unwrap(Guild.create("Lames", 1, NOW))
			g = unwrap(Guild.invite(g, 1, 3, NOW))
			g = unwrap(Guild.acceptInvite(g, 3, NOW))
			g = unwrap(Guild.invite(g, 1, 5, NOW + DAY))
			g = unwrap(Guild.acceptInvite(g, 5, NOW + DAY))
			g = unwrap(Guild.promote(g, 1, 3, NOW))
			g = unwrap(Guild.promote(g, 1, 5, NOW))
			g = unwrap(Guild.touch(g, 3, NOW + 19 * DAY))
			g = unwrap(Guild.touch(g, 5, NOW + 19 * DAY))
			g = unwrap(Guild.succession(g, NOW + 20 * DAY))
			expect(Guild.leaderId(g)).to.equal(3)
		end)

		it("journalise la succession", function()
			local g = squad()
			g = unwrap(Guild.touch(g, 2, NOW + 10 * DAY))
			g = unwrap(Guild.succession(g, NOW + 15 * DAY))
			expect(g.journal[#g.journal].kind).to.equal("succession")
		end)
	end)

	describe("invariants", function()
		it("ne modifie pas la guilde d'origine lors d'une invitation", function()
			local g = squad()
			Guild.invite(g, 1, 9, NOW)
			expect(g.invites[9]).to.equal(nil)
		end)

		it("ne modifie pas le journal d'origine lors d'une promotion", function()
			local g = squad()
			local before = #g.journal
			Guild.promote(g, 1, 4, NOW)
			expect(#g.journal).to.equal(before)
		end)

		it("garde un seul chef après une transmission", function()
			local g = squad()
			g = unwrap(Guild.transferLeadership(g, 1, 2, NOW))
			local count = 0
			for _, member in g.members do
				if member.rank == "chef" then
					count += 1
				end
			end
			expect(count).to.equal(1)
		end)
	end)
end
