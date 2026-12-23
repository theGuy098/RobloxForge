-- Écrit (ou efface) dans Terrain une zone rectangulaire du continent dessiné. Rejouable : chaque morceau remplace
-- ce qui s'y trouvait ; deux zones voisines se raccordent, car tout dépend seulement de (x, z).
-- À lancer dans Studio, en Edit. Modules lus dans ReplicatedStorage.Shared, ou à défaut dans un dossier
-- temporaire ServerStorage._Test_relief_carte (CarteRelief, CarteSols, carte) que l'appelant détruit ensuite.
-- Extrait compact de la grille : python tools/carte/exporter_grille.py --zone X0 X1 Z0 Z1 FICHIER

local REGLAGES = {
	mode = "ecrire", -- "ecrire" ou "effacer"
	-- Bords (studs), arrondis à la case. Déjà écrits : Val d'Aube (-2252, 1748, 5152, 9152), Brèchemoulin et
	-- le fleuve (-4900, -2252, 5152, 9152), Route de la Farine jusqu'à la porte sud (-4900, 1748, 1652, 5152).
	x0 = -2252,
	x1 = 1748,
	z0 = 5152,
	z1 = 9152,
	budget = 100, -- secondes par appel ; relancer avec `debut` = le numéro rendu pour finir
	debut = 1,
}

local VOXEL = 4 -- studs
local CHUNK = 64 -- voxels par côté d'un morceau
local THICKNESS = 24 -- voxels sous la surface : sous 16, Roblox peut masquer un sol vu de loin
local LIFT = VOXEL / 2 -- Roblox dessine la surface une demi-case plus haut que l'occupation (mesuré au rayon) ; pas l'eau
local CLEAR_LOW, CLEAR_HIGH = -512, 3072 -- tranche effacée (studs) : du fond marin au plus haut sommet

local Terrain = workspace.Terrain
local AIR = Enum.Material.Air

local function snap(value: number): number
	return math.floor(value / VOXEL + 0.5) * VOXEL
end

local x0, z0 = snap(REGLAGES.x0), snap(REGLAGES.z0)
local wide, deep = (snap(REGLAGES.x1) - x0) // VOXEL, (snap(REGLAGES.z1) - z0) // VOXEL -- voxels
local across, along = math.ceil(wide / CHUNK), math.ceil(deep / CHUNK) -- morceaux
local started = os.clock()

local function forEachChunk(action: (number, number, number, number) -> ()): string
	for index = REGLAGES.debut, across * along do
		local i, j = (index - 1) % across, (index - 1) // across
		action(
			x0 + i * CHUNK * VOXEL,
			z0 + j * CHUNK * VOXEL,
			math.min(CHUNK, wide - i * CHUNK),
			math.min(CHUNK, deep - j * CHUNK)
		)
		task.wait()
		if os.clock() - started > REGLAGES.budget and index < across * along then
			return `à suivre : debut = {index + 1} sur {across * along}`
		end
	end
	return `fini : {across * along} morceaux`
end

if REGLAGES.mode == "effacer" then
	local state = forEachChunk(function(cx, cz, w, d)
		for y = CLEAR_LOW, CLEAR_HIGH - 512, 512 do
			Terrain:FillBlock(
				CFrame.new(cx + w * VOXEL / 2, y + 256, cz + d * VOXEL / 2),
				Vector3.new(w * VOXEL, 512, d * VOXEL),
				AIR
			)
		end
	end)
	return `effacement {state}, {math.round(os.clock() - started)} s`
end

local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local temporary = game:GetService("ServerStorage"):FindFirstChild("_Test_relief_carte")
local logic = if temporary then temporary else (shared :: any).logic
local data = if temporary then temporary else (shared :: any).data
local CarteRelief = require(logic.CarteRelief) :: any
local CarteSols = require(logic.CarteSols) :: any
local reader = CarteRelief.new(require(data.carte) :: any)

local voxels, wetColumns, lowest, highest = 0, 0, math.huge, -math.huge

