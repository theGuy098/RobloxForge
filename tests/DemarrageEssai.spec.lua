--!nocheck
-- Démarre pour de vrai les deux init avec un Roblox simulé, pour les trois profils de la refonte, et seulement avec les
-- modules que l'envoi mettrait dans la place. Échoue au premier module manquant, cercle de dépendances, remote non
-- déclaré, double abonnement, texte absent ou avertissement. Ne tourne que sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Essai = (require :: any)("../tools/demarrage/essai")
	local Manifeste = (require :: any)("../tools/demarrage/manifeste")

	-- Ancien monde de 3 072 studs : jamais dans la place de la refonte.
	local ANCIEN_MONDE = {
		"AncienMonde",
		"services/WorldService",
		"services/TerrainService",
		"services/BootstrapService",
		"services/CityService",
		"services/PlateauService",
		"services/CliffWallService",
		"services/HighVillageService",
		"services/GreyboxService",
		"data/StoryChapters",
	}
	-- Secret d'auteur (plan §3) : aucun de ces mots dans un module envoyé aux joueurs. « Ysaline » et « Séverin » sont
	-- encore dans la liste de prénoms de NpcLines (territoire `habitants`, voir .claude/branchement/demarrage.md).
	local SECRETS = { "Ysaline", "Séverin", "Severin", "Sorel", "Apaisé", "Primat" }
	local CONNUS = { ["src/shared/data/NpcLines.lua"] = true }

	local function vuParLeClient(chemin)
		return string.find(chemin, "^src/server/") == nil
	end

	for _, profil in { "balade", "val_daube", "tranche" } do
		describe("profil " .. profil, function()
			it("démarre sur le serveur et le client sans aucun problème", function()
				local resultat = Essai.lance(profil)
				expect(table.concat(resultat.problemes, "\n")).to.equal("")
			end)

			it("n'envoie rien de l'ancien monde", function()
				local trouves = {}
				for _, chemin in Manifeste.profil(profil) do
					for _, nom in ANCIEN_MONDE do
						if string.find(chemin, nom .. ".lua", 1, true) then
							table.insert(trouves, chemin)
						end
					end
				end
				expect(table.concat(trouves, "\n")).to.equal("")
			end)

			it("n'envoie aux joueurs aucun mot du secret d'auteur", function()
				local trouves = {}
				for _, chemin in Manifeste.profil(profil) do
					if vuParLeClient(chemin) and not CONNUS[chemin] then
						for _, mot in SECRETS do
							if string.find(Manifeste.sources()[chemin], mot, 1, true) then
								table.insert(trouves, chemin .. " : " .. mot)
							end
						end
					end
				end
				expect(table.concat(trouves, "\n")).to.equal("")
			end)
		end)
	end

	describe("balade", function()
		it("n'envoie ni récit, ni donjon, ni sauvegarde", function()
			local trouves = {}
			for _, chemin in Manifeste.profil("balade") do
				if
					string.find(chemin, "histoire", 1, true)
					or string.find(chemin, "/donjons/", 1, true)
					or string.find(chemin, "textes/Histoire", 1, true)
					or string.find(chemin, "textes/Donjon", 1, true)
					or string.find(chemin, "DataService", 1, true)
				then
					table.insert(trouves, chemin)
				end
			end
			expect(table.concat(trouves, "\n")).to.equal("")
		end)

		it("l'essai voit un module manquant", function()
			local resultat = Essai.lance("balade", "src/shared/logic/LightingRig.lua")
			expect(string.find(table.concat(resultat.problemes, "\n"), "LightingRig", 1, true)).to.be.ok()
		end)
	end)
end
