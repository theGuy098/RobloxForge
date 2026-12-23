--!nocheck
-- Cohérence du monde local (lecture seule) : lieux cités par les quêtes, régions, noms. À lancer depuis la racine :
--   lune run tools/lune/audit_monde_local
local Continent = require("../../src/shared/data/ContinentData")
local Local = require("../../src/shared/data/LocalWorldData")
local NpcData = require("../../src/shared/data/NpcData")
local MainQuest = require("../../src/shared/data/MainQuestData")

local localIds = {}
for _, c in Local.cities do
	localIds[c.id] = c
end
local startZ = Continent.start.z
local half = Local.span / 2

print("== régions du continent dont le centre tombe dans le monde local (3072 studs) ==")
for _, r in Continent.regions do
	local lx, lz = r.x or (r.center and r.center.x), (r.z or (r.center and r.center.z))
	if lx and lz then
		local z = lz - startZ
		if math.abs(lx) <= half and math.abs(z) <= half then
			print(string.format("  %s centre local (%.0f, %.0f)", r.id, lx, z))
		end
	end
end

print("== lieux (id) cités par la quête principale et absents du monde local ==")
local seen = {}
local function scan(value, path)
	if type(value) == "table" then
		for k, v in value do
			scan(v, path .. "." .. tostring(k))
		end
	elseif type(value) == "string" then
		for _, c in Continent.cities do
			if value == c.id and not localIds[c.id] and not seen[path] then
				seen[path] = true
				print(string.format("  %s -> %s (absent du monde local)", path, value))
			end
		end
	end
end
scan(MainQuest, "MainQuestData")

print("== noms de lieux : NpcData.placeNames vs identifiants locaux ==")
for id in localIds do
	print(string.format("  %-20s nom = %s", id, tostring(NpcData.placeNames[id])))
end
