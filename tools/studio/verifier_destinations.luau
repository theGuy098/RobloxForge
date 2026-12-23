-- Audit en lecture seule (Studio, mode Edit) : pour chaque destination du monde chargé, applique la règle
-- SafeGround (sol, hors eau, pente, hors mur, 5 studs libres, pas un toit) par lancer de rayon.
-- Ne crée aucun objet : pas besoin du verrou Studio. Relançable à volonté.
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local SafeGround = require(Shared.logic.SafeGround)
local WorldPlaces = require(Shared.logic.WorldPlaces)
local NpcData = require(Shared.data.NpcData)
local ContinentData = require(Shared.data.ContinentData)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
local ignored = {}
for _, name in { "Npcs", "RespawnPoints", "Monsters" } do
	local f = workspace:FindFirstChild(name)
	if f then
		table.insert(ignored, f)
	end
end
params.FilterDescendantsInstances = ignored
params.IgnoreWater = false
params.RespectCanCollide = true

local function cast(ox, oy, oz, dx, dy, dz)
	local hit = workspace:Raycast(Vector3.new(ox, oy, oz), Vector3.new(dx, dy, dz), params)
	if hit == nil then
		return nil
	end
	return { y = hit.Position.Y, material = hit.Material.Name, normalY = hit.Normal.Y }
end

local lines = {}
local function audit(label, x, z)
	local y, reason = SafeGround.check(cast, x, z)
	local near, nearReason = nil, nil
	if y == nil then
		near, nearReason = SafeGround.find(cast, x, z)
	end
	table.insert(
		lines,
		string.format(
			"%-34s (%7.1f, %7.1f) %s%s",
			label,
			x,
			z,
			if y then string.format("OK sol y=%.1f", y) else "REFUS " .. tostring(reason),
			if near
				then string.format(
					" | point sûr voisin (%.1f, %.1f) y=%.1f",
					near.x,
					near.z,
					near.y
				)
				elseif y == nil then " | AUCUN point sûr (" .. tostring(nearReason) .. ")"
				else ""
		)
	)
end

local world = workspace:FindFirstChild("World")
local isContinent = WorldPlaces.isContinent(world)
table.insert(lines, "monde chargé : " .. (if isContinent then "continent" else "local"))
for _, p in WorldPlaces.cities(isContinent) do
	audit("carte/passeur " .. p.id, p.x, p.z)
end
local startZ = ContinentData.start.z
for _, p in NpcData.startPlaces do
	audit("ancre PNJ " .. p.id, p.x, p.z - startZ)
end
if world then
	local intro = world:GetAttribute("IntroPosition")
	if typeof(intro) == "Vector3" then
		audit("IntroPosition", intro.X, intro.Z)
	end
	local spawn = world:FindFirstChild("Spawn")
	if spawn then
		audit("World.Spawn", spawn.Position.X, spawn.Position.Z)
	end
end
if not isContinent then
	for _, c in ContinentData.cities do
		audit("(continent, non chargé) " .. c.id, c.x, c.z)
	end
end
return table.concat(lines, "\n")
