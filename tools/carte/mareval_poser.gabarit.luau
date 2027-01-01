-- Écrit par tools/carte/mareval_ville.py : ne pas retoucher à la main.
-- Port-de-Mareval est déjà posée : rien n'est posé, déplacé ni effacé ici. Seule la matière de quelques cases du
-- sol change (talus pavé vers la craie, herbe au pied des maisons hautes vers le pavé) ; la forme ne change pas.
-- En Edit. À relancer tant que la réponse commence par « à suivre ». VIDER = true remet les matières d'avant.
local VIDER = false
local SECONDES = 90
local SLIM = false -- true : LevelOfDetail SLIM sur les maisons posées (sans effet sans StreamingEnabled, à essayer)

local depart = os.clock()
local Workspace = game:GetService("Workspace")
local Terrain = Workspace.Terrain
local VOXEL = 4
local CANAUX = { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }

local carte = Workspace:FindFirstChild("Carte")
local cote = carte and carte:FindFirstChild("Cote")
assert(cote, "Workspace.Carte.Cote absent : Port-de-Mareval n'est pas dans ce lieu")

local dossier = cote:FindFirstChild("SolMareval")
local function region(x, y0, z, haut)
	return Region3.new(
		Vector3.new(x - 2, y0 * VOXEL, z - 2),
		Vector3.new(x + 2, (y0 + haut) * VOXEL, z + 2)
	)
end

if VIDER then
	if not dossier then
		return "rien à remettre"
	end
	for _, v in dossier:GetChildren() do
		local x, y0, z, haut = table.unpack(string.split(v.Name, "_"))
		local r = region(tonumber(x), tonumber(y0), tonumber(z), tonumber(haut))
		local lu = Terrain:ReadVoxelChannels(r, VOXEL, CANAUX)
		for y, m in string.gmatch(v.Value, "(%d+),(%d+);") do
			lu.SolidMaterialIndex[1][tonumber(y)][1] = tonumber(m)
		end
		Terrain:WriteVoxelChannels(r, VOXEL, lu)
		v:Destroy()
		if os.clock() - depart > SECONDES then
			return "à suivre : relancer pour finir de remettre"
		end
	end
	dossier:Destroy()
	return "matières remises"
end

local CASES = [[
@CASES@
]]

-- Numéro d'une matière, lu sur un cube écrit tout en bas puis remis comme avant.
local coin = Vector3.new(-27452, -480, 1000)
local cube = Region3.new(coin, coin + Vector3.one * VOXEL)
local function numero(matiere)
	local avant = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX)
	Terrain:WriteVoxels(cube, VOXEL, { { { matiere } } }, { { { 1 } } })
	local n = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX).SolidMaterialIndex[1][1][1]
	Terrain:WriteVoxelChannels(cube, VOXEL, avant)
	return n
end
local pave, craie = numero(Enum.Material.Pavement), numero(Enum.Material.Limestone)
local galets = numero(Enum.Material.Cobblestone)
local herbes = { [numero(Enum.Material.Grass)] = true, [numero(Enum.Material.LeafyGrass)] = true }
local regles = {
	talus = { vers = craie, depuis = { [pave] = true, [galets] = true } },
	rues = { vers = pave, depuis = herbes },
}

if not dossier then
	dossier = Instance.new("Folder")
	dossier.Name, dossier.Parent = "SolMareval", cote
end

local peintes, voxels = 0, 0
for genre, x, z, h in string.gmatch(CASES, "(%a+) (%-?%d+) (%-?%d+) (%-?[%d%.]+)") do
	x, z, h = tonumber(x), tonumber(z), tonumber(h)
	local y0, haut = math.floor(h / VOXEL) - 2, 4
	local nom = string.format("%d_%d_%d_%d", x, y0, z, haut)
	if not dossier:FindFirstChild(nom) then
		local r = region(x, y0, z, haut)
		local lu = Terrain:ReadVoxelChannels(r, VOXEL, CANAUX)
		local m, s, regle = lu.SolidMaterialIndex, lu.SolidOccupancy, regles[genre]
		local anciennes = {}
		for y = 1, haut do
			if s[1][y][1] > 0.004 and regle.depuis[m[1][y][1]] then
				table.insert(anciennes, string.format("%d,%d;", y, m[1][y][1]))
				m[1][y][1] = regle.vers
			end
		end
		if #anciennes > 0 then
			Terrain:WriteVoxelChannels(r, VOXEL, lu)
			voxels += #anciennes
		end
		local v = Instance.new("StringValue")
		v.Name, v.Value, v.Parent = nom, table.concat(anciennes), dossier
		peintes += 1
		if os.clock() - depart > SECONDES then
			return string.format("à suivre : relancer (%d cases faites)", peintes)
		end
	end
end

local maisons = 0
if SLIM then
	local mareval = cote:FindFirstChild("Mareval", true)
	for _, m in if mareval then mareval:GetDescendants() else {} do
		if m:IsA("Model") and string.find(m.Name, "maison") then
			m.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
			maisons += 1
		end
	end
end

return string.format(
	"Mareval : %d cases vues, %d voxels repeints, %d maisons en SLIM",
	peintes,
	voxels,
	maisons
)
