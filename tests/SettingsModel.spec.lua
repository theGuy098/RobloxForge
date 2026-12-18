--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SettingsModel = Loader.load("logic", "SettingsModel")

return function()
	describe("Modèle des réglages : valeurs par défaut", function()
		it("donne le français, la qualité automatique et le volume musique à 0,5", function()
			local model = SettingsModel.defaults()
			expect(model.language).to.equal("fr")
			expect(model.quality).to.equal("auto")
			expect(model.volumes.music).to.equal(0.5)
		end)

		it(
			"donne l'accessibilité par défaut : aucun daltonisme, taille 1, mouvement normal",
			function()
				local model = SettingsModel.defaults()
				expect(model.accessibility.colorblind).to.equal("none")
				expect(model.accessibility.textScale).to.equal(1)
				expect(model.accessibility.reduceMotion).to.equal(false)
			end
		)

		it("traite une table absente comme des valeurs par défaut", function()
			local fromNil = SettingsModel.deserialize(nil)
			local fromNumber = SettingsModel.deserialize(42)
			expect(fromNil.quality).to.equal("auto")
			expect(fromNumber.language).to.equal("fr")
		end)
	end)

	describe("Modèle des réglages : lecture de données brutes", function()
		it("ignore une qualité inconnue et garde « auto »", function()
			expect(SettingsModel.deserialize({ quality = "ultra" }).quality).to.equal("auto")
		end)

		it("accepte un choix de qualité valide", function()
			expect(SettingsModel.deserialize({ quality = "moyen" }).quality).to.equal("moyen")
		end)

		it("refuse le préréglage « tres_bas » comme choix du joueur", function()
			expect(SettingsModel.deserialize({ quality = "tres_bas" }).quality).to.equal("auto")
		end)

		it("ramène une langue inconnue au français", function()
			expect(SettingsModel.deserialize({ language = "de" }).language).to.equal("fr")
		end)

		it("accepte l'anglais en majuscules et le renvoie en minuscules", function()
			expect(SettingsModel.deserialize({ language = "EN" }).language).to.equal("en")
		end)

		it("ramène une taille de texte hors liste à la plus proche autorisée", function()
			local model = SettingsModel.deserialize({ accessibility = { textScale = 1.2 } })
			expect(model.accessibility.textScale).to.equal(1.15)
		end)

		it("remet un volume invalide à sa valeur par défaut", function()
			local model = SettingsModel.deserialize({ volumes = { music = "fort" } })
			expect(model.volumes.music).to.equal(0.5)
		end)
	end)

	describe("Modèle des réglages : modifications", function()
		it("change le daltonisme pour un mode connu", function()
			local model =
				SettingsModel.setAccessibility(SettingsModel.defaults(), "colorblind", "protanopia")
			expect(model.accessibility.colorblind).to.equal("protanopia")
		end)

		it("refuse un mode daltonien inconnu sans changer le modèle", function()
			local before = SettingsModel.defaults()
			local after = SettingsModel.setAccessibility(before, "colorblind", "heliotrope")
			expect(after.accessibility.colorblind).to.equal("none")
		end)

		it("active le mouvement réduit avec un booléen", function()
			local model =
				SettingsModel.setAccessibility(SettingsModel.defaults(), "reduceMotion", true)
			expect(model.accessibility.reduceMotion).to.equal(true)
		end)

		it("refuse une valeur non booléenne pour une option booléenne", function()
			local model =
				SettingsModel.setAccessibility(SettingsModel.defaults(), "reduceMotion", "oui")
			expect(model.accessibility.reduceMotion).to.equal(false)
		end)

		it("refuse une option d'accessibilité inconnue", function()
			local model = SettingsModel.setAccessibility(SettingsModel.defaults(), "couleurs", true)
			expect(model.accessibility.couleurs).to.equal(nil)
		end)

		it("ignore une taille de texte NaN", function()
			local model =
				SettingsModel.setAccessibility(SettingsModel.defaults(), "textScale", 0 / 0)
			expect(model.accessibility.textScale).to.equal(1)
		end)

		it("ne modifie jamais le modèle d'origine", function()
			local original = SettingsModel.defaults()
			SettingsModel.setVolume(original, "music", 0.2)
			SettingsModel.setQuality(original, "haut")
			expect(original.volumes.music).to.equal(0.5)
			expect(original.quality).to.equal("auto")
		end)

		it("change le volume d'un groupe connu", function()
			local model = SettingsModel.setVolume(SettingsModel.defaults(), "effects", 0.3)
			expect(model.volumes.effects).to.equal(0.3)
		end)

		it("ignore un groupe de volume inconnu", function()
			local before = SettingsModel.defaults()
			local after = SettingsModel.setVolume(before, "lumiere", 0.3)
			expect(after.volumes.lumiere).to.equal(nil)
		end)

		it("ramène un volume au-dessus de 1 à 1", function()
			local model = SettingsModel.setVolume(SettingsModel.defaults(), "master", 4)
			expect(model.volumes.master).to.equal(1)
		end)

		it("change la qualité pour un choix proposé", function()
			local model = SettingsModel.setQuality(SettingsModel.defaults(), "bas")
			expect(model.quality).to.equal("bas")
		end)

		it("change la langue vers l'anglais", function()
			local model = SettingsModel.setLanguage(SettingsModel.defaults(), "en")
			expect(model.language).to.equal("en")
		end)

		it("refuse une langue non prise en charge", function()
			local model = SettingsModel.setLanguage(SettingsModel.defaults(), "es")
			expect(model.language).to.equal("fr")
		end)
	end)

	describe("Modèle des réglages : sérialisation", function()
		it("produit une table avec la version du format", function()
			local data = SettingsModel.serialize(SettingsModel.defaults())
			expect(data.version).to.equal(SettingsModel.VERSION)
		end)

		it("relit à l'identique ce qui a été sérialisé", function()
			local model = SettingsModel.defaults()
			model = SettingsModel.setQuality(model, "moyen")
			model = SettingsModel.setLanguage(model, "en")
			model = SettingsModel.setVolume(model, "music", 0.25)
			model = SettingsModel.setAccessibility(model, "colorblind", "tritanopia")
			local restored = SettingsModel.deserialize(SettingsModel.serialize(model))
			expect(restored.quality).to.equal("moyen")
			expect(restored.language).to.equal("en")
			expect(restored.volumes.music).to.equal(0.25)
			expect(restored.accessibility.colorblind).to.equal("tritanopia")
		end)

		it("ne partage pas de table avec le modèle d'origine", function()
			local model = SettingsModel.defaults()
			local data = SettingsModel.serialize(model)
			data.volumes.music = 0
			expect(model.volumes.music).to.equal(0.5)
		end)

		it("valide le modèle avant de le sérialiser", function()
			local model = SettingsModel.defaults()
			model.quality = "n'importe quoi"
			expect(SettingsModel.serialize(model).quality).to.equal("auto")
		end)

		it("produit uniquement des nombres, booléens et chaînes", function()
			local data = SettingsModel.serialize(SettingsModel.defaults())
			for _, group in { "accessibility", "volumes" } do
				for _, value in data[group] do
					local kind = type(value)
					expect(kind == "number" or kind == "boolean" or kind == "string").to.be.ok()
				end
			end
		end)

		it("lit deux fois la même donnée sans la changer", function()
			local data = { quality = "haut", language = "en", volumes = { ui = 0.4 } }
			local first = SettingsModel.deserialize(data)
			local second = SettingsModel.deserialize(data)
			expect(first.quality).to.equal(second.quality)
			expect(first.volumes.ui).to.equal(second.volumes.ui)
		end)
	end)
end
