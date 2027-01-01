-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_du_festival"

local depart = os.clock()
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")

local function enfant(parent, nom, classe)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new(classe)
		e.Name, e.Parent = nom, parent
	end
	return e
end

local rangee = enfant(enfant(ServerStorage, "rte_degages", "Folder"), ROUTE, "Folder")
if VIDER then
	for _, boite in rangee:GetChildren() do
		local origine = boite:FindFirstChild("origine")
		for _, m in boite:GetChildren() do
			if m ~= origine and origine and origine.Value then
				m.Parent = origine.Value
			end
		end
		if #boite:GetChildren() <= 1 then
			boite:Destroy()
		end
	end
	local carte = Workspace:FindFirstChild("Carte")
	local routes = carte and carte:FindFirstChild("Routes")
	local d = routes and routes:FindFirstChild(ROUTE)
	if d then
		d:Destroy()
	end
	return ROUTE .. " retirée"
end

local POSES = [[
borne_pierre -1428.6 6538.2 145.8 y=75.29 sol=garder cle=borne_2
borne_pierre -1877.1 6334.6 340.4 y=86.39 sol=garder cle=borne_3
borne_pierre -2195.1 5993.3 130.1 y=68.13 sol=garder cle=borne_4
borne_pierre -2450.6 5571.7 300.6 y=76.88 sol=garder cle=borne_5
lanterne_bois -956.3 6590.3 171.6 y=63.23 sol=garder cle=lampe_0
lanterne_bois -1014.1 6564.7 357.8 y=64.50 sol=garder cle=lampe_1
lanterne_bois -1075.3 6580.5 174.2 y=66.00 sol=garder cle=lampe_2
lanterne_bois -1134.4 6558.4 1.2 y=68.24 sol=garder cle=lampe_3
lanterne_bois -1194.2 6580.0 179.2 y=70.38 sol=garder cle=lampe_4
lanterne_bois -1252.5 6554.3 353.6 y=72.40 sol=garder cle=lampe_5
lanterne_bois -1311.9 6575.2 188.2 y=73.13 sol=garder cle=lampe_6
lanterne_bois -1368.9 6552.9 339.4 y=73.24 sol=garder cle=lampe_7
lanterne_bois -1418.0 6522.4 325.8 y=75.89 sol=garder cle=lampe_8
lanterne_bois -1467.7 6489.3 324.6 y=78.71 sol=garder cle=lampe_9
lanterne_bois -2345.0 5784.2 114.2 y=72.31 sol=garder cle=lampe_10
lanterne_bois -2365.2 5725.9 314 y=73.75 sol=garder cle=lampe_11
lanterne_bois -2415.6 5688.2 114.9 y=74.10 sol=garder cle=lampe_12
lanterne_bois -2420.2 5624.6 294.1 y=75.64 sol=garder cle=lampe_13
lanterne_bois -2466.9 5581.4 120.6 y=76.60 sol=garder cle=lampe_14
lanterne_bois -2475.1 5519.0 290.5 y=77.97 sol=garder cle=lampe_15
lanterne_bois -2515.4 5470.8 114.9 y=79.31 sol=garder cle=lampe_16
lanterne_bois -2520.3 5408.1 289.5 y=80.57 sol=garder cle=lampe_17
poteau_indicateur -984.5 6588.7 170.8 y=64.01 sol=garder cle=panneau_0
poteau_indicateur -2529.5 5379.5 299.4 y=81.05 sol=garder cle=panneau_1
abri_voyageur -1992.6 6284.6 335.4 y=84.54 sol=garder cle=halte_0_0
foyer_marmite -1996.3 6292.7 335.4 y=83.18 sol=garder cle=halte_0_1
banc_bois -1987.6 6297.8 335.4 y=83.08 sol=garder cle=halte_0_2
tas_de_bois -2005.2 6281.0 335.4 y=84.19 sol=garder cle=halte_0_3
poteau_indicateur -1961.0 6303.7 348.9 y=84.70 sol=garder cle=panneau_2
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Workspace.Terrain }
local lignes, sansSol = {}, {}
for ligne in string.gmatch(POSES, "[^\n]+") do
	local nom, x, z = string.match(ligne, "^(%S+) (%S+) (%S+)")
	table.insert(lignes, ligne)
	local haut = Vector3.new(tonumber(x), 3000, tonumber(z))
	if nom and not Workspace:Raycast(haut, Vector3.yAxis * -6000, sonde) then
		table.insert(sansSol, string.format("(%s, %s)", x, z))
	end
end
assert(
	#sansSol == 0,
	"terrain pas écrit (docs/reprise/branchement/routes.md) : "
		.. table.concat(sansSol, " ", 1, math.min(#sansSol, 8))
)

local ville = enfant(enfant(enfant(Workspace, "Carte", "Folder"), "Routes", "Folder"), ROUTE, "Folder")
local poser = require(ServerStorage._Outils_carte.Poseur:Clone())
local restent, paquet = {}, {}
for _, ligne in lignes do
	if not ville:FindFirstChild(string.match(ligne, "cle=(%S+)")) then
		table.insert(restent, ligne)
	end
end
local total, faits = #restent, 0
for i, ligne in restent do
	table.insert(paquet, ligne)
	if #paquet == 10 or i == total then
		poser({ dossier = "Routes." .. ROUTE, bib = "ModelesRoutes", poses = table.concat(paquet, "\n") })
		faits += #paquet
		table.clear(paquet)
		if os.clock() - depart > SECONDES and i < total then
			return string.format("à suivre : relancer (%d posés, %d restent)", faits, total - faits)
		end
	end
end

-- Panneaux : nom du lieu suivant et distance, des deux côtés d'une planche sur le poteau.
for ligne in string.gmatch([[
panneau_0|Brèchemoulin|2700
panneau_1|Val d'Aube|3200
panneau_2|Brèchemoulin|1600
]], "[^\n]+") do
	local cle, nom, distance = table.unpack(string.split(ligne, "|"))
	local poteau = ville:FindFirstChild(cle)
	if poteau and not poteau:FindFirstChild("Ecriteau") then
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.Size = "Ecriteau", true, false, Vector3.new(7, 3.2, 0.3)
		p.CFrame = poteau:GetPivot() * CFrame.new(0, 10.8, 0)
		p.Color, p.Material = Color3.fromRGB(104, 78, 52), Enum.Material.WoodPlanks
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Face, g.SizingMode, g.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
			g.MaxDistance = 200
			local t = Instance.new("TextLabel")
			t.Size, t.BackgroundTransparency, t.TextScaled = UDim2.fromScale(1, 1), 1, true
			t.TextColor3, t.Font = Color3.fromRGB(245, 235, 210), Enum.Font.GothamBold
			t.Text = string.gsub(nom, " / ", "\n") .. (distance ~= "" and "\n" .. distance or "")
			t.Parent, g.Parent = g, p
		end
		p.Parent = poteau
	end
end

-- Rampes de pierre aux bouts de pont qui resteraient en l'air.
local rampe = 0
for ligne in string.gmatch([[

]], "[^\n]+") do
	local v = string.split(ligne, " ")
	local n = {}
	for i, texte in v do
		n[i] = tonumber(texte)
	end
	rampe += 1
	if #n == 7 and not ville:FindFirstChild("rampe_" .. rampe) then
		local p = Instance.new("WedgePart")
		p.Name, p.Anchored, p.Size = "rampe_" .. rampe, true, Vector3.new(n[4], n[5], n[6])
		p.CFrame = CFrame.new(n[1], n[2], n[3]) * CFrame.Angles(0, math.rad(n[7]), 0)
		p.Color, p.Material = Color3.fromRGB(140, 134, 124), Enum.Material.Cobblestone
		p.Parent = ville
	end
end

-- Végétation plantée à la main dans la place : rangée si son pied est sur la chaussée.
local degages = 0
if DEGAGER then
	local axe = {}
	for ligne in string.gmatch([[
-228 7124 6.5
-242 7095 6.5
-255 7066 6.5
-269 7037 6.5
-284 7009 6.5
-296 6979 6.5
-308 6950 6.5
-327 6924 6.5
-352 6905 6.5
-378 6886 6.5
-400 6862 6.5
-417 6836 6.5
-434 6809 6.5
-452 6782 6.5
-469 6755 6.5
-482 6725 6.5
-493 6695 6.5
-508 6668 6.5
-531 6645 6.5
-557 6626 6.5
-585 6611 6.5
-616 6603 6.5
-647 6595 6.5
-677 6585 6.5
-708 6576 6.5
-740 6571 6.5
-771 6567 6.5
-803 6561 6.5
-835 6560 6.5
-866 6567 6.5
-896 6578 6.5
-927 6583 6.5
-959 6581 6.5
-991 6576 6.5
-1022 6574 6.5
-1054 6573 6.5
-1086 6570 6.5
-1118 6568 6.5
-1150 6568 6.5
-1182 6571 6.5
-1214 6570 6.5
-1246 6564 6.5
-1277 6562 6.5
-1309 6566 6.5
-1341 6568 6.5
-1372 6561 6.5
-1400 6546 6.5
-1426 6528 6.5
-1453 6510 6.5
-1479 6492 6.5
-1506 6473 6.5
-1534 6459 6.5
-1565 6451 6.5
-1596 6444 6.5
-1625 6432 6.5
-1652 6414 6.5
-1680 6398 6.5
-1710 6388 6.5
-1741 6381 6.5
-1772 6371 6.5
-1802 6362 6.5
-1834 6355 6.5
-1865 6349 6.5
-1895 6338 6.5
-1925 6325 6.5
-1955 6317 6.5
-1987 6310 6.5
-2015 6296 6.5
-2037 6273 6.5
-2053 6245 6.5
-2070 6218 6.5
-2085 6190 6.5
-2098 6160 6.5
-2110 6131 6.5
-2125 6103 6.5
-2143 6076 6.5
-2158 6048 6.5
-2170 6018 6.5
-2185 5990 6.5
-2208 5968 6.5
-2234 5949 6.5
-2258 5928 6.5
-2276 5902 6.5
-2293 5874 6.5
-2308 5847 6.5
-2322 5818 6.5
-2334 5788 6.5
-2348 5760 6.5
-2369 5735 6.5
-2391 5712 6.5
-2407 5684 6.5
-2419 5654 6.5
-2430 5625 6.5
-2446 5597 6.5
-2463 5570 6.5
-2477 5541 6.5
-2488 5511 6.5
-2500 5482 6.5
-2514 5452 6.5
-2525 5422 6.5
-2536 5393 6.5
-2555 5367 6.5
-2580 5347 6.5
-2606 5329 6.5
-2628 5306 6.5
-2645 5279 6.5
-2661 5251 6.5
-2679 5224 6.5
-2697 5198 6.5
-2716 5173 6.5
-2742 5153 6.5
-2771 5142 6.5
-2802 5132 6.5
-2831 5119 6.5
-2860 5107 6.5
-2891 5097 6.5
-2918 5080 6.5
]], "[^\n]+") do
		local x, z, demi = table.unpack(string.split(ligne, " "))
		table.insert(axe, { tonumber(x), tonumber(z), tonumber(demi) })
	end
	local function surLaRoute(p)
		for i = 2, #axe do
			local a, b = axe[i - 1], axe[i]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((p.X - a[1]) * dx + (p.Z - a[2]) * dz) / math.max(dx * dx + dz * dz, 1e-3), 0, 1)
			if (p.X - a[1] - dx * t) ^ 2 + (p.Z - a[2] - dz * t) ^ 2 < (a[3] + 2) ^ 2 then
				return true
			end
		end
		return false
	end
	local dossiers = {}
	for _, d in Workspace:GetDescendants() do
		if d:IsA("Folder") and (d.Name == "Vegetation" or d.Name == "DecorNature") then
			table.insert(dossiers, d)
		end
	end
	for rang, d in dossiers do
		local boite
		for _, m in d:GetChildren() do
			if (m:IsA("Model") or m:IsA("BasePart")) and surLaRoute(m:GetPivot().Position) then
				if not boite then
					boite = enfant(rangee, d.Name .. rang, "Folder")
					enfant(boite, "origine", "ObjectValue").Value = d
				end
				m.Parent = boite
				degages += 1
			end
		end
		task.wait()
	end
end

return string.format("%s posée : %d modèles neufs, %d végétaux rangés, %d s", ROUTE, faits, degages, os.clock() - depart)
