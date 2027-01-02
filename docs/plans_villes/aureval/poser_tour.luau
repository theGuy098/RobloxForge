-- Écrit par tools/carte/aureval_ville.py : ne pas retoucher. Aucun terrain modifié.
-- En Edit, sous verrou. Rejouable : remplace seulement le dossier qu'il a posé. Retirer : détruire Workspace.Carte.Aureval
-- (les dossiers posés ici s'appellent aur_<nom> et portent l'attribut aur).
local SS = game:GetService("ServerStorage")
local Carte = workspace:FindFirstChild("Carte") or Instance.new("Folder")
Carte.Name, Carte.Parent = "Carte", workspace
local ville = Carte:FindFirstChild("Aureval") or Instance.new("Folder")
ville.Name, ville.Parent = "Aureval", Carte
-- Studio a peut-être déjà posé ce quartier avec son propre outil : ne rien doubler, ne rien remplacer.
assert(not ville:FindFirstChild("tour"), "Carte.Aureval.tour existe déjà : ce quartier est posé, ne pas le reposer")
local vieux = ville:FindFirstChild("aur_tour")
if vieux then
	if vieux:GetAttribute("aur") then
		vieux:Destroy()
	else
		error("un dossier aur_tour existe déjà et n'est pas à ce script")
	end
end
local racine = Instance.new("Folder")
racine.Name = "aur_tour"
racine:SetAttribute("aur", true)
racine.Parent = ville
local rapport, absents = {}, {}
local function lire(t, f)
	local n = 0
	for ligne in string.gmatch(t, "[^\n]+") do
		f(string.split(ligne, " "))
		n += 1
		if n % 60 == 0 then
			task.wait()
		end
	end
	return n
end
local function dossier(nom)
	local d = Instance.new("Folder")
	d.Name, d.Parent = nom, racine
	return d
end

-- Rues, places, chemins, socles, marches : « style x y z sx sy sz lacet pente devers ».
local STYLES = {
	Rue = { Color3.fromRGB(150, 142, 130), Enum.Material.Cobblestone, false },
	Ruelle = { Color3.fromRGB(126, 112, 94), Enum.Material.Ground, false },
	Chemin = { Color3.fromRGB(140, 120, 94), Enum.Material.Ground, false },
	Piste = { Color3.fromRGB(176, 148, 108), Enum.Material.Sand, false },
	Place = { Color3.fromRGB(178, 170, 154), Enum.Material.Cobblestone, false },
	Marche = { Color3.fromRGB(160, 152, 138), Enum.Material.Slate, true },
	Socle = { Color3.fromRGB(140, 132, 118), Enum.Material.Slate, true },
	Estrade = { Color3.fromRGB(232, 227, 218), Enum.Material.Marble, true },
	Portail = { Color3.fromRGB(96, 190, 236), Enum.Material.Neon, true },
	Mat = { Color3.fromRGB(244, 200, 112), Enum.Material.Metal, true },
	Banniere = { Color3.fromRGB(30, 58, 122), Enum.Material.Fabric, false },
}
local ouvrages = dossier("aur_ouvrages")
rapport[#rapport + 1] = lire([[
Place -3800.0 51.30 -5362.0 56.0 0.6 40.0 0.0 0.0 0.0
Estrade -3800.0 51.80 -5368.0 18.0 0.5 18.0 0.0 0.0 0.0
Portail -3800.0 52.20 -5368.0 11.0 0.5 11.0 0.0 0.0 0.0
Mat -3826.0 58.45 -5372.0 0.8 14.0 0.8 0.0 0.0 0.0
Banniere -3826.0 61.45 -5370.3 0.2 7.0 3.0 0.0 0.0 0.0
Mat -3826.0 58.45 -5360.0 0.8 14.0 0.8 0.0 0.0 0.0
Banniere -3826.0 61.45 -5358.3 0.2 7.0 3.0 0.0 0.0 0.0
Mat -3826.0 58.45 -5348.0 0.8 14.0 0.8 0.0 0.0 0.0
Banniere -3826.0 61.45 -5346.3 0.2 7.0 3.0 0.0 0.0 0.0
Mat -3774.0 58.45 -5372.0 0.8 14.0 0.8 0.0 0.0 0.0
Banniere -3774.0 61.45 -5370.3 0.2 7.0 3.0 0.0 0.0 0.0
Mat -3774.0 58.45 -5360.0 0.8 14.0 0.8 0.0 0.0 0.0
Banniere -3774.0 61.45 -5358.3 0.2 7.0 3.0 0.0 0.0 0.0
Mat -3774.0 58.45 -5348.0 0.8 14.0 0.8 0.0 0.0 0.0
Banniere -3774.0 61.45 -5346.3 0.2 7.0 3.0 0.0 0.0 0.0
]], function(v)
	local s = STYLES[v[1]]
	local n = {}
	for i = 2, 10 do
		n[i] = tonumber(v[i])
	end
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size = "aur_" .. v[1], true, Vector3.new(n[5], n[6], n[7])
	p.CFrame = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		* CFrame.Angles(math.rad(n[9]), 0, math.rad(n[10]))
	p.Color, p.Material, p.CanCollide = s[1], s[2], s[3]
	p.CanTouch, p.CanQuery, p.CastShadow = false, s[3], s[3]
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = ouvrages
end) .. " pièces"

-- Mobilier : ServerStorage.MobilierAureval (tools/studio/villes/aureval_meubles.luau).
local meubles = assert(SS:FindFirstChild("MobilierAureval"), "MobilierAureval absente")
local mob = dossier("aur_mobilier")
rapport[#rapport + 1] = lire([[
banc_pierre -3814.0 51.60 -5376.0 0
lampadaire_double -3819.6 51.60 -5380.0 0
banc_pierre -3786.0 51.60 -5376.0 0
lampadaire_double -3780.4 51.60 -5380.0 0
]], function(v)
	local source = meubles:FindFirstChild(v[1])
	if not source then
		absents[v[1]] = true
		return
	end
	local c = source:Clone()
	c:PivotTo(CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4])) * CFrame.Angles(0, math.rad(tonumber(v[5])), 0))
	c.LevelOfDetail, c.Parent = Enum.ModelLevelOfDetail.SLIM, mob
end) .. " meubles"

for n in absents do
	rapport[#rapport + 1] = "absent : " .. n
end
return table.concat(rapport, " ; ")
