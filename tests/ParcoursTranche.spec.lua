--!nocheck
-- Un joueur neuf, profil `tranche` : tutoriel, prologue, chapitre 1. Les vrais modules de logique et de données ; les
-- services sont simulés (mêmes faits que GameEvents, mêmes effets de scène). Chaque objectif doit être faisable avec
-- ce qui tourne : habitant ou point posé, bête d'un vrai repaire, gisement, matières de la forge, lieu à portée.
-- Les durées sont des estimations (marche à 16 studs/s, combat, scènes) : `PARCOURS_DETAIL=1` les affiche.
-- Lit les sources et le relief : ne tourne pas dans Studio.
local HORS_ROBLOX = game == nil

return function()
	if not HORS_ROBLOX then
		return
	end
	local Loader = (require :: any)("./support/Loader")
	local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")
	local Recit = (require :: any)("../src/server/histoire/Chapitre2Recit")
	local Lieux = (require :: any)("../src/shared/data/histoire/Lieux")
	local ValDAube = (require :: any)("../src/shared/data/NpcValDAube")
	local Postes = (require :: any)("../src/shared/data/PostesValDAubeData")
	local StoryFlow = Loader.load("logic", "StoryFlow")
	local DialogueFlow = Loader.load("logic", "DialogueFlow")
	local QuestFlow = Loader.load("logic", "QuestFlow")
	local TutorialPlan = Loader.load("logic", "TutorialPlan")
	local GameEventMap = Loader.load("logic", "GameEventMap")
	local DataSchema = Loader.load("logic", "DataSchema")
	local Progression = Loader.load("logic", "Progression")
	local ForgeGestes = Loader.load("logic", "ForgeGestes")
	local Forge = Loader.load("logic", "Forge")
	local Books = Loader.load("logic", "Books")
	local Classes = Loader.load("logic", "Classes")
	local ReperesMonstres = Loader.load("logic", "ReperesMonstres")
	local GatherSpots = Loader.load("logic", "GatherSpots")
	local CarteRelief = Loader.load("logic", "CarteRelief")
	local Region = Loader.load("logic", "Region")
	local Equilibrage = Loader.load("data", "monstres/equilibrage")
	local TutorialData = Loader.load("data", "TutorialData")
	local PlayerDefaults = Loader.load("data", "PlayerDefaults")
	local ProgressionData = Loader.load("data", "ProgressionData")
	local ClassData = Loader.load("data", "ClassData")
	local EquipmentData = Loader.load("data", "EquipmentData")
	local WeaponCatalog = Loader.load("data", "WeaponCatalog")
	local ReperesData = Loader.load("data", "ReperesMonstresData")
	local Retires = Loader.load("data", "monstres/retires")
	local GatherRegions = Loader.load("data", "GatherRegions")
	local NpcData = Loader.load("data", "NpcData")
	local Carte = Loader.load("data", "carte")
	local Routes = Loader.load("data", "ReperesMonstresRoutes")
	local DONJONS = {
		cave_qui_respire = Loader.load("data", "donjons/CaveQuiRespire"),
		souterrains_de_la_sylve = (require :: any)("../src/server/donjons/SouterrainsDeLaSylve"),
		galeries_du_phare = (require :: any)("../src/server/donjons/GaleriesDuPhare"),
	}

	local schema = DataSchema.new(PlayerDefaults)
	local progression = Progression.new(ProgressionData.xp)
	local NOW = 1800000000
	local SPAWN = { x = -250, z = 7150 } -- arrivée du Val d'Aube (ReperesMonstresData : `arrivees`)
	local SPEED = 16 -- marche Roblox, studs par seconde
	local FIGHT, SCENE, GESTURE, FORGE, GATHER = 6, 25, 5, 90, 4 -- secondes (estimations)
	local DUNGEON = 17 * 60 -- visite de la Cave (docs/reprise/branchement/boss.md)
	-- Au-delà, l'objectif n'est pas « à portée » : chasser et récolter se fait près de là où l'histoire se passe.
	local NEAR = 2000
	local DETAIL = false
	pcall(function()
		DETAIL = (require :: any)("@lune/process").env.PARCOURS_DETAIL == "1"
	end)

	local profile = ServerConfig.profiles.tranche
	-- Les deux cas : repaires et bois hors du Val éteints, puis allumés.
	local function drapeaux(routes)
		local features = {}
		for flag in ServerConfig.features do
			features[flag] = table.find(profile.features, flag) ~= nil
		end
		features.repairesRoute, features.repairesSylve = routes, routes
		return features
	end

	local function distance(a, b)
		return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
	end

	-- Le monde posé par la tranche, calculé une fois par cas : repaires et gisements sur le vrai relief.
	local worlds = {}
	local function monde(routes)
		if worlds[routes] then
			return worlds[routes]
		end
		local reader = CarteRelief.new(Carte)
		local beasts, nodes = {}, {}
		local function repaires(region)
			for _, repaire in ReperesMonstres.placer(region, reader, nil, 4107) do
				if not Retires.refuse(repaire.espece, repaire.id) then
					table.insert(beasts, {
						x = repaire.x,
						z = repaire.z,
						species = repaire.espece,
						level = repaire.niveau,
					})
				end
			end
		end
		local function gisements(id, around)
			local region = GatherRegions.get(id)
			for _, spot in region.spots or {} do
				table.insert(nodes, { x = spot.x, z = spot.z, kind = spot.kind })
			end
			local ctx =
				{ reader = reader, region = region, regionAt = Region.regionAt, seed = "Orrevane" }
			for _, c in GatherSpots.cellsAround(region, around.x, around.z, 900) do
				for _, node in GatherSpots.cell(ctx, c[1], c[2]) do
					table.insert(nodes, node)
				end
			end
		end
		repaires(ReperesData.regions.val_d_aube)
		gisements("val_d_aube", SPAWN)
		if routes then
			-- Comme ReperesMonstresService.preparerRoutes : les seules espèces prêtes, fiches de la zone ajoutées.
			for _, zone in Routes.zones do
				assert(Routes.zonePrete(zone), zone.id .. " : zone sans espèces prêtes")
				local region = table.clone(zone)
				region.especes = Routes.especesPretes(zone)
				for _, id in region.especes do
					if ReperesData.especes[id] == nil then
						ReperesData.especes[id] = zone.fiches[id]
					end
				end
				repaires(region)
			end
			gisements("marches_sylvestres", { x = -1000, z = -10750 })
		end
		worlds[routes] = { beasts = beasts, nodes = nodes }
		return worlds[routes]
	end

	local function nearest(list, from, accept)
		local best, bestDistance = nil, math.huge
		for _, item in list do
			if accept(item) and distance(from, item) < bestDistance then
				best, bestDistance = item, distance(from, item)
			end
		end
		return best, bestDistance
	end

	-- Où est un personnage : le récit, les habitants du village, puis les postes du récit.
	local function npcAt(id)
		for _, person in Recit.people do
			if person.id == id then
				local x, z = Lieux.position(person)
				return { x = x, z = z }
			end
		end
		for _, person in ValDAube.habitants do
			if person.id == id then
				return { x = SPAWN.x, z = SPAWN.z }
			end
		end
		local poste = Recit.postes[id]
		if poste ~= nil and NpcData.byId[id] ~= nil then
			return { x = poste.x, z = poste.z }
		end
		return nil
	end

	local function placeAt(spot)
		return Lieux.position(spot)
	end

	-- Une partie : profil neuf, position, chronomètre. `save` et `resume` jouent la déconnexion.
	local function newGame(tutorialData, features)
		local data = schema.default(NOW)
		local game_ = {
			data = data,
			at = table.clone(SPAWN),
			seconds = 0,
			marks = {},
			problems = {},
			long = {},
			grind = {},
			dungeons = {},
			starts = {},
			chapters = {},
			-- Déconnexions en pleine scène : scène -> nombre de réponses données avant de quitter.
			quits = nil,
			interrupted = false,
		}
		local routes = features.repairesSylve == true
		local extra = { secret = "1" }
		local ready = StoryFlow.readiness(features, profile)
		local plan = TutorialPlan.new(tutorialData, data.tutorial, function()
			return game_.seconds
		end)
		local quest = QuestFlow.mainFromSaved(nil, 1)
		local regles = ForgeGestes.new(nil)
		local serial = 0

		local function mark(name)
			game_.marks[name] = game_.marks[name] or game_.seconds
		end
		local function earn(amount)
			local result = progression.applyXp(data.level, data.xp, amount)
			if result.level > data.level then
				mark("niveau")
				data.unspentPoints += (result.level - data.level) * PlayerDefaults.pointsPerLevel
			end
			data.level, data.xp = result.level, result.xp
		end
		local function reward(r)
			earn(r.xp or 0)
			for id, count in r.materials or {} do
				data.materials[id] = (data.materials[id] or 0) + count
			end
			for id, count in r.consumables or {} do
				data.consumables[id] = (data.consumables[id] or 0) + count
			end
		end
		local function current()
			local state = StoryFlow.load(Recit, data.mainQuest)
			local context = StoryFlow.contextOf(state, data, extra, ready)
			return StoryFlow.current(Recit, state, context), state, context
		end
		local function storyEvent(event)
			local changes, moved = StoryFlow.apply(Recit, data, event, extra, ready)
			for _, change in changes do
				if change.kind == "questDone" then
					reward(change.reward)
				elseif change.kind == "chapterDone" then
					table.insert(game_.chapters, change.chapter)
					mark("fin_" .. change.chapter)
				end
			end
			return moved
		end
		local function tutorial(name, payload)
			local outcome = QuestFlow.apply(
				{ plan = plan, mainQuest = quest },
				name,
				payload,
				{ tutorialData = tutorialData }
			)
			if outcome.accepted then
				reward(outcome.reward)
				data.tutorial = plan:serialize()
			end
		end
		-- Un fait de jeu, comme GameEvents.emit : le tutoriel et l'histoire le reçoivent.
		local function fact(name, payload)
			local made = assert(GameEventMap.plan(name, payload), "fait refusé : " .. name)
			for _, signal in made.quests do
				tutorial(signal.name, signal.payload)
				local event = StoryFlow.eventFrom(signal.name, signal.payload)
				if event then
					storyEvent(event)
				end
			end
		end

		local function walk(to, why)
			local d = distance(game_.at, to)
			if d / SPEED > 120 then
				table.insert(game_.long, { why = why, seconds = d / SPEED, at = game_.seconds })
			end
			game_.seconds += d / SPEED
			game_.at = { x = to.x, z = to.z }
		end

		-- Expérience d'une bête de repaire (drapeau `combatsVal` : 0,75, comme ReperesMonstresService).
		local function prime(level)
			local part = if features.combatsVal then Equilibrage.combatsVal.experience else 1
			return math.floor(progression.monsterXp(data.level, level) * part)
		end

		local function fight(beast)
			walk(beast, "chasse")
			game_.seconds += FIGHT
			mark("combat")
			tutorial("attacked")
			tutorial("dodged")
			earn(prime(beast.level))
			fact("monsterKilled", { target = beast.species, species = beast.species })
			fact("lootCollected")
		end

		-- Verrou de niveau : la meilleure bête des repaires, autant de fois qu'il faut.
		local function grind()
			local from, kills, level = game_.seconds, 0, data.level
			while (current()).locked do
				local best, rate = nil, 0
				for _, beast in monde(routes).beasts do
					local r = prime(beast.level)
						/ (distance(game_.at, beast) / SPEED / 4 + FIGHT + 6)
					if r > rate then
						best, rate = beast, r
					end
				end
				if best == nil or kills >= 4000 then
					table.insert(game_.problems, "verrou de niveau sans expérience à gagner")
					return false
				end
				if kills == 0 then
					walk(best, "chasse pour le niveau " .. tostring((current()).quest.level))
				end
				kills += 1
				game_.at = { x = best.x, z = best.z }
				game_.seconds += FIGHT + 6
				earn(prime(best.level))
			end
			if kills > 0 then
				table.insert(
					game_.grind,
					{ from = level, to = data.level, kills = kills, seconds = game_.seconds - from }
				)
			end
			return true
		end

		local function playScene(scene)
			local sessions = DialogueFlow.newSessions()
			local clock, chosen, books =
				0, {}, Books.new({
					changeCooldownSeconds = ClassData.changeCooldownSeconds,
					commonBookPrice = ClassData.commonBookPrice,
					maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
				}, Classes.new(ClassData, ProgressionData.stats.affinity))
			local env = {
				now = NOW,
				isMaterial = function()
					return true
				end,
				isConsumable = function()
					return true
				end,
				books = books,
				newId = function()
					serial += 1
					return "livre_" .. serial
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
			for answered = 1, 100 do
				local node = scene.nodes[sessions[1].state.nodeId]
				local index
				for _, option in result.view.options do
					if option.index > 0 and not node.choices[option.index].later then
						index = option.index
						break
					end
				end
				result = DialogueFlow.choose(sessions, 1, index, request())
				for _, flag in chosen do
					storyEvent({ type = "choose", target = flag })
				end
				table.clear(chosen)
				if result.ended then
					storyEvent({ type = "scene", target = scene.id })
					local retour = Lieux.retours[scene.id]
					if retour then
						game_.at = { x = retour.x, z = retour.z }
					end
					return
				end
				-- On quitte après une réponse de plus à chaque retour : toute coupure possible est essayée.
				if game_.quits and answered >= (game_.quits[scene.id] or 1) then
					game_.quits[scene.id] = answered + 1
					game_.interrupted = true
					return
				end
			end
			error(scene.id .. " : conversation sans fin")
		end

		local function problem(where, text)
			table.insert(game_.problems, where .. " : " .. text)
		end

		local function forge(where)
			local lame = {
				arme = "epees",
				metal = "fer_brut",
				coeur = "bois_cendre",
				manche = "bois_cendre",
				chauffe = "vif",
				frappe = "etirer",
				feu = "eau",
				plongee = "fil",
				finition = "polir",
			}
			if not ForgeGestes.payable(lame, data.materials) then
				return problem(where, "pas de quoi forger dans le sac")
			end
			local enclume = false
			for _, poste in Postes.postes do
				enclume = enclume or poste.id == "enclume"
			end
			if not enclume then
				return problem(where, "aucune enclume au village")
			end
			serial += 1
			local result = regles.forger(data, lame, {
				forge = Forge.new(EquipmentData),
				effective = 1,
				weapons = WeaponCatalog.weapons,
				rng = function()
					return 0.5
				end,
				uid = function()
					return "lame-" .. serial
				end,
				artisan = "Essai",
				jour = 1,
				lieu = "val_daube",
				nom = "Essai",
			})
			if not result.ok then
				return problem(where, "forge refusée " .. tostring(result.raison))
			end
			game_.seconds += FORGE
			mark("arme")
			fact("weaponForged", {})
			data.equippedWeaponId = result.itemId
			tutorial("itemEquipped")
		end

		-- Ce que le joueur fait sans qu'on le lui demande : les gestes du tutoriel dès qu'ils sont possibles.
		local function habits()
			tutorial("moved")
			tutorial("cameraMoved")
			tutorial("inventoryOpened")
			tutorial("mapOpened")
			if (data.consumables.potion_soin or 0) > 0 then
				tutorial("potionUsed")
			end
		end

		-- Un pas : un objectif, ou un élément d'un objectif à plusieurs. Faux quand il n'y a plus rien à jouer.
		function game_.step()
			habits()
			storyEvent(nil)
			local now, state, context = current()
			if now == nil or now.coming or now.quest.chapter == "c2" then
				return false
			end
			if not game_.starts[now.quest.id] then
				game_.starts[now.quest.id] = true
				table.insert(game_.starts, {
					id = now.quest.id,
					level = data.level,
					xp = data.xp,
					asked = now.quest.level,
					at = game_.seconds,
				})
			end
			if now.locked then
				return grind()
			end
			local where = now.quest.id .. " étape " .. state.index
			local o = now.objective
			if o == nil then
				problem(where, "aucun objectif")
				return false
			end
			local before = state.index .. "/" .. state.count .. "/" .. state.current
			local function spot()
				return StoryFlow.guideSpot(
					Recit,
					now.quest,
					state.index,
					now.count,
					context,
					npcAt,
					placeAt,
					Lieux.centres
				)
			end
			if o.type ~= "kill" and o.type ~= "gather" and spot() == nil then
				problem(where, "rien à montrer (" .. o.type .. " " .. o.target .. ")")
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
				local beast, d = nearest(monde(routes).beasts, game_.at, function(b)
					return o.target == "*"
						or o.target == b.species
						or table.find(o.also or {}, b.species) ~= nil
				end)
				if beast == nil or d > NEAR then
					problem(where, "aucune bête à portée (" .. o.target .. ")")
					return false
				end
				fight(beast)
			elseif o.type == "gather" then
				local node, d = nearest(monde(routes).nodes, game_.at, function(n)
					return n.kind == o.kind
				end)
				if node == nil or d > NEAR then
					problem(where, "aucun gisement à portée (" .. o.target .. ")")
					return false
				end
				walk(node, where)
				game_.seconds += GATHER
				fact("resourceGathered", { target = o.target, kind = o.kind, amount = 2 })
			elseif o.type == "forge" then
				walk(npcAt("val_daube_forgeron"), where)
				forge(where)
			elseif o.type == "dungeon" then
				local def = DONJONS[o.target]
				local target = spot()
				if def == nil or target == nil then
					problem(where, "donjon sans plan ou sans entrée " .. o.target)
					return false
				end
				if data.level < def.levelMin then
					problem(where, "niveau " .. data.level .. " sous la barrière " .. def.levelMin)
					return false
				end
				table.insert(game_.dungeons, { id = o.target, level = data.level })
				walk(target, where)
				game_.seconds += DUNGEON
				fact("dungeonCleared", { target = o.target })
			elseif o.type == "class" then
				problem(where, "le livre de classe n'a pas été donné par la scène")
				return false
			else
				local target = spot()
				if target == nil then
					return false
				end
				if o.type == "reach" then
					walk(target, where)
					fact("placeReached", { target = o.target })
				else
					walk(target, where)
					game_.seconds += GESTURE
					if o.type == "escort" then
						fact("escortStep", { target = o.target, value = o.path[now.count + 1] })
					else
						local name = ({
							interact = "objectUsed",
							rest = "restTaken",
							useMark = "markUsed",
						})[o.type]
						if name == nil then
							problem(where, "type non joué " .. o.type)
							return false
						end
						fact(name, { target = if o.path then o.path[now.count + 1] else o.target })
					end
				end
			end
			-- En chemin, le joueur récolte une fois (étape « récolter » du tutoriel).
			if not game_.side and now.quest.id == "c0_02" then
				game_.side = true
				fact("resourceGathered", { target = "fer_brut", kind = "minerai", amount = 1 })
			end
			local after = StoryFlow.load(Recit, data.mainQuest)
			if game_.interrupted then
				game_.interrupted = false
				return true
			end
			if before == after.index .. "/" .. after.count .. "/" .. tostring(after.current) then
				problem(where, "n'avance pas (" .. o.type .. " " .. o.target .. ")")
				return false
			end
			return true
		end

		-- Le joueur quitte puis revient : le profil passe par le contrôle de sauvegarde, il réapparaît au village.
		function game_.resume()
			local ok, reason = schema.validate(data)
			if not ok then
				problem("reprise", "sauvegarde refusée : " .. tostring(reason))
			end
			plan = TutorialPlan.new(tutorialData, data.tutorial, function()
				return game_.seconds
			end)
			game_.at = table.clone(SPAWN)
		end

		function game_.run(resume)
			game_.quits = if resume then {} else nil
			for _ = 1, 900 do
				if resume then
					game_.resume()
				end
				if not game_.step() or #game_.problems > 0 then
					break
				end
			end
			game_.tutorialDone = plan:isFinished()
			return game_
		end
		return game_
	end

	-- Allume la configuration de la tranche le temps d'un essai.
	local function tranche(features, body)
		local before = table.clone(ServerConfig.features)
		local previous = ServerConfig.profile
		for flag, value in features do
			ServerConfig.features[flag] = value
		end
		ServerConfig.profile = "tranche"
		local ok, err = pcall(body)
		for flag, value in before do
			ServerConfig.features[flag] = value
		end
		ServerConfig.profile = previous
		assert(ok, err)
	end

	local runs = {}
	local function play(resume, routes)
		routes = routes == true
		local key = tostring(resume) .. tostring(routes)
		if runs[key] then
			return runs[key]
		end
		local result
		local features = drapeaux(routes)
		tranche(features, function()
			local data = table.clone(TutorialData)
			data.steps = TutorialData.stepsFor(ServerConfig.features)
			result = newGame(data, features).run(resume)
		end)
		runs[key] = result
		return result
	end

	local function minutes(seconds)
		return string.format("%.1f", (seconds or -1) / 60)
	end

	describe("Parcours de la tranche : menu, tutoriel, prologue, chapitre 1", function()
		it("un joueur neuf va au bout sans jamais être bloqué", function()
			local run = play(false)
			if DETAIL then
				for name, at in run.marks do
					print("repère", name, minutes(at), "min")
				end
				for _, d in run.dungeons do
					print("donjon", d.id, "au niveau", d.level)
				end
				for _, g in run.grind do
					print(
						"chasse forcée",
						g.from,
						"->",
						g.to,
						g.kills,
						"bêtes",
						minutes(g.seconds),
						"min"
					)
				end
				for _, l in run.long do
					print("trajet long", l.why, minutes(l.seconds), "min, à", minutes(l.at))
				end
			end
			expect(table.concat(run.problems, " | ")).to.equal("")
			expect(table.concat(run.chapters, ",")).to.equal("c0,c1")
			expect(run.tutorialDone).to.equal(true)
		end)

		it("premier combat, niveau et arme en dix minutes, sans long trajet avant", function()
			for _, flag in { "repairesRoute", "repairesSylve" } do
				expect(table.find(profile.features, flag) ~= nil).to.equal(true)
			end
			for _, routes in { false, true } do
				local run = play(false, routes)
				for _, name in { "combat", "niveau", "arme" } do
					expect(run.marks[name] ~= nil).to.equal(true)
					expect(run.marks[name] <= 600).to.equal(true)
				end
				for _, l in run.long do
					expect(l.at >= run.marks.combat).to.equal(true)
				end
			end
		end)

		it("va au bout en quittant avant chaque pas et au milieu de chaque scène", function()
			local run = play(true)
			expect(table.concat(run.problems, " | ")).to.equal("")
			expect(table.concat(run.chapters, ",")).to.equal("c0,c1")
		end)

		it("atteint chaque donjon au niveau demandé, ou passe par le remplaçant", function()
			for id, def in DONJONS do
				expect(StoryFlow.DUNGEONS[id]).to.equal(def.levelMin)
				local objective = {
					type = "dungeon",
					target = id,
					lien = "donjons",
					standIn = { type = "interact", target = "porte_de_la_cave" },
				}
				local ready = { donjons = true }
				local low = { ready = ready, level = def.levelMin - 1 }
				local high = { ready = ready, level = def.levelMin }
				expect(StoryFlow.effective(objective, low).type).to.equal("interact")
				expect(StoryFlow.effective(objective, high).type).to.equal("dungeon")
			end
			local run = play(false)
			expect(run.dungeons[1].id).to.equal("cave_qui_respire")
		end)

		local function longest(run)
			local most = 0
			for _, g in run.grind do
				most = math.max(most, g.seconds)
			end
			return most
		end

		it("avec les repaires et le bois hors du Val : au bout, quitter compris", function()
			for _, resume in { false, true } do
				local run = play(resume, true)
				expect(table.concat(run.problems, " | ")).to.equal("")
				expect(table.concat(run.chapters, ",")).to.equal("c0,c1")
			end
		end)

		it("jamais plus de cinq minutes de chasse d'affilée, chapitre 1 vers 2 h 30", function()
			for _, routes in { false, true } do
				local run = play(false, routes)
				if DETAIL then
					print("cas repaires", routes, "fin c1", minutes(run.marks.fin_c1))
					for _, q in ipairs(run.starts) do
						print(q.id, "demande", q.asked, "a", q.level, q.xp, minutes(q.at))
					end
					for _, d in run.dungeons do
						print("donjon", d.id, "au niveau", d.level)
					end
					for _, g in run.grind do
						print("chasse", g.from, "->", g.to, g.kills, "bêtes", minutes(g.seconds))
					end
					for _, l in run.long do
						print("trajet long", l.why, minutes(l.seconds), "à", minutes(l.at))
					end
				end
				expect(longest(run) <= 300).to.equal(true)
				expect(run.marks.fin_c1 <= 160 * 60).to.equal(true)
			end
			-- Avec la vraie chasse, le chapitre reste dans la cible et demande vraiment de chasser.
			local hunted = play(false, true)
			expect(hunted.marks.fin_c1 >= 135 * 60).to.equal(true)
		end)

		it("ramène du bord du chemin au Val d'Aube : plus de marche de 17 minutes", function()
			for _, routes in { false, true } do
				for _, l in play(false, routes).long do
					expect(l.seconds < 6 * 60).to.equal(true)
				end
			end
			local source = (require :: any)("@lune/fs").readFile(
				"src/server/services/StoryService.lua"
			)
			expect(string.find(source, "Lieux.retours[sceneId]", 1, true) ~= nil).to.equal(true)
		end)

		it("la grande carte valide l'étape du tutoriel", function()
			local source = (require :: any)("@lune/fs").readFile(
				"src/client/controllers/QuestController.lua"
			)
			expect(string.find(source, "CartePage.estOuverte", 1, true) ~= nil).to.equal(true)
		end)

		it("sans le drapeau, le tutoriel reste celui d'avant", function()
			expect(TutorialData.stepsFor({})[1].id).to.equal("deplacement")
			expect(TutorialData.stepsFor({})[14].optional).to.never.be.ok()
		end)
	end)
end
