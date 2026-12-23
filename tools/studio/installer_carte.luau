-- Installe les lots GLB de décor (art/export/carte_lots) dans ReplicatedStorage.CarteVisuals/<domaine>/<modèle>.
-- À lancer en Edit via execute_luau ; reprend au lot suivant (attribut Cursor) après 40 s : relancer jusqu'à « terminé ».
-- Chaque modèle est mis à plat (plus de wrappers _Node), coloré d'après CarteCouleurs, ancré, pivot au centre du sol.
local T0 = os.clock()
local IS = game:GetService("InsertService")
local RS = game:GetService("ReplicatedStorage")
local Ids = require(RS.Shared.data.CarteModelIds)
local Couleurs = require(RS.Shared.data.CarteCouleurs)

local root = RS:FindFirstChild("CarteVisuals")
if not root then root = Instance.new("Folder"); root.Name = "CarteVisuals"; root.Parent = RS end

local M = Enum.Material
local MAT = {
	Trunk = M.Wood, Wood = M.Wood, Trim = M.Wood, Accent = M.SmoothPlastic, Foliage_A = M.Grass, Foliage_B = M.Grass,
	Moss = M.Grass, Rock = M.Slate, RockB = M.Slate, Stone = M.Slate, Wall = M.Concrete, Roof = M.Brick, Sand = M.Sand,
	Snow = M.Snow, Glass = M.Glass, Ice = M.Ice, Glow = M.Neon, Ash = M.Basalt,
}
local DEF = { -- repli si le modèle n'a pas la couleur dans le manifeste
	Trunk = {84,66,56}, Wood = {112,78,48}, Trim = {54,48,44}, Accent = {120,96,70}, Foliage_A = {30,84,40}, Foliage_B = {64,130,56},
	Moss = {72,100,50}, Rock = {104,100,96}, RockB = {84,82,80}, Stone = {120,116,108}, Wall = {206,178,128}, Roof = {128,62,44},
	Sand = {214,190,140}, Snow = {236,240,246}, Glass = {150,200,220}, Ice = {170,220,240}, Glow = {255,200,110}, Ash = {70,68,72},
}

local keys = {}
for k in pairs(Ids.lots or Ids) do keys[#keys + 1] = k end
table.sort(keys)
local lots = Ids.lots or Ids
local nOk, nParts, nMiss, report = 0, 0, 0, {}

local FROM = root:GetAttribute("Cursor") or 1
for i = FROM, #keys do
	if os.clock() - T0 > 40 then root:SetAttribute("Cursor", i); return string.format("pause au lot %d/%d : modèles=%d", i, #keys, nOk) end
	local key = keys[i]
	local domaine = key:gsub("_%d+$", "")
	local ok, container = pcall(IS.LoadAsset, IS, lots[key])
	if not ok then report[#report + 1] = "ECHEC " .. key; continue end
	local lot = container:FindFirstChildWhichIsA("Model")
	local dossier = root:FindFirstChild(domaine)
	if not dossier then dossier = Instance.new("Folder"); dossier.Name = domaine; dossier.Parent = root end
	for _, m in ipairs(lot:GetChildren()) do
		if not m:IsA("Model") then continue end
		local nom = m.Name:gsub("^Carte_", "")
		-- à plat
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("MeshPart") and d.Parent ~= m then d.Parent = m end
		end
		for _, c in ipairs(m:GetChildren()) do
			if not c:IsA("BasePart") then c:Destroy() end
		end
		local pal = Couleurs[nom] or {}
		for _, p in ipairs(m:GetChildren()) do
			local base = p.Name:gsub("%d+$", "")
			local c = pal[base] or DEF[base]
			if c then
				p.Color = Color3.fromRGB(c[1], c[2], c[3])
				p.Material = MAT[base] or M.SmoothPlastic
				if base == "Glass" or base == "Ice" then p.Transparency = 0.35 end
				if base == "Glow" then p.Material = M.Neon end
			else
				nMiss += 1
				report[#report + 1] = "sans couleur: " .. nom .. "/" .. p.Name
			end
			p.Anchored = true
			p:SetAttribute("Role", base)
			nParts += 1
		end
		local cf, size = m:GetBoundingBox()
		m:PivotTo(m:GetPivot() + (Vector3.new(0, size.Y / 2, 0) - cf.Position))
		m.Name = nom
		m:SetAttribute("Domaine", domaine)
		m:SetAttribute("Taille", size)
		local old = dossier:FindFirstChild(nom)
		if old then old:Destroy() end
		m.Parent = dossier
		nOk += 1
	end
	container:Destroy()
	task.wait()
end
root:SetAttribute("Cursor", nil)
return string.format("terminé : modèles=%d parts=%d sans_couleur=%d\n%s", nOk, nParts, nMiss, table.concat(report, "\n", 1, math.min(#report, 25)))
