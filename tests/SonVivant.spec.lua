-- Son vivant : recettes faites de sons vérifiés, priorité, plafond, volumes d'origine inchangés.
local Loader = require("./support/Loader")

local SonVivant = Loader.load("logic", "SonVivant")
local SfxData = Loader.load("data", "SfxData")
local AudioMix = Loader.load("logic", "AudioMix")
local AudioAssets = Loader.load("data", "AudioAssets")

local P = SonVivant.priority

return function()
	describe("SonVivant : fichiers", function()
		it("ne nomme que des fichiers connus d'AudioAssets", function()
			for _, table_ in { SonVivant.files, SonVivant.layerFiles, SonVivant.echoes } do
				for _, file in table_ do
					expect(AudioAssets.files[file]).to.be.ok()
				end
			end
			for name in SonVivant.files do
				expect(SonVivant.moments[name]).to.be.ok()
			end
		end)

		it("garde le son de remplacement tant que le fichier n'est pas envoyé", function()
			local function none(): string?
				return nil
			end
			expect(SonVivant.filePart("son_recharge", none)).never.to.be.ok()
			expect(SonVivant.filePart(nil, none)).never.to.be.ok()
		end)

		it("joue le fichier dès que son identifiant est saisi", function()
			AudioAssets.ids.son_boss_monde = "rbxassetid://1"
			local part = SonVivant.filePart(SonVivant.files.monde_boss, AudioAssets.asset)
			AudioAssets.ids.son_boss_monde = nil
			expect(part.asset).to.equal("rbxassetid://1")
			expect(part.sound).to.equal("son_boss_monde")
		end)

		it("reconnaît une récompense prise, pas le premier état reçu", function()
			local claimed, day = SonVivant.claimed(nil, { lastClaimDay = 10 })
			expect(claimed).to.equal(false)
			expect(SonVivant.claimed(day, { lastClaimDay = 10 })).to.equal(false)
			expect(SonVivant.claimed(day, { lastClaimDay = 11 })).to.equal(true)
		end)
	end)

	describe("SonVivant : moments", function()
		it("n'emploie que des sons déjà vérifiés", function()
			for _, moment in SonVivant.moments do
				expect(#moment.parts > 0).to.equal(true)
				for _, part in moment.parts do
					expect(SfxData.sounds[part.sound]).to.be.ok()
				end
			end
		end)

		it("met les annonces de boss au niveau du danger", function()
			expect(SonVivant.moments.boss_annonce.priority).to.equal(P.danger)
			expect(SonVivant.moments.boss_phase.priority).to.equal(P.danger)
			expect(P.voice > P.own and P.danger > P.own).to.equal(true)
			expect(P.own > P.other and P.other > P.ambient).to.equal(true)
		end)

		it("ne joue le boss de monde qu'à un changement de phase", function()
			expect(SonVivant.worldMoment(nil, "alerte")).never.to.be.ok()
			expect(SonVivant.worldMoment("alerte", "alerte")).never.to.be.ok()
			expect(SonVivant.worldMoment("prealerte", "alerte")).to.equal("monde_alerte")
			expect(SonVivant.worldMoment("alerte", "apparition")).to.equal("monde_boss")
			expect(SonVivant.worldMoment("apparition", "mort")).to.equal("monde_fin")
		end)

		it("compte les quêtes terminées du journal", function()
			local view = { journal = { { status = "done" }, { status = "active" } } }
			expect(SonVivant.questsDone(view)).to.equal(1)
			expect(SonVivant.questsDone({})).never.to.be.ok()
		end)
	end)

	describe("SonVivant : priorité et plafond", function()
		it("retire du plafond les boucles, la musique et la voix", function()
			expect(SonVivant.shortLimit(true, 0)).to.equal(SonVivant.maxSounds.mobile)
			expect(SonVivant.shortLimit(true, 5)).to.equal(SonVivant.maxSounds.mobile - 5)
			expect(SonVivant.shortLimit(true, 99)).to.equal(SonVivant.MIN_SHORT)
		end)

		it("coupe le moins important quand tout est pris", function()
			local accepted, victim =
				SonVivant.admit({ P.own, P.other, P.other, P.own }, P.danger, 4)
			expect(accepted).to.equal(true)
			expect(victim).to.equal(2)
		end)

		it("refuse un son qui n'est pas plus important", function()
			local accepted = SonVivant.admit({ P.other, P.other }, P.other, 2)
			expect(accepted).to.equal(false)
		end)

		it("ne dépasse jamais la limite", function()
			local playing = {}
			for index = 1, 200 do
				local priority = (index % 4) + 1
				local accepted, victim = SonVivant.admit(playing, priority, 8)
				if accepted then
					if victim then
						table.remove(playing, victim)
					end
					table.insert(playing, priority)
				end
				expect(#playing <= 8).to.equal(true)
			end
		end)

		it("garde le décor à un tiers des places", function()
			local accepted = SonVivant.admit({ P.ambient, P.ambient }, P.ambient, 6)
			expect(accepted).to.equal(false)
		end)
	end)

	describe("SonVivant : volumes", function()
		it("ne change rien avec les réglages d'origine", function()
			for _, category in { "music", "effects", "ambience", "ui", "voices" } do
				expect(SonVivant.factor(category, nil, nil)).to.equal(1)
				expect(
					SonVivant.factor(category, AudioMix.defaults.master, AudioMix.defaults.ambience)
				).to.equal(1)
			end
		end)

		it("sépare ambiance, interface et voix, sous le volume général", function()
			expect(SonVivant.factor("ambience", 1, 0)).to.equal(0)
			expect(SonVivant.factor("voices", 0.5, 0.5)).to.equal(0.25)
			expect(SonVivant.factor("ui", 0, 1)).to.equal(0)
			expect(SonVivant.factor("effects", 0.5, 0.1)).to.equal(0.5)
		end)
	end)
end
