--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AdminCommands = Loader.load("logic", "AdminCommands")

local ADMIN_ID = 1001
local MODERATOR_ID = 2002
local PLAYER_ID = 3003
local POLICY = { userIds = { ADMIN_ID }, studioOnlyDebug = true, moderatorIds = { MODERATOR_ID } }

-- Analyse une ligne et renvoie seulement l'erreur (ou nil si la commande est valide).
local function errorOf(text: string): string?
	local _, err = AdminCommands.parse(text)
	return err
end

return function()
	describe("analyse des commandes", function()
		it("lit /tp avec trois coordonnées", function()
			local command = AdminCommands.parse("/tp 12 -4.5 300")
			expect(command.name).to.equal("tp")
			expect(command.args.x).to.equal(12)
			expect(command.args.y).to.equal(-4.5)
			expect(command.args.z).to.equal(300)
		end)

		it("refuse /tp hors des bornes du monde", function()
			expect(errorOf("/tp 5001 0 0")).to.equal("out_of_range")
		end)

		it("refuse /tp avec un argument manquant ou en trop", function()
			expect(errorOf("/tp 1 2")).to.equal("missing_argument")
			expect(errorOf("/tp 1 2 3 4")).to.equal("too_many_arguments")
		end)

		it("lit /give avec un objet et une quantité", function()
			local command = AdminCommands.parse("/give epee_de_fer 5")
			expect(command.name).to.equal("give")
			expect(command.args.item).to.equal("epee_de_fer")
			expect(command.args.count).to.equal(5)
		end)

		it("borne la quantité de /give entre 1 et 999", function()
			expect(errorOf("/give epee 0")).to.equal("out_of_range")
			expect(errorOf("/give epee 1000")).to.equal("out_of_range")
			expect(errorOf("/give epee -3")).to.equal("out_of_range")
			expect(errorOf("/give epee 3.5")).to.equal("invalid_number")
		end)

		it("lit /kick avec une raison libre", function()
			local command = AdminCommands.parse("/kick Pierre spam dans le chat")
			expect(command.args.player).to.equal("Pierre")
			expect(command.args.reason).to.equal("spam dans le chat")
		end)

		it("accepte /kick sans raison", function()
			local command = AdminCommands.parse("/kick Pierre")
			expect(command.args.reason).to.equal(nil)
		end)

		it("lit /ban avec une durée en minutes, heures ou jours", function()
			local minutes = AdminCommands.parse("/ban Pierre 30m triche")
			expect(minutes.args.seconds).to.equal(1800)
			expect(minutes.args.permanent).to.equal(false)
			expect(minutes.args.reason).to.equal("triche")
			expect(AdminCommands.parse("/ban Pierre 2h").args.seconds).to.equal(7200)
			expect(AdminCommands.parse("/ban Pierre 7d").args.seconds).to.equal(604800)
		end)

		it("accepte un ban permanent avec « perm »", function()
			local command = AdminCommands.parse("/ban Pierre perm")
			expect(command.args.permanent).to.equal(true)
			expect(command.args.seconds).to.equal(nil)
		end)

		it("refuse un ban de plus d'un an et une durée sous la minute", function()
			expect(errorOf("/ban Pierre 366d")).to.equal("duration_out_of_range")
			expect(errorOf("/ban Pierre 0m")).to.equal("duration_out_of_range")
		end)

		it("refuse un mute permanent", function()
			expect(errorOf("/mute Pierre perm")).to.equal("permanent_not_allowed")
		end)

		it("refuse une durée mal formée", function()
			expect(errorOf("/ban Pierre 1.5h")).to.equal("invalid_duration")
			expect(errorOf("/ban Pierre 2")).to.equal("invalid_duration")
			expect(errorOf("/ban Pierre 2w")).to.equal("invalid_duration")
			expect(errorOf("/ban Pierre 9999999999m")).to.equal("invalid_duration")
		end)

		it("lit /mute avec une durée et une raison", function()
			local command = AdminCommands.parse("/mute Pierre 1h insultes")
			expect(command.name).to.equal("mute")
			expect(command.args.seconds).to.equal(3600)
			expect(command.args.reason).to.equal("insultes")
		end)

		it("lit /announce avec un texte complet", function()
			local command = AdminCommands.parse("/announce Maintenance ce soir à 21 h")
			expect(command.args.text).to.equal("Maintenance ce soir à 21 h")
		end)

		it("refuse /announce vide ou trop long", function()
			expect(errorOf("/announce")).to.equal("missing_argument")
			expect(errorOf("/announce " .. string.rep("a", 201))).to.equal("too_long")
		end)

		it("accepte /heal seul ou avec un joueur", function()
			expect(AdminCommands.parse("/heal").args.player).to.equal(nil)
			expect(AdminCommands.parse("/heal Pierre").args.player).to.equal("Pierre")
		end)

		it("lit /setlevel et borne le niveau entre 1 et 100", function()
			local command = AdminCommands.parse("/setlevel Pierre 42")
			expect(command.args.level).to.equal(42)
			expect(errorOf("/setlevel Pierre 0")).to.equal("out_of_range")
			expect(errorOf("/setlevel Pierre 101")).to.equal("out_of_range")
		end)

		it("lit /spawn avec un identifiant de monstre", function()
			expect(AdminCommands.parse("/spawn loup_gris").args.monster).to.equal("loup_gris")
		end)

		it("accepte une commande en majuscules et des espaces superflus", function()
			local command = AdminCommands.parse("   /HEAL    Pierre  ")
			expect(command.name).to.equal("heal")
			expect(command.args.player).to.equal("Pierre")
		end)

		it("refuse un texte qui n'est pas une commande", function()
			expect(errorOf("bonjour tout le monde")).to.equal("not_a_command")
			expect(errorOf("")).to.equal("not_a_command")
		end)

		it("refuse une commande inconnue", function()
			expect(errorOf("/supprimer tout")).to.equal("unknown_command")
			expect(errorOf("/")).to.equal("unknown_command")
		end)

		it("refuse une entrée qui n'est pas du texte", function()
			expect(errorOf(42 :: any)).to.equal("invalid_input")
			expect(errorOf(nil :: any)).to.equal("invalid_input")
		end)

		it("refuse une ligne trop longue", function()
			expect(errorOf("/announce " .. string.rep("a", 400))).to.equal("too_long")
		end)
	end)

	describe("entrées malveillantes", function()
		it("ne rejoue jamais de code : un objet piégé est refusé", function()
			expect(errorOf("/give os.exit() 1")).to.equal("invalid_identifier")
			-- Découpée en mots, la charge utile a trop d'arguments : elle est refusée, rien n'est exécuté.
			expect(errorOf("/give epee; os.exit() 1")).to.equal("too_many_arguments")
		end)

		it("refuse une coordonnée avec du code ou une notation spéciale", function()
			expect(errorOf("/tp loadstring('x') 0 0")).to.equal("invalid_number")
			expect(errorOf("/tp 1e3 0 0")).to.equal("invalid_number")
			expect(errorOf("/tp 0x10 0 0")).to.equal("invalid_number")
		end)

		it("refuse un nom de joueur avec des caractères spéciaux", function()
			expect(errorOf("/kick ../etc 'raison'")).to.equal("invalid_player")
			expect(errorOf("/ban ${Pierre} 1h")).to.equal("invalid_player")
			expect(errorOf("/heal Pierre;drop")).to.equal("invalid_player")
		end)

		it("refuse un nom de joueur trop court ou trop long", function()
			expect(errorOf("/kick Bo")).to.equal("invalid_player")
			expect(errorOf("/kick " .. string.rep("a", 21))).to.equal("invalid_player")
		end)

		it(
			"refuse les caractères de contrôle, y compris les retours à la ligne cachés",
			function()
				expect(errorOf("/announce bonjour\0ici")).to.equal("invalid_text")
				expect(errorOf("/announce bonjour\1ici")).to.equal("invalid_text")
			end
		)

		it("garde une raison piégée comme simple texte, sans l'interpréter", function()
			local command = AdminCommands.parse("/kick Pierre $(rm -rf) 'x' ; drop")
			expect(command.args.reason).to.equal("$(rm -rf) 'x' ; drop")
		end)

		it("refuse une raison trop longue", function()
			expect(errorOf("/kick Pierre " .. string.rep("x", 121))).to.equal("too_long")
		end)

		it("ne laisse pas une tabulation injecter une seconde commande", function()
			-- La tabulation sépare des mots : /heal reçoit trop d'arguments, la seconde commande est refusée.
			expect(errorOf("/heal Pierre\t/ban Pierre 1h")).to.equal("too_many_arguments")
		end)
	end)

	describe("droits d'exécution", function()
		it("autorise l'administrateur pour toutes les commandes", function()
			local names =
				{ "tp", "give", "kick", "ban", "mute", "announce", "heal", "setlevel", "spawn" }
			for _, name in names do
				local ok = AdminCommands.authorize(ADMIN_ID, name, POLICY)
				expect(ok).to.equal(true)
			end
		end)

		it("autorise le modérateur pour kick et mute seulement", function()
			expect(AdminCommands.authorize(MODERATOR_ID, "kick", POLICY)).to.equal(true)
			expect(AdminCommands.authorize(MODERATOR_ID, "mute", POLICY)).to.equal(true)
			local ok, reason = AdminCommands.authorize(MODERATOR_ID, "ban", POLICY)
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_authorized")
		end)

		it("refuse un joueur ordinaire", function()
			local ok, reason = AdminCommands.authorize(PLAYER_ID, "kick", POLICY)
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_authorized")
		end)

		it("accepte une commande analysée comme nom", function()
			local command = AdminCommands.parse("/mute Pierre 1h")
			expect(AdminCommands.authorize(MODERATOR_ID, command, POLICY)).to.equal(true)
		end)

		it("ne donne aucun droit à un nom de compte", function()
			local ok, reason = AdminCommands.authorize("rip_azeri098", "kick", POLICY)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid_user")
		end)

		it("refuse un identifiant absurde", function()
			expect(AdminCommands.authorize(0, "kick", POLICY)).to.equal(false)
			expect(AdminCommands.authorize(1.5, "kick", POLICY)).to.equal(false)
			expect(AdminCommands.authorize(0 / 0, "kick", POLICY)).to.equal(false)
		end)

		it("refuse une commande inconnue même à l'administrateur", function()
			local ok, reason = AdminCommands.authorize(ADMIN_ID, "shutdown", POLICY)
			expect(ok).to.equal(false)
			expect(reason).to.equal("unknown_command")
		end)

		it("refuse tout droit sans configuration", function()
			expect(AdminCommands.authorize(ADMIN_ID, "kick", nil)).to.equal(false)
		end)

		it("ignore la liste des modérateurs si elle est absente", function()
			local policy = { userIds = { ADMIN_ID }, studioOnlyDebug = true }
			expect(AdminCommands.authorize(MODERATOR_ID, "kick", policy)).to.equal(false)
		end)
	end)

	describe("journal d'audit", function()
		it("écrit une ligne lisible avec l'acteur, la commande et le résultat", function()
			local command = AdminCommands.parse("/ban Pierre 2h triche")
			local line = AdminCommands.auditLine(ADMIN_ID, command, "ok", 1700000000)
			expect(line).to.equal(
				'[admin] t=1700000000 acteur=1001 commande=ban permanent=false player="Pierre" reason="triche" seconds=7200 resultat=ok'
			)
		end)

		it("trie les arguments pour un rendu stable", function()
			local command = AdminCommands.parse("/give epee 3")
			local first = AdminCommands.auditLine(ADMIN_ID, command, "ok", 10)
			local second = AdminCommands.auditLine(ADMIN_ID, command, "ok", 10)
			expect(first).to.equal(second)
			expect(string.find(first, 'count=3 item="epee"', 1, true) ~= nil).to.equal(true)
		end)

		it("remplace un horodatage invalide par un point d'interrogation", function()
			local line = AdminCommands.auditLine(ADMIN_ID, "heal", "ok", 0 / 0)
			expect(string.find(line, "t=?", 1, true) ~= nil).to.equal(true)
		end)

		it("ne casse pas sur des entrées inattendues", function()
			local line = AdminCommands.auditLine(nil, nil, nil :: any, 5)
			expect(string.find(line, "acteur=?", 1, true) ~= nil).to.equal(true)
			expect(string.find(line, "commande=inconnue", 1, true) ~= nil).to.equal(true)
		end)

		it("neutralise les guillemets dans une raison", function()
			local command = AdminCommands.parse('/kick Pierre "bruyant"')
			local line = AdminCommands.auditLine(MODERATOR_ID, command, "ok", 1)
			expect(string.find(line, "reason=\"'bruyant'\"", 1, true) ~= nil).to.equal(true)
		end)
	end)
end
