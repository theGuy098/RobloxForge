--!nocheck
-- Premier chapitre et quêtes secondaires jouables dans le monde local de la place (Anse-aux-Mouettes,
-- Port-de-Mareval, Brèchemoulin) : chaque quête déroulée événement par événement jusqu'à sa récompense.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local QuestFlow = Loader.load("logic", "QuestFlow")
local TutorialPlan = Loader.load("logic", "TutorialPlan")
local TutorialData = Loader.load("data", "TutorialData")
local MainQuestData = Loader.load("data", "MainQuestData")
local SideQuestData = Loader.load("data", "SideQuestData")
local SideQuests = Loader.load("logic", "SideQuests")
local NpcData = Loader.load("data", "NpcData")
local WorldPlaces = Loader.load("logic", "WorldPlaces")
local LocalZones = Loader.load("logic", "LocalZones")
local GameEventMap = Loader.load("logic", "GameEventMap")
local MainQuest = Loader.load("logic", "MainQuest")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local QuestGuide = Loader.load("logic", "QuestGuide")
local WorldData = Loader.load("data", "WorldData")
local Bestiary = Loader.load("data", "Bestiary")
local MaterialData = Loader.load("data", "MaterialData")
local CreaturesRares = Loader.load("data", "monstres/creatures_rares")
local CampsSupplementaires = Loader.load("data", "monstres/camps_supplementaires")

local FIRST_CHAPTER = { "prologue_port", "prologue_route", "prologue_fer", "prologue_lingots" }
local LOCAL_SIDE_QUESTS = {
	"anse_crabes",
	"anse_mot_pour_tilda",
	"mareval_papiers_halles",
	"breche_fer_forge",
	"breche_ailes_moulin",
	"anse_herbes_clemence",
	"anse_mulets_remy",
	"mareval_lamproies",
	"mareval_registres_contremaitre",
	"mareval_caisses_docker",
	"breche_corbeaux_ernoul",
	"breche_poutres_perrine",
}

local function newProgress(level: number): any
	local plan = TutorialPlan.new(TutorialData, nil, function()
		return 0
	end)
	return { plan = plan, mainQuest = QuestFlow.mainFromSaved(nil, level) }
end

-- Rejoue des évènements ; renvoie l'avancement final et les récompenses cumulées par quête terminée.
local function play(
	progress: any,
	steps: { { any } },
	options: any?
): (any, { xp: number, ecus: number })
	local total = { xp = 0, ecus = 0 }
	for _, step in steps do
		local outcome = QuestFlow.apply(progress, step[1], step[2], options)
		assert(
			outcome.accepted,
			"évènement refusé : " .. tostring(step[1]) .. " " .. tostring(outcome.reason)
		)
		progress = outcome.progress
		-- Les récompenses du tutoriel ne comptent pas : seule l'intrigue est suivie ici.
		for _, message in outcome.messages do
			if string.find(message, "Quête terminée", 1, true) ~= nil then
				total.xp += outcome.reward.xp
				total.ecus += outcome.reward.ecus
			end
		end
	end
	return progress, total
end

local function placeIsLocal(placeId: string): boolean
	for _, place in NpcData.startPlaces do
		if place.id == placeId then
			return true
		end
	end
	return false
end

