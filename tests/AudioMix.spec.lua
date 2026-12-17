--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local AudioMix = Loader.load("logic", "AudioMix")

-- Réglages par défaut : musique à 0.5, effets à 0.8, le reste à 1.
local function defaults()
	return AudioMix.sanitize(nil)
end

return function()
	describe("Mixage audio : réglages", function()
		it("fournit six groupes, dans l'ordre attendu", function()
			expect(#AudioMix.groups).to.equal(6)
			expect(AudioMix.groups[1]).to.equal("master")
			expect(AudioMix.groups[6]).to.equal("ui")
		end)

		it("prend les valeurs par défaut quand rien n'est fourni", function()
			local settings = defaults()
			expect(settings.master).to.equal(1)
			expect(settings.music).to.equal(0.5)
			expect(settings.effects).to.equal(0.8)
		end)

		it("borne les valeurs entre 0 et 1", function()
			local settings = AudioMix.sanitize({ music = 2, effects = -3 })
			expect(settings.music).to.equal(1)
			expect(settings.effects).to.equal(0)
		end)

		it("remplace les valeurs invalides par la valeur par défaut", function()
			local settings = AudioMix.sanitize({ music = "fort", voices = 0 / 0, ui = true })
			expect(settings.music).to.equal(AudioMix.defaults.music)
			expect(settings.voices).to.equal(AudioMix.defaults.voices)
			expect(settings.ui).to.equal(AudioMix.defaults.ui)
		end)

		it("ignore les groupes inconnus sans les recopier", function()
			local settings = AudioMix.sanitize({ bruit = 0.2 })
			expect(settings.bruit).to.equal(nil)
			expect(#AudioMix.groups).to.equal(6)
		end)

		it("ne modifie jamais la table d'origine en changeant un volume", function()
			local original = defaults()
			local changed = AudioMix.setVolume(original, "music", 0.9)
			expect(original.music).to.equal(0.5)
			expect(changed.music).to.equal(0.9)
		end)

		it("ignore un setVolume sur un groupe inconnu", function()
			local changed = AudioMix.setVolume(defaults(), "inconnu", 0.3)
			expect(changed.music).to.equal(0.5)
			expect(changed.inconnu).to.equal(nil)
		end)

		it("garde la valeur précédente quand le nouveau volume est invalide", function()
			local changed = AudioMix.setVolume(defaults(), "effects", "bruyant")
			expect(changed.effects).to.equal(0.8)
		end)

		it("donne le nom d'attribut de chaque groupe, ou nil", function()
			expect(AudioMix.attributeName("music")).to.equal("Mix_music")
			expect(AudioMix.attributeName("ui")).to.equal("Mix_ui")
			expect(AudioMix.attributeName("inconnu")).to.equal(nil)
		end)

		it("reconnaît les groupes connus uniquement", function()
			expect(AudioMix.isGroup("voices")).to.equal(true)
			expect(AudioMix.isGroup("Voices")).to.equal(false)
			expect(AudioMix.isGroup(nil)).to.equal(false)
		end)
	end)

	describe("Mixage audio : gain", function()
		it("applique la courbe carrée au produit master × groupe", function()
			-- Musique à 0.5 : 0.5 × 1 = 0.5, puis 0.5² = 0.25.
			expect(AudioMix.gain(defaults(), "music")).to.be.near(0.25, 0.000001)
		end)

		it("rend 1 pour un groupe au maximum avec un master au maximum", function()
			expect(AudioMix.gain(defaults(), "voices")).to.equal(1)
		end)

		it("coupe tout groupe quand le master est à zéro", function()
			local silent = AudioMix.setVolume(defaults(), "master", 0)
			expect(AudioMix.gain(silent, "effects")).to.equal(0)
			expect(AudioMix.gain(silent, "master")).to.equal(0)
		end)

		it("rend le gain du master seul pour le groupe master", function()
			local quiet = AudioMix.setVolume(defaults(), "master", 0.5)
			expect(AudioMix.gain(quiet, "master")).to.be.near(0.25, 0.000001)
		end)

		it("rend 0 pour un groupe inconnu", function()
			expect(AudioMix.gain(defaults(), "inconnu")).to.equal(0)
		end)

		it("ne dépasse jamais 1", function()
			local loud = { master = 1, voices = 1 }
			expect(AudioMix.gain(loud, "voices")).to.be.lessThan(1.0000001)
		end)

		it("est croissant avec le volume du groupe", function()
			local low = AudioMix.gain(AudioMix.setVolume(defaults(), "effects", 0.2), "effects")
			local high = AudioMix.gain(AudioMix.setVolume(defaults(), "effects", 0.9), "effects")
			expect(high).to.be.greaterThan(low)
		end)
	end)

	describe("Mixage audio : ducking des voix", function()
		it("ne baisse rien tant qu'aucune voix ne parle", function()
			local state = AudioMix.newDuck(0)
			expect(AudioMix.duckFactor(state, 5)).to.equal(1)
		end)

		it("atteint −8 dB au bout de l'attaque de 0,15 s", function()
			local state = AudioMix.duck(AudioMix.newDuck(0), { duration = 2 }, 0)
			expect(AudioMix.duckFactor(state, 0.15)).to.be.near(10 ^ (-8 / 20), 0.000001)
		end)

		it("descend à mi-chemin à mi-attaque", function()
			local state = AudioMix.duck(AudioMix.newDuck(0), { duration = 2 }, 0)
			expect(AudioMix.duckFactor(state, 0.075)).to.be.near(10 ^ (-4 / 20), 0.000001)
		end)

		it("reste à −8 dB pendant toute la voix", function()
			local state = AudioMix.duck(AudioMix.newDuck(0), { duration = 2 }, 0)
			expect(AudioMix.duckFactor(state, 1.5)).to.be.near(10 ^ (-8 / 20), 0.000001)
		end)

		it("revient progressivement après la voix, en 0,6 s", function()
			local state = AudioMix.duck(AudioMix.newDuck(0), { duration = 2 }, 0)
			expect(AudioMix.duckFactor(state, 2.3)).to.be.near(10 ^ (-4 / 20), 0.000001)
			expect(AudioMix.duckFactor(state, 2.6)).to.equal(1)
		end)

		it("prolonge la baisse quand une nouvelle voix commence avant la fin", function()
			local state = AudioMix.duck(AudioMix.newDuck(0), { duration = 1 }, 0)
			state = AudioMix.duck(state, { duration = 2 }, 0.5)
			expect(AudioMix.duckFactor(state, 2.5)).to.be.near(10 ^ (-8 / 20), 0.000001)
		end)

		it("ignore une durée nulle, négative ou non numérique", function()
			local base = AudioMix.newDuck(0)
			local zero = AudioMix.duck(base, { duration = 0 }, 0)
			local negative = AudioMix.duck(base, { duration = -3 }, 0)
			local text = AudioMix.duck(base, { duration = "long" }, 0)
			expect(AudioMix.duckFactor(zero, 1)).to.equal(1)
			expect(AudioMix.duckFactor(negative, 1)).to.equal(1)
			expect(AudioMix.duckFactor(text, 1)).to.equal(1)
		end)

		it("plafonne une durée absurde pour ne pas couper la musique à jamais", function()
			local state = AudioMix.duck(AudioMix.newDuck(0), { duration = 100000 }, 0)
			expect(AudioMix.duckFactor(state, AudioMix.DUCK_MAX_SECONDS - 0.5)).to.be.near(
				10 ^ (-8 / 20),
				0.000001
			)
			expect(AudioMix.duckFactor(state, AudioMix.DUCK_MAX_SECONDS + 1)).to.equal(1)
		end)

		it("n'évolue pas quand l'horloge recule", function()
			local state = AudioMix.duck(AudioMix.newDuck(10), { duration = 1 }, 10)
			local back = AudioMix.duck(state, nil, 4)
			expect(back.at).to.equal(10)
			expect(AudioMix.duckFactor(back, 4)).to.be.near(
				AudioMix.duckFactor(state, 10),
				0.000001
			)
		end)

		it("donne le même résultat pour les mêmes entrées", function()
			local state = AudioMix.duck(AudioMix.newDuck(0), { duration = 2 }, 0)
			expect(AudioMix.duckFactor(state, 0.9)).to.equal(AudioMix.duckFactor(state, 0.9))
		end)

		it("ne baisse que la musique et les ambiances dans le mixage final", function()
			local settings = defaults()
			local ducked = AudioMix.effective(settings, "music", 0.5, 1)
			local voices = AudioMix.effective(settings, "voices", 0.5, 1)
			expect(ducked).to.be.near(0.125, 0.000001)
			expect(voices).to.equal(1)
		end)
	end)

	describe("Mixage audio : focus de la fenêtre", function()
		it("garde le son à plein volume quand la fenêtre a le focus", function()
			expect(AudioMix.focusLevel(AudioMix.newFocus(0), 3)).to.equal(1)
		end)

		it("baisse le son à zéro en 0,2 s après la perte du focus", function()
			local lost = AudioMix.focusLost(AudioMix.newFocus(0), 0)
			expect(AudioMix.focusLevel(lost, 0.1)).to.be.near(0.5, 0.000001)
			expect(AudioMix.focusLevel(lost, 0.2)).to.equal(0)
			expect(AudioMix.focusLevel(lost, 5)).to.equal(0)
		end)

		it("revient progressivement en 1,5 s après le retour du focus", function()
			local lost = AudioMix.focusLost(AudioMix.newFocus(0), 0)
			local back = AudioMix.focusGained(lost, 1)
			expect(AudioMix.focusLevel(back, 1.75)).to.be.near(0.5, 0.000001)
			expect(AudioMix.focusLevel(back, 3)).to.equal(1)
		end)

		it("repart du niveau courant si le focus revient en plein fondu", function()
			local lost = AudioMix.focusLost(AudioMix.newFocus(0), 0)
			local back = AudioMix.focusGained(lost, 0.1)
			expect(AudioMix.focusLevel(back, 0.1)).to.be.near(0.5, 0.000001)
		end)

		it("coupe le mixage final quand la fenêtre est en arrière-plan", function()
			local lost = AudioMix.focusLost(AudioMix.newFocus(0), 0)
			expect(AudioMix.effective(defaults(), "effects", 1, AudioMix.focusLevel(lost, 1))).to.equal(
				0
			)
		end)
	end)

	describe("Mixage audio : mixage final", function()
		it("reste entre 0 et 1 quelles que soient les entrées", function()
			local value = AudioMix.effective(defaults(), "voices", 7, -2)
			expect(value).to.be.near(0, 0.000001)
			expect(AudioMix.effective(defaults(), "voices", 2, 2)).to.be.lessThan(1.0000001)
		end)

		it("traite un ducking ou un focus invalide comme plein volume", function()
			local value = AudioMix.effective(defaults(), "music", 0 / 0, "x" :: any)
			expect(value).to.be.near(0.25, 0.000001)
		end)

		it("rend 0 pour un groupe inconnu", function()
			expect(AudioMix.effective(defaults(), "inconnu", 1, 1)).to.equal(0)
		end)
	end)
end
