--!nocheck
-- Chapitre 2 : ses données (textes, lieux, choix) et ce que le client a le droit d'en savoir. Le chapitre est joué
-- de bout en bout, dans les deux branches, par tests/HistoireSimulation.spec.lua.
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
local Chapitre2 = serverPart("Chapitre2")
local Lieux = part("histoire", "Lieux")
local Histoire = part("textes", "Histoire")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local MaterialData = Loader.load("data", "MaterialData")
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
		if quest.chapter == "c2" then
			table.insert(list, quest)
		end
	end
	return list
end

return function()
	describe("Chapitre 2 - structure", function()
		it("remplace le squelette par huit quêtes jouables, avant le chapitre 3", function()
			local quests = written()
			expect(#quests).to.equal(8)
			for index, quest in quests do
				expect(quest.id).to.equal(string.format("c2_%02d", index))
				expect(quest.coming).to.equal(nil)
			end
			expect(Recit.quests[Recit.order.c2_08 + 1].id).to.equal("c3_01")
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
		it("utilise chaque scène et chaque point, sans deux chasses de suite", function()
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
			for _, list in { Chapitre2.scenes, Chapitre2.points } do
				for id in list do
					if not used[id] then
						table.insert(problems, "jamais utilisé : " .. id)
					end
				end
			end
			none(problems)
		end)
		it("lit le choix du phare dans les deux sens", function()
			local readers = {}
			for _, objective in Recit.byId.c2_08.objectives do
				for _, text in objective.when or {} do
					readers[text] = true
				end
			end
			expect(readers["flag:phare=noir"]).to.equal(true)
			expect(readers["flag:phare=rallume"]).to.equal(true)
			expect(Recit.scenes.c2_haldren.openings[1].requires[1]).to.equal("flag:phare=noir")
		end)
		it("ne demande et ne donne que des matériaux du jeu", function()
			local known = {}
			for _, material in MaterialData.materials do
				known[material.id] = true
			end
			for _, scene in Chapitre2.scenes do
				for _, line in scene.lines do
					for _, choice in line.choices or {} do
						for _, effect in choice.effects or {} do
							expect(effect.item == nil or known[effect.item]).to.be.ok()
						end
					end
					for _, effect in line.effects or {} do
						expect(effect.item == nil or known[effect.item]).to.be.ok()
					end
				end
			end
		end)
	end)

	describe("Chapitre 2 - les Galeries du Phare", function()
		-- Une histoire d'une seule quête avec l'objectif tel que le serveur le bâtit, drapeau allumé ou éteint.
		local function jouer(allume, faits, ready)
			local objectif = table.clone(Chapitre2.traversee(allume))
			objectif.label = "x"
			local quest = {
				id = "q",
				chapter = "c2",
				title = "x",
				level = 1,
				objectives = { objectif },
				reward = { xp = 1, ecus = 1 },
			}
			local story =
				{ quests = { quest }, byId = { q = quest }, order = { q = 1 }, chapters = {} }
			local data = { level = 38, storyFlags = {}, materials = {}, consumables = {} }
			local finies = 0
			for _, fait in faits do
				local changes = StoryFlow.apply(story, data, fait, nil, ready)
				for _, change in changes do
					finies += if change.kind == "questDone" then 1 else 0
				end
			end
			return finies
		end
		local chasse = {}
		for i = 1, 12 do
			chasse[i] = { type = "kill", target = "crabe_de_roche" }
		end
		local victoire = { type = "dungeon", target = "galeries_du_phare" }

		it("drapeau allumé : seul le donjon compte, une fois", function()
			expect(jouer(true, chasse)).to.equal(0)
			expect(jouer(true, { { type = "dungeon", target = "souterrains_de_la_sylve" } })).to.equal(
				0
			)
			expect(jouer(true, { victoire, victoire })).to.equal(1)
			expect(jouer(true, { victoire }, {})).to.equal(1)
		end)
		it("drapeau éteint : la chasse de 12 le remplace", function()
			expect(jouer(false, chasse)).to.equal(1)
			expect(jouer(false, chasse, {})).to.equal(1)
			local onze = table.clone(chasse)
			table.remove(onze)
			expect(jouer(false, onze)).to.equal(0)
		end)
		it("le récit joué suit le drapeau du serveur", function()
			local ServerConfig = if game ~= nil
				then require(game:GetService("ReplicatedStorage").Shared.data.ServerConfig)
				else require("../src/shared/data/ServerConfig")
			local objectif = Recit.byId.c2_06.objectives[2]
			expect(objectif.type).to.equal("dungeon")
			expect(objectif.standIn == nil).to.equal(ServerConfig.features.dungeons == true)
		end)
	end)

	describe("Chapitre 2 - le monde", function()
		local reader = CarteRelief.new(Carte)
		local function dry(problems, id, x, z)
			local _, water = reader.sample(x, z)
			if water ~= nil then
				table.insert(problems, id .. " : dans l'eau")
			end
		end
		it("pose chaque point, repère et personnage au sec", function()
			local problems = {}
			for id, point in Chapitre2.points do
				dry(problems, id, point.x, point.z)
			end
			for id, spot in Chapitre2.reperes do
				dry(problems, id, spot.x, spot.z)
			end
			for _, person in Chapitre2.gens do
				dry(problems, person.id, person.x, person.z)
				local centre = Lieux.centres[person.place]
				expect(math.abs(person.x - centre.x) < 500).to.equal(true)
				expect(math.abs(person.z - centre.z) < 500).to.equal(true)
				expect(Lieux.poste(person, NpcData.places)).to.be.ok()
			end
			none(problems)
		end)
		it("fait venir sur la côte les seuls personnages que la carte connaît déjà", function()
			for _, person in Chapitre2.gens do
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
			for _, scene in Chapitre2.scenes do
				expect(known[scene.at]).to.equal(true)
			end
		end)
	end)

	describe("Chapitre 2 - textes et secret", function()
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
			for id in Chapitre2.scenes do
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
			for id, point in Chapitre2.points do
				check("hist_lieu_" .. id, 40)
				check("hist_geste_" .. point.geste, 30)
			end
			for _, person in Chapitre2.gens do
				check("hist_salut_" .. person.id, 160)
			end
			none(problems)
		end)
		it("ne prononce pas les mots réservés à plus tard", function()
			local problems = {}
			for key, text in Recit.textes.fr do
				if string.match(key, "^hist_c2") then
					local lower = string.lower(text)
					for _, word in { "sceau ", "sceaux", "porteur", "séverin", "ysaline" } do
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
				expect(string.match(key, "^hist_c2")).to.equal(nil)
			end
			for _, quest in part("histoire", "Recit").quests do
				expect(quest.chapter ~= "c2").to.equal(true)
			end
		end)
		it("envoie les scènes du chapitre déjà traduites, dans la langue du joueur", function()
			for id in Chapitre2.scenes do
				local scene = Recit.scenes[id]
				for _, lang in { "fr", "en" } do
					local sent = Recit.scene(scene, lang)
					expect(sent.keyed).to.equal(false)
					expect(sent.id).to.equal(id)
					for name, node in sent.nodes do
						expect(node.text).to.equal(Recit.textes[lang][scene.nodes[name].text])
						for _, choice in node.choices do
							expect(string.match(choice.text, "^hist_")).to.equal(nil)
						end
					end
					local result = DialogueFlow.open(DialogueFlow.newSessions(), 1, sent, {
						now = 1,
						context = { flags = {}, materials = {} },
						player = { x = 0, y = 0, z = 0 },
						npc = { x = 0, y = 0, z = 0 },
						commit = function()
							return true
						end,
						refresh = function()
							return { flags = {}, materials = {} }
						end,
					})
					expect(result.ok).to.equal(true)
					expect(string.match(result.view.text, "^hist_")).to.equal(nil)
				end
				-- La copie ne touche pas au récit partagé par tous les joueurs.
				expect(string.match(scene.nodes[scene.start].text, "^hist_")).to.be.ok()
			end
		end)
		it("laisse le client traduire les chapitres qu'il connaît", function()
			local scene = Recit.scenes.c1_brune
			expect(Recit.scene(scene, "en")).to.equal(scene)
			expect(Recit.secret("hist_c1_01", "en")).to.equal(nil)
			expect(Recit.secret("hist_c2_01", "en")).to.equal("The Sunset Convoy")
		end)
	end)
end
