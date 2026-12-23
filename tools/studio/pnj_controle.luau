-- Contrôle en lecture seule (Edit, sans caméra) de tous les PNJ du monde local : à relancer chaque fois que la carte
-- change (bâtiments, bosquets...). Pour chaque PNJ de départ et chaque habitant (NpcData, NpcHabitantsLocaux) :
--   * sol trouvé (terrain, ponton, bâtiments ; ni toits, ni auvents, ni PNJ statiques) et hauteur plausible ;
--   * pas d'eau sous les pieds, sol plat (écart < 0,6 stud sur 4 points à 0,8 stud) ;
--   * boîte du corps libre (2,6 x 5,4 x 2,6), sauf devant leur étal ou leur forge pour les PNJ de service ;
--   * 2 studs devant lui libres (regard non collé à un mur) ;
--   * distance aux autres PNJ d'au moins 1,8 stud ;
--   * chaque ronde, échantillonnée tous les demi-studs : sol plat, ni eau, ni mur.
-- Pour un PNJ qui échoue, propose le point libre le plus proche (rayon 8 studs).
-- À lancer dans execute_luau (Edit) après synchronisation de Studio ; renvoie un rapport texte.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

-- Les modules déjà chargés par Studio restent en cache après une synchronisation Rojo : on lit donc une COPIE du
-- dossier Shared, dont les modules sont neufs, et on la détruit en fin de contrôle.
local ServerStorage = game:GetService("ServerStorage")
for _, old in ServerStorage:GetChildren() do
	if old.Name == "_Test_pnj_shared" then
		old:Destroy()
	end
end
local Shared = ReplicatedStorage:WaitForChild("Shared"):Clone()
Shared.Name = "_Test_pnj_shared"
Shared.Parent = ServerStorage
local NpcData = require(Shared.data.NpcData)
local NpcMarcheData = require(Shared.data.NpcMarcheData)
local ContinentData = require(Shared.data.ContinentData)

local BODY = Vector3.new(2.6, 5.4, 2.6) -- boîte d'un PNJ (largeur, hauteur, profondeur), studs
local BODY_HEIGHT = 3.2 -- hauteur du centre de la boîte au-dessus du sol, studs
local FRONT_DISTANCE = 2 -- zone libre devant le PNJ, studs
local MAX_FROM_HINT = 6 -- écart de hauteur toléré avec le lieu (le port descend vers la mer et son ponton), studs
local FLAT_TOLERANCE = 0.6 -- écart de hauteur toléré, studs
local FLAT_OFFSET = 0.8 -- distance des points de planéité, studs
local MIN_SPACING = 1.8 -- distance minimale entre deux PNJ, studs
local RAY_ABOVE, RAY_DEPTH = 2, 40 -- mêmes valeurs que NpcService.groundAt
local STEP = 0.5 -- pas d'échantillonnage d'une ronde, studs
local SEARCH_RADIUS, SEARCH_STEP = 8, 1
local SERVICE_PROPS = { Etal = true, PosteForge = true, PosteAtelier = true }

local world = Workspace:WaitForChild("World")
local NOT_GROUND = { Vegetation = true, Ressources = true, Camps = true }
local solid = { Workspace.Terrain }
for _, child in world:GetChildren() do
	if not NOT_GROUND[child.Name] and not child:IsA("SpawnLocation") then
		table.insert(solid, child)
	end
end
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = solid
groundParams.IgnoreWater = true
local waterParams = RaycastParams.new()
waterParams.FilterType = Enum.RaycastFilterType.Include
waterParams.FilterDescendantsInstances = { Workspace.Terrain }
waterParams.IgnoreWater = false
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.FilterDescendantsInstances = { world }

local function isNpcModel(instance: Instance): boolean
	local model = instance:FindFirstAncestorOfClass("Model")
	return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

-- Sol sous (x, z) à partir de la hauteur `hint` du lieu, en traversant les PNJ statiques.
local function groundAt(x: number, z: number, hint: number): (number?, Instance?)
	local origin = Vector3.new(x, hint + RAY_ABOVE, z)
	local hit = Workspace:Raycast(origin, Vector3.new(0, -RAY_DEPTH, 0), groundParams)
	for _ = 1, 4 do
		if hit and isNpcModel(hit.Instance) then
			hit = Workspace:Raycast(hit.Position - Vector3.new(0, 0.05, 0), Vector3.new(0, -RAY_DEPTH, 0), groundParams)
		end
	end
	if hit == nil then
		return nil, nil
	end
	return hit.Position.Y, hit.Instance
end

local function inWater(x: number, z: number, y: number): boolean
	local hit = Workspace:Raycast(Vector3.new(x, y + 4, z), Vector3.new(0, -8, 0), waterParams)
	return hit ~= nil and hit.Material == Enum.Material.Water
end

local function blockers(position: Vector3, allowServiceProps: boolean): { string }
	local found = {}
	for _, part in Workspace:GetPartBoundsInBox(CFrame.new(position), BODY, overlap) do
		if not part:IsDescendantOf(world.Vegetation) and not isNpcModel(part) then
			local owner = part:FindFirstAncestorOfClass("Model")
			if not (allowServiceProps and owner ~= nil and SERVICE_PROPS[owner.Name]) then
				table.insert(found, (part:GetFullName():gsub("Workspace.World.", "")))
			end
		end
	end
	return found
