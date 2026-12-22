--!strict
-- Crée les MaterialVariant « RF_... » des bâtiments dans MaterialService, à partir des images envoyées sur Roblox.
-- Utilisation, dans la barre de commande de Studio, une fois les images envoyées (voir RECONSTRUCTION.md) :
--   require(game.ServerStorage.TexturesBatiments.Installer).installer()
-- Relancer est sans danger : une variante du même nom est mise à jour, jamais doublée.

local InsertService = game:GetService("InsertService")
local MaterialService = game:GetService("MaterialService")

local Installer = {}

local CARTES = {
	couleur = "ColorMap",
	relief = "NormalMap",
	rugosite = "RoughnessMap",
	metal = "MetalnessMap",
}

-- L'envoi donne souvent l'identifiant d'un Decal ; une MaterialVariant attend celui de l'image qu'il contient.
local function versImage(id: string): string
	local numero = tonumber(string.match(id, "%d+"))
	if not numero then
		return id
	end
	local ok, modele = pcall(function()
		return InsertService:LoadAsset(numero)
	end)
	if not ok then
		return id
	end
	local decal = (modele :: Instance):FindFirstChildWhichIsA("Decal", true)
	local image = if decal then decal.Texture else id;
	(modele :: Instance):Destroy()
	return image
end

function Installer.installer(): number
	local dossier = script.Parent :: Instance
	local matieres = require(dossier:FindFirstChild("Matieres") :: ModuleScript) :: any
	local ids = require(dossier:FindFirstChild("Identifiants") :: ModuleScript) :: any
	local faites, manquantes = 0, {}
	for nom, m in matieres do
		local variante = MaterialService:FindFirstChild("RF_" .. nom)
		if not (variante and variante:IsA("MaterialVariant")) then
			variante = Instance.new("MaterialVariant")
			variante.Name = "RF_" .. nom
		end
		local v = variante :: any
		v.BaseMaterial = (Enum.Material :: any)[m[1]]
		v.StudsPerTile = m[2]
		for carte, propriete in CARTES do
			local id = ids[nom .. "_" .. carte]
			if id then
				v[propriete] = versImage(id)
			else
				table.insert(manquantes, nom .. "_" .. carte)
			end
		end
		v.Parent = MaterialService
		faites += 1
	end
	if #manquantes > 0 then
		warn("Images sans identifiant : " .. table.concat(manquantes, ", "))
	end
	print(faites .. " matières installées dans MaterialService.")
	return faites
end

return Installer
