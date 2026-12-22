--!strict
-- Range les modèles de matériaux importés (paquets .glb) : un Model par matériau dans ServerStorage.ModelesMateriaux,
-- avec couleur, matière, transparence et point d'appui. Fourni dans outils_materiaux.rbxmx, avec les tables Finis1 et Finis2.
-- Dans la barre de commande : require(game.ServerStorage.OutilsMateriaux.Ranger).ranger()
-- Se relance sans risque : un matériau déjà rangé est remplacé.
local ServerStorage = game:GetService("ServerStorage")

local FINIS = {
	m = { "SmoothPlastic", 0, 0 },
	s = { "SmoothPlastic", 0, 0.03 },
	b = { "SmoothPlastic", 0, 0.12 },
	M = { "Metal", 0, 0.1 },
	g = { "Glass", 0.3, 0 },
	v = { "Glass", 0.5, 0.05 },
	l = { "Neon", 0, 0 },
}

local Ranger = {}

-- Rend le nombre de matériaux rangés et la liste de ceux qui manquent.
function Ranger.ranger(source: Instance?): (number, { string })
	local tables = {}
	for _, nom in { "Finis1", "Finis2" } do
		for id, code in (require :: any)((script.Parent :: any)[nom]) do
			tables[id] = code
		end
	end
	local dossier = ServerStorage:FindFirstChild("ModelesMateriaux") or Instance.new("Folder")
	dossier.Name = "ModelesMateriaux"
	dossier.Parent = ServerStorage

	-- Toutes les pièces importées, groupées par matériau : le nom est « <id>__<partie> ».
	local pieces: { [string]: { [string]: BasePart } } = {}
	for _, racine in if source then { source } else { workspace, ServerStorage } :: { Instance } do
		for _, objet in racine:GetDescendants() do
			if objet:IsA("MeshPart") and not objet:IsDescendantOf(dossier) then
				local id, partie = string.match(objet.Name, "^(.+)__([%w_]+)$")
				if id and partie and tables[id] then
					pieces[id] = pieces[id] or {}
					pieces[id][partie] = objet
				end
			end
		end
	end

	local ranges = 0
	for id, parties in pieces do
		local ancien = dossier:FindFirstChild(id)
		if ancien then
			ancien:Destroy()
		end
		local modele = Instance.new("Model")
		modele.Name = id
		local premiere: BasePart? = nil
		for partie, fini, couleur in string.gmatch(tables[id], "([%w_]+):(%a)(%x%x%x%x%x%x)") do
			local piece = parties[partie]
			if piece then
				local regle = FINIS[fini]
				piece.Name = partie
				piece.Color = Color3.fromHex(couleur)
				piece.Material = (Enum.Material :: any)[regle[1]]
				piece.Transparency = regle[2]
				piece.Reflectance = regle[3]
				piece.CanCollide = false
				piece.CastShadow = false
				piece.Anchored = true
				piece.Parent = modele
				premiere = premiere or piece
			end
		end
		modele.PrimaryPart = premiere
		modele.Parent = dossier
		ranges += 1
	end

	local manquants = {}
	for id in tables do
		if not dossier:FindFirstChild(id) then
			table.insert(manquants, id)
		end
	end
	print(string.format("%d matériaux rangés, %d encore absents.", ranges, #manquants))
	return ranges, manquants
end

return Ranger
