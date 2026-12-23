--!nocheck
-- Inventaire des quêtes : lesquelles sont jouables dans le monde local de la place (PNJ donneur et destinataire
-- présents, lieux et zones existants) et lesquelles exigent un lieu, un PNJ ou un monstre absent.
-- Usage : lune run tools/lune/inventaire_quetes
local NpcData = require("../../src/shared/data/NpcData")
local SideQuestData = require("../../src/shared/data/SideQuestData")
local MainQuestData = require("../../src/shared/data/MainQuestData")
local StoryChapters = require("../../src/shared/data/StoryChapters")
local WorldPlaces = require("../../src/shared/logic/WorldPlaces")
local LocalZones = require("../../src/shared/logic/LocalZones")

local localPlaces = {}
for _, place in NpcData.startPlaces do
	localPlaces[place.id] = true
end
local function npcIsLocal(id)
	local npc = NpcData.byId[id]
	return npc ~= nil and localPlaces[npc.place] == true
end
local zoneKnown = {}
for _, zone in LocalZones.zones do
	zoneKnown[zone.id] = true
end

print("== Quête principale (prologue, variante locale MainQuestData.forWorld(false))")
local mainLocal, mainTotal = 0, 0
for _, quest in MainQuestData.forWorld(false).quests do
	mainTotal += 1
	local missing = {}
	if not npcIsLocal(quest.giver) then
		table.insert(missing, "donneur " .. quest.giver)
	end
	for _, objective in quest.objectives do
		if objective.type == "talk" or objective.type == "deliver" then
			if not npcIsLocal(objective.target) then
				table.insert(missing, "PNJ " .. objective.target)
			end
		elseif objective.type == "reach" then
			if WorldPlaces.byId(false, objective.target) == nil then
				table.insert(missing, "lieu " .. objective.target)
			end
		elseif objective.type == "kill" then
			if not zoneKnown[objective.target] then
				table.insert(missing, "zone " .. objective.target)
			end
		end
	end
	if #missing == 0 then
		mainLocal += 1
	end
	print(
		string.format(
			"  %-18s niv %-3d %s",
			quest.id,
			quest.level,
			if #missing == 0 then "JOUABLE en local" else "absent : " .. table.concat(missing, ", ")
		)
	)
end
print(string.format("  => %d / %d jouables de bout en bout", mainLocal, mainTotal))

print("== Quêtes secondaires (SideQuestData)")
local handwritten, generated = 0, 0
local playable, blocked = 0, 0
local blockedByPlace = {}
for _, quest in SideQuestData.quests do
	local isGenerated = string.sub(quest.id, 1, 2) == "g_"
	if isGenerated then
		generated += 1
	else
		handwritten += 1
	end
	local ok = npcIsLocal(quest.giver) and (quest.target == nil or npcIsLocal(quest.target))
	if ok then
		playable += 1
		print(
			string.format(
				"  JOUABLE %-26s %-28s niv %-2d %s",
				quest.id,
				quest.giver,
				quest.level,
				quest.kind
			)
		)
	else
		blocked += 1
		local npc = NpcData.byId[quest.giver]
		local place = if npc then npc.place else "?"
		blockedByPlace[place] = (blockedByPlace[place] or 0) + 1
	end
end
print(
	string.format(
		"  écrites à la main %d, générées (NpcRoster) %d ; jouables en local %d, bloquées %d",
		handwritten,
		generated,
		playable,
		blocked
	)
)
local places = {}
for place, n in blockedByPlace do
	table.insert(places, string.format("%s %d", place, n))
end
table.sort(places)
print("  bloquées par lieu du donneur (lieu absent de la place) : " .. table.concat(places, ", "))

print("== Chapitres de l'histoire (StoryChapters)")
local total, placeholders = 0, 0
for _, quest in StoryChapters.quests do
	total += 1
	if quest.placeholder then
		placeholders += 1
	end
end
print(
	string.format(
		"  %d chapitres, %d quêtes (dont %d « placeholder ») : Croquevase, Cruxmont, Cantelame, Vigile-sur-Neige, Brasillon, Auréval et leurs zones sont absents de la place : 0 jouable en local",
		#StoryChapters.chapters,
		total,
		placeholders
	)
)
