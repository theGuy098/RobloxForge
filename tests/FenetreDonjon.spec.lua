--!nocheck
-- La vraie fenêtre de donjon dans le Roblox simulé (tools/interface), et sa fiche comparée aux définitions du serveur.
-- Lune seulement.
return function()
	if game ~= nil then
		return
	end
	local Scene = (require :: any)("../tools/interface/scene_mort_donjon")
	local Controle = (require :: any)("../tools/interface/controle")
	local Faux = (require :: any)("../tools/interface/faux_roblox")
	local Scenes = (require :: any)("../tools/interface/scenes")

	local ETAT = { name = "donjon", fenetre = true }

	local function ecranDe(taille)
		for _, candidat in Scenes.ecrans do
			if candidat.name == taille then
				return candidat
			end
		end
		error("taille absente : " .. taille)
	end

	local function trouve(w, gui, name)
		local root = w.player.PlayerGui:FindFirstChild(gui)
		for _, node in if root then root:GetDescendants() else {} do
			if node.Name == name then
				return node
			end
		end
		return nil
	end

	local function touche(w, gui, name)
		local node = trouve(w, gui, name)
		assert(node ~= nil, "absent : " .. name)
		expect(node.Size.Y.Offset >= 44 or node.Size.Y.Scale == 1).to.equal(true)
		w.fire(node, "Activated")
		w.avance(0.6)
	end

	-- Trois pierres comme DungeonLocalHost.entrance, puis la fenêtre ouverte par le repère local.
	local function pierres(w, nameKey)
		local Instance = w.env.Instance
		local controller = w.module("src/client/controllers/FenetreDonjonController.lua")
		local list = {}
		for _, difficulty in { "histoire", "normale", "heroique" } do
			local stone = Instance.new("Part")
			stone.Position = w.character:FindFirstChild("HumanoidRootPart").Position
			stone.Parent = w.env.workspace
			local prompt = Instance.new("ProximityPrompt")
			prompt:SetAttribute("DonjonAction", nameKey)
			prompt:SetAttribute("DonjonObjet", "donjon_" .. difficulty)
			prompt.Parent = stone
			w.fait(function()
				controller.adopt(prompt)
			end)
			list[difficulty] = { stone = stone, prompt = prompt }
		end
		return list
	end

	local function ouvre(w, nameKey)
		local list = pierres(w, nameKey)
		local view = list.normale.stone:FindFirstChild("VoirDonjon")
		w.fire(view, "Triggered", w.player)
		w.avance(1)
		return list
	end

	local function niveau(w, level)
		local data = table.clone(w.donnees.player)
		data.level = level
		w.envoie("StateChanged", data)
		w.avance(0.2)
	end

	for _, taille in { "640x360", "844x390", "1280x720" } do
		for _, langue in { "fr", "en" } do
			describe(`fenêtre de donjon {taille} {langue}`, function()
				it(
					"tient sans chevauchement : entrée, refus, héroïque, dedans, sortie",
					function()
						local w = Scene.ouvre(ecranDe(taille), langue)
						local function propre(etat)
							local fautes = Controle.fautes(w, etat or ETAT, Faux)
							expect(table.concat(fautes, "\n")).to.equal("")
						end
						w.reponses.DungeonEnter = { ok = false, reason = "niveau" }
						niveau(w, 50)
						ouvre(w, "donjon_cave_nom")
						propre()
						touche(w, "FenetreDonjon", "heroique")
						touche(w, "FenetreDonjon", "Entrer")
						propre()
						w.envoie("DungeonState", { dungeon = "cave_qui_respire" })
						w.avance(1)
						-- Dedans, pas de fenêtre : le bouton vit avec l'écran de jeu.
						propre({ name = "dedans" })
						touche(w, "BoutonSortieDonjon", "Quitter")
						propre()
						expect(table.concat(w.errors, "\n")).to.equal("")
					end
				)
			end)
		end
	end

	describe("fenêtre de donjon : règles", function()
		it("un seul repère local, les repères du serveur se taisent", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			local list = pierres(w, "donjon_cave_nom")
			for _, entry in list do
				expect(entry.prompt.Enabled).to.equal(false)
			end
			expect(list.normale.stone:FindFirstChild("VoirDonjon")).to.be.ok()
			expect(list.histoire.stone:FindFirstChild("VoirDonjon")).never.to.be.ok()
		end)

		it("entrée refusée par le serveur : le bouton dit pourquoi et reste là", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			local demandes = {}
			w.reponses.DungeonEnter = function(id, difficulty)
				table.insert(demandes, { id, difficulty })
				return { ok = false, reason = "difficulte_fermee" }
			end
			niveau(w, 50)
			ouvre(w, "donjon_cave_nom")
			touche(w, "FenetreDonjon", "normale")
			touche(w, "FenetreDonjon", "Entrer")
			expect(#demandes).to.equal(1)
			expect(demandes[1][1]).to.equal("cave_qui_respire")
			expect(demandes[1][2]).to.equal("normale")
			expect(trouve(w, "FenetreDonjon", "Entrer").Text).to.equal(
				"Finis d'abord la version précédente."
			)
			-- Un autre choix n'hérite pas du refus.
			touche(w, "FenetreDonjon", "histoire")
			expect(trouve(w, "FenetreDonjon", "Entrer").Text).to.equal("Entrer")
		end)

		it("niveau trop bas et seul : bouton bloqué, rien n'est envoyé", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			local envois = 0
			w.reponses.DungeonEnter = function()
				envois += 1
				return { ok = true }
			end
			niveau(w, 3)
			ouvre(w, "donjon_phare_nom")
			expect(trouve(w, "FenetreDonjon", "Entrer").Text).to.equal(
				"Niveau 30 requis pour ouvrir"
			)
			touche(w, "FenetreDonjon", "Entrer")
			expect(envois).to.equal(0)
		end)

		it("entrer ferme la fenêtre, puis sortir prévient le serveur", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			w.reponses.DungeonEnter = { ok = true }
			local sorties = {}
			w.reponses.DungeonLeave = function(reason)
				table.insert(sorties, reason)
				return { ok = true }
			end
			niveau(w, 50)
			ouvre(w, "donjon_sylve_nom")
			touche(w, "FenetreDonjon", "Entrer")
			expect(w.player.PlayerGui:FindFirstChild("FenetreDonjon")).never.to.be.ok()
			w.envoie("DungeonState", { dungeon = "souterrains_de_la_sylve" })
			w.avance(0.5)
			touche(w, "BoutonSortieDonjon", "Quitter")
			touche(w, "SortieDonjon", "Sortir")
			expect(sorties[1]).to.equal("sortie")
			expect(w.player.PlayerGui:FindFirstChild("BoutonSortieDonjon")).never.to.be.ok()
		end)

		it("pas de réponse du serveur : on peut réessayer", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			niveau(w, 50)
			ouvre(w, "donjon_cave_nom")
			touche(w, "FenetreDonjon", "Entrer")
			expect(trouve(w, "FenetreDonjon", "Entrer").Text).to.equal(
				"Pas de réponse. Réessaie."
			)
		end)
	end)

	describe("fiches montrées au joueur", function()
		local Loader = (require :: any)("./support/Loader")
		local Vitrine = Loader.load("data", "donjons/Vitrine")
		local defs = {
			cave_qui_respire = (require :: any)("../src/shared/data/donjons/CaveQuiRespire"),
			souterrains_de_la_sylve = (require :: any)(
				"../src/server/donjons/SouterrainsDeLaSylve"
			),
			galeries_du_phare = (require :: any)("../src/server/donjons/GaleriesDuPhare"),
		}

		it("nom, niveau et matériaux sont ceux du serveur, et chaque nom est traduit", function()
			local w = Scene.ouvre(Scenes.ecrans[1], "fr")
			local Strings = w.module("src/shared/data/Strings.lua")
			expect(#Vitrine).to.equal(3)
			for _, fiche in Vitrine do
				local def = defs[fiche.id]
				expect(fiche.nameKey).to.equal(def.nameKey)
				expect(fiche.levelMin).to.equal(def.levelMin)
				for difficulty, list in fiche.materials do
					local attendus, montres = {}, {}
					for _, rows in { def.rewards.boss[difficulty], def.rewards.chest } do
						for _, entry in rows do
							attendus[entry.id] = true
						end
					end
					for _, id in list do
						montres[id] = true
						expect(attendus[id]).to.equal(true)
						expect(Strings.has("material_" .. id)).to.equal(true)
					end
					for id in attendus do
						expect(montres[id]).to.equal(true)
					end
				end
			end
		end)
	end)
end
