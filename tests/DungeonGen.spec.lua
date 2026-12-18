--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DungeonGen = Loader.load("logic", "DungeonGen")
local DungeonData = Loader.load("data", "DungeonData")
local Bestiary = Loader.load("data", "Bestiary")
local MaterialData = Loader.load("data", "MaterialData")

-- Signature textuelle complète d'un plan : deux plans identiques ont la même signature.
local function signature(plan)
	local parts = {}
	for _, room in plan.rooms do
		local monsters = {}
		for _, monster in room.monsters do
			table.insert(monsters, `{monster.species}@{monster.level}`)
		end
		table.insert(
			parts,
			`{room.id}:{room.kind}:{room.x},{room.z}:{room.w}x{room.d}:{table.concat(monsters, "+")}`
		)
	end
	for _, corridor in plan.corridors do
		table.insert(
			parts,
			`{corridor.from}>{corridor.to}:{corridor.x1},{corridor.z1},{corridor.x2},{corridor.z2}`
		)
	end
	return table.concat(parts, "|")
end

local function dungeon(index)
	return DungeonData.dungeons[index]
end

local function dungeonById(id)
	for _, def in DungeonData.dungeons do
		if def.id == id then
			return def
		end
	end
	return nil
end

local function zoneById(id)
	for _, zone in Bestiary.zones do
		if zone.id == id then
			return zone
		end
	end
	return nil
end

-- Génère un plan ou échoue avec le message du générateur.
local function planFor(index, seed, difficulty)
	local plan, reason = DungeonGen.generate(dungeon(index), seed, difficulty or "normal")
	if plan == nil then
		error(`génération impossible : {tostring(reason)}`)
	end
	return plan
end

local function kindCount(plan, kind)
	local n = 0
	for _, room in plan.rooms do
		if room.kind == kind then
			n += 1
		end
	end
	return n
end

local function roomById(plan, id)
	for _, room in plan.rooms do
		if room.id == id then
			return room
		end
	end
	return nil
end

local function totalMonsters(plan)
	local n = 0
	for _, room in plan.rooms do
		n += #room.monsters
	end
	return n
end

