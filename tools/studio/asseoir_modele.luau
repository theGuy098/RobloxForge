--!nocheck
-- Assoit un grand modèle sur le terrain : aplanit le sol sous son emprise, avec un talus doux autour. À lancer en Edit,
-- sous verrou, APRÈS tools/monde_gen/40_zone_terrain.luau (qui efface ce travail : c'est aussi la façon de l'annuler,
-- en relançant 40 sur le rectangle rendu par ce script). Relançable : le résultat ne dépend que du sol présent.
-- L'emprise est lue sur les boîtes de collision du modèle posé (tools/studio/poser_modele.luau).
local MODELE = { "Carte", "ValDAube", "Colosse" } -- chemin sous Workspace
local NIVEAU = 120 -- studs : sol plat voulu. Le Colosse demandait 125,7 ; 120 équilibre déblai et remblai
local SOL_MODELE = 5 -- studs : niveau_sol du manifeste, le modèle est ensuite descendu à NIVEAU - SOL_MODELE
local MARGE = 26 -- studs plats autour des boîtes : la terre remuée du modèle dépasse d'autant
local TALUS = 110 -- studs de raccord : 25 studs de remblai font alors une pente de 13°
local PAS_EMPRISE = 8 -- studs entre deux points d'emprise

local VOXEL, MORCEAU, EPAISSEUR = 4, 32, 24 -- mêmes règles que 40_zone_terrain.luau
local LIFT = VOXEL / 2
local AIR = Enum.Material.Air
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain

local modele = Workspace
for _, nom in MODELE do
	modele = modele[nom]
end

local rayons = RaycastParams.new()
rayons.FilterType = Enum.RaycastFilterType.Include
rayons.FilterDescendantsInstances = { Terrain }
rayons.IgnoreWater = true
local function sol(x, z)
	local r = Workspace:Raycast(Vector3.new(x, 1500, z), Vector3.new(0, -3000, 0), rayons)
	return r and r.Position.Y, r and r.Material
end

-- Points d'emprise : dessus de chaque boîte, projeté au sol.
local vus, emprise = {}, {}
local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
for _, b in modele:GetDescendants() do
	if not (b:IsA("BasePart") and b.Parent.Name == "Collisions") then
		continue
	end
	local t = b.Size / 2
	for i = -1, 1, math.min(1, PAS_EMPRISE / t.X) do
		for j = -1, 1, math.min(1, PAS_EMPRISE / t.Y) do
			for k = -1, 1, math.min(1, PAS_EMPRISE / t.Z) do
				local p = b.CFrame:PointToWorldSpace(Vector3.new(i * t.X, j * t.Y, k * t.Z))
				local gx, gz = math.round(p.X / PAS_EMPRISE), math.round(p.Z / PAS_EMPRISE)
				if not vus[gx * 10000 + gz] then
					vus[gx * 10000 + gz] = true
					local x, z = gx * PAS_EMPRISE, gz * PAS_EMPRISE
					table.insert(emprise, { x, z })
					x0, x1, z0, z1 =
						math.min(x0, x), math.max(x1, x), math.min(z0, z), math.max(z1, z)
				end
			end
		end
	end
end
local bord = MARGE + TALUS + VOXEL
local function caler(v)
	return math.floor(v / VOXEL) * VOXEL
end
x0, x1, z0, z1 = caler(x0 - bord), caler(x1 + bord), caler(z0 - bord), caler(z1 + bord)

local function distance(x, z)
	local d2 = math.huge
	for _, p in emprise do
		local d = (p[1] - x) ^ 2 + (p[2] - z) ^ 2
		if d < d2 then
			d2 = d
		end
	end
	return math.sqrt(d2)
end

local touches, haut, bas = 0, 0, 0
for cx = x0, x1 - VOXEL, MORCEAU * VOXEL do
	for cz = z0, z1 - VOXEL, MORCEAU * VOXEL do
		local w, d = math.min(MORCEAU, (x1 - cx) / VOXEL), math.min(MORCEAU, (z1 - cz) / VOXEL)
		local cibles, matieres, mini, maxi, change = {}, {}, math.huge, -math.huge, false
		for a = 1, w do
			cibles[a], matieres[a] = {}, {}
			for b = 1, d do
				local x, z = cx + (a - 0.5) * VOXEL, cz + (b - 0.5) * VOXEL
				local h, m = sol(x, z)
				assert(h, "aucun sol : lancer 40_zone_terrain.luau d'abord")
				local t = 1 - math.clamp((distance(x, z) - MARGE) / TALUS, 0, 1)
				local n = h + (NIVEAU - h) * t * t * (3 - 2 * t)
				cibles[a][b], matieres[a][b] = n, m
				mini, maxi = math.min(mini, n, h), math.max(maxi, n, h)
				change = change or t > 0
				haut, bas = math.max(haut, n - h), math.max(bas, h - n)
			end
		end
		if change then
			local y0 = math.floor(mini / VOXEL) - EPAISSEUR
			local tall = math.ceil(maxi / VOXEL) + 2 - y0
			local mats, pleins, eaux = {}, {}, {}
			for a = 1, w do
				local mp, sp, wp = {}, {}, {}
				for y = 1, tall do
					mp[y], sp[y], wp[y] =
						table.create(d, AIR), table.create(d, 0), table.create(d, 0)
					local centre = (y0 + y - 0.5) * VOXEL
					for b = 1, d do
						local plein = math.clamp(0.5 + (cibles[a][b] - LIFT - centre) / VOXEL, 0, 1)
						if plein > 0.004 then
							mp[y][b], sp[y][b] = matieres[a][b], plein
						end
					end
				end
				mats[a], pleins[a], eaux[a] = mp, sp, wp
			end
			Terrain:WriteVoxelChannels(
				Region3.new(
					Vector3.new(cx, y0 * VOXEL, cz),
					Vector3.new(cx + w * VOXEL, (y0 + tall) * VOXEL, cz + d * VOXEL)
				),
				VOXEL,
				{ SolidMaterial = mats, SolidOccupancy = pleins, LiquidOccupancy = eaux }
			)
			touches += w * d
		end
		task.wait()
	end
end

-- Le modèle descend au nouveau niveau.
for _, m in modele:GetChildren() do
	local p = m:GetPivot()
	m:PivotTo(p + Vector3.yAxis * (NIVEAU - SOL_MODELE - p.Position.Y))
end
return string.format(
	"%d colonnes, remblai %.1f au plus, déblai %.1f au plus ; rectangle x[%d, %d] z[%d, %d]",
	touches,
	haut,
	bas,
	x0,
	x1,
	z0,
	z1
)
