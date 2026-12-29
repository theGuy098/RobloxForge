--!nocheck
-- Les données du récit : tout ce qui est écrit existe vraiment, dans les deux langues, à la bonne longueur.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function part(name, folder)
	folder = folder or "histoire"
	if game ~= nil then
		local data =
			game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("data")
		return require(data[folder][name])
	end
	return Loader.load("data", folder .. "/" .. name)
end
-- Récit complet, suite et catalogue des choix : côté serveur seulement (ils dévoilent la fin).
local function serverPart(name)
	if game ~= nil then
		local server = game:GetService("ServerScriptService"):WaitForChild("Server")
		return require(server:WaitForChild("histoire")[name])
	end
	return (require :: any)("../src/server/histoire/" .. name)
end
local Recit = serverPart("RecitComplet")
local Drapeaux = serverPart("Drapeaux")
local Suite = serverPart("Suite")
local Lieux = part("Lieux")
local Histoire = part("Histoire", "textes")
local StoryFlow = Loader.load("logic", "StoryFlow")
local DialogueTree = Loader.load("logic", "DialogueTree")
local DialogueFlow = Loader.load("logic", "DialogueFlow")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")
local ClassData = Loader.load("data", "ClassData")
local ContinentData = Loader.load("data", "ContinentData")
local NpcData = Loader.load("data", "NpcData")

local MAX_TEXT, MAX_LABEL = 160, 80

local function none(problems)
	table.sort(problems)
	if #problems > 0 then
		error(table.concat(problems, "\n"))
	end
end

-- Toutes les conditions du récit : { texte, quête }.
local function eachCondition(visit)
	for _, quest in Recit.quests do
		for _, text in quest.when or {} do
			visit(text, quest.id)
		end
		for _, objective in quest.objectives do
			for _, text in objective.when or {} do
				visit(text, quest.id)
			end
			local scene = objective.scene and Recit.scenes[objective.scene]
			if scene then
				for _, opening in scene.openings or {} do
					for _, text in opening.requires do
						visit(text, quest.id)
					end
				end
				for _, node in scene.nodes do
					for _, choice in node.choices do
						for _, text in choice.requires or {} do
							visit(text, quest.id)
						end
					end
				end
			end
		end
	end
end

local function eachEffect(visit)
	for id, scene in Recit.scenes do
		for _, node in scene.nodes do
			for _, effect in node.onEnter or {} do
				visit(effect, id)
			end
			for _, choice in node.choices do
				for _, effect in choice.effects or {} do
					visit(effect, id)
				end
			end
		end
	end
end