return function()
	describe("DungeonData", function()
		it("fournit au moins cinq donjons", function()
			expect(#DungeonData.dungeons >= 5).to.equal(true)
		end)

		it("valide chaque donjon sans aucun problème", function()
			for _, def in DungeonData.dungeons do
				expect(table.concat(DungeonGen.validateDefinition(def), " | ")).to.equal("")
			end
		end)

		it(
			"rattache chaque donjon à une zone réelle et à un boss réel de cette zone",
			function()
				for _, def in DungeonData.dungeons do
					local zone = zoneById(def.zone)
					expect(zone ~= nil).to.equal(true)
					local found = false
					for _, boss in zone.bosses do
						if boss.id == def.boss.id then
							found = true
						end
					end
					expect(found).to.equal(true)
				end
			end
		)

		it("reste dans les niveaux de sa zone", function()
			for _, def in DungeonData.dungeons do
				local zone = zoneById(def.zone)
				expect(def.levelMin >= zone.minLevel).to.equal(true)
				expect(def.levelMax <= zone.maxLevel).to.equal(true)
				expect(def.levelMin <= def.levelMax).to.equal(true)
			end
		end)

		it("prévoit un groupe de 3 à 5 joueurs", function()
			for _, def in DungeonData.dungeons do
				expect(def.playersMin).to.equal(3)
				expect(def.playersMax).to.equal(5)
			end
		end)

		it("vise une durée de 20 à 35 minutes", function()
			for _, def in DungeonData.dungeons do
				expect(def.targetMinutes.min >= 20).to.equal(true)
				expect(def.targetMinutes.max <= 35).to.equal(true)
			end
		end)

		it("a des tables de butin pour « normal » et « heroique »", function()
			for _, def in DungeonData.dungeons do
				expect(#def.loot.normal > 0).to.equal(true)
				expect(#def.loot.heroique > 0).to.equal(true)
			end
		end)

		it("n'utilise que des matériaux qui existent dans MaterialData", function()
			local known = {}
			for _, material in MaterialData.materials do
				known[material.id] = true
			end
			for _, def in DungeonData.dungeons do
				for _, difficulty in { "normal", "heroique" } do
					for _, entry in def.loot[difficulty] do
						expect(known[entry.material]).to.equal(true)
					end
				end
			end
		end)

		it("donne à « heroique » plus de récompense que « normal »", function()
			expect(
				DungeonData.difficulties.heroique.rewardMul
					> DungeonData.difficulties.normal.rewardMul
			).to.equal(true)
		end)

		it("ne référence que des énigmes connues", function()
			for _, def in DungeonData.dungeons do
				expect(DungeonData.puzzles[def.puzzle] ~= nil).to.equal(true)
			end
		end)
	end)

	describe("DungeonGen", function()
		it("génère un plan pour chaque donjon en difficulté normale", function()
			for index = 1, #DungeonData.dungeons do
				expect(planFor(index, "graine-test", "normal") ~= nil).to.equal(true)
			end
		end)

		it("génère un plan pour chaque donjon en difficulté héroïque", function()
			for index = 1, #DungeonData.dungeons do
				expect(planFor(index, "graine-test", "heroique") ~= nil).to.equal(true)
			end
		end)

		it("refuse une difficulté inconnue sans lever d'erreur", function()
			local plan, reason = DungeonGen.generate(dungeon(1), "x", "cauchemar")
			expect(plan).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
		end)

		it("refuse une définition invalide (zone inconnue)", function()
			local broken = {}
			for key, value in dungeon(1) do
				broken[key] = value
			end
			broken.zone = "zone_inexistante"
			local plan, reason = DungeonGen.generate(broken, "x", "normal")
			expect(plan).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
		end)

		it("est déterministe : même graine, même plan", function()
			for index = 1, #DungeonData.dungeons do
				local a = signature(planFor(index, "graine-stable", "normal"))
				local b = signature(planFor(index, "graine-stable", "normal"))
				expect(a).to.equal(b)
			end
		end)

		it("accepte une graine numérique et la traite comme son texte", function()
			local numeric = signature(planFor(1, 4242, "normal"))
			local text = signature(planFor(1, "4242", "normal"))
			expect(numeric).to.equal(text)
		end)

		it("produit des plans différents pour des graines différentes", function()
			local seen = {}
			local distinct = 0
			for seed = 1, 20 do
				local sig = signature(planFor(1, `graine-{seed}`, "normal"))
				if not seen[sig] then
					seen[sig] = true
					distinct += 1
				end
			end
			expect(distinct >= 15).to.equal(true)
		end)

		it("place entre 7 et 14 salles", function()
			for seed = 1, 60 do
				local plan = planFor(seed % 5 + 1, `bornes-{seed}`, "normal")
				expect(#plan.rooms >= 7).to.equal(true)
				expect(#plan.rooms <= 14).to.equal(true)
			end
		end)

		it("place l'entrée en première salle, avec la fonction « depart »", function()
			local plan = planFor(2, "entree", "normal")
			expect(plan.entrance).to.equal(plan.rooms[1].id)
			expect(plan.rooms[1].feature).to.equal("depart")
			expect(#plan.rooms[1].monsters).to.equal(0)
		end)

		it("termine le chemin principal par le boss, unique", function()
			for seed = 1, 40 do
				local plan = planFor(seed % 5 + 1, `boss-{seed}`, "normal")
				expect(plan.mainPath[#plan.mainPath]).to.equal(plan.boss)
				expect(kindCount(plan, "boss")).to.equal(1)
				expect(roomById(plan, plan.boss).kind).to.equal("boss")
			end
		end)

		it("donne au boss exactement son monstre, à son niveau maximal", function()
			local plan = planFor(1, "boss-monstre", "normal")
			local bossRoom = roomById(plan, plan.boss)
			expect(#bossRoom.monsters).to.equal(1)
			expect(bossRoom.monsters[1].boss).to.equal(true)
			expect(bossRoom.monsters[1].species).to.equal(dungeon(1).boss.id)
			expect(bossRoom.monsters[1].level).to.equal(dungeon(1).levelMax)
		end)

		it("garde un chemin principal d'au moins cinq salles", function()
			for seed = 1, 40 do
				local plan = planFor(seed % 5 + 1, `chemin-{seed}`, "normal")
				expect(#plan.mainPath >= 5).to.equal(true)
			end
		end)

		it("contient au moins une salle de repos avant le boss", function()
			for seed = 1, 80 do
				local plan = planFor(seed % 5 + 1, `repos-{seed}`, "normal")
				local rest = false
				for i, id in plan.mainPath do
					if i < #plan.mainPath and roomById(plan, id).feature == "repos" then
						rest = true
					end
				end
				expect(rest).to.equal(true)
			end
		end)

		it("fait croître la difficulté le long du chemin principal", function()
			for seed = 1, 60 do
				local plan = planFor(seed % 5 + 1, `danger-{seed}`, "normal")
				local last = -1
				for _, id in plan.mainPath do
					local danger = roomById(plan, id).danger
					expect(danger >= last).to.equal(true)
					last = danger
				end
			end
		end)

		it("n'utilise que des espèces de la zone pour les monstres ordinaires", function()
			local plan = planFor(4, "especes", "normal")
			local zone = zoneById(plan.zone)
			local allowed = {}
			for _, species in zone.species do
				allowed[species.id] = true
			end
			for _, room in plan.rooms do
				for _, monster in room.monsters do
					if not monster.boss then
						expect(allowed[monster.species]).to.equal(true)
					end
				end
			end
		end)

		it("donne à chaque salle d'énigme la mécanique du donjon", function()
			local plan = planFor(1, "enigme-donjon", "normal")
			for _, room in plan.rooms do
				if room.kind == "enigme" then
					expect(room.puzzle).to.equal(dungeon(1).puzzle)
				end
			end
		end)

		it("fait d'une salle de trésor un coffre sans combat obligatoire", function()
			local plan = planFor(3, "tresor", "normal")
			for _, room in plan.rooms do
				if room.kind == "tresor" then
					expect(room.feature).to.equal("coffre")
				end
			end
		end)

		it("n'utilise pas de salle d'élite pour un donjon qui n'en liste pas", function()
			-- Les souterrains de la Sylve n'ont pas de type « elite » : aucune salle d'élite ne doit y apparaître.
			for seed = 1, 60 do
				local plan = planFor(3, `sans-elite-{seed}`, "normal")
				expect(kindCount(plan, "elite")).to.equal(0)
			end
		end)

		it("respecte les effectifs de monstres de chaque salle", function()
			local plan = planFor(2, "effectifs", "normal")
			local rules = DungeonData.roomRules
			for _, room in plan.rooms do
				local rule = rules[room.kind]
				expect(#room.monsters >= rule.min).to.equal(true)
				expect(#room.monsters <= rule.max).to.equal(true)
			end
		end)

		it("ajoute des monstres en difficulté héroïque", function()
			local normal, heroic = 0, 0
			for seed = 1, 40 do
				normal += totalMonsters(planFor(1, `diff-{seed}`, "normal"))
				heroic += totalMonsters(planFor(1, `diff-{seed}`, "heroique"))
			end
			expect(heroic > normal).to.equal(true)
		end)

		it("relève les niveaux et la récompense en difficulté héroïque", function()
			local normal = planFor(1, "niveaux", "normal")
			local heroic = planFor(1, "niveaux", "heroique")
			expect(heroic.levelMax > normal.levelMax).to.equal(true)
			expect(heroic.rewardMul > normal.rewardMul).to.equal(true)
		end)

		it("garde chaque niveau de monstre dans la plage du donjon", function()
			for seed = 1, 30 do
				for _, difficulty in { "normal", "heroique" } do
					local plan = planFor(5, `niv-{seed}`, difficulty)
					for _, room in plan.rooms do
						for _, monster in room.monsters do
							expect(monster.level >= plan.levelMin).to.equal(true)
							expect(monster.level <= plan.levelMax).to.equal(true)
						end
					end
				end
			end
		end)

		it("place des salles disjointes dont les tailles restent dans les bornes", function()
			for seed = 1, 40 do
				local plan = planFor(seed % 5 + 1, `geo-{seed}`, "normal")
				local def = dungeon(seed % 5 + 1)
				for _, room in plan.rooms do
					expect(room.w >= def.roomSize.min).to.equal(true)
					expect(room.w <= def.roomSize.max).to.equal(true)
					expect(room.d >= def.roomSize.min).to.equal(true)
					expect(room.d <= def.roomSize.max).to.equal(true)
				end
			end
		end)

		it("ne met que des couloirs rectilignes", function()
			for seed = 1, 40 do
				local plan = planFor(seed % 5 + 1, `axes-{seed}`, "normal")
				for _, corridor in plan.corridors do
					expect(corridor.x1 == corridor.x2 or corridor.z1 == corridor.z2).to.equal(true)
				end
			end
		end)

		it("ne laisse aucun cul-de-sac hors trésor et boss", function()
			for seed = 1, 80 do
				local plan = planFor(seed % 5 + 1, `cds-{seed}`, "normal")
				local degree = {}
				for _, room in plan.rooms do
					degree[room.id] = 0
				end
				for _, corridor in plan.corridors do
					degree[corridor.from] += 1
					degree[corridor.to] += 1
				end
				for _, room in plan.rooms do
					if room.id ~= plan.entrance and degree[room.id] == 1 then
						expect(room.kind == "tresor" or room.kind == "boss").to.equal(true)
					end
				end
			end
		end)

		it("rend toutes les salles accessibles depuis l'entrée", function()
			for seed = 1, 50 do
				local plan = planFor(seed % 5 + 1, `acces-{seed}`, "normal")
				local adjacency = {}
				for _, room in plan.rooms do
					adjacency[room.id] = {}
				end
				for _, corridor in plan.corridors do
					table.insert(adjacency[corridor.from], corridor.to)
					table.insert(adjacency[corridor.to], corridor.from)
				end
				local reached = { [plan.entrance] = true }
				local queue = { plan.entrance }
				local head = 1
				while head <= #queue do
					for _, neighbour in adjacency[queue[head]] do
						if not reached[neighbour] then
							reached[neighbour] = true
							table.insert(queue, neighbour)
						end
					end
					head += 1
				end
				expect(#queue).to.equal(#plan.rooms)
				expect(reached[plan.boss]).to.equal(true)
			end
		end)

		it("ne laisse aucune salle vide, sauf repos, entrée et boss sans monstre", function()
			for seed = 1, 60 do
				local plan = planFor(seed % 5 + 1, `vide-{seed}`, "normal")
				for _, room in plan.rooms do
					local ok = #room.monsters > 0 or room.feature ~= nil
					expect(ok).to.equal(true)
				end
			end
		end)

		it(
			"valide sans problème les 200 graines (connexité, chevauchement, boss, bornes)",
			function()
				local problems = {}
				for seed = 1, 200 do
					local index = seed % 5 + 1
					local difficulty = if seed % 2 == 0 then "normal" else "heroique"
					local plan, reason =
						DungeonGen.generate(dungeon(index), `test200-{seed}`, difficulty)
					if plan == nil then
						table.insert(problems, `graine {seed} : {tostring(reason)}`)
					else
						for _, problem in DungeonGen.validate(plan) do
							table.insert(problems, `graine {seed} ({plan.dungeonId}) : {problem}`)
						end
					end
				end
				expect(table.concat(problems, " | ")).to.equal("")
			end
		)

		it("reste déterministe sur les 200 graines de référence", function()
			for seed = 1, 200, 25 do
				local index = seed % 5 + 1
				local a = signature(planFor(index, `test200-{seed}`, "normal"))
				local b = signature(planFor(index, `test200-{seed}`, "normal"))
				expect(a).to.equal(b)
			end
		end)

		it("valide la disposition : aucun chevauchement de salles", function()
			for seed = 1, 40 do
				local plan = planFor(seed % 5 + 1, `ov-{seed}`, "normal")
				local rooms = plan.rooms
				for i = 1, #rooms do
					for j = i + 1, #rooms do
						local a, b = rooms[i], rooms[j]
						local overlap = math.abs(a.x - b.x) < (a.w + b.w) / 2
							and math.abs(a.z - b.z) < (a.d + b.d) / 2
						expect(overlap).to.equal(false)
					end
				end
			end
		end)

		it("renvoie une liste vide pour un plan valide", function()
			local plan = planFor(1, "valide", "normal")
			expect(#DungeonGen.validate(plan)).to.equal(0)
		end)

		it("détecte un chevauchement de salles", function()
			local plan = planFor(1, "chevauchement", "normal")
			local a, b = plan.rooms[1], plan.rooms[2]
			local originalX, originalZ = b.x, b.z
			b.x = a.x
			b.z = a.z
			local problems = DungeonGen.validate(plan)
			b.x = originalX
			b.z = originalZ
			expect(#problems > 0).to.equal(true)
		end)

		it("détecte une salle vide sans fonction", function()
			local plan = planFor(1, "vide-detect", "normal")
			local room = nil
			for _, candidate in plan.rooms do
				if candidate.kind == "combat" then
					room = candidate
				end
			end
			expect(room ~= nil).to.equal(true)
			local saved = room.monsters
			room.monsters = {}
			local problems = table.concat(DungeonGen.validate(plan), " | ")
			room.monsters = saved
			expect(string.find(problems, "salle vide", 1, true) ~= nil).to.equal(true)
		end)

		it("détecte un plan dont une salle est coupée du reste", function()
			local plan = planFor(1, "coupe", "normal")
			local saved = plan.corridors
			plan.corridors = {}
			local problems = table.concat(DungeonGen.validate(plan), " | ")
			plan.corridors = saved
			expect(string.find(problems, "inaccessible", 1, true) ~= nil).to.equal(true)
		end)

		it("détecte l'absence de salle de repos avant le boss", function()
			local plan = planFor(1, "sans-repos", "normal")
			local saved = {}
			for _, room in plan.rooms do
				if room.feature == "repos" then
					table.insert(saved, { room = room, feature = room.feature })
					room.feature = nil
					room.monsters =
						{ { species = "gelatin", level = 10, elite = false, boss = false } }
				end
			end
			local problems = table.concat(DungeonGen.validate(plan), " | ")
			for _, entry in saved do
				entry.room.feature = entry.feature
				entry.room.monsters = {}
			end
			expect(string.find(problems, "repos", 1, true) ~= nil).to.equal(true)
		end)

		it("détecte un plan absent", function()
			expect(#DungeonGen.validate(nil) > 0).to.equal(true)
		end)
	end)
end