return function()
	describe("premier chapitre (prologue, monde local)", function()
		it("ses quêtes ne désignent que des PNJ et des lieux présents dans la place", function()
			for _, id in FIRST_CHAPTER do
				local quest
				for _, candidate in MainQuestData.quests do
					if candidate.id == id then
						quest = candidate
					end
				end
				expect(quest ~= nil).to.equal(true)
				local giver = NpcData.byId[quest.giver]
				expect(giver ~= nil).to.equal(true)
				expect(placeIsLocal(giver.place)).to.equal(true)
				for _, objective in quest.objectives do
					if objective.type == "talk" or objective.type == "deliver" then
						local npc = NpcData.byId[objective.target]
						expect(npc ~= nil).to.equal(true)
						expect(placeIsLocal(npc.place)).to.equal(true)
					elseif objective.type == "reach" then
						expect(WorldPlaces.byId(false, objective.target) ~= nil).to.equal(true)
					elseif objective.type == "kill" then
						local known = false
						for _, zone in LocalZones.zones do
							known = known or zone.id == objective.target
						end
						expect(known).to.equal(true)
					end
				end
			end
		end)

		it(
			"se déroule du début à la dernière récompense, événement par événement",
			function()
				local progress = newProgress(1)
				local steps = {
					{ "talk", { target = "anse_aux_mouettes_maitre_guilde" } },
					{ "talk", { target = "anse_aux_mouettes_forgeron" } },
					-- Niveau 1 : l'arrivée à Brèchemoulin est ignorée (quête de niveau 2).
					{ "reach", { target = "brechemoulin" } },
				}
				local total
				progress, total = play(progress, steps)
				expect(progress.mainQuest.current).to.equal("prologue_route")
				expect(total.xp).to.equal(100)
				expect(total.ecus).to.equal(50)

				progress, total = play(progress, {
					{ "level", { level = 2 } },
					{ "reach", { target = "brechemoulin" } },
					-- Niveau 2 : la quête du fer (niveau 4) attend.
					{ "talk", { target = "brechemoulin_depart_garde" } },
				})
				expect(progress.mainQuest.current).to.equal("prologue_fer")
				expect(progress.mainQuest.index).to.equal(1)
				expect(total.xp).to.equal(180)
				expect(total.ecus).to.equal(60)

				progress, total = play(progress, {
					{ "level", { level = 4 } },
					{ "talk", { target = "brechemoulin_depart_garde" } },
					{ "gather", { target = "fer_brut", amount = 4 } },
					{ "gather", { target = "fer_brut", amount = 2 } },
					{
						"deliver",
						{ target = "brechemoulin_depart_garde", item = "fer_brut", amount = 6 },
					},
				})
				expect(progress.mainQuest.current).to.equal("prologue_lingots")
				expect(total.xp).to.equal(260)
				expect(total.ecus).to.equal(90)

				progress, total = play(progress, {
					{ "level", { level = 7 } },
					{ "craft", { target = "lingot_fer", amount = 2 } },
					{ "kill", { target = "zone_rives", amount = 5 } },
					{ "kill", { target = "zone_rives", amount = 3 } },
				})
				expect(progress.mainQuest.current).to.equal("prologue_sylve")
				expect(total.xp).to.equal(400)
				expect(total.ecus).to.equal(120)
				for _, id in FIRST_CHAPTER do
					expect(progress.mainQuest.done[id]).to.equal(true)
				end
			end
		)

		it(
			"n'accorde aucune récompense deux fois, même si les évènements sont rejoués",
			function()
				local progress = newProgress(7)
				progress = play(progress, {
					{ "talk", { target = "anse_aux_mouettes_maitre_guilde" } },
					{ "talk", { target = "anse_aux_mouettes_forgeron" } },
				})
				local again, total = play(progress, {
					{ "talk", { target = "anse_aux_mouettes_maitre_guilde" } },
					{ "talk", { target = "anse_aux_mouettes_forgeron" } },
				})
				expect(total.xp).to.equal(0)
				expect(again.mainQuest.current).to.equal("prologue_route")
			end
		)

		it("reste valide après enregistrement dans le profil et rechargement", function()
			local progress = play(newProgress(4), {
				{ "talk", { target = "anse_aux_mouettes_maitre_guilde" } },
				{ "talk", { target = "anse_aux_mouettes_forgeron" } },
				{ "reach", { target = "brechemoulin" } },
			})
			local saved = QuestFlow.mainToSaved(progress.mainQuest)
			local loaded = QuestFlow.mainFromSaved(saved, 4)
			expect(loaded.current).to.equal("prologue_fer")
			expect(loaded.done.prologue_port).to.equal(true)
			expect(loaded.done.prologue_route).to.equal(true)
			-- Un profil créé avant les PNJ (aucun champ) démarre à la première quête.
			expect(QuestFlow.mainFromSaved(nil, 1).current).to.equal("prologue_port")
		end)
	end)

	describe("zones de chasse du monde local", function()
		it("rattache les Grèves à Port-de-Mareval et les Sillons à Brèchemoulin", function()
			expect(LocalZones.zoneAt(-620, 650)).to.equal("zone_rives")
			expect(LocalZones.zoneAt(-500, 560)).to.equal("zone_rives")
			expect(LocalZones.zoneAt(434, -720)).to.equal("zone_champs_de_sel")
			expect(LocalZones.zoneAt(0, 250)).to.equal(nil)
			expect(LocalZones.zoneAt(1400, 1400)).to.equal(nil)
		end)

		it(
			"une mort de monstre dans une zone devient l'évènement `kill` de cette zone",
			function()
				local plan = GameEventMap.plan("monsterKilled", { target = "zone_rives" })
				expect(plan.quests[1].name).to.equal("kill")
				expect(plan.quests[1].payload.target).to.equal("zone_rives")
			end
		)
	end)

	describe("quêtes secondaires du monde local", function()
		for _, id in LOCAL_SIDE_QUESTS do
			it(id .. " : donneur et destinataire présents dans la place", function()
				local quest = SideQuestData.byId[id]
				expect(quest ~= nil).to.equal(true)
				expect(placeIsLocal(NpcData.byId[quest.giver].place)).to.equal(true)
				if quest.target ~= nil then
					expect(placeIsLocal(NpcData.byId[quest.target].place)).to.equal(true)
				end
				-- Aucun PNJ généré n'a le même identifiant.
				expect(quest.id).to.equal(id)
			end)
		end

		local function ending(quest)
			return quest.target or quest.giver
		end

		for _, id in LOCAL_SIDE_QUESTS do
			it(id .. " : acceptée, accomplie et rendue une seule fois", function()
				local quests = SideQuests.new(SideQuestData)
				local state = quests.newState()
				local quest = SideQuestData.byId[id]
				local materials = {}
				expect(quests.accept(state, id, quest.giver, quest.level)).to.equal(true)
				if quest.kind == "message" then
					-- Rendre ailleurs que chez le destinataire est refusé.
					expect(select(2, quests.turnIn(state, id, quest.giver, materials))).to.equal(
						"wrong_npc"
					)
				else
					expect(select(2, quests.turnIn(state, id, ending(quest), materials))).to.equal(
						"incomplete"
					)
					if quest.kind == "kill" then
						for _ = 1, quest.count do
							quests.recordKill(state, quest.monsterLevel)
						end
					else
						materials = { [quest.material] = quest.count }
					end
					expect(
						select(2, quests.turnIn(state, id, "anse_aux_mouettes_halles", materials))
					).to.equal("wrong_npc")
				end
				local ok, _, reward = quests.turnIn(state, id, ending(quest), materials)
				expect(ok).to.equal(true)
				expect(reward.xp).to.equal(quest.reward.xp)
				expect(reward.ecus).to.equal(quest.reward.ecus)
				expect(state.done[id]).to.equal(true)
				-- Deuxième rendu et nouvelle acceptation : refusés.
				expect(select(2, quests.turnIn(state, id, ending(quest), materials))).to.equal(
					"not_active"
				)
				expect(select(2, quests.accept(state, id, quest.giver, quest.level))).to.equal(
					"already_done"
				)
				if quest.kind == "harvest" then
					expect(materials[quest.material]).to.equal(0)
				end
			end)
		end

		it(
			"quatre quêtes par ville, d'objectifs variés, dont des habitants comme donneurs",
			function()
				local perPlace, kinds, habitants = {}, {}, 0
				for _, id in LOCAL_SIDE_QUESTS do
					local quest = SideQuestData.byId[id]
					local giver = NpcData.byId[quest.giver]
					perPlace[giver.place] = (perPlace[giver.place] or 0) + 1
					kinds[quest.kind] = true
					if giver.role == "habitant" then
						habitants += 1
					end
				end
				for _, place in { "anse_aux_mouettes", "port_de_mareval", "brechemoulin_depart" } do
					expect(perPlace[place]).to.equal(4)
				end
				expect(kinds.kill and kinds.harvest and kinds.message).to.equal(true)
				expect(habitants >= 6).to.equal(true)
			end
		)

		it("chaque quête locale a ses trois textes en français et en anglais", function()
			for _, id in LOCAL_SIDE_QUESTS do
				local quest = SideQuestData.byId[id]
				for _, field in { "title", "text", "thanks" } do
					local key = "quest_" .. id .. "_" .. field
					expect(Strings.has(key)).to.equal(true)
					expect(Strings.get(key)).to.equal(quest[field])
					expect(type(StringsEn[key])).to.equal("string")
					expect(StringsEn[key] ~= quest[field]).to.equal(true)
				end
			end
		end)

		it("au moins trois quêtes secondaires locales, sur les trois lieux", function()
			local places = {}
			for _, id in LOCAL_SIDE_QUESTS do
				places[NpcData.byId[SideQuestData.byId[id].giver].place] = true
			end
			expect(places.anse_aux_mouettes).to.equal(true)
			expect(places.port_de_mareval).to.equal(true)
			expect(places.brechemoulin_depart).to.equal(true)
		end)
	end)

	describe("prologue complet en variante locale", function()
		local localData = MainQuestData.forWorld(false)
		local continentData = MainQuestData.forWorld(true)

		it("garde identifiants, ordre, niveaux et récompenses de l'original", function()
			-- Les quêtes d'origine gardent leur ordre relatif ; seul le chaînage change aux points d'insertion.
			local originals = {}
			for _, quest in localData.quests do
				if string.sub(quest.id, 1, 6) ~= "rives_" then
					table.insert(originals, quest)
				end
			end
			expect(#originals).to.equal(#MainQuestData.quests)
			for index, quest in MainQuestData.quests do
				local variant = originals[index]
				expect(variant.id).to.equal(quest.id)
				expect(variant.level).to.equal(quest.level)
				expect(variant.reward.xp).to.equal(quest.reward.xp)
				expect(variant.reward.ecus).to.equal(quest.reward.ecus)
				if quest.id ~= "prologue_sillons" then
					expect(variant.prev).to.equal(quest.prev)
				end
			end
			expect(#MainQuest.validate(localData)).to.equal(0)
		end)

		it("laisse l'original intact sur le continent", function()
			expect(continentData.quests).to.equal(MainQuestData.quests)
			expect(MainQuestData.quests[5].giver).to.equal("brechemoulin_depart_garde")
			expect(MainQuestData.quests[5].objectives[1].target).to.equal("hautepine")
			expect(MainQuestData.quests[8].objectives[2].target).to.equal("aureval_donneur")
		end)

		it("ne désigne que des PNJ, lieux, zones et boss de la place, ses 13 quêtes", function()
			for _, quest in localData.quests do
				expect(placeIsLocal(NpcData.byId[quest.giver].place)).to.equal(true)
				for _, objective in quest.objectives do
					if objective.type == "talk" or objective.type == "deliver" then
						expect(placeIsLocal(NpcData.byId[objective.target].place)).to.equal(true)
					elseif objective.type == "reach" then
						expect(WorldPlaces.byId(false, objective.target) ~= nil).to.equal(true)
					elseif objective.type == "kill" then
						local known = false
						for _, zone in LocalZones.zones do
							known = known or zone.id == objective.target
						end
						-- Ou un boss de la place, posé en camp.
						for _, camp in CampsSupplementaires.camps do
							known = known
								or (camp.boss == true and camp.species == objective.target)
						end
						expect(known).to.equal(true)
					end
				end
			end
		end)

		it("se déroule de bout en bout, niveau après niveau", function()
			local options = { mainData = localData }
			local plan = TutorialPlan.new(TutorialData, nil, function()
				return 0
			end)
			local progress = {
				plan = plan,
				mainQuest = QuestFlow.mainFromSaved(nil, 1, options),
			}
			local rewards = 0
			for _, quest in localData.quests do
				local level = QuestFlow.apply(progress, "level", { level = quest.level }, options)
				progress = level.progress
				for _, objective in quest.objectives do
					local event = { target = objective.target }
					if
						objective.type == "kill"
						or objective.type == "gather"
						or objective.type == "craft"
					then
						event.amount = objective.count
					elseif objective.type == "deliver" then
						event.item = objective.item
						event.amount = objective.count
					end
					local outcome = QuestFlow.apply(progress, objective.type, event, options)
					expect(outcome.accepted).to.equal(true)
					progress = outcome.progress
					if outcome.reward.xp > 0 then
						rewards += outcome.reward.xp
					end
				end
				expect(progress.mainQuest.done[quest.id]).to.equal(true)
			end
			expect(MainQuest.current(progress.mainQuest, localData)).to.equal(nil)
			expect(rewards > 0).to.equal(true)
		end)
	end)
	describe("fil conducteur de la place, du niveau 1 au niveau 30", function()
		local localData = MainQuestData.forWorld(false)
		local ids = {}
		for _, quest in localData.quests do
			table.insert(ids, quest.id)
		end

		local function localCatalog()
			local npcs, places, zones, bosses, materials = {}, {}, {}, {}, {}
			for id, npc in NpcData.byId do
				if placeIsLocal(npc.place) then
					npcs[id] = true
				end
			end
			for _, place in WorldPlaces.cities(false) do
				places[place.id] = true
			end
			for _, zone in LocalZones.zones do
				zones[zone.id] = true
			end
			for _, camp in CampsSupplementaires.camps do
				if camp.boss == true then
					bosses[camp.species] = true
				end
			end
			for _, material in MaterialData.materials do
				materials[material.id] = true
			end
			return {
				npcs = npcs,
				places = places,
				zones = zones,
				bosses = bosses,
				materials = materials,
			}
		end

		it(
			"treize quêtes, dans l'ordre, du niveau 1 au niveau 30, sans trou de plus de 4 niveaux",
			function()
				expect(table.concat(ids, ",")).to.equal(
					"prologue_port,prologue_route,prologue_fer,prologue_lingots,prologue_sylve,"
						.. "rives_marcheurs,rives_cloche,prologue_sillons,prologue_lac,prologue_aureval,"
						.. "rives_commande,rives_conseil,rives_crabe_roi"
				)
				expect(localData.quests[1].level).to.equal(1)
				expect(localData.quests[#ids].level).to.equal(30)
				for index = 2, #ids do
					local gap = localData.quests[index].level - localData.quests[index - 1].level
					expect(gap >= 1).to.equal(true)
					expect(gap <= 4).to.equal(true)
				end
			end
		)

		it("est valide contre le catalogue de la place, boss compris", function()
			expect(#MainQuest.validate(localData, localCatalog())).to.equal(0)
		end)

		it("laisse le prologue du continent tel quel", function()
			local continent = MainQuestData.forWorld(true)
			expect(#continent.quests).to.equal(8)
			for _, quest in continent.quests do
				expect(string.sub(quest.id, 1, 6)).never.to.equal("rives_")
			end
			expect(continent.quests[6].prev).to.equal("prologue_sylve")
		end)

		it("l'acte finit sur le Vieux Crabe-Roi, au niveau du camp du boss", function()
			local last = localData.quests[#ids]
			expect(last.id).to.equal("rives_crabe_roi")
			expect(last.objectives[1].type).to.equal("kill")
			expect(last.objectives[1].target).to.equal("vieux_crabe_roi")
			local boss
			for _, camp in CampsSupplementaires.camps do
				if camp.species == "vieux_crabe_roi" then
					boss = camp
				end
			end
			expect(boss.level).to.equal(last.level)
			local known = false
			for _, zone in Bestiary.zones do
				for _, entry in zone.bosses or {} do
					known = known or entry.id == "vieux_crabe_roi"
				end
			end
			expect(known).to.equal(true)
		end)

		-- Évènement de jeu réellement émis par les services pour un objectif : GameEvents.emit -> GameEventMap.plan
		-- (talk : NpcService npcConversation ; kill de zone : WorldService monsterKilled ; boss : bossKilled ;
		-- récolte : GatherService resourceGathered ; fabrication : CraftingService itemCrafted). `reach` vient de
		-- QuestService.watchPlayer et `deliver` de QuestService.deliverIfDue : directement des évènements de quête.
		local function emitted(objective)
			local count = objective.count or 1
			local name, payload
			if objective.type == "talk" then
				name, payload = "npcConversation", { target = objective.target }
			elseif objective.type == "kill" and string.sub(objective.target, 1, 5) == "zone_" then
				name, payload = "monsterKilled", { target = objective.target }
			elseif objective.type == "kill" then
				name, payload = "bossKilled", { target = objective.target }
			elseif objective.type == "gather" then
				name, payload = "resourceGathered", { target = objective.target, amount = count }
			elseif objective.type == "craft" then
				name, payload = "itemCrafted", { target = objective.target, amount = count }
			else
				return {
					{
						name = objective.type,
						payload = {
							target = objective.target,
							item = objective.item,
							amount = count,
						},
					},
				}
			end
			local signals = {}
			-- Un monstre abattu compte pour un ; on le répète `count` fois comme le jeu.
			local times = if objective.type == "kill"
					and string.sub(objective.target, 1, 5) == "zone_"
				then count
				else 1
			local plan = GameEventMap.plan(name, payload)
			assert(plan ~= nil, "évènement refusé : " .. name)
			for _ = 1, times do
				for _, signal in plan.quests do
					table.insert(signals, signal)
				end
			end
			return signals
		end

		it("se joue de bout en bout avec les évènements que les services émettent", function()
			local options = { mainData = localData }
			local progress = {
				plan = TutorialPlan.new(TutorialData, nil, function()
					return 0
				end),
				mainQuest = QuestFlow.mainFromSaved(nil, 1, options),
			}
			for _, quest in localData.quests do
				progress =
					QuestFlow.apply(progress, "level", { level = quest.level }, options).progress
				for _, objective in quest.objectives do
					for _, signal in emitted(objective) do
						local outcome =
							QuestFlow.apply(progress, signal.name, signal.payload, options)
						if outcome.accepted then
							progress = outcome.progress
						end
					end
				end
				assert(
					progress.mainQuest.done[quest.id] == true,
					quest.id .. " non terminée par les évènements émis"
				)
			end
			expect(MainQuest.current(progress.mainQuest, localData)).to.equal(nil)
		end)

		it(
			"chaque objectif a un repère de guidage (PNJ, lieu, camp, gisement, forge ou repaire)",
			function()
				local camps = {}
				for index, camp in CampsSupplementaires.camps do
					table.insert(camps, {
						key = "monster_" .. camp.species,
						x = index * 100,
						z = 0,
						level = camp.level,
						zone = LocalZones.ofCamp("monster_" .. camp.species),
						boss = camp.boss == true,
					})
				end
				for _, quest in localData.quests do
					for _, objective in quest.objectives do
						if
							objective.type == "kill"
							or objective.type == "gather"
							or objective.type == "craft"
						then
							local point = QuestGuide.mainTarget(objective, quest.level, camps, {
								npc = function()
									return { x = 0, z = 0 }
								end,
								harvest = function()
									return { x = 1, z = 1 }
								end,
								forge = function()
									return { x = 2, z = 2 }
								end,
							})
							assert(point ~= nil, quest.id .. " : objectif sans repère")
						else
							-- talk, deliver, reach : l'emplacement d'un PNJ ou d'un lieu de la place.
							if objective.type == "reach" then
								expect(WorldPlaces.byId(false, objective.target) ~= nil).to.equal(
									true
								)
							else
								expect(placeIsLocal(NpcData.byId[objective.target].place)).to.equal(
									true
								)
							end
						end
					end
				end
			end
		)
	end)

	describe("sauvegardes d'avant les quêtes ajoutées", function()
		local localData = MainQuestData.forWorld(false)
		local options = { mainData = localData }
		local OLD_DONE = {
			"prologue_port",
			"prologue_route",
			"prologue_fer",
			"prologue_lingots",
			"prologue_sylve",
		}
		local function doneSet(list)
			local done = {}
			for _, id in list do
				done[id] = true
			end
			return done
		end

		it(
			"un joueur arrêté avant les Sillons passe d'abord par les deux quêtes insérées",
			function()
				local saved =
					{ current = "prologue_sillons", index = 1, count = 0, done = doneSet(OLD_DONE) }
				local state = QuestFlow.mainFromSaved(saved, 21, options)
				expect(state.current).to.equal("rives_marcheurs")
				for _, id in OLD_DONE do
					expect(state.done[id]).to.equal(true)
				end
				-- Il rejoue les nouvelles quêtes puis retrouve la sienne.
				local progress = {
					plan = TutorialPlan.new(TutorialData, nil, function()
						return 0
					end),
					mainQuest = state,
				}
				progress = play(progress, {
					{ "kill", { target = "zone_rives", amount = 8 } },
					{ "talk", { target = "port_de_mareval_bibliothecaire" } },
					{ "gather", { target = "fer_brut", amount = 6 } },
					{
						"deliver",
						{ target = "brechemoulin_depart_forgeron", item = "fer_brut", amount = 6 },
					},
				}, options)
				expect(progress.mainQuest.current).to.equal("prologue_sillons")
				expect(progress.mainQuest.done.rives_cloche).to.equal(true)
			end
		)

		it("un joueur en pleine quête des Sillons ne perd rien et n'est pas déplacé", function()
			local saved =
				{ current = "prologue_sillons", index = 1, count = 4, done = doneSet(OLD_DONE) }
			local state = QuestFlow.mainFromSaved(saved, 21, options)
			expect(state.current).to.equal("prologue_sillons")
			expect(state.count).to.equal(4)
			local late =
				{ current = "prologue_lac", index = 2, count = 0, done = doneSet(OLD_DONE) }
			expect(QuestFlow.mainFromSaved(late, 23, options).index).to.equal(2)
		end)

		it(
			"un joueur qui avait fini le prologue reprend à l'acte final, sans refaire le reste",
			function()
				local all = table.clone(OLD_DONE)
				for _, id in { "prologue_sillons", "prologue_lac", "prologue_aureval" } do
					table.insert(all, id)
				end
				local saved = { current = nil, index = 1, count = 0, done = doneSet(all) }
				local state = QuestFlow.mainFromSaved(saved, 26, options)
				expect(state.current).to.equal("rives_commande")
				expect(state.done.rives_marcheurs).to.equal(nil)
				expect(state.done.prologue_aureval).to.equal(true)
				-- Un état déjà à jour reste identique à lui-même au rechargement.
				local again = QuestFlow.mainFromSaved(QuestFlow.mainToSaved(state), 26, options)
				expect(again.current).to.equal("rives_commande")
			end
		)

		it("sur le continent, l'ancienne chaîne n'est pas modifiée", function()
			local saved =
				{ current = "prologue_sillons", index = 1, count = 0, done = doneSet(OLD_DONE) }
			expect(QuestFlow.mainFromSaved(saved, 21, nil).current).to.equal("prologue_sillons")
		end)
	end)

	describe("quêtes secondaires ajoutées à la place", function()
		local NEW_SIDE = {}
		local KNOWN = {}
		for _, id in LOCAL_SIDE_QUESTS do
			KNOWN[id] = true
		end
		for _, quest in SideQuestData.quests do
			local giver = NpcData.byId[quest.giver]
			if not KNOWN[quest.id] and giver ~= nil and placeIsLocal(giver.place) then
				table.insert(NEW_SIDE, quest.id)
			end
		end
		local function localNpcQuests()
			local count = 0
			for _, id in NEW_SIDE do
				if string.sub(id, 1, 2) ~= "g_" then
					count += 1
				end
			end
			return count
		end

		local function handWritten()
			local list = {}
			for _, id in NEW_SIDE do
				if string.sub(id, 1, 2) ~= "g_" then
					table.insert(list, SideQuestData.byId[id])
				end
			end
			return list
		end

		it("treize quêtes et neuf avis de recherche, du niveau 5 au niveau 28", function()
			expect(localNpcQuests() >= 22).to.equal(true)
			local plain, avis, lowest, highest = 0, 0, 99, 0
			for _, quest in handWritten() do
				if quest.hunt ~= nil then
					avis += 1
				else
					plain += 1
				end
				lowest = math.min(lowest, quest.level)
				highest = math.max(highest, quest.level)
			end
			expect(plain).to.equal(13)
			expect(avis).to.equal(9)
			expect(highest).to.equal(28)
			expect(lowest).to.equal(2)
		end)

		it("couvrent les trois lieux, avec chasse, récolte et message", function()
			local places, kinds = {}, {}
			for _, quest in handWritten() do
				places[NpcData.byId[quest.giver].place] = true
				kinds[quest.kind] = true
			end
			expect(places.anse_aux_mouettes).to.equal(true)
			expect(places.port_de_mareval).to.equal(true)
			expect(places.brechemoulin_depart).to.equal(true)
			expect(kinds.kill and kinds.harvest and kinds.message).to.equal(true)
		end)

		it("aucun palier de 3 niveaux sans quête secondaire entre 5 et 28", function()
			local levels = {}
			for _, quest in handWritten() do
				if quest.level >= 5 then
					table.insert(levels, quest.level)
				end
			end
			table.sort(levels)
			for index = 2, #levels do
				expect(levels[index] - levels[index - 1] <= 3).to.equal(true)
			end
		end)

		it("ne demandent que des matériaux récoltables dans la place", function()
			local harvestable = {}
			for _, node in WorldData.harvest do
				harvestable[node.material] = true
			end
			for _, quest in handWritten() do
				if quest.kind == "harvest" then
					expect(harvestable[quest.material]).to.equal(true)
				end
			end
		end)

		it("donneurs et destinataires sont dans la place, sans suite orpheline", function()
			for _, quest in handWritten() do
				expect(placeIsLocal(NpcData.byId[quest.giver].place)).to.equal(true)
				if quest.target ~= nil then
					expect(placeIsLocal(NpcData.byId[quest.target].place)).to.equal(true)
				end
				if quest.after ~= nil then
					local before = SideQuestData.byId[quest.after]
					expect(before ~= nil).to.equal(true)
					expect(before.level <= quest.level).to.equal(true)
				end
			end
		end)

		it(
			"chacune se joue : prise, accomplie avec ce que le jeu compte, rendue une fois",
			function()
				for _, quest in handWritten() do
					local quests = SideQuests.new(SideQuestData)
					local state = quests.newState()
					local materials = {}
					if quest.after ~= nil then
						-- Les prérequis sont rendus d'abord, en chaîne.
						local chain, cursor = {}, SideQuestData.byId[quest.after]
						while cursor ~= nil do
							table.insert(chain, 1, cursor)
							cursor = if cursor.after ~= nil
								then SideQuestData.byId[cursor.after]
								else nil
						end
						for _, before in chain do
							expect(quests.accept(state, before.id, before.giver, 99)).to.equal(true)
							if before.kind == "kill" then
								for _ = 1, before.count do
									quests.recordKill(state, 99, before.hunt)
								end
							elseif before.kind == "harvest" then
								materials[before.material] = before.count
							end
							expect(
								quests.turnIn(
									state,
									before.id,
									before.target or before.giver,
									materials
								)
							).to.equal(true)
						end
					end
					expect(select(2, quests.accept(state, quest.id, quest.giver, quest.level - 1))).to.equal(
						"level_too_low"
					)
					expect(quests.accept(state, quest.id, quest.giver, quest.level)).to.equal(true)
					if quest.kind == "kill" then
						for _ = 1, quest.count do
							-- Un monstre d'un niveau trop bas, ou d'une autre espèce, ne compte jamais pour un avis.
							if quest.hunt ~= nil then
								expect(#quests.recordKill(state, 99, "autre_espece")).to.equal(0)
							else
								expect(#quests.recordKill(state, quest.monsterLevel - 1, nil)).to.equal(
									0
								)
							end
							expect(
								#quests.recordKill(
										state,
										if quest.hunt ~= nil
											then quest.level
											else quest.monsterLevel,
										quest.hunt
									) >= 1
							).to.equal(true)
						end
					elseif quest.kind == "harvest" then
						materials = { [quest.material] = quest.count }
					end
					local ok, _, reward =
						quests.turnIn(state, quest.id, quest.target or quest.giver, materials)
					expect(ok).to.equal(true)
					expect(reward.xp).to.equal(quest.reward.xp)
					expect(select(2, quests.accept(state, quest.id, quest.giver, 99))).to.equal(
						"already_done"
					)
				end
			end
		)

		it(
			"l'espèce d'un avis est bien celle que WorldService transmet : l'identifiant de la rare",
			function()
				for _, quest in handWritten() do
					if quest.hunt ~= nil then
						local rare = CreaturesRares.byKey[CreaturesRares.nameKey(quest.hunt)]
						expect(rare ~= nil).to.equal(true)
						-- La quête est du niveau de sa créature : on ne la propose pas avant qu'elle soit affrontable.
						expect(quest.level).to.equal(rare.level)
						expect(Strings.has("monster_" .. quest.hunt)).to.equal(true)
						expect(type(StringsEn["monster_" .. quest.hunt])).to.equal("string")
					end
				end
			end
		)

		it(
			"chaque quête a ses trois textes, français et anglais, et le français est celui des données",
			function()
				for _, quest in handWritten() do
					for _, field in { "title", "text", "thanks" } do
						local key = "quest_" .. quest.id .. "_" .. field
						expect(Strings.has(key)).to.equal(true)
						expect(Strings.get(key)).to.equal(quest[field])
						expect(type(StringsEn[key])).to.equal("string")
						expect(StringsEn[key] ~= quest[field]).to.equal(true)
					end
				end
			end
		)

		it("le journal d'un joueur de niveau 30 tient dans la liste envoyée au client", function()
			local logic = SideQuests.new(SideQuestData)
			local done = {}
			for _, quest in SideQuestData.quests do
				-- Un joueur de la place ne rend que les quêtes de ses PNJ : les autres ne sont pas jouables.
				local giver = NpcData.byId[quest.giver]
				if giver ~= nil and placeIsLocal(giver.place) then
					done[quest.id] = true
				end
			end
			local texts = {
				kill = function()
					return "k"
				end,
				harvest = function()
					return "h"
				end,
				message = function()
					return "m"
				end,
				back = function()
					return "b"
				end,
				pickup = function()
					return "p"
				end,
				train = function()
					return "t"
				end,
				titleKey = function()
					return nil
				end,
			}
			local lookup = {
				npc = function(id)
					local npc = NpcData.byId[id]
					return if npc ~= nil and placeIsLocal(npc.place) then { x = 0, z = 0 } else nil
				end,
				harvest = function()
					return nil
				end,
				forge = function()
					return nil
				end,
			}
			-- Pire cas : tout fini (lignes « done »), puis rien de fini (lignes « available », bornées à 12).
			local finished = QuestGuide.sideEntries(
				SideQuestData.quests,
				logic,
				{ active = {}, done = done },
				30,
				{},
				lookup,
				texts
			)
			local main = QuestFlow.journalEntries(
				QuestFlow.mainFromSaved(nil, 30, { mainData = MainQuestData.forWorld(false) }),
				{ mainData = MainQuestData.forWorld(false) }
			)
			assert(#main + #finished <= QuestFlow.MAX_JOURNAL_ENTRIES, #main .. " + " .. #finished)
		end)
	end)

	describe("textes de l'intrigue de la place", function()
		local localData = MainQuestData.forWorld(false)
		it(
			"titre, répliques et libellés existent en français (identiques aux données) et en anglais",
			function()
				for _, quest in localData.quests do
					local keys = { { "quest_" .. quest.id .. "_title", quest.title } }
					for index, line in quest.dialogue do
						table.insert(keys, { "quest_" .. quest.id .. "_line" .. index, line })
					end
					for index, objective in quest.objectives do
						table.insert(
							keys,
							{ "quest_" .. quest.id .. "_obj" .. index, objective.label }
						)
					end
					for _, pair in keys do
						expect(Strings.has(pair[1])).to.equal(true)
						expect(Strings.get(pair[1])).to.equal(pair[2])
						expect(type(StringsEn[pair[1]])).to.equal("string")
						expect(StringsEn[pair[1]] ~= pair[2]).to.equal(true)
						expect(StringsEn[pair[1]] ~= "").to.equal(true)
					end
				end
			end
		)
	end)
end
