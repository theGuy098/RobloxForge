-- Essai des arbres premium (agent arbres_premium). Crée Workspace._Test_arbres_premium ; le détruire à la fin.
-- Une dalle en l'air (même ciel, même lumière qu'en jeu) : quatre teintes du même érable, un petit bois, les niveaux.
local ID = 99494196792670
local H = 900
local RS = game:GetService("ReplicatedStorage")
local vieux = workspace:FindFirstChild("_Test_arbres_premium")
if vieux then vieux:Destroy() end
local dossier = Instance.new("Folder")
dossier.Name = "_Test_arbres_premium"
local shared, data, logic = Instance.new("Folder"), Instance.new("Folder"), Instance.new("Folder")
data.Name, logic.Name = "data", "logic"
data.Parent, logic.Parent = shared, shared
RS:FindFirstChild("PalettesArbres", true):Clone().Parent = data
local copie = RS:FindFirstChild("ColorationArbres", true):Clone()
copie.Parent = logic
shared.Parent = dossier
dossier.Parent = workspace
local Coloration = require(copie)
local charge
for _ = 1, 5 do
	local ok, r = pcall(function() return game:GetService("InsertService"):LoadAsset(ID) end)
	if ok then charge = r break end
	task.wait(2)
end
local planche = ""
local ROLES = { "Feuilles_ombre", "Feuilles_milieu", "Feuilles_lumiere", "Tronc_clair", "Tronc", "Fleurs", "Fruits" }
local function preparer(source)
	local m = Instance.new("Model")
	m.Name = source.Name
	local tronc
	for _, d in source:GetDescendants() do
		if d:IsA("MeshPart") then
			local role = "Tronc"
			for _, r in ROLES do
				if string.sub(d.Name, -#r) == r then role = r break end
			end
			local p = d:Clone()
			p.Name = role
			p.Anchored, p.CanCollide, p.CanQuery, p.Material = true, false, false, Enum.Material.SmoothPlastic
			p.CastShadow = role == "Tronc" or role == "Tronc_clair" or role == "Feuilles_milieu"
			if d.TextureID ~= "" then
				planche = d.TextureID
				local sa = Instance.new("SurfaceAppearance")
				sa.ColorMap = d.TextureID
				sa.AlphaMode = Enum.AlphaMode.Transparency
				p.TextureID = ""
				p.DoubleSided = true
				sa.Parent = p
			end
			p.Parent = m
			if string.sub(role, 1, 5) == "Tronc" then tronc = p end
		end
	end
	return m, tronc
end
local base = {}
for _, d in charge:GetDescendants() do
	if d:IsA("Model") and string.sub(d.Name, 1, 6) == "essai_" and base[d.Name] == nil then
		-- le noeud du modèle importé porte l'origine du GLB (pied de l'arbre)
		local pivot = d:GetPivot()
		local m, tronc = preparer(d)
		m.WorldPivot = CFrame.new(pivot.X, tronc.Position.Y - tronc.Size.Y / 2 + 0.2, pivot.Z)
		base[d.Name] = m
	end
end
local sol = Instance.new("Part")
sol.Size, sol.Anchored, sol.Material, sol.Color = Vector3.new(500, 2, 500), true, Enum.Material.Grass, Color3.fromRGB(112, 146, 74)
sol.CFrame = CFrame.new(0, H - 1, 0)
sol.Parent = dossier
local soleil = game.Lighting:GetSunDirection()
local plat = Vector3.new(soleil.X, 0, soleil.Z).Unit
local vers = CFrame.Angles(0, math.rad(35), 0) * plat
local droite = Vector3.yAxis:Cross(vers).Unit
local function poser(nom, palette, graine, pos, tour)
	local m = base[nom]:Clone()
	m:PivotTo(CFrame.new(pos + Vector3.new(0, H, 0)) * CFrame.Angles(0, tour, 0))
	Coloration.appliquer(m, Coloration.pour(palette, graine))
	m.Parent = dossier
end
-- quatre teintes
for i, p in { "ete", "automne", "cerisier", "hiver" } do
	poser(if i % 2 == 0 then "essai_erable_elance" else "essai_erable_fourchu", p, 3, droite * ((i - 2.5) * 24), i)
end
-- trois niveaux du même érable, puis sapin, saule, bouleau, derrière la caméra
local loin = vers * 120
for i, n in { "essai_erable_fourchu", "essai_fourchu_moyen", "essai_fourchu_loin", "essai_sapin", "essai_saule", "essai_bouleau" } do
	poser(n, "rives", 3, loin + droite * ((i - 3.5) * 24), 0)
end
-- petit bois : onze arbres serrés
local bois = vers * -110
local r = Random.new(4)
local noms = { "essai_erable_fourchu", "essai_erable_elance", "essai_bouleau", "essai_erable_fourchu" }
for i = 0, 13 do
	local a, q = i * 2.4, 13 * math.sqrt(i) + 9
	poser(noms[i % 4 + 1], "rives", i, bois + Vector3.new(math.cos(a) * q, 0, math.sin(a) * q), r:NextNumber(0, 6))
end
charge:Destroy()
local function v(a) return string.format("[%.1f, %.1f, %.1f]", a.X, a.Y, a.Z) end
local y = Vector3.new(0, H, 0)
return table.concat({
	"planche " .. planche,
	"teintes " .. v(vers * 50 + y + Vector3.yAxis * 6) .. " -> " .. v(y + Vector3.yAxis * 13),
	"sous-bois " .. v(bois + droite * 26 + y + Vector3.yAxis * 6) .. " -> " .. v(bois + y + Vector3.yAxis * 7),
	"contre-jour " .. v(bois - plat * 30 + y + Vector3.yAxis * 6) .. " -> " .. v(bois - plat * 30 + y + Vector3.yAxis * 6 + soleil * 20 - Vector3.yAxis * 4),
	"niveaux " .. v(loin + vers * 62 + y + Vector3.yAxis * 6) .. " -> " .. v(loin + y + Vector3.yAxis * 13),
	"sapin " .. v(loin + droite * 12 + vers * 22 + y + Vector3.yAxis * 6) .. " -> " .. v(loin + droite * 12 + y + Vector3.yAxis * 11),
}, "\n")