return function()
	describe("Récit - structure", function()
		it("passe le contrôle du moteur", function()
			none(StoryFlow.validate(Recit))
		end)
		it("a des arbres de dialogue valides", function()
			local problems = {}
			for id, scene in Recit.scenes do
				for _, text in DialogueTree.validate(scene) do
					table.insert(problems, id .. " : " .. text)
				end
			end
			none(problems)
		end)
		it("utilise chaque scène et chaque point au moins une fois", function()
			local scenes, points = {}, {}
			for _, quest in Recit.quests do
				for _, objective in quest.objectives do
					if not quest.coming then
						-- Les remplaçants (`standIn`) comptent aussi : le moteur les joue quand un domaine
						-- n'est pas prêt (StoryFlow.effective), leurs points servent donc bien.
						local step = objective
						while step ~= nil do
							points[step.target] = true
							points[step.at or ""] = true
							scenes[step.scene or ""] = true
							for _, id in step.path or {} do
								points[id] = true
							end
							step = step.standIn
						end
					end
				end
			end
			local problems = {}
			for id in Recit.scenes do
				if not scenes[id] then
					table.insert(problems, "scène jamais jouée : " .. id)
				end
			end
			for id in Recit.points do
				if not points[id] then
					table.insert(problems, "point jamais utilisé : " .. id)
				end
			end
			none(problems)
		end)
		it("a les 81 quêtes du plan, numérotées sans trou", function()
			local expected = { c0 = { 0, 10 }, c1 = { 1, 8 }, c7 = { 1, 10 }, c8 = { 1, 12 } }
			local index = 0
			for chapter = 0, 8 do
				local id = "c" .. chapter
				local range = expected[id] or { 1, 8 }
				for number = range[1], range[2] do
					index += 1
					expect(Recit.quests[index].id).to.equal(string.format("%s_%02d", id, number))
				end
			end
			expect(#Recit.quests).to.equal(index)
			expect(#Recit.chapters).to.equal(9)
		end)
		it("n'enchaîne jamais deux chasses, même entre deux quêtes", function()
			local last = false
			for _, quest in Recit.quests do
				for _, objective in quest.objectives do
					local hunt = objective.type == "kill"
						or (objective.standIn ~= nil and objective.standIn.type == "kill")
					if not quest.coming then
						expect(hunt and last).to.equal(false)
						last = hunt
					end
				end
			end
		end)
	end)

	describe("Récit - le monde", function()
		it(
			"place chaque personnage et chaque point dans un lieu connu, à portée de geste",
			function()
				local problems = {}
				for _, person in Recit.people do
					-- Les lieux du récit sont ceux de Lieux.centres (voir Gens), pas seulement les villes.
					if Lieux.centres[person.place] == nil then
						table.insert(problems, person.id .. " : lieu inconnu " .. person.place)
					end
				end
				for id, point in Recit.points do
					if Lieux.position(point) == nil then
						table.insert(problems, id .. " : base inconnue")
					end
					if Lieux.gestes[point.geste] == nil then
						table.insert(problems, id .. " : geste inconnu")
					end
					if (point.radius or Lieux.reach) > DialogueFlow.MAX_DISTANCE - 6 then
						table.insert(
							problems,
							id .. " : plus loin que la portée des conversations"
						)
					end
				end
				for id, spot in Recit.reperes do
					if Lieux.position(spot) == nil then
						table.insert(problems, id .. " : base inconnue")
					end
				end
				none(problems)
			end
		)
		it("donne à NpcService la vraie place de chaque personnage, bâtiment compris", function()
			for _, person in Recit.people do
				local wx, wz, height = Lieux.position(person)
				expect(wx).to.be.ok()
				-- Lieu sans centre déclaré : à l'origine du monde (0, 0), comme les habitants du Val.
				for _, origin in { { 0, 0 }, { 100, -40 } } do
					local x, z, faceX, faceZ, up = Lieux.poste(person, origin[1], origin[2])
					expect(x + origin[1]).to.be.near(wx, 1e-6)
					expect(z + origin[2]).to.be.near(wz, 1e-6)
					expect(up).to.equal(height)
					local centre = Lieux.centres[person.place]
					local looked = person.vers or { centre.x, centre.z }
					expect(faceX + origin[1]).to.be.near(looked[1], 1e-6)
					expect(faceZ + origin[2]).to.be.near(looked[2], 1e-6)
				end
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
			local places = {}
			for _, city in ContinentData.cities do
				places[city.id] = true
			end
			local problems = {}
			for id, scene in Recit.scenes do
				if not known[scene.npcId] then
					table.insert(problems, id .. " : « " .. scene.npcId .. " » n'existe pas")
				end
			end
			for _, quest in Recit.quests do
				for _, objective in quest.objectives do
					if not quest.coming and objective.type == "reach" then
						if not (places[objective.target] or Recit.reperes[objective.target]) then
							table.insert(
								problems,
								quest.id .. " : lieu inconnu " .. objective.target
							)
						end
					end
				end
			end
			none(problems)
		end)
		it("ne donne et ne demande que des objets, villes et classes du jeu", function()
			local items, consumables, classes = {}, {}, {}
			for _, material in MaterialData.materials do
				items[material.id] = true
			end
			for _, consumable in ConsumableData.consumables do
				items[consumable.id] = true
				consumables[consumable.id] = true
			end
			for _, class in ClassData.classes do
				classes[class.id] = true
			end
			local problems, books = {}, 0
			eachEffect(function(effect, scene)
				if effect.item ~= nil and not items[effect.item] then
					table.insert(problems, scene .. " : objet inconnu " .. effect.item)
				end
				if effect.class ~= nil then
					books += 1
					if not classes[effect.class] then
						table.insert(problems, scene .. " : classe inconnue " .. effect.class)
					end
				end
			end)
			for _, quest in Recit.quests do
				for id in quest.reward.consumables or {} do
					if not consumables[id] then
						table.insert(problems, quest.id .. " : consommable inconnu " .. id)
					end
				end
				for _, objective in quest.objectives do
					if
						not quest.coming
						and objective.type == "gather"
						and not items[objective.target]
					then
						table.insert(
							problems,
							quest.id .. " : récolte inconnue " .. objective.target
						)
					end
				end
			end
			expect(books).to.equal(12)
			none(problems)
		end)
		it("garde des identifiants de récompense dans les bornes du profil", function()
			local seen, total = {}, 0
			for _, scene in Recit.scenes do
				for _, id in DialogueFlow.rewardIdsOf(scene) do
					expect(#id <= 64).to.equal(true)
					if not seen[id] then
						seen[id] = true
						total += 1
					end
				end
			end
			expect(total < 100).to.equal(true) -- le profil en garde 500 pour neuf chapitres
		end)
	end)

	describe("Récit - textes", function()
		it("tient dans le panneau, dans les deux langues", function()
			local problems = {}
			local function check(key, limit)
				for name, texts in Histoire do
					local text = texts[key]
					if text == nil then
						table.insert(problems, name .. " " .. key .. " : absent")
					elseif
						utf8.len(text) == nil
						or utf8.len(text) == 0
						or utf8.len(text) > limit
					then
						table.insert(
							problems,
							name .. " " .. key .. " : " .. utf8.len(text) .. " car."
						)
					end
				end
			end
			for _, scene in Recit.scenes do
				for _, node in scene.nodes do
					check(node.speaker, 40)
					check(node.text, MAX_TEXT)
					for _, choice in node.choices do
						check(choice.text, MAX_LABEL)
					end
				end
			end
			for _, quest in Recit.quests do
				check(quest.title, 40)
				for _, objective in quest.objectives do
					if not quest.coming then
						check(objective.label, 60)
					end
				end
			end
			for id, point in Recit.points do
				check("hist_lieu_" .. id, 40)
				check("hist_geste_" .. point.geste, 30)
			end
			for _, person in Recit.people do
				check("hist_salut_" .. person.id, MAX_TEXT)
			end
			none(problems)
		end)
		it("a les mêmes clés en français et en anglais, sans % parasite", function()
			for key, text in Histoire.fr do
				expect(type(Histoire.en[key])).to.equal("string")
				expect(string.sub(key, 1, 5)).to.equal("hist_")
				if Recit.textes.fr[key] ~= nil then
					expect(string.find(text .. Histoire.en[key], "%", 1, true)).to.equal(nil)
				end
			end
			for key in Histoire.en do
				expect(type(Histoire.fr[key])).to.equal("string")
			end
		end)
		it("ne laisse aucune réplique non traduite", function()
			local same = {}
			for key, text in Recit.textes.fr do
				if #text > 24 and text == Recit.textes.en[key] then
					table.insert(same, key)
				end
			end
			none(same)
		end)
		it(
			"ne dévoile rien de la suite : aucun titre des chapitres 2 à 8 dans les textes",
			function()
				local problems = {}
				for _, source in Suite.quests do
					for key, text in Histoire.fr do
						if text == source[3] then
							table.insert(problems, key .. " montre " .. source[1])
						end
					end
				end
				none(problems)
			end
		)
		it(
			"garde la suite côté serveur : le client ne charge que les chapitres écrits",
			function()
				for _, quest in part("Recit").quests do
					expect(quest.coming).to.equal(nil)
				end
				expect(#part("Recit").chapters).to.equal(2)
				if game ~= nil then
					return -- la lecture des fichiers se fait avec Lune
				end
				local fs = (require :: any)("@lune/fs")
				local problems = {}
				local function scan(folder)
					for _, name in fs.readDir(folder) do
						local path = folder .. "/" .. name
						if fs.isDir(path) then
							scan(path)
						elseif string.match(name, "%.lua$") then
							local source = fs.readFile(path)
							for _, quest in Suite.quests do
								-- Titre entre guillemets : une phrase ordinaire peut reprendre les mêmes mots.
								if string.find(source, '"' .. quest[3] .. '"', 1, true) then
									table.insert(problems, path .. " montre " .. quest[1])
								end
							end
						end
					end
				end
				scan("src/shared")
				scan("src/client")
				none(problems)
			end
		)
		it("ne prononce pas les mots réservés à plus tard", function()
			-- Vérité du monde (PD §3) : ces mots appartiennent aux chapitres suivants.
			local problems = {}
			for key, text in Histoire.fr do
				local lower = string.lower(text)
				for _, word in { "sceau ", "sceaux", "porteur", "séverin", "ysaline", "arrêtés" } do
					if string.find(lower, word, 1, true) and key ~= "hist_c1_haldren_d" then
						table.insert(problems, key .. " : " .. word)
					end
				end
			end
			none(problems)
		end)
	end)

	describe("Récit - drapeaux", function()
		it("écrit chaque drapeau là où le catalogue le dit, avec ses valeurs exactes", function()
			local written = {}
			eachEffect(function(effect, scene)
				if effect.kind == "setFlag" then
					expect(Drapeaux[effect.flag] ~= nil).to.equal(true)
					written[effect.flag] = written[effect.flag] or { scene = scene, values = {} }
					expect(written[effect.flag].scene).to.equal(scene)
					written[effect.flag].values[effect.value] = true
				end
			end)
			for flag, info in Drapeaux do
				local quest = Recit.byId[info.writtenIn]
				local chosen = false
				for _, objective in quest.objectives do
					chosen = chosen or (objective.type == "choose" and objective.target == flag)
				end
				expect(chosen).to.equal(true)
				if not quest.coming then
					local count = 0
					for value in written[flag].values do
						count += 1
						expect(table.find(info.values, value) ~= nil).to.equal(true)
					end
					expect(count).to.equal(#info.values)
				end
			end
			for _, quest in Recit.quests do
				for _, objective in quest.objectives do
					if objective.type == "choose" then
						expect(Drapeaux[objective.target].writtenIn).to.equal(quest.id)
					end
				end
			end
		end)
		it("relit chaque drapeau, aux endroits annoncés, avec des valeurs possibles", function()
			local readers = {}
			eachCondition(function(text, quest)
				local flag, value = string.match(text, "^!?flag:([%w_]+)=?(.*)$")
				if flag == nil or flag == "secret" then
					return
				end
				local info = Drapeaux[flag]
				expect(info ~= nil).to.equal(true)
				if value ~= "" then
					expect(table.find(info.values, value) ~= nil).to.equal(true)
				end
				readers[flag] = readers[flag] or {}
				readers[flag][quest] = true
				-- On ne relit pas un drapeau avant qu'il soit écrit.
				expect(Recit.order[quest] >= Recit.order[info.writtenIn]).to.equal(true)
			end)
			local problems = {}
			for flag, info in Drapeaux do
				local listed = {}
				for _, quest in info.readIn do
					listed[quest] = true
					if not (readers[flag] or {})[quest] then
						table.insert(problems, flag .. " n'est pas relu en " .. quest)
					end
				end
				for quest in readers[flag] or {} do
					if not listed[quest] then
						table.insert(
							problems,
							flag .. " est relu en " .. quest .. " sans être listé"
						)
					end
				end
				local later = false
				for _, quest in info.readIn do
					later = later or quest ~= info.writtenIn
				end
				if not later then
					table.insert(problems, flag .. " n'a aucune suite")
				end
			end
			none(problems)
		end)
		it(
			"offre une suite à chaque valeur : aucune quête vide quel que soit le choix",
			function()
				for _, quest in Recit.quests do
					-- Valeurs combinées des drapeaux lus par cette quête.
					local flags = {}
					for _, objective in quest.objectives do
						for _, text in objective.when or {} do
							local flag = string.match(text, "^!?flag:([%w_]+)")
							if flag ~= nil and not table.find(flags, flag) then
								table.insert(flags, flag)
							end
						end
					end
					local function try(index, chosen)
						if index > #flags then
							local open = 0
							for _, objective in quest.objectives do
								if DialogueTree.meets(objective.when, { flags = chosen }) then
									open += 1
								end
							end
							if open == 0 then
								error(quest.id .. " : vide pour un choix possible")
							end
							return
						end
						for _, value in Drapeaux[flags[index]].values do
							local next = table.clone(chosen)
							next[flags[index]] = value
							try(index + 1, next)
						end
					end
					try(1, {})
				end
			end
		)
	end)
end
