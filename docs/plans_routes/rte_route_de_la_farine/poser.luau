-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_de_la_farine"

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
borne_pierre -2388.0 4312.3 223 y=55.51 sol=garder cle=borne_1
borne_pierre -2088.1 3911.6 49.6 y=55.34 sol=garder cle=borne_2
borne_pierre -1911.6 3459.7 265.1 y=61.10 sol=garder cle=borne_3
borne_pierre -1942.9 2961.0 96.1 y=59.95 sol=garder cle=borne_4
borne_pierre -1883.0 2465.1 263.9 y=54.33 sol=garder cle=borne_5
lanterne_bois -2756.4 4580.1 29.8 y=62.13 sol=garder cle=lampe_0
lanterne_bois -2694.5 4561.4 229.5 y=61.96 sol=garder cle=lampe_1
lanterne_bois -2673.8 4498.6 44 y=58.34 sol=garder cle=lampe_2
lanterne_bois -2611.9 4476.8 222.7 y=56.75 sol=garder cle=lampe_3
lanterne_bois -2579.9 4419.6 30.6 y=55.80 sol=garder cle=lampe_4
lanterne_bois -2513.5 4416.1 207.2 y=57.25 sol=garder cle=lampe_5
lanterne_bois -2481.2 4359.7 46.4 y=55.81 sol=garder cle=lampe_6
lanterne_bois -2420.7 4337.3 217.8 y=54.96 sol=garder cle=lampe_7
lanterne_bois -2392.1 4279.7 46.6 y=54.09 sol=garder cle=lampe_8
lanterne_bois -1911.9 2643.2 257.3 y=57.21 sol=garder cle=lampe_9
lanterne_bois -1918.9 2579.8 75.2 y=55.53 sol=garder cle=lampe_10
lanterne_bois -1887.7 2523.9 268.4 y=54.64 sol=garder cle=lampe_11
lanterne_bois -1908.8 2462.4 83.9 y=53.19 sol=garder cle=lampe_12
lanterne_bois -1874.4 2408.3 252.7 y=54.17 sol=garder cle=lampe_13
lanterne_bois -1869.3 2344.2 53.7 y=54.72 sol=garder cle=lampe_14
lanterne_bois -1815.4 2306.3 245.9 y=55.91 sol=garder cle=lampe_15
lanterne_bois -1819.0 2240.0 68.6 y=54.50 sol=garder cle=lampe_16
poteau_indicateur -2736.2 4563.2 37.4 y=61.55 sol=garder cle=panneau_0
poteau_indicateur -1787.0 2236.4 244.9 y=56.04 sol=garder cle=panneau_1
abri_voyageur -1967.5 3541.6 83 y=54.42 sol=garder cle=halte_0_0
foyer_marmite -1958.5 3542.7 83 y=57.32 sol=garder cle=halte_0_1
banc_bois -1958.7 3552.8 83 y=57.17 sol=garder cle=halte_0_2
tas_de_bois -1963.9 3529.0 83 y=54.12 sol=garder cle=halte_0_3
poteau_indicateur -1927.8 3584.3 271.2 y=59.73 sol=garder cle=panneau_2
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
panneau_0|Auréval|6300
panneau_1|Brèchemoulin|3300
panneau_2|Auréval|4900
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
-2940 5060 10
-2945 5028 10
-2950 4997 10
-2946 4965 10
-2936 4935 10
-2934 4903 10
-2936 4871 10
-2934 4839 10
-2924 4809 10
-2912 4779 10
-2899 4750 10
-2882 4723 10
-2860 4700 10
-2837 4677 10
-2817 4652 10
-2798 4627 10
-2774 4606 10
-2747 4589 10
-2721 4571 10
-2699 4547 10
-2679 4522 10
-2656 4499 10
-2632 4478 10
-2609 4457 10
-2584 4437 10
-2556 4421 10
-2526 4408 10
-2499 4392 10
-2475 4371 10
-2453 4348 10
-2428 4327 10
-2403 4308 10
-2380 4285 10
-2359 4261 10
-2338 4238 10
-2315 4215 10
-2293 4192 10
-2272 4168 10
-2250 4144 10
-2226 4123 10
-2204 4100 10
-2186 4073 10
-2171 4046 10
-2154 4019 10
-2134 3993 10
-2115 3968 10
-2095 3942 10
-2075 3917 10
-2054 3894 10
-2034 3868 10
-2021 3839 10
-2011 3809 10
-1998 3780 10
-1980 3754 10
-1963 3726 10
-1953 3696 10
-1949 3664 10
-1945 3633 10
-1943 3601 10
-1944 3569 10
-1942 3537 10
-1935 3506 10
-1927 3474 10
-1925 3443 10
-1928 3411 10
-1931 3379 10
-1932 3347 10
-1932 3315 10
-1932 3283 10
-1933 3251 10
-1933 3219 10
-1933 3187 10
-1933 3155 10
-1934 3123 10
-1934 3091 10
-1931 3059 10
-1928 3027 10
-1927 2995 10
-1929 2964 10
-1932 2932 10
-1934 2900 10
-1935 2868 10
-1936 2836 10
-1935 2804 10
-1933 2772 10
-1930 2740 10
-1929 2708 10
-1929 2676 10
-1925 2644 10
-1916 2614 10
-1907 2583 10
-1901 2552 10
-1900 2520 10
-1899 2488 10
-1896 2456 10
-1891 2424 10
-1883 2393 10
-1868 2365 10
-1850 2339 10
-1832 2312 10
-1820 2283 10
-1810 2252 10
-1798 2223 10
-1783 2194 10
-1768 2166 10
-1753 2138 10
-1735 2111 10
-1713 2088 10
-1690 2065 10
-1667 2043 10
-1643 2023 10
-1621 1999 10
-1602 1973 10
-1587 1945 10
-1577 1915 10
-1569 1884 10
-1558 1854 10
-1548 1823 10
-1537 1793 10
-1524 1764 10
-1510 1735 10
-1498 1706 10
-1488 1675 10
-1477 1645 10
-1463 1616 10
-1447 1589 10
-1432 1560 10
-1420 1531 10
-1409 1501 10
-1398 1471 10
-1387 1441 10
-1376 1411 10
-1363 1382 10
-1346 1354 10
-1332 1326 10
-1327 1294 10
-1326 1262 10
-1323 1230 10
-1316 1199 10
-1306 1169 10
-1295 1139 10
-1282 1110 10
-1264 1083 10
-1249 1055 10
-1241 1024 10
-1235 993 10
-1226 962 10
-1215 932 10
-1210 900 10
-1213 868 10
-1217 837 10
-1221 805 10
-1226 773 10
-1234 742 10
-1239 711 10
-1241 679 10
-1243 647 10
-1251 616 10
-1262 586 10
-1269 555 10
-1270 523 10
-1269 491 10
-1272 459 10
-1275 427 10
-1276 395 10
-1277 363 10
-1282 332 10
-1287 300 10
-1287 268 10
-1282 236 10
-1282 204 10
-1292 174 10
-1306 146 10
-1320 116 10
-1330 86 10
-1340 56 10
-1347 25 10
-1350 -7 10
-1348 -39 10
-1349 -71 10
-1354 -103 10
-1357 -135 10
-1353 -166 10
-1347 -198 10
-1347 -230 10
-1352 -261 10
-1358 -293 10
-1361 -325 10
-1364 -356 10
-1366 -388 10
-1364 -420 10
-1355 -451 10
-1344 -481 10
-1339 -512 10
-1338 -544 10
-1334 -576 10
-1322 -606 10
-1308 -635 10
-1296 -664 10
-1283 -693 10
-1266 -720 10
-1246 -746 10
-1227 -772 10
-1208 -797 10
-1183 -817 10
-1155 -832 10
-1128 -849 10
-1106 -872 10
-1089 -900 10
-1072 -926 10
-1050 -950 10
-1027 -972 10
-1003 -993 10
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
