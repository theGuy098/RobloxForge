--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
-- Monde local de la place : chaque service (forge, atelier, boutique, marché) a un PNJ dans une ville locale,
-- placé dans la ville, avec le bon moyen d'ouvrir la bonne page.
local NpcData = Loader.load("data", "NpcData")
local ContinentData = Loader.load("data", "ContinentData")
local WorldPlaces = Loader.load("logic", "WorldPlaces")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local KeyBindingData = Loader.load("data", "KeyBindingData")
local NpcMarcheData = Loader.load("data", "NpcMarcheData")
local Marche = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.Marche)
	else require("../src/shared/logic/npc/Marche")

-- Fichiers .lua sous `dir` (Lune seulement).
local function luaFiles(fs, dir, found)
	for _, entry in fs.readDir(dir) do
		local path = dir .. "/" .. entry
		if fs.isDir(path) then
			luaFiles(fs, path, found)
		elseif string.sub(entry, -4) == ".lua" then
			table.insert(found, path)
		end
	end
	return found
end

-- Longueur maximale d'un aller simple de ronde (studs) : petite ronde de 8 ou patrouille de 30.
local MAX_ROUND_LENGTH = 30

-- Hauteur moyenne d'un PNJ et portée de l'invite : le serveur accepte une action à PROMPT + tolérance studs.
local SERVICE_REACH = NpcData.promptDistance + NpcData.rangeTolerance

local function localPosition(npc)
	local place = NpcData.places[npc.place]
	return place.x + npc.x, place.z - ContinentData.start.z + npc.z
end

local function cityOf(npc)
	local place
	for _, start in NpcData.startPlaces do
		if start.id == npc.place then
			place = start
		end
	end
	if place == nil then
		return nil
	end
	return WorldPlaces.byId(false, place.cityId or place.id)
end

local function inCity(npc, city)
	local x, z = localPosition(npc)
	return (x - city.x) ^ 2 + (z - city.z) ^ 2 <= city.radius ^ 2
end

-- Page ouverte par le PNJ : "forge", "workshop", "shop" ou "market" (nil sans service).
local function pageOf(npc)
	if npc.forge then
		return "forge"
	elseif npc.service == "atelier" then
		return "workshop"
	elseif npc.service == "marche" then
		return "market"
	elseif npc.role == "marchand" then
		return "shop"
	end
	return nil
end

