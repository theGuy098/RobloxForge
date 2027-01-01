--!nocheck
-- Chaque nom de donnée montré par le profil `tranche` a un texte anglais, non vide et différent d'une clé.
return function()
	if game ~= nil then
		return
	end
	local data = "../src/shared/data/"
	local Noms = (require :: any)(data .. "noms/Noms")
	local Tables = (require :: any)(data .. "noms/NomsTables")
	local Strings = (require :: any)(data .. "Strings")
	local ServerConfig = (require :: any)(data .. "ServerConfig")

	local function controler(liste)
		local manquants = {}
		for _, nom in liste do
			local anglais = Tables.en(nom)
			-- Les noms propres gardent leurs accents.
			local reste = anglais or ""
			for _, propre in { "Brèchemoulin", "Rédan", "Maël", "Hautépine", "Auréval" } do
				reste = string.gsub(reste, propre, "")
			end
			local mal = anglais == nil
				or anglais == ""
				or string.match(anglais, "^%[.*%]$") ~= nil
				or string.match(anglais, "^[a-z]+_[a-z_]+$") ~= nil
				or string.match(reste, "[éèêàâîôûùç]") ~= nil
					and anglais ~= "Saffron Boar Pâté"
			if mal then
				table.insert(manquants, nom)
			end
		end
		expect(table.concat(manquants, " | ", 1, math.min(#manquants, 25))).to.equal("")
	end

	-- Tous les textes rangés sous `champ` dans une donnée.
	local function champs(racine, champ)
		local liste, vus = {}, {}
		local function parcourir(valeur, profondeur)
			if type(valeur) ~= "table" or profondeur > 8 then
				return
			end
			for cle, enfant in valeur do
				if cle == champ and type(enfant) == "string" then
					table.insert(liste, enfant)
				elseif type(enfant) == "table" and not vus[enfant] then
					vus[enfant] = true
					parcourir(enfant, profondeur + 1)
				end
			end
		end
		parcourir(racine, 0)
		assert(#liste > 0, "aucun champ " .. champ)
		return liste
	end

	describe("noms anglais", function()
		it("armes", function()
			controler(champs((require :: any)(data .. "WeaponCatalog"), "name"))
		end)

		it("armures, tenues et leurs capacités", function()
			local Armor = (require :: any)(data .. "ArmorData")
			for _, champ in { "name", "setName", "skillName", "skillText" } do
				controler(champs(Armor.pieces, champ))
			end
		end)

		it("matières générées", function()
			local Matieres = (require :: any)(data .. "MaterialData")
			local liste = {}
			for _, row in (require :: any)(data .. "MaterialCatalog") do
				table.insert(liste, Matieres.names[row[1]])
			end
			controler(liste)
		end)

		it("butins des créatures des trois premières régions", function()
			local PREMIERES = { rives = true, champs_de_sel = true, sylve_grise = true }
			local liste = {}
			for _, matiere in (require :: any)(data .. "MaterialData").materials do
				if matiere.source == "creature" and PREMIERES[matiere.region] then
					table.insert(liste, matiere.name)
				end
			end
			controler(liste)
		end)

		it("plats et potions", function()
			local liste = {}
			for _, row in (require :: any)(data .. "ConsumableCatalog") do
				table.insert(liste, row[2])
			end
			controler(liste)
		end)

		it("monstres", function()
			local liste = {}
			for _, zone in (require :: any)(data .. "Bestiary").zones do
				for _, espece in zone.species do
					table.insert(liste, espece.name)
				end
				if zone.boss then
					table.insert(liste, zone.boss.name)
				end
			end
			controler(liste)
		end)

		it("compétences, états et cuisine", function()
			local Skills = (require :: any)(data .. "SkillData")
			controler(champs(Skills.classes, "name"))
			controler(champs(Skills.classes, "description"))
			controler(champs((require :: any)(data .. "combat/Categories"), "name"))
			controler(champs((require :: any)(data .. "StatusData"), "name"))
			controler(champs((require :: any)(data .. "CookingData"), "name"))
		end)

		it("tutoriel et quêtes principales", function()
			local Tuto = (require :: any)(data .. "TutorialData")
			local Quetes = (require :: any)(data .. "MainQuestData")
			controler(champs(Tuto, "title"))
			controler(champs(Tuto, "hint"))
			controler(champs(Tuto, "touch"))
			controler(champs(Tuto, "pc"))
			controler(champs(Quetes, "title"))
			controler(champs(Quetes, "label"))
		end)

		it("ne traduit rien tant que le drapeau est éteint ou en français", function()
			local avant = ServerConfig.features.nomsAnglais
			ServerConfig.features.nomsAnglais = false
			Strings.setLanguage("en")
			expect(Noms.dire("Crabe de roche")).to.equal("Crabe de roche")
			ServerConfig.features.nomsAnglais = true
			expect(Noms.dire("Crabe de roche")).to.equal("Rock Crab")
			expect(Noms.dire("Boulangère Mahaut")).to.equal("Baker Mahaut")
			expect(Noms.balises("<b>Garde Renaud</b>")).to.equal("<b>Guard Renaud</b>")
			Strings.setLanguage("fr")
			expect(Noms.dire("Crabe de roche")).to.equal("Crabe de roche")
			ServerConfig.features.nomsAnglais = avant
		end)
	end)
end
