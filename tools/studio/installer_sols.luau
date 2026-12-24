-- Matières peintes du terrain (SolsData). Rejouable : variantes et cases mises à jour, jamais doublées.
-- "installer" : MaterialVariant + cases du terrain. "peindre" : dans la zone, remplace les matières d'origine par
-- les cases de la région (la forme du sol et l'eau ne changent pas). "retablir" : l'inverse.
-- SolsData est lu dans ServerStorage._Test_sols, sinon dans ReplicatedStorage.Shared.data.

local REGLAGES = {
	mode = "installer",
	region = "val_daube",
	x0 = -480,
	x1 = -400,
	z0 = 6760,
	z1 = 6840,
	y0 = -64,
	y1 = 256,
}

local VOXEL = 4 -- studs
local BLOC = 64 -- voxels par côté d'un morceau

local MaterialService = game:GetService("MaterialService")
local Terrain = workspace.Terrain
local essai = game:GetService("ServerStorage"):FindFirstChild("_Test_sols")
local module = (essai and essai:FindFirstChild("SolsData"))
	or (game:GetService("ReplicatedStorage") :: any).Shared.data.SolsData
local Sols = require(module:Clone()) :: any

if REGLAGES.mode == "installer" then
	for nom, m in Sols.matieres do
		local variante = MaterialService:FindFirstChild(Sols.PREFIXE .. nom) or Instance.new("MaterialVariant")
		variante.Name = Sols.PREFIXE .. nom
		variante.BaseMaterial = Enum.Material[m.base]
		variante.ColorMap = `rbxassetid://{m.couleur}`
		variante.NormalMap = `rbxassetid://{m.relief}`
		variante.RoughnessMap = `rbxassetid://{m.rugosite}`
		variante.StudsPerTile = m.carreau
		variante.MaterialPattern = Enum.MaterialPattern.Organic -- tourne et décale chaque carreau : pas de motif répété
		variante.Parent = MaterialService
	end
	for _, c in Sols.cases do
		local m = Sols.matieres[c.matiere]
		Terrain:SetMaterialSlot(
			c.numero,
			Enum.Material[m.base],
			Sols.PREFIXE .. c.matiere,
			Color3.fromRGB(table.unpack(c.teinte))
		)
	end
	return "matières et cases installées"
end

-- Case d'origine de chaque matière, lue dans le terrain plutôt que supposée.
local origine: { [string]: number } = {}
for numero = 2, 22 do
	local base = Terrain:GetMaterialSlot(numero)
	if base then
		origine[base.Name] = numero
	end
end
local echange: { [number]: number } = {}
for matiere, cle in Sols.regions[REGLAGES.region] do
	local avant, apres = origine[matiere], Sols.cases[cle].numero
	if REGLAGES.mode == "peindre" then
		echange[avant] = apres
	else
		echange[apres] = avant
	end
end

local changes = 0
for x = REGLAGES.x0, REGLAGES.x1 - 1, BLOC * VOXEL do
	for z = REGLAGES.z0, REGLAGES.z1 - 1, BLOC * VOXEL do
		local zone = Region3.new(
			Vector3.new(x, REGLAGES.y0, z),
			Vector3.new(
				math.min(x + BLOC * VOXEL, REGLAGES.x1),
				REGLAGES.y1,
				math.min(z + BLOC * VOXEL, REGLAGES.z1)
			)
		)
		local lu = Terrain:ReadVoxelChannels(zone, VOXEL, { "SolidMaterialIndex", "SolidOccupancy" })
		local index = lu.SolidMaterialIndex
		local touche = false
		for a = 1, lu.Size.X do
			for b = 1, lu.Size.Y do
				local ligne = index[a][b]
				for c = 1, lu.Size.Z do
					local nouveau = echange[ligne[c]]
					if nouveau then
						ligne[c] = nouveau
						changes += 1
						touche = true
					end
				end
			end
		end
		if touche then
			Terrain:WriteVoxelChannels(
				zone,
				VOXEL,
				{ SolidMaterialIndex = index, SolidOccupancy = lu.SolidOccupancy }
			)
		end
		task.wait()
	end
end
return `{REGLAGES.mode} : {changes} voxels`