return function()
	describe("PNJ du monde local", function()
		it("quatre services, chacun avec un PNJ dans une ville du monde local", function()
			local found = {}
			for _, npc in NpcData.npcs do
				local page = pageOf(npc)
				local city = cityOf(npc)
				if page ~= nil and city ~= nil and inCity(npc, city) then
					found[page] = (found[page] or 0) + 1
				end
			end
			for _, page in { "forge", "workshop", "shop", "market" } do
				expect(found[page] ~= nil).to.equal(true)
			end
		end)

		it("une forge, un atelier et un marché dans la même ville que la boutique", function()
			-- Brèchemoulin et Anse-aux-Mouettes ont les quatre services à portée de marche.
			for _, cityId in { "anse_aux_mouettes", "brechemoulin" } do
				local pages = {}
				for _, npc in NpcData.npcs do
					local city = cityOf(npc)
					local page = pageOf(npc)
					if city ~= nil and city.id == cityId and page ~= nil then
						pages[page] = true
					end
				end
				for _, page in { "forge", "workshop", "shop", "market" } do
					expect(pages[page]).to.equal(true)
				end
			end
		end)

		it("chaque emplacement de marché est dans une ville locale et a son greffier", function()
			for cityId, spot in NpcData.marketSpots do
				local city = WorldPlaces.byId(false, cityId)
				expect(city ~= nil).to.equal(true)
				expect((spot.x - city.x) ^ 2 + (spot.z - city.z) ^ 2 <= city.radius ^ 2).to.equal(
					true
				)
				local clerk
				for _, npc in NpcData.npcs do
					local npcCity = cityOf(npc)
					if npc.service == "marche" and npcCity ~= nil and npcCity.id == cityId then
						clerk = npc
					end
				end
				expect(clerk ~= nil).to.equal(true)
				local x, z = localPosition(clerk)
				-- Derrière le comptoir : assez près pour que la touche du comptoir et celle du greffier coïncident.
				expect(math.sqrt((x - spot.x) ^ 2 + (z - spot.z) ^ 2) <= 2).to.equal(true)
			end
		end)

		it("les PNJ de départ tiennent dans le monde et sont distincts du centre", function()
			local seen = {}
			for _, start in NpcData.startPlaces do
				for _, npc in NpcData.npcs do
					if npc.place == start.id then
						expect(seen[npc.id]).to.equal(nil)
						seen[npc.id] = true
						local x, z = localPosition(npc)
						expect(math.abs(x) <= WorldPlaces.span(false) / 2).to.equal(true)
						expect(math.abs(z) <= WorldPlaces.span(false) / 2).to.equal(true)
						-- Un point regardé confondu avec la position donne une orientation dégénérée.
						expect(npc.faceX ~= npc.x or npc.faceZ ~= npc.z).to.equal(true)
					end
				end
			end
		end)

		it(
			"chaque réplique d'accueil des lieux de départ est traduite et identique à la version française",
			function()
				for _, start in NpcData.startPlaces do
					for _, npc in NpcData.npcs do
						-- Aussi les habitants du monde local (NpcHabitantsLocaux) : 16 PNJ de départ + 39 habitants.
						if npc.place == start.id then
							local node = npc.dialogue.start
							expect(node.textKey).to.equal("npc_hello_" .. npc.id)
							expect(Strings.has(node.textKey)).to.equal(true)
							expect(Strings.get(node.textKey)).to.equal(node.text)
							expect(type(StringsEn[node.textKey])).to.equal("string")
							expect(StringsEn[node.textKey] ~= node.text).to.equal(true)
						end
					end
				end
			end
		)

		it("les PNJ de service sont à portée de leur poste", function()
			expect(SERVICE_REACH >= 10).to.equal(true)
			for _, npc in NpcData.npcs do
				if npc.service ~= nil then
					expect(npc.role).to.equal("habitant")
				end
			end
		end)

		it(
			"les rondes des PNJ de départ sont courtes, partent du poste et se compilent",
			function()
				local count = 0
				for id, steps in NpcMarcheData.startRounds do
					count += 1
					local npc = NpcData.byId[id]
					expect(npc ~= nil).to.equal(true)
					-- Ni forgeron (poste fixe), ni PNJ de service : ils restent à leur comptoir.
					expect(npc.forge == true or npc.service ~= nil or npc.role == "marchand").to.equal(
						false
					)
					expect(steps[1].dx).to.equal(0)
					expect(steps[1].dz).to.equal(0)
					local points = {}
					for _, step in steps do
						expect(math.sqrt(step.dx ^ 2 + step.dz ^ 2) <= MAX_ROUND_LENGTH).to.equal(
							true
						)
						table.insert(
							points,
							{ x = npc.x + step.dx, z = npc.z + step.dz, pause = step.pause }
						)
					end
					local route = Marche.compile(points, 3.4, NpcMarcheData.roundTurnRate)
					expect(route.duration > 0).to.equal(true)
				end
				expect(count >= 4).to.equal(true)
			end
		)

		it("la touche de la seconde invite n'est prise par aucune action du client", function()
			local key, gamepad = NpcData.servicePrompt.key, NpcData.servicePrompt.gamepad
			-- Touches remappables, figées ou interdites.
			for _, action in KeyBindingData.actions do
				expect(action.defaultKey ~= key).to.equal(true)
			end
			for _, fixed in KeyBindingData.fixedKeys do
				for _, taken in fixed.keys do
					expect(taken ~= key and taken ~= gamepad).to.equal(true)
				end
			end
			for _, forbidden in KeyBindingData.forbiddenKeys do
				expect(forbidden.key ~= key).to.equal(true)
			end
			-- E est la touche de l'invite « Parler » du même PNJ.
			expect(key ~= "E").to.equal(true)
			if game ~= nil then
				return
			end
			-- Touches lues en dur dans le code client (combat, monture, Hud, menus...).
			local fs = (require :: any)("@lune/fs")
			for _, path in luaFiles(fs, "src/client", {}) do
				local source = fs.readFile(path)
				for _, name in { key, gamepad } do
					expect(string.find(source, "Enum.KeyCode." .. name .. "%f[%W]") == nil).to.equal(
						true
					)
				end
			end
		end)

		it(
			"les invites créées par NpcService portent les noms écoutés par le client",
			function()
				if game ~= nil then
					return
				end
				local fs = (require :: any)("@lune/fs")
				local service = fs.readFile("src/server/services/NpcService.lua")
				local hud = fs.readFile("src/client/ui/Hud.lua")
				local market = fs.readFile("src/client/ui/pages/MarketPage.lua")
				for _, name in { "ForgeOuvrir", "AtelierOuvrir" } do
					expect(string.find(service, name, 1, true) ~= nil).to.equal(true)
					expect(string.find(hud, name, 1, true) ~= nil).to.equal(true)
				end
				expect(string.find(service, "MarcheOuvrir", 1, true) ~= nil).to.equal(true)
				expect(string.find(market, "MarcheOuvrir", 1, true) ~= nil).to.equal(true)
			end
		)
	end)
end
