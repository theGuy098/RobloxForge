--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CharacterSheet = Loader.load("logic", "CharacterSheet")
local ItemCompare = Loader.load("logic", "ItemCompare")
local ItemStats = Loader.load("logic", "ItemStats")
local Stats = Loader.load("logic", "Stats")
local Classes = Loader.load("logic", "Classes")
local ClassData = Loader.load("data", "ClassData")
local ProgressionData = Loader.load("data", "ProgressionData")

local statsModule =
	Stats.new(ProgressionData.stats, ProgressionData.advancements, ProgressionData.economy)
local classes = Classes.new(ClassData, ProgressionData.stats.affinity)

local function baseDerived(extra)
	local derived = { stats = statsModule, classes = classes }
	for key, value in extra or {} do
		derived[key] = value
	end
	return derived
end

local function profile(extra)
	local value =
		{ level = 20, classId = "epeiste", stats = { Force = 10, Agilite = 5 }, ecus = 500 }
	for key, item in extra or {} do
		value[key] = item
	end
	return value
end

local function section(sections, title)
	for _, entry in sections do
		if entry.title == title then
			return entry
		end
	end
	return nil
end

local function lineNamed(sections, title, label)
	local found = section(sections, title)
	if found == nil then
		return nil
	end
	for _, line in found.lines do
		if line.label == label then
			return line
		end
	end
	return nil
end

local function build(prof, equipment, derived)
	return CharacterSheet.build(prof, equipment or {}, derived or baseDerived())
end

