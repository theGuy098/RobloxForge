--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
-- Habitants du Val d'Aube : 43 personnes, leurs lieux, leurs journées, leurs voix et le budget téléphone.
local Data = Loader.load("data", "NpcValDAube")
local Lieux = Loader.load("data", "NpcValDAubeLieux")
local NpcLook = Loader.load("logic", "NpcLook")
local NpcLines = Loader.load("data", "NpcLines")
local Habitants = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.data.textes.Habitants)
	else require("../src/shared/data/textes/Habitants")
local ValDAube = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.ValDAube)
	else require("../src/shared/logic/npc/ValDAube")

return function()
	local KINDS = { "normal", "pluie", "fete" }
	local SLOTS = ValDAube.slots

	local function each(fn)
		for _, h in Data.habitants do
			fn(h)
		end
	end

	local function sleepSlots(id, kind)
		local day = ValDAube.day(id, kind)
		local count = 0
		for slot = 1, SLOTS do
			if day.acts[slot] == "dormir" then
				count += 1
			end
		end
		return count
	end

	describe("données", function()
		it("compte 43 habitants dont Haldren, la Doyenne et Nils", function()
			expect(#Data.habitants).to.equal(43)
			for _, id in { "val_daube_forgeron", "val_daube_doyenne", "val_daube_nils" } do
				expect(ValDAube.byId[id]).to.be.ok()
			end
		end)

		it("ne contient aucune incohérence (lieux, gabarits, liens, activités)", function()
			expect(table.concat(ValDAube.validate(), "\n")).to.equal("")
		end)

		it("n'a aucun doublon de nom ni d'identifiant", function()
			local names, ids = {}, {}
			each(function(h)
				expect(names[h.prenom]).never.to.be.ok()
				expect(ids[h.id]).never.to.be.ok()
				names[h.prenom], ids[h.id] = true, true
			end)
		end)

		it("ne donne aucune coordonnée à un habitant : seulement des noms de lieux", function()
			each(function(h)
				expect(h.x).never.to.be.ok()
				expect(h.z).never.to.be.ok()
				expect(Lieux.lieux[h.maison]).to.be.ok()
				expect(Lieux.lieux[h.travail]).to.be.ok()
			end)
		end)

		it("donne à chaque lieu une ancre de pose lisible par l'agent pose", function()
			for id, lieu in Lieux.lieux do
				local kind = string.match(lieu.ancre, "^(%a+):")
				expect(kind == "lot" or kind == "rue" or kind == "repere").to.equal(true)
				expect(Lieux.zones[lieu.zone] ~= nil).to.equal(true)
				expect(lieu.fr ~= "" and lieu.en ~= "").to.equal(true)
				expect(id ~= "").to.equal(true)
			end
		end)

		it("n'envoie personne dans un lieu interdit", function()
			each(function(h)
				for _, kind in KINDS do
					local day = ValDAube.day(h.id, kind)
					for slot = 1, SLOTS do
						expect(table.find(Lieux.interdits, day.places[slot])).never.to.be.ok()
					end
				end
			end)
		end)

		it("loge les gens d'un même toit sous un lien de famille ou de maison", function()
			local houses = {}
			each(function(h)
				houses[h.maison] = houses[h.maison] or {}
				table.insert(houses[h.maison], h.id)
			end)
			for house, members in houses do
				-- Chaque membre a un lien familial avec au moins un autre du même toit.
				if #members > 1 then
					for _, id in members do
						local linked = false
						for _, link in ValDAube.liensDe(id) do
							if Data.familial[link.rel] and table.find(members, link.id) ~= nil then
								linked = true
							end
						end
						expect(house .. ":" .. id .. ":" .. tostring(linked)).to.equal(
							house .. ":" .. id .. ":true"
						)
					end
				end
				expect(#members <= 6).to.equal(true)
			end
		end)
	end)

	describe("liens", function()
		it("se lisent des deux côtés avec le lien inverse", function()
			each(function(h)
				local links = ValDAube.liensDe(h.id)
				expect(#links >= 1).to.equal(true)
				for _, link in links do
					local back = false
					for _, other in ValDAube.liensDe(link.id) do
						if other.id == h.id and other.rel == Data.inverse[link.rel] then
							back = true
						end
					end
					expect(h.id .. " -> " .. link.id .. " : " .. tostring(back)).to.equal(
						h.id .. " -> " .. link.id .. " : true"
					)
				end
			end)
		end)
	end)

	describe("journées", function()
		it("donnent à chacun un lieu connu à chaque demi-heure, par tous les temps", function()
			each(function(h)
				for _, kind in KINDS do
					local day = ValDAube.day(h.id, kind)
					expect(#day.places).to.equal(SLOTS)
					for slot = 1, SLOTS do
						expect(Lieux.lieux[day.places[slot]] ~= nil).to.equal(true)
						expect(day.acts[slot] ~= "").to.equal(true)
					end
				end
			end)
		end)

		it("répondent à toute heure du jeu, même invalide, sans erreur", function()
			local id = "val_daube_forgeron"
			for _, clock in { 0, 0.49, 5, 12.5, 23.99, 24, -1, 100, 0 / 0, math.huge } do
				for _, kind in KINDS do
					local lieu = ValDAube.lieuAt(id, clock, kind)
					expect(lieu ~= nil).to.equal(true)
				end
			end
			expect(ValDAube.lieuAt("inconnu", 12, "normal")).never.to.be.ok()
		end)

		it("ne font dormir que dans un lit, et chez soi", function()
			each(function(h)
				for _, kind in KINDS do
					local day = ValDAube.day(h.id, kind)
					for slot = 1, SLOTS do
						if day.acts[slot] == "dormir" then
							expect(Lieux.lieux[day.places[slot]].lit).to.equal(true)
							expect(day.places[slot]).to.equal(h.maison)
						end
					end
				end
			end)
		end)

		it("ne font manger qu'à une table et travailler qu'à un poste", function()
			each(function(h)
				for _, kind in KINDS do
					local day = ValDAube.day(h.id, kind)
					for slot = 1, SLOTS do
						local lieu = Lieux.lieux[day.places[slot]]
						if day.acts[slot] == "manger" then
							expect(lieu.table).to.equal(true)
						elseif day.acts[slot] == "travailler" or day.acts[slot] == "vendre" then
							expect(lieu.travail).to.equal(true)
						end
					end
				end
			end)
		end)

		it("laissent six heures de sommeil, neuf aux enfants", function()
			each(function(h)
				for _, kind in KINDS do
					expect(sleepSlots(h.id, kind) >= 12).to.equal(true)
				end
				if h.classe == "enfant" then
					expect(sleepSlots(h.id, "normal") >= 18).to.equal(true)
				end
			end)
		end)

		it("endorment le village à deux heures du matin, sauf le veilleur", function()
			local awake = {}
			each(function(h)
				local _, act = ValDAube.lieuAt(h.id, 2.25, "normal")
				if act ~= "dormir" then
					table.insert(awake, h.cle)
				end
			end)
			expect(table.concat(awake, ",")).to.equal("mael")
		end)

		it("gardent les enfants au lit la nuit et hors de l'auberge le soir", function()
			each(function(h)
				if h.classe == "enfant" then
					for _, clock in { 20.5, 22, 23.5, 1, 3, 5 } do
						local lieu, act = ValDAube.lieuAt(h.id, clock, "normal")
						expect(act).to.equal("dormir")
						expect(lieu).to.equal(h.maison)
					end
				end
			end)
		end)

		it("ne demandent aucun trajet impossible, même d'un jour à l'autre", function()
			local failures = {}
			local limit = Lieux.slotMinutes
			each(function(h)
				for _, kind in KINDS do
					local day = ValDAube.day(h.id, kind)
					for slot = 1, SLOTS do
						local nextDay, nextSlot = day, slot + 1
						if slot == SLOTS then
							nextSlot = 1
							-- La nuit finie, le jour suivant peut être d'une autre sorte.
							for _, other in KINDS do
								local to = ValDAube.day(h.id, other).places[1]
								if ValDAube.travelMinutes(day.places[slot], to) > limit then
									table.insert(
										failures,
										h.cle .. " " .. kind .. ">" .. other .. " minuit"
									)
								end
							end
						else
							local from, to = day.places[slot], nextDay.places[nextSlot]
							if ValDAube.travelMinutes(from, to) > limit then
								table.insert(
									failures,
									("%s %s %d : %s -> %s (%.0f min)"):format(
										h.cle,
										kind,
										slot,
										from,
										to,
										ValDAube.travelMinutes(from, to)
									)
								)
							end
						end
					end
				end
			end)
			expect(table.concat(failures, "\n")).to.equal("")
		end)
	end)

	describe("pluie et fête", function()
		it("met les adultes à l'abri sous la pluie, sauf ceux qui l'aiment", function()
			local failures = {}
			each(function(h)
				local day = ValDAube.day(h.id, "pluie")
				for slot = 1, SLOTS do
					local lieu, act = Lieux.lieux[day.places[slot]], day.acts[slot]
					local covered = lieu.indoors or lieu.abri
					if
						not covered and (act == "travailler" or act == "vendre" or act == "veiller")
					then
						if not h.aimeLaPluie then
							table.insert(failures, h.cle .. " " .. slot .. " " .. day.places[slot])
						end
					end
				end
			end)
			expect(table.concat(failures, "\n")).to.equal("")
		end)

		it("laisse les enfants dehors sous la pluie, comme le plan l'écrit", function()
			local outside = 0
			each(function(h)
				if h.classe == "enfant" then
					local lieu = ValDAube.lieuAt(h.id, 16, "pluie")
					if not Lieux.lieux[lieu].indoors then
						outside += 1
					end
				end
			end)
			expect(outside >= 4).to.equal(true)
		end)

		it("rassemble le village sur la place le jour de fête, à midi", function()
			expect(#ValDAube.presents("place_village", 12.25, "fete") >= 25).to.equal(true)
			expect(#ValDAube.presents("place_village", 12.25, "normal") <= 4).to.equal(true)
		end)

		it("garde Haldren à sa forge le matin de fête", function()
			expect(ValDAube.lieuAt("val_daube_forgeron", 9, "fete")).to.equal("forge_atelier")
		end)

		it("donne à chaque sorte de jour un résultat différent pour le village", function()
			local differs = 0
			each(function(h)
				if ValDAube.lieuAt(h.id, 15, "normal") ~= ValDAube.lieuAt(h.id, 15, "fete") then
					differs += 1
				end
			end)
			expect(differs >= 30).to.equal(true)
		end)

		it("choisit le jour : la fête prime sur la pluie", function()
			expect(ValDAube.jourKind(true, true)).to.equal("fete")
			expect(ValDAube.jourKind(true, false)).to.equal("pluie")
			expect(ValDAube.jourKind(false, false)).to.equal("normal")
		end)
	end)

	describe("présence (sans boucle par habitant)", function()
		it("range chaque habitant dans le lieu que dit son horaire", function()
			for _, kind in KINDS do
				for _, clock in { 0, 3.5, 7, 12.25, 18.75, 23.5 } do
					local total = 0
					for id in Lieux.lieux do
						total += #ValDAube.presents(id, clock, kind)
					end
					expect(total).to.equal(#Data.habitants)
				end
			end
			each(function(h)
				local lieu = ValDAube.lieuAt(h.id, 10.25, "normal")
				expect(table.find(ValDAube.presents(lieu, 10.25, "normal"), h.id) ~= nil).to.equal(
					true
				)
			end)
		end)

		it(
			"donne un point par lieu, écarté par habitant, sans coordonnée écrite dans les données",
			function()
				local a = ValDAube.pointOf("lavoir", "val_daube_berthe")
				local b = ValDAube.pointOf("lavoir", "val_daube_fanchon")
				local again = ValDAube.pointOf("lavoir", "val_daube_berthe")
				expect(a.source).to.equal("zone")
				expect(a.x).to.equal(again.x)
				expect(a.x ~= b.x or a.z ~= b.z).to.equal(true)
				local zone = Lieux.zones.lavoir
				expect(math.sqrt((a.x - zone.x) ^ 2 + (a.z - zone.z) ^ 2) <= 12.5).to.equal(true)
				expect(ValDAube.pointOf("nulle_part", "x")).never.to.be.ok()
			end
		)

		it("préfère les points nommés posés par pose quand ils existent", function()
			ValDAube.setPoints({ maison_forge_1 = { x = 10, y = 70, z = 20, yaw = 1 } })
			local point = ValDAube.pointOf("maison_forge_1", "val_daube_nils")
			ValDAube.setPoints({})
			expect(point.source).to.equal("point")
			expect(point.x).to.equal(10)
			expect(point.z).to.equal(20)
		end)

		it("échelonne les départs", function()
			local a = ValDAube.startDelay("val_daube_nils", 20)
			expect(a >= 0 and a <= 20).to.equal(true)
			expect(a).to.equal(ValDAube.startDelay("val_daube_nils", 20))
			expect(a).never.to.equal(ValDAube.startDelay("val_daube_odile", 20))
		end)
	end)

	describe("budget téléphone", function()
		local function crowd()
			local list = {}
			for i, h in Data.habitants do
				table.insert(list, { id = h.id, distance = i * 6, visible = i % 3 ~= 0 })
			end
			return list
		end

		it("respecte le plafond d'animés et de simplifiés de chaque palier", function()
			for quality, caps in ValDAube.Budget.caps do
				local result = ValDAube.Budget.assign(crowd(), quality)
				expect(#result.animated <= caps.animated).to.equal(true)
				expect(#result.simple <= caps.simple).to.equal(true)
				expect(#result.animated + #result.simple + #result.absent).to.equal(#Data.habitants)
			end
		end)

		it("range chaque candidat une seule fois et laisse les lointains absents", function()
			local result = ValDAube.Budget.assign(crowd(), "bas")
			local seen = {}
			for _, group in { result.animated, result.simple, result.absent } do
				for _, id in group do
					expect(seen[id]).never.to.be.ok()
					seen[id] = true
				end
			end
			local far =
				ValDAube.Budget.assign({ { id = "a", distance = 900, visible = true } }, "haut")
			expect(far.absent[1]).to.equal("a")
			local hidden =
				ValDAube.Budget.assign({ { id = "b", distance = 80, visible = false } }, "haut")
			expect(hidden.absent[1]).to.equal("b")
		end)

		it("anime d'abord les plus proches, et les grands rôles à distance égale", function()
			local result = ValDAube.Budget.assign({
				{ id = "val_daube_mahaut", distance = 20, visible = true },
				{ id = "val_daube_nils", distance = 30, visible = true },
				{ id = "val_daube_bastien", distance = 10, visible = true },
			}, "bas")
			expect(result.animated[1]).to.equal("val_daube_nils")
			expect(result.animated[2]).to.equal("val_daube_bastien")
		end)

		it("simplifie ceux qui dépassent le rayon d'animation mais restent en vue", function()
			local result =
				ValDAube.Budget.assign({ { id = "c", distance = 90, visible = true } }, "moyen")
			expect(result.simple[1]).to.equal("c")
			expect(ValDAube.Budget.partsCap.simple < ValDAube.Budget.partsCap.animated).to.equal(
				true
			)
			expect(ValDAube.Budget.partsCap.animated <= NpcLook.maxParts).to.equal(true)
		end)

		it("donne le même résultat à chaque appel", function()
			local a = ValDAube.Budget.assign(crowd(), "moyen")
			local b = ValDAube.Budget.assign(crowd(), "moyen")
			expect(table.concat(a.animated, ",")).to.equal(table.concat(b.animated, ","))
			expect(table.concat(a.simple, ",")).to.equal(table.concat(b.simple, ","))
		end)
	end)

	describe("visages et tenues", function()
		local FEMALE_HAIR = {
			long = true,
			chignon = true,
			queue = true,
			tresse = true,
			carre = true,
			boucles = true,
			couettes = true,
		}
		local MALE_HAIR = {
			court = true,
			herisse = true,
			carre = true,
			boucles = true,
			queue = true,
			long = true,
			crete = true,
			couronne = true,
			chauve = true,
		}

		it("donne à chacun un visage et une tenue qu'aucun autre n'a", function()
			local seen = {}
			each(function(h)
				local s = h.signature
				local key = table.concat({
					s.hairStyle,
					table.concat(s.hair, "."),
					table.concat(s.cloth, "."),
					table.concat(s.accent, "."),
					s.headwear,
					s.beard,
					s.garment,
					table.concat(s.skin, "."),
				}, "|")
				expect(seen[key]).never.to.be.ok()
				seen[key] = h.cle
			end)
		end)

		it("choisit des coiffures qui existent pour le sexe de l'habitant", function()
			each(function(h)
				local set = if h.female then FEMALE_HAIR else MALE_HAIR
				expect(set[h.signature.hairStyle]).to.equal(true)
				if h.female then
					expect(h.signature.beard).to.equal("aucune")
				end
			end)
		end)

		it(
			"passe par NpcLook : la signature est respectée et le plafond de pièces tenu",
			function()
				each(function(h)
					local look = NpcLook.describe({
						id = h.id,
						role = "habitant",
						name = h.prenom,
						title = h.titre,
						female = h.female,
						place = "val_daube",
						look = { cloth = h.signature.cloth, legs = { 90, 80, 70 }, body = 1 },
						signature = h.signature,
					})
					expect(look.hairStyle).to.equal(h.signature.hairStyle)
					expect(look.headwear).to.equal(h.signature.headwear)
					expect(look.garment).to.equal(h.signature.garment)
					expect(look.skin[1]).to.equal(h.signature.skin[1])
					expect(#look.parts <= NpcLook.maxParts).to.equal(true)
				end)
			end
		)

		it("laisse l'apparence inchangée sans signature", function()
			local input = {
				id = "x1",
				role = "habitant",
				name = "Test",
				title = "Boulanger",
				look = { cloth = { 200, 200, 200 }, legs = { 90, 80, 70 }, body = 1 },
			}
			local a = NpcLook.describe(input)
			local b = NpcLook.describe(input)
			expect(a.hairStyle).to.equal(b.hairStyle)
			expect(#a.parts).to.equal(#b.parts)
		end)
	end)

	describe("voix", function()
		local FIELDS = { "nom", "signe", "detail", "sur", "apres" }
		local BANNED_IN_DAILY =
			{ "colosse", "colossus", "géant", "giant", "marque", "mark ", "éclat", "shard" }

		it("existent en français et en anglais pour chacun, avec les mêmes clés", function()
			for key in Habitants.fr do
				expect(Habitants.en[key] ~= nil).to.equal(true)
			end
			for key in Habitants.en do
				expect(Habitants.fr[key] ~= nil).to.equal(true)
			end
			each(function(h)
				for _, lang in { "fr", "en" } do
					for _, field in FIELDS do
						local text = Habitants[lang]["hab_" .. h.cle .. "_" .. field]
						expect(type(text) == "string" and text ~= "").to.equal(true)
					end
				end
			end)
		end)

		it(
			"comptent trois répliques du quotidien au moins, sans rien de la nuit de la fête",
			function()
				each(function(h)
					for _, lang in { "fr", "en" } do
						for i = 1, 3 do
							local text = Habitants[lang]["hab_" .. h.cle .. "_dit" .. i]
							expect(text ~= nil).to.equal(true)
							local lower = string.lower(text)
							for _, word in BANNED_IN_DAILY do
								expect(string.find(lower, word, 1, true)).never.to.be.ok()
							end
						end
					end
				end)
			end
		)

		it("ont une réplique sur un autre habitant, qui le nomme dans les deux langues", function()
			each(function(h)
				local other = ValDAube.byCle[h.parle]
				expect(other).to.be.ok()
				for _, lang in { "fr", "en" } do
					local text = Habitants[lang]["hab_" .. h.cle .. "_sur"]
					expect(string.find(text, other.prenom, 1, true) ~= nil).to.equal(true)
				end
			end)
		end)

		it(
			"changent après l'ouverture : la réplique d'après n'est pas celle du quotidien",
			function()
				each(function(h)
					for _, lang in { "fr", "en" } do
						local after = Habitants[lang]["hab_" .. h.cle .. "_apres"]
						for i = 1, 3 do
							expect(after).never.to.equal(
								Habitants[lang]["hab_" .. h.cle .. "_dit" .. i]
							)
						end
					end
				end)
			end
		)

		it("sont traduites : l'anglais n'est pas une copie du français", function()
			each(function(h)
				for _, field in { "detail", "sur", "apres", "dit1", "dit2", "dit3" } do
					local fr, en =
						Habitants.fr["hab_" .. h.cle .. "_" .. field],
						Habitants.en["hab_" .. h.cle .. "_" .. field]
					expect(fr).never.to.equal(en)
				end
			end)
		end)

		it("tiennent dans une bulle ou un panneau de téléphone", function()
			for key, text in Habitants.fr do
				expect(#text <= 280).to.equal(true)
				expect(#Habitants.en[key] <= 280).to.equal(true)
			end
		end)
	end)

	describe("secret d'auteur (plan §3)", function()
		-- Mots qu'aucun texte ni donnée joueur ne doit contenir avant le moment prévu. « sceau » : mot entier
		-- (« faisceau » est permis).
		local SECRET_WORDS =
			{ "ysaline", "séverin", "severin", "sorel", "apaisé", "apaise", "premier forgeron" }
		local SECRET_WHOLE = { "sceau", "sceaux", "seal", "seals" }

		local function leaks(text)
			local lower = string.lower(text)
			for _, word in SECRET_WORDS do
				if string.find(lower, word, 1, true) then
					return word
				end
			end
			for _, word in SECRET_WHOLE do
				if string.find(lower, "%f[%a]" .. word .. "%f[%A]") then
					return word
				end
			end
			return nil
		end

		it("n'apparaît dans aucune ligne des habitants", function()
			for key, text in Habitants.fr do
				expect(key .. ":" .. tostring(leaks(text))).to.equal(key .. ":nil")
			end
			for key, text in Habitants.en do
				expect(key .. ":" .. tostring(leaks(text))).to.equal(key .. ":nil")
			end
		end)

		it("retire les noms du plan des prénoms tirés au hasard", function()
			local banned = {
				Ysaline = true,
				["Séverin"] = true,
				Brune = true,
				Odile = true,
				Ombeline = true,
				Anatole = true,
				Gaspard = true,
			}
			for _, list in { NpcLines.femaleNames, NpcLines.maleNames } do
				for _, name in list do
					expect(name .. ":" .. tostring(banned[name])).to.equal(name .. ":nil")
				end
			end
		end)

		it("ne figure dans aucun fichier client, ni dans les fichiers des habitants", function()
			if game ~= nil then
				return
			end
			local fs = require("@lune/fs")
			local failures = {}
			local function scan(path)
				if fs.isDir(path) then
					for _, entry in fs.readDir(path) do
						scan(path .. "/" .. entry)
					end
				elseif string.match(path, "%.lua$") then
					local text = fs.readFile(path)
					local lower = string.lower(text)
					for _, word in { "ysaline", "séverin", "severin", "sorel" } do
						if string.find(lower, word, 1, true) then
							table.insert(failures, path .. " : " .. word)
						end
					end
				end
			end
			scan("src/client")
			for _, file in
				{
					"src/shared/data/NpcValDAube.lua",
					"src/shared/data/NpcValDAubeLieux.lua",
					"src/shared/data/NpcLines.lua",
					"src/shared/data/textes/Habitants.lua",
					"src/shared/logic/npc/ValDAube.lua",
				}
			do
				scan(file)
			end
			for _, file in
				{ "src/shared/data/NpcValDAube.lua", "src/shared/data/textes/Habitants.lua" }
			do
				local leak = leaks(fs.readFile(file))
				if leak ~= nil then
					table.insert(failures, file .. " : " .. leak)
				end
			end
			expect(table.concat(failures, "\n")).to.equal("")
		end)
	end)
end
