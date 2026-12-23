--!strict
-- Lot 15 : rôle Water pour les plans d'eau des modèles posés (fontaine, puits, abreuvoirs).
-- Les gabarits CarteVisuals les marquent Role = Glass ; un plan d'eau est une pièce de verre plate (épaisseur
-- inférieure au dixième de sa plus grande dimension) dans un modèle de la liste WATER_MODELS. Les vitres des
-- lampadaires et des bâtiments restent Glass. Relançable sans doublon (les pièces déjà Water sont ignorées).
-- Ne modifie PAS les gabarits de ReplicatedStorage.CarteVisuals (hors zone) : voir « Demandes au pilote ».
local Workspace = game:GetService("Workspace")

local WATER_MODELS: { [string]: boolean } = {
	fontaine_statue = true,
	puits_pierre = true,
	puits_bois = true,
	puits_couvert = true,
	abreuvoir = true,
}
local FLAT_RATIO = 0.1 -- épaisseur / plus grande dimension en dessous de laquelle une pièce de verre est un plan d'eau
local FOLDERS = { "DecorCarte", "RetouchesCarte", "DecorPort", "DecorReperes", "DecorNature" }

local world = Workspace:WaitForChild("World")
local changed, models, kept = 0, 0, 0
local lines: { string } = {}
for _, folderName in FOLDERS do
	local folder = world:FindFirstChild(folderName)
	if folder then
		for _, m in folder:GetChildren() do
			local name = m:GetAttribute("DecorName") :: string?
			if m:IsA("Model") and name and WATER_MODELS[name] then
				models += 1
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p:GetAttribute("Role") == "Glass" then
						local s = p.Size
						local big = math.max(s.X, s.Y, s.Z)
						if math.min(s.X, s.Y, s.Z) / big < FLAT_RATIO then
							p:SetAttribute("Role", "Water")
							changed += 1
							table.insert(
								lines,
								string.format(
									"  %s/%s : %.1fx%.1fx%.1f -> Water (matériau %s)",
									name,
									p.Name,
									s.X,
									s.Y,
									s.Z,
									p.Material.Name
								)
							)
						else
							kept += 1
							table.insert(
								lines,
								string.format(
									"  %s/%s : %.1fx%.1fx%.1f reste Glass (pas plat)",
									name,
									p.Name,
									s.X,
									s.Y,
									s.Z
								)
							)
						end
					end
				end
			end
		end
	end
end
return string.format(
	"rôle Water : %d pièces changées dans %d modèles, %d pièces Glass conservées\n%s",
	changed,
	models,
	kept,
	table.concat(lines, "\n")
)