local state = forEachChunk(function(cx, cz, w, d)
	-- Hauteurs avec une colonne de marge, pour la pente réelle (bosses et berges comprises).
	local heights, levels, extras = {}, {}, {}
	local low, high = math.huge, -math.huge
	for a = 0, w + 1 do
		local hRow, lRow, eRow = table.create(d + 2), {}, table.create(d + 2)
		for b = 0, d + 1 do
			local h, level, _, _, shore, axis, half, way =
				reader.sample(cx + (a - 0.5) * VOXEL, cz + (b - 0.5) * VOXEL)
			hRow[b + 1], lRow[b + 1], eRow[b + 1] = h, level or false, { shore, axis, half, way }
			low, high = math.min(low, h), math.max(high, h, level or h)
		end
		heights[a + 1], levels[a + 1], extras[a + 1] = hRow, lRow, eRow
	end
	lowest, highest = math.min(lowest, low), math.max(highest, high)

	local y0 = math.floor(low / VOXEL) - THICKNESS
	local tall = math.ceil(high / VOXEL) + 2 - y0
	local materials, solids, liquids = table.create(w), table.create(w), table.create(w)
	for a = 1, w do
		local mPlane, sPlane, wPlane = table.create(tall), table.create(tall), table.create(tall)
		for y = 1, tall do
			mPlane[y], sPlane[y], wPlane[y] =
				table.create(d, AIR), table.create(d, 0), table.create(d, 0)
		end
		for b = 1, d do
			local h, level = heights[a + 1][b + 1], levels[a + 1][b + 1]
			local dx = (heights[a + 2][b + 1] - heights[a][b + 1]) / (2 * VOXEL)
			local dz = (heights[a + 1][b + 2] - heights[a + 1][b]) / (2 * VOXEL)
			local x, z = cx + (a - 0.5) * VOXEL, cz + (b - 0.5) * VOXEL
			local biome = reader.biome(x, z)
			-- Une seule matière sur toute l'épaisseur : une autre, plus bas, ressortirait en plaques dans la
			-- version allégée que Roblox montre de loin.
			local extra = extras[a + 1][b + 1]
			local material = Enum.Material[CarteSols.pick(
				biome,
				x,
				z,
				dx,
				dz,
				extra[1],
				level and level > h,
				extra[2],
				extra[3],
				extra[4]
			)]
			-- Une seule couche partielle, comptée à la verticale. Mesuré au rayon sur des pentes de 0,1 à 1,2 :
			-- 0,1 stud d'écart, contre 0,3 à 0,7 avec deux couches de transition.
			local surface = math.floor(h / VOXEL) - y0 + 1
			for y = math.max(1, surface - THICKNESS), tall do
				local centre = (y0 + y - 0.5) * VOXEL
				local solid = math.clamp(0.5 + (h - LIFT - centre) / VOXEL, 0, 1)
				if solid > 0.004 then
					mPlane[y][b] = material
					sPlane[y][b] = solid
				end
				if level and solid < 1 then
					local liquid = math.clamp(0.5 + (level - centre) / VOXEL, 0, 1)
					if liquid > 0.004 then
						wPlane[y][b] = liquid
					end
				elseif solid <= 0.004 then
					break
				end
			end
			if level then
				wetColumns += 1
			end
		end
		materials[a], solids[a], liquids[a] = mPlane, sPlane, wPlane
	end
	-- L'ancien sol, plus haut ou plus bas que le nouveau, est effacé sur toute la tranche.
	Terrain:FillBlock(
		CFrame.new(cx + w * VOXEL / 2, (CLEAR_LOW + CLEAR_HIGH) / 2, cz + d * VOXEL / 2),
		Vector3.new(w * VOXEL, CLEAR_HIGH - CLEAR_LOW, d * VOXEL),
		AIR
	)
	Terrain:WriteVoxelChannels(
		Region3.new(
			Vector3.new(cx, y0 * VOXEL, cz),
			Vector3.new(cx + w * VOXEL, (y0 + tall) * VOXEL, cz + d * VOXEL)
		),
		VOXEL,
		{ SolidMaterial = materials, SolidOccupancy = solids, LiquidOccupancy = liquids }
	)
	voxels += w * tall * d
end)
return `terrain {state}, {math.round(os.clock() - started)} s, {math.round(voxels / 1e5) / 10} M voxels, `
	.. `altitudes {math.round(lowest)} à {math.round(highest)}, colonnes d'eau {wetColumns}`
