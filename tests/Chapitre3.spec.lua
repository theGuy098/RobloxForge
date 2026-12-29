--!nocheck
-- Chapitre 3 : ses données (textes, lieux, choix) et ce que le client a le droit d'en savoir. Le chapitre est joué
-- de bout en bout, dans toutes les branches, par tests/HistoireSimulation.spec.lua.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function part(folder, name)
	if game ~= nil then
		local data =
			game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("data")
		return require(data[folder][name])
	end
	return Loader.load("data", folder .. "/" .. name)
end
local function serverPart(name)
	if game ~= nil then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		return require(server:WaitForChild("histoire")[name])
	end
	return (require :: any)("../src/server/histoire/" .. name)
end

local Recit = serverPart("Chapitre2Recit")
local Chapitre3 = serverPart("Chapitre3")
local Drapeaux = serverPart("Drapeaux")
local Lieux = part("histoire", "Lieux")
local Histoire = part("textes", "Histoire")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local MaterialData = Loader.load("data", "MaterialData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local NpcData = Loader.load("data", "NpcData")

local function none(problems)
	table.sort(problems)
	if #problems > 0 then
		error(table.concat(problems, "\n"))
	end
end

local function written()
	local list = {}
	for _, quest in Recit.quests do
		if quest.chapter == "c3" then
			table.insert(list, quest)
		end
	end
	return list
end

return function()
	describe("Chapitre 3 - structure", function()
		it("remplace le squelette par huit quêtes jouables, avant le chapitre 4", function()
			local quests = written()
			expect(#quests).to.equal(8)
			for index, quest in quests do
				expect(quest.id).to.equal(string.format("c3_%02d", index))
				expect(quest.coming).to.equal(nil)
			end
			expect(Recit.quests[Recit.order.c3_08 + 1].id).to.equal("c4_01")
			expect(Recit.byId.c4_01.coming).to.equal(true)
			expect(#Recit.chapters).to.equal(9)
		end)
		it("passe le contrôle du moteur et des arbres de dialogue", function()
			local problems = StoryFlow.validate(Recit)
			for id, scene in Recit.scenes do
				for _, text in DialogueTree.validate(scene) do
					table.insert(problems, id .. " : " .. text)
				end
			end
			none(problems)
		end)
		it("utilise chaque scène, point et repère, sans deux chasses de suite", function()
			local used, last = {}, false
			for _, quest in written() do
				for _, objective in quest.objectives do
					local step = objective
					while step ~= nil do
						used[step.target] = true
						used[step.at or ""] = true
						used[step.scene or ""] = true
						for _, id in step.path or {} do
							used[id] = true
						end
						step = step.standIn
					end
					local hunt = objective.type == "kill"
						or (objective.standIn ~= nil and objective.standIn.type == "kill")
					expect(hunt and last).to.equal(false)
					last = hunt
				end
			end
			local problems = {}
			for _, list in { Chapitre3.scenes, Chapitre3.points, Chapitre3.reperes } do
				for id in list do
					if not used[id] then
						table.insert(problems, "jamais utilisé : " .. id)
					end
				end
			end
			none(problems)
		end)
		it("écrit le choix de l'oreille avec ses deux valeurs, en c3_07", function()
			expect(Drapeaux.oreille.writtenIn).to.equal("c3_07")
			local values = {}
			for _, node in Recit.scenes.c3_oreille.nodes do
				for _, choice in node.choices do
					for _, effect in choice.effects or {} do
						if effect.flag == "oreille" then
							values[effect.value] = true
						end
					end
				end
			end
			for _, value in Drapeaux.oreille.values do
				expect(values[value]).to.equal(true)
			end
		end)
		it("relit la cachette de Hautépine : Aubin, ou le gardien du phare", function()
			local objectives = Recit.byId.c3_08.objectives
			expect(objectives[1].when[1]).to.equal("flag:cachette=dite")
			expect(objectives[2].when[1]).to.equal("flag:cachette=tue")
		end)
		it("ne donne que des matériaux du jeu et demande une vraie recette", function()
			local known = {}
			for _, material in MaterialData.materials do
				known[material.id] = true
			end
			for _, scene in Chapitre3.scenes do
				for _, line in scene.lines do
					for _, effect in line.effects or {} do
						expect(effect.item == nil or known[effect.item]).to.be.ok()
					end
				end
			end
			local recipe
			for _, candidate in CraftRecipeData.recipes do
				if candidate.id == "c_potion_soin" then
					recipe = candidate
				end
			end
			expect(recipe.level).to.equal(1)
			-- Ysmé donne assez d'herbes pour la préparation demandée.
			local given = Chapitre3.scenes.c3_ysme.lines.c.effects[1]
			expect(recipe.inputs[1].material).to.equal(given.item)
			expect(given.count >= recipe.inputs[1].count).to.equal(true)
		end)
	end)

	describe("Chapitre 3 - le monde", function()
		local reader = CarteRelief.new(Carte)
		local function dry(problems, id, x, z)
			local _, water = reader.sample(x, z)
			if water ~= nil then
				table.insert(problems, id .. " : dans l'eau")
			end
		end
		it("pose chaque point, repère et personnage au sec", function()
			local problems = {}
			for id, point in Chapitre3.points do
				local x, z = Lieux.position(point)
				dry(problems, id, x, z)
			end
			for id, spot in Chapitre3.reperes do
				dry(problems, id, spot.x, spot.z)
			end
			for _, person in Chapitre3.gens do
				dry(problems, person.id, person.x, person.z)
				local centre = Lieux.centres[person.place]
				expect(math.abs(person.x - centre.x) < 500).to.equal(true)
				expect(math.abs(person.z - centre.z) < 500).to.equal(true)
				expect(Lieux.poste(person, NpcData.places)).to.be.ok()
			end
			none(problems)
		end)
		it("fait venir les seuls personnages que la carte connaît déjà", function()
			for _, person in Chapitre3.gens do
				expect(person.deplace == true).to.equal(NpcData.byId[person.id] ~= nil)
			end
		end)
		it("ne parle qu'à des gens et des objets qui existent", function()
			local known = {}
			for id in NpcData.byId do
				known[id] = true
			end
			for _, person in Recit.people do
				known[person.id] = true
			end
			for id in Recit.points do
				known[id] = true
			end
			for _, scene in Chapitre3.scenes do
				expect(known[scene.at]).to.equal(true)
			end
		end)
	end)

	describe("Chapitre 3 - textes et secret", function()
		it("tient dans le panneau, en français et en anglais", function()
			local problems = {}
			local function check(key, limit)
				for _, lang in { "fr", "en" } do
					local text = Recit.textes[lang][key] or Histoire[lang][key]
					local length = if text ~= nil then utf8.len(text) else 0
					if length == nil or length == 0 or length > limit then
						table.insert(problems, lang .. " " .. key .. " : " .. tostring(length))
					end
				end
			end
			for id in Chapitre3.scenes do
				for _, node in Recit.scenes[id].nodes do
					check(node.speaker, 40)
					check(node.text, 160)
					for _, choice in node.choices do
						check(choice.text, 80)
					end
				end
			end
			for _, quest in written() do
				check(quest.title, 40)
				for _, objective in quest.objectives do
					check(objective.label, 60)
				end
			end
			for id, point in Chapitre3.points do
				check("hist_lieu_" .. id, 40)
				check("hist_geste_" .. point.geste, 30)
			end
			for _, person in Chapitre3.gens do
				check("hist_salut_" .. person.id, 160)
			end
			none(problems)
		end)
		it("ne dit pas qui était Ysaline, ni rien des chapitres suivants", function()
			local problems = {}
			for key, text in Recit.textes.fr do
				if string.match(key, "^hist_c3") then
					local lower = string.lower(text)
					for _, word in
						{
							"sceau ",
							"sceaux",
							"porteur",
							"séverin",
							"primat",
							"apprentie",
							"cloche",
						}
					do
						if string.find(lower, word, 1, true) then
							table.insert(problems, key .. " : " .. word)
						end
					end
				end
			end
			none(problems)
		end)
		it("n'envoie rien du chapitre au client avant l'heure", function()
			for key in Histoire.fr do
				expect(string.match(key, "^hist_c3")).to.equal(nil)
			end
			for _, quest in part("histoire", "Recit").quests do
				expect(quest.chapter ~= "c3").to.equal(true)
			end
		end)
		it("envoie les scènes du chapitre déjà traduites, dans la langue du joueur", function()
			for id in Chapitre3.scenes do
				local scene = Recit.scenes[id]
				for _, lang in { "fr", "en" } do
					local sent = Recit.scene(scene, lang)
					expect(sent.keyed).to.equal(false)
					for name, node in sent.nodes do
						expect(node.text).to.equal(Recit.textes[lang][scene.nodes[name].text])
						expect(string.match(node.speaker, "^hist_")).to.equal(nil)
						for _, choice in node.choices do
							expect(string.match(choice.text, "^hist_")).to.equal(nil)
						end
					end
				end
			end
		end)
	end)
end
