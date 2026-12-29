--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")

-- Strings est un module partagé : chaque test repart du français, et le dernier test le rétablit
-- aussi, pour que les autres specs ne voient jamais l'anglais.
local function revenirAuFrancais()
	Strings.setLanguage("fr")
end

-- Première arme du catalogue sans nom anglais dans StringsEn (les armes de départ en ont un).
-- Son nom doit alors rester en français quand la langue est en : c'est le repli à tester.
local function armeSansTraduction()
	for _, weapon in WeaponCatalog.weapons do
		if StringsEn["weapon_" .. weapon.id] == nil then
			return weapon
		end
	end
	return nil
end

return function()
	-- Le lanceur de tests n'accepte beforeEach qu'à l'intérieur d'un describe : on l'enveloppe donc ici.
	describe("Strings : langue active", function()
		beforeEach(revenirAuFrancais)

		describe("Strings.get : routage selon la langue", function()
			it("reste en français par défaut, avec les textes d'origine", function()
				expect(Strings.getLanguage()).to.equal("fr")
				expect(Strings.get("stat_Force")).to.equal("Force")
				expect(Strings.get("hud_level", 3)).to.equal("Niveau 3")
			end)

			it("renvoie le texte anglais quand la langue est en", function()
				expect(Strings.setLanguage("en")).to.equal(true)
				expect(Strings.getLanguage()).to.equal("en")
				expect(Strings.get("stat_Force")).to.equal("Strength")
			end)

			it("revient au français après setLanguage('fr')", function()
				Strings.setLanguage("en")
				Strings.setLanguage("fr")
				expect(Strings.get("stat_Force")).to.equal("Force")
			end)

			it("accepte la langue sans tenir compte de la casse : EN désigne l'anglais", function()
				expect(Strings.setLanguage("EN")).to.equal(true)
				expect(Strings.getLanguage()).to.equal("en")
				expect(Strings.get("stat_Force")).to.equal("Strength")
			end)

			it("route aussi les textes du marché (MarketStringsEn) vers l'anglais", function()
				Strings.setLanguage("en")
				expect(Strings.get("menu")).to.equal("Market")
				expect(Strings.get("retry")).to.equal("Refresh")
			end)
		end)

		describe("Strings.get : repli sur le français", function()
			it(
				"renvoie la clé elle-même quand elle est absente, dans les deux langues",
				function()
					expect(Strings.get("cle_inexistante_xyz")).to.equal("cle_inexistante_xyz")
					Strings.setLanguage("en")
					expect(Strings.get("cle_inexistante_xyz")).to.equal("cle_inexistante_xyz")
				end
			)

			it("repasse au français pour un texte absent de la table anglaise", function()
				local weapon = armeSansTraduction()
				expect(weapon).to.be.ok()
				Strings.setLanguage("en")
				expect(Strings.get("weapon_" .. weapon.id)).to.equal(weapon.name)
			end)

			it(
				"garde l'anglais pour une clé traduite, même si d'autres ne le sont pas",
				function()
					Strings.setLanguage("en")
					expect(Strings.get("weapon_epees_001")).to.equal("Ash Sword")
				end
			)
		end)

		describe("Strings.get : paramètres de formatage", function()
			it("conserve les paramètres de formatage en anglais", function()
				Strings.setLanguage("en")
				expect(Strings.get("hud_level", 7)).to.equal("Level 7")
				expect(Strings.get("hud_xp", 12, 40)).to.equal("XP: 12 / 40")
				expect(Strings.get("hud_stat_line", "Strength", 3, 2.5)).to.equal(
					"Strength: 3 points  (value 2.5)"
				)
			end)

			it("conserve les paramètres de formatage en français", function()
				expect(Strings.get("hud_xp", 12, 40)).to.equal("XP : 12 / 40")
			end)

			it("renvoie le gabarit brut sans argument, dans les deux langues", function()
				expect(Strings.get("hud_level")).to.equal("Niveau %d")
				Strings.setLanguage("en")
				expect(Strings.get("hud_level")).to.equal("Level %d")
			end)

			it(
				"renvoie le gabarit anglais brut au lieu d'échouer si les arguments ne conviennent pas",
				function()
					Strings.setLanguage("en")
					expect(Strings.get("hud_level", "abc")).to.equal("Level %d")
				end
			)
		end)

		describe("Strings.setLanguage : langue invalide ignorée", function()
			it("ignore une langue non prise en charge et garde la langue courante", function()
				Strings.setLanguage("en")
				expect(Strings.setLanguage("de")).to.equal(false)
				expect(Strings.getLanguage()).to.equal("en")
				expect(Strings.get("stat_Force")).to.equal("Strength")
			end)

			it("ignore une chaîne vide, nil et un nombre", function()
				expect(Strings.setLanguage("")).to.equal(false)
				expect(Strings.setLanguage(nil)).to.equal(false)
				expect(Strings.setLanguage(42)).to.equal(false)
				expect(Strings.getLanguage()).to.equal("fr")
			end)
		end)

		describe("Strings : arguments incompatibles", function()
			it("affiche le gabarit au lieu de planter, en français comme en anglais", function()
				for _, code in { "fr", "en" } do
					Strings.setLanguage(code)
					local gabarit = Strings.get("hud_level")
					expect(Strings.get("hud_level", "douze")).to.equal(gabarit)
					expect(Strings.get("hud_level", {})).to.equal(gabarit)
				end
			end)
		end)

		describe("Strings : déterminisme", function()
			it("renvoie toujours le même texte pour les mêmes entrées", function()
				Strings.setLanguage("en")
				local first = Strings.get("hud_level", 4)
				for _ = 1, 20 do
					expect(Strings.get("hud_level", 4)).to.equal(first)
				end
			end)
		end)

		describe("Strings : état partagé", function()
			it("rétablit le français à la fin des tests de routage", function()
				Strings.setLanguage("fr")
				expect(Strings.getLanguage()).to.equal("fr")
			end)
		end)
	end)
end
