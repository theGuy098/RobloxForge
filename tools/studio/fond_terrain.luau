-- Fond vert sombre sous tout le terrain du Val d'Aube (y = 20, dans la masse). Entre deux niveaux de détail du
-- terrain, le moteur laisse de fines fentes aux limites de ses blocs (par exemple z = 7168) : on y voyait le ciel.
-- Quatre pièces sans collision ni ombre. En Edit, sous verrou ; relançable.
local COTE, Y = 2000, 20 -- studs
local carte = workspace.Carte
local vieux = carte:FindFirstChild("Sous_sol")
if vieux then
	vieux:Destroy()
end
local dossier = Instance.new("Folder")
dossier.Name = "Sous_sol"
for i = 0, 1 do
	for j = 0, 1 do
		local p = Instance.new("Part")
		p.Name, p.Anchored = "Fond", true
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		p.Size = Vector3.new(COTE, 1, COTE)
		p.Position = Vector3.new(-1252 + COTE * i, Y, 6152 + COTE * j)
		p.Color, p.Material = Color3.fromRGB(30, 84, 36), Enum.Material.SmoothPlastic
		p.Parent = dossier
	end
end
dossier.Parent = carte
return "fond posé"