end

-- Problèmes d'un point (vide si tout va bien) ; renvoie aussi le sol.
local function problems(x: number, z: number, hint: number, fx: number?, fz: number?, allow: boolean): ({ string }, number?)
	local issues = {}
	local y, floor = groundAt(x, z, hint)
	if y == nil then
		return { "pas de sol" }, nil
	end
	if math.abs(y - hint) > MAX_FROM_HINT then
		table.insert(issues, string.format("sol %.1f loin du lieu (%.1f)", y, hint))
	end
	-- Un ponton posé sur l'eau n'est pas « dans l'eau » : on ne teste l'eau que si le sol est le terrain.
	if floor ~= nil and floor:IsA("Terrain") and inWater(x, z, y) then
		table.insert(issues, "dans l'eau")
	end
	for _, offset in { { FLAT_OFFSET, 0 }, { -FLAT_OFFSET, 0 }, { 0, FLAT_OFFSET }, { 0, -FLAT_OFFSET } } do
		local other = groundAt(x + offset[1], z + offset[2], hint)
		if other == nil or math.abs(other - y) > FLAT_TOLERANCE then
			table.insert(issues, "sol en pente ou absent")
			break
		end
	end
	for _, name in blockers(Vector3.new(x, y + BODY_HEIGHT, z), allow) do
		table.insert(issues, "dans " .. name)
	end
	if fx ~= nil and fz ~= nil then
		local dx, dz = fx - x, fz - z
		local length = math.sqrt(dx * dx + dz * dz)
		if length > 0.01 then
			local front = Vector3.new(x + dx / length * FRONT_DISTANCE, y + BODY_HEIGHT, z + dz / length * FRONT_DISTANCE)
			for _, name in blockers(front, true) do
				table.insert(issues, "devant : " .. name)
			end
		end
	end
	return issues, y
end

-- Lieux de départ : hauteur et centre local.
local places = {}
for _, place in NpcData.startPlaces do
	places[place.id] = { x = place.x, z = place.z - ContinentData.start.z, y = place.y }
end

local rows = {}
for _, npc in NpcData.npcs do
	local place = places[npc.place]
	if place ~= nil then
		table.insert(rows, {
			id = npc.id,
			place = npc.place,
			hint = place.y,
			x = place.x + npc.x,
			z = place.z + npc.z,
			fx = place.x + npc.faceX,
			fz = place.z + npc.faceZ,
			allow = npc.service ~= nil or npc.forge == true or npc.role == "marchand",
			round = NpcMarcheData.startRounds[npc.id],
		})
	end
end

local report, failures = {}, 0
for _, row in rows do
	local issues = problems(row.x, row.z, row.hint, row.fx, row.fz, row.allow)
	-- Voisins trop proches.
	for _, other in rows do
		if other.id ~= row.id and (other.x - row.x) ^ 2 + (other.z - row.z) ^ 2 < MIN_SPACING ^ 2 then
			table.insert(issues, "trop près de " .. other.id)
		end
	end
	-- Ronde : chaque demi-stud du trajet.
	if row.round ~= nil then
		local startGround = groundAt(row.x, row.z, row.hint)
		for index = 2, #row.round do
			local a, b = row.round[index - 1], row.round[index]
			local length = math.sqrt((b.dx - a.dx) ^ 2 + (b.dz - a.dz) ^ 2)
			local steps = math.max(1, math.floor(length / STEP))
			for i = 0, steps do
				local px = row.x + a.dx + (b.dx - a.dx) * i / steps
				local pz = row.z + a.dz + (b.dz - a.dz) * i / steps
				local pointIssues, y = problems(px, pz, row.hint, nil, nil, false)
				if #pointIssues > 0 or (startGround ~= nil and y ~= nil and math.abs(y - startGround) > FLAT_TOLERANCE + 0.2) then
					table.insert(issues, string.format("ronde (%.1f,%.1f) : %s", px, pz, table.concat(pointIssues, ", ")))
					break
				end
			end
		end
	end
	if #issues == 0 then
		table.insert(report, row.id .. " OK")
	else
		failures += 1
		local suggestion = "aucun point libre"
		local best = math.huge
		for dx = -SEARCH_RADIUS, SEARCH_RADIUS, SEARCH_STEP do
			for dz = -SEARCH_RADIUS, SEARCH_RADIUS, SEARCH_STEP do
				local distance = math.sqrt(dx * dx + dz * dz)
				if distance < best and distance <= SEARCH_RADIUS then
					local found = problems(row.x + dx, row.z + dz, row.hint, row.fx, row.fz, row.allow)
					if #found == 0 then
						best = distance
						suggestion = string.format("libre à (%.1f, %.1f)", row.x + dx, row.z + dz)
					end
				end
			end
		end
		table.insert(report, string.format("%s ÉCHEC : %s -> %s", row.id, table.concat(issues, "; "), suggestion))
	end
end
table.insert(report, string.format("%d PNJ contrôlés, %d en échec", #rows, failures))
Shared:Destroy()
return table.concat(report, "\n")
