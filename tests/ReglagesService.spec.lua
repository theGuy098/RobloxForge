--!nocheck
-- Réglages sauvés : le vrai ReglagesService sous Lune. Aller-retour, données folles, débit, fusion à l'arrivée.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local SettingsModel = require("../src/shared/logic/SettingsModel")
	local RemoteGuard = require("../src/shared/logic/RemoteGuard")
	local RateLimiter = require("../src/shared/logic/RateLimiter")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/Reglages")(Validators)

	local function avecService(essai, eteint)
		local avant = (ServerConfig.features :: any).reglagesSauves;
		(ServerConfig.features :: any).reglagesSauves = not eteint
		local ok, err = pcall(function()
			local m = Faux.monde()
			local data, schema = Faux.profil(1)
			local joueur = m.joueur(7, data)
			m.service("ReglagesService").start()
			essai(m, joueur, data, schema)
		end);
		(ServerConfig.features :: any).reglagesSauves = avant
		assert(ok, err)
	end

	local function choisis()
		local model = SettingsModel.defaults()
		model = SettingsModel.setLanguage(model, "en")
		model = SettingsModel.setQuality(model, "bas")
		model = SettingsModel.setVolume(model, "music", 0.2)
		model = SettingsModel.setAccessibility(model, "colorblind", "tritanopia")
		return SettingsModel.setAccessibility(model, "reduceMotion", true)
	end

	local envoi = definitions[2].args[1]

	describe("réglages sauvés", function()
		it("ne renvoie rien à un profil neuf, puis rend ce qui a été envoyé", function()
			avecService(function(m, joueur, data, schema)
				expect(m.appelle(joueur, "ReglagesLire").saved).to.equal(false)
				local paquet = SettingsModel.serialize(choisis())
				expect((envoi(paquet))).to.equal(true)
				data.settings.options.autre = true
				m.appelle(joueur, "ReglagesEnvoyer", paquet)
				expect(data.settings.options.language).to.equal("en")
				expect(data.settings.options.autre).to.equal(true)
				expect(data.settings.audioMix.music).to.equal(0.2)
				expect((schema.validate(data))).to.equal(true)
				local lu = m.appelle(joueur, "ReglagesLire")
				expect(lu.saved).to.equal(true)
				local relu = SettingsModel.deserialize(lu.settings)
				expect(SettingsModel.equals(relu, choisis())).to.equal(true)
			end)
		end)

		it("ramène les valeurs folles au défaut, et le profil reste valide", function()
			avecService(function(m, joueur, data, schema)
				m.appelle(joueur, "ReglagesEnvoyer", {
					version = 1,
					accessibility = { textScale = 900, colorblind = "x", pirate = true },
					volumes = { music = 40, inconnu = 1 },
					quality = "ultra",
					language = "xx",
				})
				expect(data.settings.quality).to.equal("auto")
				expect(data.settings.options.language).to.equal("fr")
				expect(data.settings.audioMix.music).to.equal(1)
				expect(data.settings.audioMix.inconnu).to.equal(nil)
				expect(data.settings.accessibility.pirate).to.equal(nil)
				expect(data.settings.accessibility.textScale < 2).to.equal(true)
				expect((schema.validate(data))).to.equal(true)
			end)
		end)

		it("refuse à l'entrée les formes et les tailles anormales", function()
			local function paquet(champ, valeur)
				local copie = SettingsModel.serialize(SettingsModel.defaults())
				copie[champ] = valeur
				return copie
			end
			local gros = {}
			for index = 1, 100 do
				gros["k" .. index] = 1
			end
			for _, mauvais in
				{
					"texte",
					{},
					paquet("volumes", gros),
					paquet("volumes", { music = {} }),
					paquet("volumes", { music = 0 / 0 }),
					paquet("language", string.rep("a", 1000)),
					paquet("version", 2),
					paquet("enPlus", 1),
				}
			do
				expect((envoi(mauvais))).to.equal(false)
			end
		end)

		it("limite le débit des envois", function()
			local garde = RemoteGuard.new(definitions, RateLimiter.new, {
				maxStrikes = 5,
				strikeWindowSeconds = 10,
				maxDrops = 100,
				dropWindowSeconds = 10,
			})
			local paquet = SettingsModel.serialize(SettingsModel.defaults())
			local acceptes = 0
			for _ = 1, 50 do
				if garde:check("ReglagesEnvoyer", 7, 0, { paquet }, 1) then
					acceptes += 1
				end
			end
			expect(acceptes).to.equal(definitions[2].rate.capacity)
		end)

		it("ne branche rien, drapeau éteint", function()
			avecService(function(m, joueur)
				expect((pcall(m.appelle, joueur, "ReglagesLire"))).to.equal(false)
			end, true)
		end)

		it("n'écrase pas à l'arrivée un réglage changé entre-temps", function()
			local base = SettingsModel.defaults()
			local courant = SettingsModel.setVolume(base, "music", 0.9)
			local fusion = SettingsModel.merge(courant, base, choisis())
			expect(fusion.volumes.music).to.equal(0.9)
			expect(fusion.language).to.equal("en")
			expect(fusion.quality).to.equal("bas")
			expect(fusion.accessibility.reduceMotion).to.equal(true)
		end)
	end)
end
