--!nocheck
-- 21_creatures_rares.luau : pose le repaire de chaque créature rare (data/monstres/creatures_rares) dans
-- Workspace.World.Camps, au format des autres camps, avec l'attribut Rare = true. Relançable : remplace seulement les
-- repaires qu'il a posés. Plus la créature est forte, plus elle vit loin d'Anse-aux-Mouettes.
-- Marque aussi les 38 gabarits comme ModeleV2 : leurs couleurs et leur taille d'origine sont gardées.
local RS = game:GetService("ReplicatedStorage")
local copie = RS.Shared.data.monstres.creatures_rares:Clone() -- copie neuve : `require` garde l'ancien code en Edit
copie.Parent = game:GetService("ServerStorage")
local Rares = require(copie)
copie:Destroy()
local dossier = workspace.World.Camps
for _, camp in dossier:GetChildren() do
	if camp:GetAttribute("Rare") == true then
		camp:Destroy()
	end
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { workspace.Terrain }
params.IgnoreWater = false
local VILLES = { { 0, 250, 130 }, { -620, 650, 150 }, { 434, -720, 145 } } -- x, z, rayon
local ROUTE = {
	{ -620, 640 },
	{ -420, 520 },
	{ -180, 380 },
	{ 0, 250 },
	{ 60, 20 },
	{ 40, -220 },
	{ 180, -460 },
	{ 430, -720 },
}
local occupes = {}
for _, camp in dossier:GetChildren() do
	table.insert(occupes, { camp.Position.X, camp.Position.Z, camp:GetAttribute("Radius") + 60 })
end
local function route(x, z)
	local best = math.huge
	for i = 1, #ROUTE - 1 do
		local ax, az, bx, bz = ROUTE[i][1], ROUTE[i][2], ROUTE[i + 1][1], ROUTE[i + 1][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2))
	end
	return best
end
local function sol(x, z, rayon)
	local bas, haut, centre = math.huge, -math.huge, nil
	for i = -1, 1 do
		for j = -1, 1 do
			local h = workspace:Raycast(
				Vector3.new(x + i * rayon * 0.7, 700, z + j * rayon * 0.7),
				Vector3.new(0, -900, 0),
				params
			)
			if h == nil or h.Material == Enum.Material.Water or h.Normal.Y < 0.85 then
				return nil
			end
			bas, haut = math.min(bas, h.Position.Y), math.max(haut, h.Position.Y)
			if i == 0 and j == 0 then
				centre = h.Position.Y
			end
		end
	end
	return if haut - bas <= 7 and bas >= 5 and haut <= 110 then centre else nil
end
local rng = Random.new(21)
local lignes, manques = {}, {}
for _, c in Rares.list do
	local vise = 260 + (c.level - 2) / 42 * 1150
	local choix, meilleur = nil, -math.huge
	for _ = 1, 700 do
		local angle, d = rng:NextNumber(0, math.pi * 2), vise + rng:NextNumber(-140, 140)
		local x, z = math.cos(angle) * d, 250 + math.sin(angle) * d
		if math.abs(x) < 1400 and math.abs(z) < 1400 and route(x, z) > 70 then
			local libre, ecart = true, math.huge
			for _, v in VILLES do
				local dv = math.sqrt((x - v[1]) ^ 2 + (z - v[2]) ^ 2)
				if dv < v[3] + 110 then
					libre = false
				end
			end
			for _, o in occupes do
				local dist = math.sqrt((x - o[1]) ^ 2 + (z - o[2]) ^ 2) - o[3]
				if dist < Rares.RADIUS + 20 then
					libre = false
				end
				ecart = math.min(ecart, dist)
			end
			if libre then
				local note = math.min(ecart, 260) - math.abs(d - vise) * 0.6
				if note > meilleur then
					local y = sol(x, z, Rares.RADIUS)
					if y then
						choix, meilleur = Vector3.new(x, y, z), note
					end
				end
			end
		end
	end
	if choix == nil then
		table.insert(manques, c.id)
	else
		table.insert(occupes, { choix.X, choix.Z, Rares.RADIUS + 40 })
		local p = Instance.new("Part")
		p.Name = Rares.nameKey(c.id)
		p.Anchored, p.Size, p.CFrame = true, Vector3.one, CFrame.new(choix)
		p.Material, p.Transparency = Enum.Material.Air, 1
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		p:SetAttribute("Level", c.level)
		p:SetAttribute("Count", c.count)
		p:SetAttribute("Radius", Rares.RADIUS)
		p:SetAttribute("NameKey", p.Name)
		p:SetAttribute("Species", c.id)
		p:SetAttribute("Boss", false)
		p:SetAttribute("Rare", true)
		p.Parent = dossier
		table.insert(lignes, string.format("%s n%d (%.0f, %.0f)", c.id, c.level, choix.X, choix.Z))
	end
	task.wait()
end
local gabarits = 0
for _, c in Rares.list do
	local g = RS.MonsterVisuals:FindFirstChild(c.id)
	if g then
		g:SetAttribute("ModeleV2", true)
		gabarits += 1
	end
end
return #lignes
	.. " repaires, "
	.. gabarits
	.. " gabarits. Manquants : "
	.. table.concat(manques, ", ")
	.. "\n"
	.. table.concat(lignes, "\n")
