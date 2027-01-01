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
			for _, propre in
				{
					"Brèchemoulin",
					"Rédan",
					"Maël",
					"Hautépine",
					"Auréval",
					"Maëlis",
					"Ysmé",
					"Verane",
					"Lunne",
					"Aélis",
					"Aldéric",
					"Gué",
					"Écus",
				}
			do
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

		-- Ce que le panneau montre d'un habitant : réplique, choix, métier. Une réplique qui a déjà sa clé anglaise
		-- (textKey) est traduite par Strings.
		local function deLaBas(npc)
			local StringsEn = (require :: any)(data .. "StringsEn")
			local liste = {}
			for _, noeud in npc.dialogue do
				if not (noeud.textKey and StringsEn[noeud.textKey]) then
					table.insert(liste, noeud.text)
				end
				for _, choix in noeud.choices do
					table.insert(liste, choix.label)
				end
			end
			if npc.title then
				table.insert(liste, npc.title)
			end
			return liste
		end

		it("habitants écrits, de Brèchemoulin et de Hautépine", function()
			local liste = {}
			for _, npc in (require :: any)(data .. "NpcData").npcs do
				if npc.authored or npc.place == "brechemoulin" or npc.place == "hautepine" then
					for _, texte in deLaBas(npc) do
						table.insert(liste, texte)
					end
				end
			end
			controler(liste)
		end)

		it("habitants du Val d'Aube", function()
			local liste = {}
			for _, voix in (require :: any)(data .. "textes/Habitants").voix do
				table.insert(liste, voix.fr.dit[1])
			end
			for _, habitant in (require :: any)(data .. "NpcValDAube").habitants do
				table.insert(liste, habitant.titre)
			end
			controler(liste)
		end)

		it("arbres de dialogue", function()
			local arbres = (require :: any)(data .. "DialogueTrees").trees
			controler(champs(arbres, "text"))
			controler(champs(arbres, "speaker"))
		end)

		it("titres et remerciements des quêtes d'habitants", function()
			local StringsEn = (require :: any)(data .. "StringsEn")
			local liste = {}
			for _, quete in (require :: any)(data .. "SideQuestData").quests do
				for _, partie in { "title", "thanks" } do
					if not StringsEn["quest_" .. quete.id .. "_" .. partie] then
						table.insert(liste, quete[partie])
					end
				end
			end
			controler(liste)
		end)

		it("textes composés par le serveur avec un nom", function()
			Strings.setLanguage("fr")
			local composes = {
				Strings.get("quest_accepted", "Des lances à refaire"),
				Strings.get("quest_label_back", "Sergent Ulric", "Brèchemoulin"),
				Strings.get("quest_objective_hunt", "Crabe de roche", 2, 5),
				"La route respire. Tiens, c'est mérité. " .. Strings.get("quest_reward", 50, 20),
				"Bien le bonjour. Je cherche mon chat depuis hier.",
				"Dehors, le danger a un nom : Crabe de roche.",
			}
			controler(composes)
			expect(Tables.en(composes[3])).to.equal("Rock Crab: 2 / 5")
		end)

		it("ne traduit rien tant que le drapeau est éteint ou en français", function()
			local avant = ServerConfig.features.nomsAnglais
			ServerConfig.features.nomsAnglais = false
			Strings.setLanguage("en")
			expect(Noms.dire("Crabe de roche")).to.equal("Crabe de roche")
			ServerConfig.features.nomsAnglais = true
			expect(Noms.dire("Crabe de roche")).to.equal("Rock Crab")
			expect(Noms.dire("Boulanger Hugues")).to.equal("Baker Hugues")
			expect(Noms.balises("<b>Garde Renaud</b>")).to.equal("<b>Guard Renaud</b>")
			Strings.setLanguage("fr")
			expect(Noms.dire("Crabe de roche")).to.equal("Crabe de roche")
			ServerConfig.features.nomsAnglais = avant
		end)
	end)
end
