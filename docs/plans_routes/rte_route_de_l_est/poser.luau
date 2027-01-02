-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_de_l_est"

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
borne_pierre 2745.9 -1084.1 210.4 y=130.89 sol=garder cle=borne_7
borne_pierre 3123.4 -1404.0 30.8 y=119.43 sol=garder cle=borne_8
borne_pierre 3553.0 -1647.9 202.3 y=110.54 sol=garder cle=borne_9
borne_pierre 3991.1 -1887.4 17.4 y=102.71 sol=garder cle=borne_10
borne_pierre 4388.8 -2183.2 238.7 y=111.09 sol=garder cle=borne_11
borne_pierre 4689.2 -2571.7 52.8 y=117.78 sol=garder cle=borne_12
borne_pierre 5098.9 -2818.7 170.4 y=148.60 sol=garder cle=borne_13
borne_pierre 5393.6 -3195.1 59.6 y=166.96 sol=garder cle=borne_14
borne_pierre 5735.8 -3553.8 220.4 y=130.84 sol=garder cle=borne_15
borne_pierre 6052.6 -3929.7 69.4 y=90.86 sol=garder cle=borne_16
borne_pierre 6274.4 -4374.4 248 y=76.64 sol=garder cle=borne_17
borne_pierre 6466.2 -4833.0 61.4 y=78.42 sol=garder cle=borne_18
borne_pierre 6773.0 -5215.2 213 y=76.47 sol=garder cle=borne_19
borne_pierre 7116.9 -5572.8 42.9 y=78.22 sol=garder cle=borne_20
borne_pierre 7481.8 -5897.0 233 y=94.30 sol=garder cle=borne_21
borne_pierre 7851.3 -6220.1 30 y=106.72 sol=garder cle=borne_22
borne_pierre 8274.4 -6462.6 193.2 y=121.59 sol=garder cle=borne_23
borne_pierre 8715.9 -6670.0 0.9 y=150.95 sol=garder cle=borne_24
borne_pierre 9214.2 -6650.0 184.7 y=169.34 sol=garder cle=borne_25
borne_pierre 9615.4 -6949.5 41.3 y=115.57 sol=garder cle=borne_26
borne_pierre 10104.9 -7028.6 180.4 y=99.76 sol=garder cle=borne_27
borne_pierre 10597.6 -6964.8 338.3 y=98.70 sol=garder cle=borne_28
borne_pierre 11066.9 -6857.2 191.1 y=94.56 sol=garder cle=borne_29
borne_pierre 11557.2 -6912.3 357.1 y=96.58 sol=garder cle=borne_30
borne_pierre 12051.1 -6889.2 176.3 y=109.24 sol=garder cle=borne_31
borne_pierre 12535.1 -6959.8 24.8 y=134.41 sol=garder cle=borne_32
borne_pierre 12991.5 -6778.6 149 y=160.79 sol=garder cle=borne_33
borne_pierre 13442.0 -6588.0 337.8 y=161.94 sol=garder cle=borne_34
borne_pierre 13883.2 -6366.6 155.7 y=141.39 sol=garder cle=borne_35
borne_pierre 14344.8 -6194.9 336.7 y=150.48 sol=garder cle=borne_36
borne_pierre 14795.7 -5993.6 155.5 y=173.65 sol=garder cle=borne_37
borne_pierre 15293.9 -5995.4 309.9 y=242.62 sol=garder cle=borne_38
borne_pierre 15708.8 -6174.0 197.8 y=316.76 sol=garder cle=borne_39
borne_pierre 16185.2 -6108.3 349.3 y=374.95 sol=garder cle=borne_40
borne_pierre 16572.3 -5818.2 117.7 y=383.36 sol=garder cle=borne_41
lanterne_bois 2361.6 -1020.0 346.9 y=127.56 sol=garder cle=lampe_0
lanterne_bois 2420.3 -989.5 191.1 y=129.55 sol=garder cle=lampe_1
lanterne_bois 2465.8 -1037.1 30.8 y=131.05 sol=garder cle=lampe_2
lanterne_bois 2530.5 -1036.6 193.3 y=131.05 sol=garder cle=lampe_3
lanterne_bois 2584.8 -1072.3 7.8 y=131.05 sol=garder cle=lampe_4
lanterne_bois 2646.5 -1050.6 180.8 y=131.08 sol=garder cle=lampe_5
lanterne_bois 2699.1 -1087.0 25.2 y=131.29 sol=garder cle=lampe_6
lanterne_bois 2761.9 -1093.6 204.4 y=130.61 sol=garder cle=lampe_7
lanterne_bois 16258.6 -6068.3 331.4 y=377.88 sol=garder cle=lampe_8
lanterne_bois 16307.2 -6027.3 168.8 y=379.83 sol=garder cle=lampe_9
lanterne_bois 16371.7 -6033.4 336.9 y=381.91 sol=garder cle=lampe_10
lanterne_bois 16414.7 -5985.3 150.2 y=382.93 sol=garder cle=lampe_11
lanterne_bois 16475.4 -5964.2 306.9 y=383.60 sol=garder cle=lampe_12
lanterne_bois 16492.9 -5900.0 136 y=383.65 sol=garder cle=lampe_13
lanterne_bois 16557.6 -5882.0 318.1 y=383.55 sol=garder cle=lampe_14
lanterne_bois 16595.4 -5830.3 297.7 y=383.32 sol=garder cle=lampe_15
lanterne_bois 16626.3 -5781.0 305.7 y=383.05 sol=garder cle=lampe_16
lanterne_bois 16636.4 -5717.2 116.5 y=383.00 sol=garder cle=lampe_17
lanterne_bois 16685.7 -5674.8 297.1 y=382.83 sol=garder cle=lampe_18
poteau_indicateur 2337.6 -1027.7 351 y=126.90 sol=garder cle=panneau_0
poteau_indicateur 16655.3 -5672.6 117.7 y=383.10 sol=garder cle=panneau_1
abri_voyageur 4007.2 -1852.1 199.2 y=101.59 sol=garder cle=halte_0_0
foyer_marmite 4004.2 -1860.6 199.2 y=102.63 sol=garder cle=halte_0_1
banc_bois 3994.4 -1858.3 199.2 y=102.83 sol=garder cle=halte_0_2
tas_de_bois 4018.8 -1858.3 199.2 y=100.68 sol=garder cle=halte_0_3
poteau_indicateur 3965.3 -1849.6 197.4 y=103.26 sol=garder cle=panneau_2
abri_voyageur 5415.4 -3140.1 232.2 y=166.32 sol=garder cle=halte_1_0
foyer_marmite 5408.2 -3145.6 232.2 y=166.16 sol=garder cle=halte_1_1
banc_bois 5401.3 -3138.3 232.2 y=165.15 sol=garder cle=halte_1_2
tas_de_bois 5421.7 -3151.6 232.2 y=166.77 sol=garder cle=halte_1_3
abreuvoir 5405.6 -3132.5 232.2 y=165.22 sol=garder cle=halte_1_4
charrette 5413.8 -3157.7 232.2 y=166.38 sol=garder cle=halte_1_5
tonneaux_caisses 5410.6 -3127.4 232.2 y=164.86 sol=garder cle=halte_1_6
lanterne_bois 5411.6 -3153.2 232.2 y=166.03 sol=garder cle=halte_1_7
poteau_indicateur 5373.4 -3121.3 229.9 y=164.55 sol=garder cle=panneau_3
abri_voyageur 6469.6 -4753.3 249.5 y=80.43 sol=garder cle=halte_2_0
foyer_marmite 6461.2 -4756.5 249.5 y=78.99 sol=garder cle=halte_2_1
banc_bois 6456.7 -4747.4 249.5 y=78.96 sol=garder cle=halte_2_2
tas_de_bois 6472.3 -4766.2 249.5 y=80.27 sol=garder cle=halte_2_3
poteau_indicateur 6450.7 -4720.5 258.5 y=78.92 sol=garder cle=panneau_4
abri_voyageur 7773.6 -6142.1 212.3 y=110.06 sol=garder cle=halte_3_0
foyer_marmite 7768.8 -6149.7 212.3 y=106.38 sol=garder cle=halte_3_1
banc_bois 7759.8 -6145.2 212.3 y=106.18 sol=garder cle=halte_3_2
tas_de_bois 7783.5 -6150.7 212.3 y=107.83 sol=garder cle=halte_3_3
poteau_indicateur 7735.4 -6128.4 213.8 y=105.56 sol=garder cle=panneau_5
abri_voyageur 9477.2 -6894.2 35.9 y=130.61 sol=garder cle=halte_4_0
foyer_marmite 9482.5 -6886.9 35.9 y=130.55 sol=garder cle=halte_4_1
banc_bois 9475.0 -6880.2 35.9 y=131.95 sol=garder cle=halte_4_2
tas_de_bois 9488.9 -6900.2 35.9 y=129.48 sol=garder cle=halte_4_3
abreuvoir 9469.3 -6884.7 35.9 y=131.24 sol=garder cle=halte_4_4
charrette 9494.8 -6892.1 35.9 y=129.33 sol=garder cle=halte_4_5
tonneaux_caisses 9464.3 -6889.8 35.9 y=130.78 sol=garder cle=halte_4_6
lanterne_bois 9490.1 -6890.0 35.9 y=128.99 sol=garder cle=halte_4_7
poteau_indicateur 9477.0 -6828.2 219.8 y=135.91 sol=garder cle=panneau_6
abri_voyageur 11380.0 -6855.6 192.4 y=89.79 sol=garder cle=halte_5_0
foyer_marmite 11378.0 -6864.4 192.4 y=90.52 sol=garder cle=halte_5_1
banc_bois 11368.1 -6863.2 192.4 y=90.33 sol=garder cle=halte_5_2
tas_de_bois 11392.2 -6860.3 192.4 y=89.30 sol=garder cle=halte_5_3
poteau_indicateur 11332.3 -6864.2 170.1 y=89.29 sol=garder cle=panneau_7
abri_voyageur 13269.6 -6592.8 157.3 y=164.99 sol=garder cle=halte_6_0
foyer_marmite 13273.1 -6601.1 157.3 y=163.84 sol=garder cle=halte_6_1
banc_bois 13264.2 -6605.9 157.3 y=163.55 sol=garder cle=halte_6_2
tas_de_bois 13282.4 -6589.6 157.3 y=163.97 sol=garder cle=halte_6_3
poteau_indicateur 13184.5 -6649.4 153.6 y=161.65 sol=garder cle=panneau_8
abri_voyageur 14863.3 -6043.8 356 y=173.60 sol=garder cle=halte_7_0
foyer_marmite 14862.6 -6034.8 356 y=173.26 sol=garder cle=halte_7_1
banc_bois 14852.6 -6034.5 356 y=174.14 sol=garder cle=halte_7_2
tas_de_bois 14876.1 -6040.9 356 y=171.54 sol=garder cle=halte_7_3
abreuvoir 14851.1 -6041.6 356 y=174.09 sol=garder cle=halte_7_4
charrette 14875.4 -6030.9 356 y=172.24 sol=garder cle=halte_7_5
tonneaux_caisses 14850.6 -6048.6 356 y=173.85 sol=garder cle=halte_7_6
lanterne_bois 14870.5 -6032.2 356 y=171.09 sol=garder cle=halte_7_7
poteau_indicateur 15001.6 -5961.6 191.9 y=192.96 sol=garder cle=panneau_9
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
panneau_0|Cruxmont|18400
panneau_1|Auréval|21200
panneau_2|Cruxmont|16500
panneau_3|Cruxmont|14500
panneau_4|Cruxmont|12600
panneau_5|Cruxmont|10600
panneau_6|Cruxmont|8600
panneau_7|Cruxmont|6700
panneau_8|Cruxmont|4700
panneau_9|Cruxmont|2700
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
-1002 -994 10
-970 -998 10
-939 -1000 10
-907 -998 10
-876 -990 10
-844 -986 10
-813 -991 10
-782 -1001 10
-751 -1008 10
-719 -1010 10
-687 -1011 10
-656 -1016 10
-624 -1021 10
-592 -1023 10
-560 -1025 10
-529 -1032 10
-498 -1040 10
-466 -1044 10
-435 -1047 10
-405 -1058 10
-379 -1077 10
-355 -1098 10
-327 -1115 10
-298 -1127 10
-268 -1139 10
-238 -1150 10
-207 -1159 10
-177 -1167 10
-148 -1181 10
-122 -1201 10
-97 -1220 10
-68 -1233 10
-38 -1244 10
-10 -1259 10
16 -1278 10
43 -1296 10
72 -1309 10
101 -1322 10
130 -1335 10
160 -1346 10
192 -1353 10
222 -1362 10
250 -1378 10
273 -1400 10
297 -1421 10
325 -1436 10
355 -1447 10
386 -1456 10
417 -1463 10
449 -1465 10
481 -1464 10
513 -1465 10
545 -1468 10
577 -1467 10
608 -1461 10
640 -1458 10
671 -1462 10
702 -1472 10
733 -1478 10
765 -1478 10
797 -1476 10
829 -1473 10
861 -1468 10
892 -1460 10
923 -1455 10
955 -1458 10
987 -1462 10
1019 -1459 10
1048 -1447 10
1077 -1434 10
1108 -1424 10
1138 -1413 10
1167 -1399 10
1194 -1384 10
1223 -1369 10
1250 -1352 10
1276 -1333 10
1300 -1312 10
1328 -1297 10
1359 -1290 10
1391 -1285 10
1421 -1275 10
1449 -1260 10
1477 -1244 10
1505 -1229 10
1532 -1212 10
1558 -1193 10
1586 -1177 10
1616 -1166 10
1645 -1154 10
1672 -1136 10
1698 -1118 10
1727 -1104 10
1758 -1097 10
1790 -1090 10
1819 -1078 10
1847 -1063 10
1876 -1048 10
1904 -1033 10
1932 -1017 10
1961 -1005 10
1993 -1003 10
2024 -1009 10
2056 -1015 10
2088 -1015 10
2120 -1012 10
2152 -1013 10
2183 -1016 10
2215 -1018 10
2247 -1016 10
2279 -1015 10
2311 -1014 10
2343 -1011 10
2374 -1004 10
2406 -1001 10
2437 -1007 10
2465 -1022 10
2493 -1037 10
2524 -1048 10
2555 -1054 10
2587 -1060 10
2618 -1063 10
2650 -1063 10
2682 -1067 10
2712 -1079 10
2739 -1096 10
2768 -1110 10
2798 -1122 10
2825 -1138 10
2847 -1161 10
2868 -1185 10
2891 -1207 10
2918 -1224 10
2945 -1242 10
2972 -1258 10
3001 -1273 10
3030 -1287 10
3054 -1307 10
3073 -1333 10
3091 -1359 10
3114 -1381 10
3141 -1399 10
3168 -1415 10
3194 -1434 10
3220 -1452 10
3248 -1469 10
3274 -1487 10
3298 -1508 10
3324 -1527 10
3353 -1540 10
3382 -1553 10
3408 -1571 10
3431 -1594 10
3454 -1615 10
3482 -1632 10
3511 -1644 10
3541 -1657 10
3570 -1669 10
3601 -1678 10
3632 -1688 10
3660 -1703 10
3686 -1721 10
3713 -1737 10
3743 -1748 10
3773 -1760 10
3800 -1777 10
3825 -1797 10
3851 -1815 10
3880 -1829 10
3909 -1843 10
3938 -1856 10
3968 -1867 10
3999 -1876 10
4028 -1889 10
4052 -1910 10
4073 -1935 10
4096 -1956 10
4123 -1974 10
4149 -1993 10
4172 -2015 10
4195 -2037 10
4219 -2058 10
4243 -2079 10
4266 -2101 10
4290 -2123 10
4317 -2140 10
4344 -2156 10
4368 -2177 10
4385 -2204 10
4399 -2233 10
4417 -2260 10
4437 -2285 10
4457 -2310 10
4477 -2335 10
4500 -2356 10
4526 -2376 10
4549 -2397 10
4570 -2422 10
4592 -2445 10
4618 -2463 10
4645 -2481 10
4666 -2505 10
4681 -2533 10
4698 -2560 10
4718 -2585 10
4743 -2605 10
4772 -2617 10
4804 -2621 10
4834 -2629 10
4859 -2649 10
4877 -2676 10
4897 -2700 10
4923 -2719 10
4951 -2736 10
4977 -2754 10
5002 -2774 10
5027 -2794 10
5050 -2816 10
5077 -2832 10
5109 -2830 10
5140 -2825 10
5171 -2835 10
5193 -2858 10
5210 -2884 10
5228 -2911 10
5245 -2938 10
5263 -2965 10
5283 -2990 10
5303 -3014 10
5319 -3042 10
5330 -3072 10
5341 -3102 10
5359 -3128 10
5380 -3152 10
5399 -3178 10
5415 -3206 10
5432 -3233 10
5452 -3258 10
5471 -3283 10
5491 -3308 10
5515 -3330 10
5542 -3347 10
5568 -3365 10
5588 -3390 10
5603 -3418 10
5620 -3445 10
5641 -3469 10
5662 -3494 10
5682 -3519 10
5703 -3543 10
5727 -3564 10
5751 -3586 10
5772 -3610 10
5793 -3633 10
5818 -3653 10
5844 -3672 10
5866 -3696 10
5882 -3723 10
5899 -3751 10
5919 -3775 10
5942 -3797 10
5965 -3820 10
5988 -3841 10
6014 -3860 10
6039 -3881 10
6057 -3907 10
6069 -3936 10
6082 -3966 10
6098 -3993 10
6116 -4020 10
6129 -4049 10
6139 -4080 10
6151 -4109 10
6165 -4138 10
6178 -4167 10
6190 -4197 10
6205 -4225 10
6224 -4250 10
6240 -4278 10
6248 -4309 10
6252 -4341 10
6259 -4372 10
6272 -4401 10
6286 -4430 10
6300 -4459 10
6316 -4487 10
6333 -4513 10
6350 -4541 10
6362 -4570 10
6373 -4600 10
6390 -4627 10
6409 -4653 10
6424 -4681 10
6433 -4712 10
6440 -4743 10
6451 -4773 10
6465 -4802 10
6480 -4830 10
6497 -4857 10
6517 -4882 10
6539 -4905 10
6556 -4932 10
6566 -4963 10
6575 -4993 10
6589 -5022 10
6608 -5048 10
6625 -5075 10
6642 -5102 10
6662 -5127 10
6684 -5150 10
6707 -5172 10
6729 -5196 10
6753 -5217 10
6779 -5235 10
6805 -5254 10
6825 -5278 10
6840 -5307 10
6856 -5335 10
6876 -5359 10
6899 -5381 10
6922 -5404 10
6946 -5425 10
6972 -5443 10
6999 -5461 10
7023 -5482 10
7045 -5505 10
7069 -5526 10
7097 -5542 10
7123 -5560 10
7145 -5584 10
7164 -5609 10
7185 -5633 10
7210 -5653 10
7236 -5673 10
7262 -5691 10
7291 -5704 10
7322 -5713 10
7350 -5727 10
7373 -5750 10
7390 -5777 10
7407 -5804 10
7425 -5830 10
7442 -5857 10
7458 -5885 10
7476 -5911 10
7498 -5934 10
7521 -5957 10
7543 -5980 10
7568 -6000 10
7596 -6016 10
7623 -6032 10
7646 -6054 10
7664 -6081 10
7683 -6106 10
7707 -6127 10
7733 -6146 10
7760 -6163 10
7788 -6179 10
7818 -6190 10
7848 -6203 10
7875 -6219 10
7902 -6236 10
7932 -6248 10
7962 -6259 10
7989 -6276 10
8010 -6299 10
8031 -6323 10
8054 -6346 10
8078 -6367 10
8102 -6389 10
8128 -6406 10
8158 -6418 10
8188 -6429 10
8215 -6446 10
8242 -6464 10
8271 -6476 10
8303 -6481 10
8335 -6483 10
8367 -6486 10
8399 -6487 10
8430 -6494 10
8454 -6514 10
8476 -6538 10
8501 -6557 10
8529 -6573 10
8554 -6593 10
8577 -6615 10
8603 -6633 10
8633 -6644 10
8665 -6650 10
8696 -6655 10
8728 -6656 10
8760 -6654 10
8792 -6653 10
8824 -6657 10
8855 -6663 10
8887 -6664 10
8919 -6660 10
8951 -6659 10
8982 -6663 10
9014 -6669 10
9046 -6671 10
9078 -6671 10
9110 -6672 10
9142 -6671 10
9173 -6666 10
9205 -6663 10
9236 -6670 10
9262 -6688 10
9285 -6710 10
9310 -6730 10
9336 -6748 10
9362 -6767 10
9387 -6787 10
9414 -6805 10
9441 -6821 10
9467 -6840 10
9491 -6861 10
9518 -6878 10
9548 -6889 10
9578 -6902 10
9604 -6921 10
9627 -6942 10
9654 -6960 10
9683 -6972 10
9714 -6980 10
9746 -6987 10
9777 -6989 10
9809 -6990 10
9841 -6996 10
9870 -7009 10
9898 -7023 10
9930 -7030 10
9962 -7030 10
9994 -7032 10
10025 -7037 10
10057 -7041 10
10089 -7042 10
10121 -7042 10
10153 -7043 10
10185 -7040 10
10215 -7031 10
10246 -7021 10
10277 -7017 10
10309 -7018 10
10341 -7017 10
10372 -7009 10
10402 -6998 10
10433 -6991 10
10465 -6984 10
10496 -6976 10
10526 -6968 10
10558 -6961 10
10589 -6954 10
10617 -6939 10
10644 -6921 10
10672 -6907 10
10704 -6901 10
10735 -6895 10
10766 -6886 10
10795 -6874 10
10826 -6863 10
10856 -6853 10
10886 -6843 10
10917 -6836 10
10949 -6839 10
10979 -6850 10
11009 -6860 10
11041 -6866 10
11072 -6872 10
11103 -6881 10
11134 -6890 10
11165 -6894 10
11197 -6896 10
11229 -6898 10
11261 -6897 10
11293 -6891 10
11323 -6882 10
11355 -6878 10
11386 -6883 10
11417 -6892 10
11449 -6897 10
11480 -6898 10
11512 -6898 10
11544 -6899 10
11576 -6897 10
11608 -6894 10
11640 -6894 10
11672 -6899 10
11703 -6903 10
11735 -6901 10
11767 -6895 10
11799 -6895 10
11830 -6901 10
11861 -6908 10
11893 -6912 10
11925 -6913 10
11957 -6914 10
11989 -6913 10
12020 -6908 10
12052 -6903 10
12084 -6904 10
12115 -6911 10
12147 -6914 10
12179 -6912 10
12211 -6913 10
12242 -6920 10
12272 -6930 10
12304 -6936 10
12336 -6939 10
12367 -6943 10
12399 -6942 10
12430 -6935 10
12461 -6926 10
12493 -6927 10
12523 -6939 10
12552 -6952 10
12583 -6958 10
12615 -6957 10
12646 -6951 10
12677 -6942 10
12706 -6928 10
12735 -6916 10
12766 -6908 10
12798 -6901 10
12826 -6887 10
12850 -6865 10
12875 -6845 10
12904 -6832 10
12934 -6822 10
12964 -6810 10
12992 -6794 10
13019 -6777 10
13044 -6758 10
13066 -6734 10
13087 -6710 10
13112 -6691 10
13142 -6680 10
13173 -6671 10
13202 -6658 10
13229 -6641 10
13257 -6626 10
13287 -6613 10
13316 -6600 10
13346 -6590 10
13378 -6585 10
13410 -6583 10
13441 -6574 10
13469 -6559 10
13497 -6545 10
13529 -6539 10
13561 -6537 10
13592 -6532 10
13623 -6522 10
13652 -6510 10
13681 -6496 10
13708 -6478 10
13733 -6458 10
13760 -6441 10
13789 -6429 10
13820 -6419 10
13848 -6404 10
13875 -6387 10
13904 -6373 10
13935 -6367 10
13967 -6363 10
13998 -6355 10
14028 -6344 10
14057 -6331 10
14084 -6314 10
14108 -6292 10
14130 -6270 10
14157 -6253 10
14188 -6244 10
14219 -6236 10
14249 -6225 10
14277 -6210 10
14306 -6196 10
14336 -6184 10
14365 -6170 10
14394 -6157 10
14424 -6148 10
14456 -6144 10
14487 -6137 10
14516 -6124 10
14545 -6110 10
14576 -6102 10
14608 -6098 10
14639 -6091 10
14669 -6080 10
14698 -6067 10
14727 -6053 10
14754 -6036 10
14780 -6018 10
14809 -6003 10
14840 -5996 10
14872 -5994 10
14903 -5988 10
14934 -5980 10
14966 -5977 10
14998 -5981 10
15029 -5988 10
15060 -5996 10
15091 -6004 10
15121 -6014 10
15152 -6011 10
15181 -5997 10
15212 -5999 10
15244 -6003 10
15274 -5994 10
15299 -5975 10
15329 -5971 10
15356 -5970 10
15377 -5994 10
15400 -6017 10
15426 -6035 10
15455 -6047 10
15486 -6057 10
15514 -6073 10
15538 -6093 10
15564 -6112 10
15592 -6127 10
15621 -6140 10
15649 -6157 10
15675 -6174 10
15705 -6187 10
15736 -6195 10
15767 -6200 10
15799 -6202 10
15830 -6196 10
15860 -6183 10
15890 -6172 10
15921 -6171 10
15953 -6170 10
15983 -6158 10
16011 -6144 10
16041 -6131 10
16070 -6118 10
16100 -6106 10
16131 -6099 10
16163 -6098 10
16194 -6092 10
16222 -6077 10
16249 -6059 10
16278 -6047 10
16310 -6040 10
16341 -6032 10
16370 -6020 10
16400 -6007 10
16428 -5992 10
16453 -5972 10
16472 -5947 10
16491 -5921 10
16514 -5899 10
16540 -5880 10
16563 -5858 10
16581 -5832 10
16596 -5803 10
16614 -5777 10
16632 -5751 10
16648 -5723 10
16662 -5694 10
16676 -5666 10
16688 -5636 10
16691 -5604 10
16687 -5573 10
16684 -5541 10
16689 -5509 10
16698 -5479 10
16703 -5447 10
16705 -5415 10
16706 -5383 10
16707 -5351 10
16705 -5319 10
16699 -5288 10
16697 -5256 10
16700 -5224 10
16702 -5192 10
16699 -5161 10
16692 -5129 10
16690 -5098 10
16695 -5066 10
16702 -5035 10
16705 -5003 10
16704 -4971 10
16699 -4940 10
16689 -4909 10
16677 -4879 10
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