return function()
	describe("CharacterSheet : structure", function()
		it("renvoie les cinq sections dans l'ordre prévu", function()
			local sections = build(profile(), {}, baseDerived())
			expect(#sections).to.equal(5)
			for index, title in CharacterSheet.SECTION_TITLES do
				expect(sections[index].title).to.equal(title)
			end
		end)
		it("donne une ligne d'attribut par stat réelle", function()
			local sections = build(profile(), {}, baseDerived())
			expect(#section(sections, "Attributs").lines).to.equal(#ProgressionData.stats.names)
		end)
		it("ajoute les points non dépensés quand ils sont connus", function()
			local sections = build(profile({ unspentPoints = 4 }), {}, baseDerived())
			expect(lineNamed(sections, "Attributs", "Points non dépensés").value).to.equal("4")
		end)
		it("est déterministe pour les mêmes entrées", function()
			local first = build(
				profile(),
				{ weapon = { kind = "weapon", id = "epees_001" } },
				baseDerived({ cooldown = 1, criticalChance = 0.12, criticalMultiplier = 1.5 })
			)
			local second = build(
				profile(),
				{ weapon = { kind = "weapon", id = "epees_001" } },
				baseDerived({ cooldown = 1, criticalChance = 0.12, criticalMultiplier = 1.5 })
			)
			expect(#first).to.equal(#second)
			expect(lineNamed(first, "Offense", "Dégâts de base").value).to.equal(
				lineNamed(second, "Offense", "Dégâts de base").value
			)
		end)
	end)

	describe("CharacterSheet : attributs", function()
		it("calcule la valeur de Force comme Stats puis le bonus de classe", function()
			local sections = build(profile(), {}, baseDerived())
			local expected = statsModule.effectiveValue(20, "Force", 10)
				* (1 + classes.statBonus("epeiste", "Force"))
			local line = lineNamed(sections, "Attributs", "Force")
			expect(line.value).to.equal(ItemCompare.formatNumber(expected, 0))
		end)
		it("affiche le bonus de classe dans l'infobulle", function()
			local sections = build(profile(), {}, baseDerived())
			local line = lineNamed(sections, "Attributs", "Force")
			expect(string.find(line.tooltip, "+5 %", 1, true) ~= nil).to.equal(true)
		end)
		it("affiche une stat sans point avec la valeur de base", function()
			local sections = build(profile(), {}, baseDerived())
			local line = lineNamed(sections, "Attributs", "Esprit")
			expect(line.value).to.equal(
				ItemCompare.formatNumber(statsModule.effectiveValue(20, "Esprit", 0), 0)
			)
		end)
	end)

	describe("CharacterSheet : offense", function()
		it("omet les dégâts sans arme et le note", function()
			local sections, omitted = build(profile(), {}, baseDerived())
			expect(lineNamed(sections, "Offense", "Dégâts de base")).to.equal(nil)
			expect(string.find(table.concat(omitted, "|"), "aucune arme", 1, true) ~= nil).to.equal(
				true
			)
		end)
		it("calcule les dégâts de base comme Force x facteur d'arme", function()
			local sections =
				build(profile(), { weapon = { kind = "weapon", id = "epees_001" } }, baseDerived())
			local force = statsModule.effectiveValue(20, "Force", 10)
				* (1 + classes.statBonus("epeiste", "Force"))
			local factor = ItemStats.damageFactor(1, "commun", 1, 20)
			expect(lineNamed(sections, "Offense", "Dégâts de base").value).to.equal(
				ItemCompare.formatNumber(force * factor, 1)
			)
		end)
		it("calcule le DPS théorique avec la cadence et le critique", function()
			local derived =
				baseDerived({ cooldown = 1.5, criticalChance = 0.12, criticalMultiplier = 1.5 })
			local sections =
				build(profile(), { weapon = { kind = "weapon", id = "epees_001" } }, derived)
			local force = statsModule.effectiveValue(20, "Force", 10)
				* (1 + classes.statBonus("epeiste", "Force"))
			local base = force * ItemStats.damageFactor(1, "commun", 1, 20)
			local dps = base * (1 + 0.12 * 0.5) / 1.5
			expect(lineNamed(sections, "Offense", "DPS théorique").value).to.equal(
				ItemCompare.formatNumber(dps, 1)
			)
		end)
		it("omet le DPS sans cadence et le signale", function()
			local sections, omitted =
				build(profile(), { weapon = { kind = "weapon", id = "epees_001" } }, baseDerived())
			expect(lineNamed(sections, "Offense", "DPS théorique")).to.equal(nil)
			expect(string.find(table.concat(omitted, "|"), "DPS", 1, true) ~= nil).to.equal(true)
		end)
		it("ignore une arme placée dans l'emplacement d'une armure", function()
			local sections = build(
				profile(),
				{ weapon = { kind = "armor", id = "armure_tissu_casque_01" } },
				baseDerived()
			)
			expect(lineNamed(sections, "Offense", "Dégâts de base")).to.equal(nil)
		end)
		it("affiche le bonus de dégâts du destin en pourcentage", function()
			local sections = build(profile(), {}, baseDerived({ destin = { degats = 0.1 } }))
			expect(lineNamed(sections, "Offense", "Bonus de dégâts (destin)").value).to.equal(
				"10 %"
			)
		end)
	end)

	describe("CharacterSheet : défense", function()
		it(
			"calcule la vie effective à partir de la vie de référence et du multiplicateur",
			function()
				local sections =
					build(profile(), {}, baseDerived({ referenceHp = 1000, damageTakenMul = 1.25 }))
				expect(lineNamed(sections, "Défense", "Vie effective").value).to.equal("800")
				expect(lineNamed(sections, "Défense", "Vie de référence").value).to.equal(
					"1 000"
				)
			end
		)
		it("affiche le multiplicateur de dégâts reçus", function()
			local sections =
				build(profile(), {}, baseDerived({ referenceHp = 1000, damageTakenMul = 0.5 }))
			expect(lineNamed(sections, "Défense", "Multiplicateur de dégâts reçus").value).to.equal(
				"x0,50"
			)
			expect(lineNamed(sections, "Défense", "Vie effective").value).to.equal("2 000")
		end)
		it("omet la vie effective sans vie de référence", function()
			local sections, omitted = build(profile(), {}, baseDerived({ damageTakenMul = 1.2 }))
			expect(lineNamed(sections, "Défense", "Vie effective")).to.equal(nil)
			expect(string.find(table.concat(omitted, "|"), "vie effective", 1, true) ~= nil).to.equal(
				true
			)
		end)
		it("compte les pièces d'armure portées sur trois emplacements", function()
			local equipment = {
				armor = {
					casque = { kind = "armor", id = "armure_tissu_casque_01" },
					plastron = { kind = "armor", id = "armure_tissu_plastron_01" },
				},
			}
			local sections = build(profile(), equipment, baseDerived())
			expect(lineNamed(sections, "Défense", "Pièces d'armure").value).to.equal("2 / 3")
		end)
		it("n'enregistre pas une arme glissée dans l'armure", function()
			local equipment = { armor = { casque = { kind = "weapon", id = "epees_001" } } }
			local sections = build(profile(), equipment, baseDerived())
			expect(lineNamed(sections, "Défense", "Pièces d'armure").value).to.equal("0 / 3")
		end)
	end)

	describe("CharacterSheet : résistances, utilitaire et erreurs", function()
		it("trie les résistances et les plafonne à 75 %", function()
			local sections =
				build(profile(), {}, baseDerived({ resistances = { glace = 0.2, feu = 0.9 } }))
			local found = section(sections, "Résistances")
			expect(found.lines[1].label).to.equal("Résistance feu")
			expect(found.lines[1].value).to.equal("75 %")
			expect(found.lines[2].label).to.equal("Résistance glace")
			expect(found.lines[2].value).to.equal("20 %")
		end)
		it("laisse la section Résistances vide sans résistance", function()
			local sections = build(profile(), {}, baseDerived())
			expect(#section(sections, "Résistances").lines).to.equal(0)
		end)
		it("nomme la classe avec les textes du jeu", function()
			local sections = build(profile(), {}, baseDerived())
			expect(lineNamed(sections, "Utilitaire", "Classe").value).to.equal("Épéiste")
		end)
		it("affiche la vitesse des statuts actifs en pourcentage", function()
			local sections = build(profile(), {}, baseDerived({ speedMul = 0.8 }))
			expect(lineNamed(sections, "Utilitaire", "Vitesse").value).to.equal("80 %")
		end)
		it("affiche une tenue avec le nombre de pièces portées", function()
			local equipment = {
				armor = {
					casque = { kind = "armor", id = "armure_tissu_casque_01" },
					bottes = { kind = "armor", id = "armure_tissu_bottes_01" },
				},
			}
			local sections = build(profile(), equipment, baseDerived())
			local tenue = lineNamed(sections, "Utilitaire", "Tenue")
			expect(string.find(tenue.value, "2 / 3", 1, true) ~= nil).to.equal(true)
		end)
		it("affiche l'écus et les bonus du destin", function()
			local sections =
				build(profile(), {}, baseDerived({ destin = { xp = 0.05, ecus = 0.1 } }))
			expect(lineNamed(sections, "Utilitaire", "Écus").value).to.equal("500")
			expect(lineNamed(sections, "Utilitaire", "Bonus d'XP (destin)").value).to.equal("5 %")
			expect(lineNamed(sections, "Utilitaire", "Bonus d'écus (destin)").value).to.equal(
				"10 %"
			)
		end)
		it("refuse un profil de niveau invalide", function()
			local sections, omitted = build(profile({ level = 0 }), {}, baseDerived())
			expect(#sections).to.equal(0)
			expect(omitted[1]).to.equal("profil invalide")
		end)
		it("refuse un tableau de bord sans stats ni classes", function()
			local sections, omitted = CharacterSheet.build(
				profile(),
				{},
				{ stats = nil, classes = classes }
			)
			expect(#sections).to.equal(0)
			expect(#omitted).to.equal(1)
		end)
	end)
end
