--!nocheck
-- Chapitres 2 et 3 joués de bout en bout, profil `tranche`, avec les repaires de la côte et des marais
-- (`repairesCote`) puis sans (remplaçants). Les vrais modules de logique et de données, services simulés, sur le
-- modèle de tests/ParcoursTranche. Contrôle : aucun objectif impossible, jamais plus de 5 minutes de chasse
-- d'affilée, aucun trajet de plus de 8 minutes sans retour rapide, niveaux demandés atteints, lieux au sec.
-- Durées estimées (marche à 16 studs/s) : `PARCOURS_DETAIL=1` les affiche. Lit le relief : pas dans Studio.
local HORS_ROBLOX = game == nil

return function()
	if not HORS_ROBLOX then
		return
	end
	local Loader = (require :: any)("./support/Loader")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
	local Recit = (require :: any)("../src/server/histoire/Chapitre2Recit")
	local Chapitre2 = (require :: any)("../src/server/histoire/Chapitre2")
	local Chapitre3 = (require :: any)("../src/server/histoire/Chapitre3")
	local Lieux = (require :: any)("../src/shared/data/histoire/Lieux")
	local Postes = (require :: any)("../src/shared/data/PostesValDAubeData")
	local StoryFlow = Loader.load("logic", "StoryFlow")
	local DialogueFlow = Loader.load("logic", "DialogueFlow")
	local DialogueTree = Loader.load("logic", "DialogueTree")
	local GameEventMap = Loader.load("logic", "GameEventMap")
	local DataSchema = Loader.load("logic", "DataSchema")
	local Progression = Loader.load("logic", "Progression")
	local ReperesMonstres = Loader.load("logic", "ReperesMonstres")
	local CarteRelief = Loader.load("logic", "CarteRelief")
	local Region = Loader.load("logic", "Region")
	local PlayerDefaults = Loader.load("data", "PlayerDefaults")
	local ProgressionData = Loader.load("data", "ProgressionData")
	local ReperesData = Loader.load("data", "ReperesMonstresData")
	local Routes = Loader.load("data", "ReperesMonstresRoutes")
	local Cote = Loader.load("data", "ReperesMonstresCote")
	local Retires = Loader.load("data", "monstres/retires")
	local GatherRegions = Loader.load("data", "GatherRegions")
	local MaterialData = Loader.load("data", "MaterialData")
	local NpcData = Loader.load("data", "NpcData")
	local Carte = Loader.load("data", "carte")
	local Galeries = (require :: any)("../src/server/donjons/GaleriesDuPhare")
	local Equilibrage = Loader.load("data", "monstres/equilibrage")

	local schema = DataSchema.new(PlayerDefaults)
	local progression = Progression.new(ProgressionData.xp)
	local reader = CarteRelief.new(Carte)
	local NOW = 1800000000
	local VAL = { x = -250, z = 7150 }
	local SPEED, FIGHT, SCENE, GESTURE, FORGE, DUNGEON = 16, 7, 25, 5, 90, 17 * 60
	local NEAR = 2000
	local LONG_WALK, LONG_HUNT = 8 * 60, 5 * 60
	local DETAIL = false
	pcall(function()
		DETAIL = (require :: any)("@lune/process").env.PARCOURS_DETAIL == "1"
	end)
	local profile = ServerConfig.profiles.tranche

	local function distance(a, b)
		return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
	end

	-- Bêtes posées par ReperesMonstresService : le Val, les routes, puis la côte et les marais avec leur drapeau.
	local worlds = {}
	local function betes(cote)
		if worlds[cote] then
			return worlds[cote]
		end
		local list = {}
		local function repaires(region)
			local placed = ReperesMonstres.placer(region, reader, nil, 4107)
			for _, repaire in placed do
				if not Retires.refuse(repaire.espece, repaire.id) then
					table.insert(list, {
						x = repaire.x,
						z = repaire.z,
						species = repaire.espece,
						level = repaire.niveau,
					})
				end
			end
			return #placed
		end
		repaires(ReperesData.regions.val_d_aube)
		for _, zone in if cote then Cote.avecRoutes() else Routes.zones do
			assert(Routes.zonePrete(zone), zone.id .. " : zone sans espèces prêtes")
			local region = table.clone(zone)
			region.especes = Routes.especesPretes(zone)
			assert(repaires(region) > 0, zone.id .. " : aucun repaire posé")
		end
		worlds[cote] = list
		return list
	end

	local function npcAt(id)
		for _, person in Recit.people do
			if person.id == id then
				local x, z = Lieux.position(person)
				return { x = x, z = z }
			end
		end
		local poste = Recit.postes[id]
		if poste ~= nil and NpcData.byId[id] ~= nil then
			return { x = poste.x, z = poste.z }
		end
		-- Haldren et les habitants du village.
		if string.sub(id, 1, 9) == "val_daube" then
			return { x = VAL.x, z = VAL.z }
		end
		return nil
	end

	local function play(options)
		local features = {}
		for flag in ServerConfig.features do
			features[flag] = table.find(profile.features, flag) ~= nil
		end
		features.repairesCote = options.cote
		local data = schema.default(NOW)
		-- Fin du chapitre 1 (ParcoursTranche, cas le plus faible) : la dernière conversation avec Haldren reste.
		data.level, data.xp = 26, 0
		data.storyFlags.cachette = options.cachette
		local done = {}
		for _, quest in Recit.quests do
			if quest.id == "c1_08" then
				break
			end
			done[quest.id] = true
		end
		data.mainQuest = { current = "c1_08", index = 4, count = 0, done = done }

		local game_ = {
			data = data,
			at = table.clone(VAL),
			seconds = 0,
			problems = {},
			walks = {},
			hunts = {},
			quests = {},
			chapters = {},
		}
		local extra = { secret = "1" }
		local ready = StoryFlow.readiness(features, profile)
		local beasts = betes(options.cote)
		local function problem(where, text)
			table.insert(game_.problems, where .. " : " .. text)
		end
		local function earn(amount)
			local result = progression.applyXp(data.level, data.xp, amount)
			data.unspentPoints += math.max(0, result.level - data.level) * PlayerDefaults.pointsPerLevel
			data.level, data.xp = result.level, result.xp
		end
		-- Expérience d'une bête de repaire (drapeau `combatsVal` : 0,75, comme ReperesMonstresService).
		local function prime(level)
			local part = if features.combatsVal then Equilibrage.combatsVal.experience else 1
			return math.floor(progression.monsterXp(data.level, level) * part)
		end
		local function current()
			local state = StoryFlow.load(Recit, data.mainQuest)
			local context = StoryFlow.contextOf(state, data, extra, ready)
			return StoryFlow.current(Recit, state, context), state, context
		end
		local function storyEvent(event)
			local changes = StoryFlow.apply(Recit, data, event, extra, ready)
			for _, change in changes do
				if change.kind == "questDone" then
					earn(change.reward.xp or 0)
				elseif change.kind == "chapterDone" then
					table.insert(game_.chapters, change.chapter)
					if change.chapter == "c1" then
						data.level, data.xp = 26, 239
					end
				end
			end
		end
		local function fact(name, payload)
			local made = assert(GameEventMap.plan(name, payload), "fait refusé : " .. name)
			for _, signal in made.quests do
				local event = StoryFlow.eventFrom(signal.name, signal.payload)
				if event then
					storyEvent(event)
				end
			end
		end
		local function walk(to, why)
			local seconds = distance(game_.at, to) / SPEED
			table.insert(game_.walks, { why = why, seconds = seconds })
			game_.seconds += seconds
			game_.at = { x = to.x, z = to.z }
		end

		local function grind(where)
			local from, kills, level = game_.seconds, 0, data.level
			while (current()).locked do
				local best, rate = nil, 0
				for _, beast in beasts do
					local r = prime(beast.level)
						/ (distance(game_.at, beast) / SPEED / 4 + FIGHT + 6)
					if r > rate then
						best, rate = beast, r
					end
				end
				if best == nil or kills >= 500 then
					problem(where, "niveau " .. (current()).quest.level .. " hors d'atteinte")
					return false
				end
				if kills == 0 then
					walk(best, "chasse " .. where)
				end
				kills += 1
				game_.at = { x = best.x, z = best.z }
				game_.seconds += FIGHT + 6
				earn(prime(best.level))
			end
			if kills > 0 then
				table.insert(game_.hunts, {
					where = where,
					from = level,
					kills = kills,
					seconds = game_.seconds - from,
				})
			end
			return true
		end

		local function playScene(scene)
			local sessions = DialogueFlow.newSessions()
			local clock, chosen = 0, {}
			local env = {
				now = NOW,
				isMaterial = function()
					return true
				end,
				isConsumable = function()
					return true
				end,
			}
			local function request()
				clock += 1
				local _, _, context = current()
				return {
					now = clock,
					context = context,
					player = { x = 0, y = 0, z = 0 },
					npc = { x = 0, y = 0, z = 0 },
					commit = function(tree, effects)
						local applied = DialogueFlow.applyEffects(data, tree, effects, env)
						if applied == nil then
							return false
						end
						earn(applied.xp)
						for flag in applied.flags do
							table.insert(chosen, flag)
						end
						return true
					end,
					refresh = function()
						local _, _, fresh = current()
						return fresh
					end,
				}
			end
			game_.seconds += SCENE
			local result = DialogueFlow.open(sessions, 1, scene, request())
			for _ = 1, 100 do
				local node = scene.nodes[sessions[1].state.nodeId]
				local open = {}
				for _, option in result.view.options do
					if option.index > 0 and not node.choices[option.index].later then
						table.insert(open, option.index)
					end
				end
				result = DialogueFlow.choose(
					sessions,
					1,
					open[math.min(options.choix, #open)],
					request()
				)
				for _, flag in chosen do
					storyEvent({ type = "choose", target = flag })
				end
				table.clear(chosen)
				if result.ended then
					storyEvent({ type = "scene", target = scene.id })
					-- Comme StoryService.bringBack.
					local retour = Lieux.retours[scene.id]
					local _, _, context = current()
					for _, choice in Recit.retours[scene.id] or {} do
						if retour == nil and DialogueTree.meets(choice.when, context) then
							retour = choice
						end
					end
					if retour then
						game_.at = { x = retour.x, z = retour.z }
					end
					return
				end
			end
			error(scene.id .. " : conversation sans fin")
		end

		local function step()
			storyEvent(nil)
			local now, state, context = current()
			if now == nil or now.coming then
				return false
			end
			if
				game_.quests[#game_.quests] == nil
				or game_.quests[#game_.quests].id ~= now.quest.id
			then
				table.insert(game_.quests, {
					id = now.quest.id,
					asked = now.quest.level,
					level = data.level,
					at = game_.seconds,
				})
			end
			if now.locked then
				return grind(now.quest.id)
			end
			local where = now.quest.id .. " étape " .. state.index
			local o = now.objective
			if o == nil then
				problem(where, "aucun objectif")
				return false
			end
			local before = state.index .. "/" .. state.count .. "/" .. tostring(state.current)
			local function spot()
				return StoryFlow.guideSpot(
					Recit,
					now.quest,
					state.index,
					now.count,
					context,
					npcAt,
					Lieux.position,
					Lieux.centres
				)
			end
			if o.type ~= "kill" and spot() == nil then
				problem(where, "rien à montrer (" .. o.type .. " " .. o.target .. ")")
				return false
			end
			if o.scene ~= nil then
				local id = o.at or o.target
				local point = Recit.points[id]
				local at
				if point then
					local x, z = Lieux.position(point)
					at = x and { x = x, z = z }
				else
					at = npcAt(id)
				end
				if at == nil then
					problem(where, "personne à " .. id)
					return false
				end
				walk(at, where)
				if not point then
					fact("npcConversation", { target = id })
				end
				playScene(StoryFlow.sceneAt(Recit, state, context, id))
			elseif o.type == "kill" then
				local best, bestDistance = nil, math.huge
				for _, beast in beasts do
					local d = distance(game_.at, beast)
					if d < bestDistance and (o.target == "*" or o.target == beast.species) then
						best, bestDistance = beast, d
					end
				end
				if best == nil or bestDistance > NEAR then
					problem(where, "aucune bête à portée (" .. o.target .. ")")
					return false
				end
				walk(best, where)
				game_.seconds += FIGHT
				earn(prime(best.level))
				fact("monsterKilled", { target = best.species, species = best.species })
			elseif o.type == "forge" then
				-- Le forgeron de l'anse tient une forge ; au village, l'enclume.
				local smith = npcAt("anse_aux_mouettes_forgeron")
				assert(#Postes.postes > 0, "aucun poste au village")
				walk(smith, where)
				if (data.materials.fer_brut or 0) < 1 or (data.materials.bois_cendre or 0) < 1 then
					problem(where, "pas de quoi forger dans le sac")
				end
				game_.seconds += FORGE
				fact("weaponForged", {})
			elseif o.type == "dungeon" then
				if o.target ~= Galeries.id or data.level < Galeries.levelMin then
					problem(where, "donjon fermé " .. o.target .. " au niveau " .. data.level)
					return false
				end
				walk(spot(), where)
				game_.seconds += DUNGEON
				fact("dungeonCleared", { target = o.target })
			else
				local name = ({
					reach = "placeReached",
					escort = "escortStep",
					interact = "objectUsed",
					rest = "restTaken",
					useMark = "markUsed",
				})[o.type]
				if name == nil then
					problem(where, "type non joué " .. o.type)
					return false
				end
				walk(spot(), where)
				game_.seconds += GESTURE
				if o.type == "escort" then
					fact(name, { target = o.target, value = o.path[now.count + 1] })
				else
					fact(name, { target = if o.path then o.path[now.count + 1] else o.target })
				end
			end
			local after = StoryFlow.load(Recit, data.mainQuest)
			if before == after.index .. "/" .. after.count .. "/" .. tostring(after.current) then
				problem(where, "n'avance pas (" .. o.type .. " " .. o.target .. ")")
				return false
			end
			return true
		end

		for _ = 1, 600 do
			if not step() or #game_.problems > 0 then
				break
			end
		end
		return game_
	end

	-- Allume la configuration de la tranche le temps d'un essai.
	local runs = {}
	local function partie(cote, choix, cachette)
		local key = tostring(cote) .. choix .. cachette
		if runs[key] then
			return runs[key]
		end
		local before = table.clone(ServerConfig.features)
		local had = ServerConfig.features.repairesCote
		local previous = ServerConfig.profile
		for flag in before do
			ServerConfig.features[flag] = table.find(profile.features, flag) ~= nil
		end
		ServerConfig.features.repairesCote = cote
		ServerConfig.profile = "tranche"
		local ok, result = pcall(play, { cote = cote, choix = choix, cachette = cachette })
		for flag, value in before do
			ServerConfig.features[flag] = value
		end
		ServerConfig.features.repairesCote = had
		ServerConfig.profile = previous
		assert(ok, result)
		if DETAIL then
			print("cas repaires", cote, "choix", choix, "heures", result.seconds / 3600)
			for _, q in result.quests do
				print(q.id, "demande", q.asked, "a", q.level, string.format("%.0f min", q.at / 60))
			end
			for _, h in result.hunts do
				print("chasse", h.where, h.kills, string.format("%.1f min", h.seconds / 60))
			end
			for _, w in result.walks do
				if w.seconds > 240 then
					print("trajet", w.why, string.format("%.1f min", w.seconds / 60))
				end
			end
			print("fin niveau", result.data.level, table.concat(result.problems, " | "))
		end
		runs[key] = result
		return result
	end

	local CAS = {
		{ choix = 1, cachette = "dite" },
		{ choix = 2, cachette = "tue" },
	}

	describe("Parcours des chapitres 2 et 3", function()
		for _, cote in { true, false } do
			local titre = if cote then "avec les repaires" else "sans les repaires (remplaçants)"

			it(
				titre .. " : jusqu'au bout, dans les deux branches, aucun objectif impossible",
				function()
					for _, cas in CAS do
						local run = partie(cote, cas.choix, cas.cachette)
						expect(table.concat(run.problems, " | ")).to.equal("")
						expect(table.concat(run.chapters, ",")).to.equal("c1,c2,c3")
					end
				end
			)

			it(titre .. " : ni chasse de plus de 5 minutes ni trajet de plus de 8", function()
				for _, cas in CAS do
					local run = partie(cote, cas.choix, cas.cachette)
					local slow = {}
					for _, w in run.walks do
						if w.seconds > LONG_WALK then
							table.insert(slow, w.why)
						end
					end
					for _, h in run.hunts do
						if h.seconds > LONG_HUNT then
							table.insert(slow, "chasse " .. h.where)
						end
					end
					expect(table.concat(slow, ", ")).to.equal("")
				end
			end)
		end

		it(
			"fait vraiment chasser sur la côte et dans les marais quand les repaires sont là",
			function()
				expect(#partie(true, 1, "dite").hunts > 0).to.equal(true)
			end
		)

		it("sans le drapeau, les routes et la Sylve seules restent posées", function()
			expect(#Cote.avecRoutes()).to.equal(#Routes.zones + #Cote.zones)
			expect(StoryFlow.readiness({ monstresVal = true }, profile).chasse_cote).to.equal(false)
			local ready = StoryFlow.readiness({ monstresVal = true, repairesCote = true }, profile)
			expect(ready.chasse_cote).to.equal(true)
		end)

		it("pose les lieux de l'histoire et les retours au sec", function()
			local wet = {}
			local function dry(name, x, z)
				local height, level = reader.sample(x, z)
				if level ~= nil and level > height then
					table.insert(wet, name)
				end
			end
			for _, chapitre in { Chapitre2, Chapitre3 } do
				for id, point in chapitre.points do
					if point.x then
						dry(id, point.x, point.z)
					end
				end
				for _, person in chapitre.gens do
					dry(person.id, person.x, person.z)
				end
				for id, list in chapitre.retours do
					for _, retour in list do
						dry("retour " .. id, retour.x, retour.z)
						local height = reader.sample(retour.x, retour.z)
						assert(math.abs(height - retour.y) < 4, "hauteur du retour " .. id)
					end
				end
			end
			expect(table.concat(wet, ", ")).to.equal("")
		end)

		it(
			"donne du bois et des herbes près de Mareval et de Croquevase, drapeau allumé",
			function()
				for id, town in
					{
						cote_des_brisants = { x = -27450, z = 1000 },
						basses_fanges = { x = 17250, z = 16600 },
					}
				do
					local region = GatherRegions.get(id)
					expect(region.drapeau).to.equal("repairesCote")
					for _, spot in region.spots do
						expect(distance(spot, town) < 600).to.equal(true)
						local height, level = reader.sample(spot.x, spot.z)
						expect(level == nil or level <= height).to.equal(true)
						expect(Region.regionAt(spot.x, spot.z)).to.equal(id)
					end
					for _, kind in region.kinds do
						for _, entry in kind.pool do
							assert(MaterialData.byId[entry.id], "matériau inconnu " .. entry.id)
						end
					end
				end
			end
		)
	end)
end
