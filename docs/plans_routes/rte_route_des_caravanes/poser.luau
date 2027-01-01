-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_des_caravanes"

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
borne_pierre -3086.6 2066.9 27.8 y=80.68 sol=garder cle=borne_7
borne_pierre -3383.8 2456.8 250.6 y=72.88 sol=garder cle=borne_8
borne_pierre -3746.9 2798.8 43.3 y=77.45 sol=garder cle=borne_9
borne_pierre -4168.6 3046.6 168.1 y=79.92 sol=garder cle=borne_10
borne_pierre -4582.5 3220.2 70 y=78.53 sol=garder cle=borne_11
borne_pierre -4817.0 3631.4 225.6 y=74.22 sol=garder cle=borne_12
borne_pierre -5202.2 3935.0 23.6 y=67.95 sol=garder cle=borne_13
borne_pierre -5549.1 4267.0 241.1 y=78.79 sol=garder cle=borne_14
borne_pierre -5922.2 4589.0 45.5 y=77.02 sol=garder cle=borne_15
borne_pierre -6180.8 5006.5 240.5 y=80.36 sol=garder cle=borne_16
borne_pierre -6488.1 5398.2 70.4 y=72.26 sol=garder cle=borne_17
borne_pierre -6692.2 5848.3 238.5 y=66.11 sol=garder cle=borne_18
borne_pierre -6965.1 6260.9 52.6 y=81.09 sol=garder cle=borne_19
borne_pierre -7236.3 6675.9 226.8 y=89.80 sol=garder cle=borne_20
borne_pierre -7585.1 7020.1 41.6 y=85.35 sol=garder cle=borne_21
borne_pierre -7958.1 7327.6 227.9 y=79.20 sol=garder cle=borne_22
borne_pierre -8348.1 7623.0 48.8 y=86.56 sol=garder cle=borne_23
borne_pierre -8761.7 7882.6 190.4 y=85.34 sol=garder cle=borne_24
borne_pierre -9214.9 7684.1 318.5 y=69.30 sol=garder cle=borne_25
borne_pierre -9662.5 7464.5 146.7 y=64.17 sol=garder cle=borne_26
borne_pierre -10090.4 7214.0 344.9 y=75.37 sol=garder cle=borne_27
borne_pierre -10583.6 7247.2 179 y=70.85 sol=garder cle=borne_28
borne_pierre -11075.4 7213.5 0.4 y=67.58 sol=garder cle=borne_29
borne_pierre -11564.1 7225.2 196.1 y=59.31 sol=garder cle=borne_30
borne_pierre -12039.4 7318.5 21.9 y=64.85 sol=garder cle=borne_31
borne_pierre -12452.5 7598.2 210.8 y=67.97 sol=garder cle=borne_32
borne_pierre -12873.4 7847.1 17.5 y=59.82 sol=garder cle=borne_33
borne_pierre -13294.8 8103.7 222.8 y=61.13 sol=garder cle=borne_34
borne_pierre -13661.2 8437.3 47.9 y=55.39 sol=garder cle=borne_35
borne_pierre -13961.0 8828.7 236.7 y=56.12 sol=garder cle=borne_36
borne_pierre -14310.9 9171.6 55.2 y=60.39 sol=garder cle=borne_37
borne_pierre -14556.8 9593.7 258.1 y=55.71 sol=garder cle=borne_38
borne_pierre -14655.0 10072.0 71.7 y=43.59 sol=garder cle=borne_39
borne_pierre -14774.8 10545.1 250.9 y=42.25 sol=garder cle=borne_40
lanterne_bois -2739.2 1872.3 237.9 y=82.64 sol=garder cle=lampe_0
lanterne_bois -2794.4 1902.4 37.6 y=83.25 sol=garder cle=lampe_1
lanterne_bois -2835.5 1949.1 205.6 y=83.38 sol=garder cle=lampe_2
lanterne_bois -2897.5 1964.3 43.6 y=82.50 sol=garder cle=lampe_3
lanterne_bois -2930.2 2020.4 210 y=80.07 sol=garder cle=lampe_4
lanterne_bois -2995.2 2027.5 29.6 y=79.71 sol=garder cle=lampe_5
lanterne_bois -3038.9 2075.9 200 y=80.46 sol=garder cle=lampe_6
lanterne_bois -3104.6 2079.3 36 y=80.79 sol=garder cle=lampe_7
lanterne_bois -3132.2 2140.1 222.2 y=81.42 sol=garder cle=lampe_8
lanterne_bois -14780.6 10498.0 57.2 y=41.29 sol=garder cle=lampe_9
lanterne_bois -14782.1 10563.6 251.6 y=42.88 sol=garder cle=lampe_10
lanterne_bois -14830.9 10605.5 53.6 y=44.63 sol=garder cle=lampe_11
lanterne_bois -14848.7 10667.5 231.4 y=46.21 sol=garder cle=lampe_12
lanterne_bois -14907.3 10695.4 44.7 y=47.23 sol=garder cle=lampe_13
lanterne_bois -14923.1 10756.8 246.2 y=48.55 sol=garder cle=lampe_14
lanterne_bois -14959.6 10807.6 77.8 y=49.87 sol=garder cle=lampe_15
lanterne_bois -14960.5 10871.7 237.2 y=50.99 sol=garder cle=lampe_16
lanterne_bois -15011.4 10912.5 67 y=50.67 sol=garder cle=lampe_17
poteau_indicateur -2724.0 1854.9 233.5 y=82.29 sol=garder cle=panneau_0
poteau_indicateur -15019.6 10913.8 68.2 y=49.48 sol=garder cle=panneau_1
abri_voyageur -4381.4 3031.7 23.3 y=84.39 sol=garder cle=halte_0_0
foyer_marmite -4377.9 3040.0 23.3 y=83.14 sol=garder cle=halte_0_1
banc_bois -4368.3 3036.9 23.3 y=82.69 sol=garder cle=halte_0_2
tas_de_bois -4392.6 3038.7 23.3 y=84.66 sol=garder cle=halte_0_3
poteau_indicateur -4342.8 3023.9 28.6 y=81.53 sol=garder cle=panneau_2
abri_voyageur -5848.3 4510.3 28.2 y=81.57 sol=garder cle=halte_1_0
foyer_marmite -5844.1 4518.2 28.2 y=81.30 sol=garder cle=halte_1_1
banc_bois -5834.8 4514.4 28.2 y=81.89 sol=garder cle=halte_1_2
tas_de_bois -5858.9 4518.2 28.2 y=81.52 sol=garder cle=halte_1_3
abreuvoir -5836.4 4507.3 28.2 y=81.65 sol=garder cle=halte_1_4
charrette -5854.1 4527.0 28.2 y=80.90 sol=garder cle=halte_1_5
tonneaux_caisses -5838.8 4500.6 28.2 y=82.27 sol=garder cle=halte_1_6
lanterne_bois -5850.2 4523.8 28.2 y=80.72 sol=garder cle=halte_1_7
poteau_indicateur -5811.0 4507.2 47.3 y=80.24 sol=garder cle=panneau_3
abri_voyageur -6989.6 6345.0 227.9 y=83.33 sol=garder cle=halte_2_0
foyer_marmite -6996.3 6339.0 227.9 y=83.06 sol=garder cle=halte_2_1
banc_bois -6990.3 6330.9 227.9 y=82.72 sol=garder cle=halte_2_2
tas_de_bois -6999.8 6353.3 227.9 y=83.25 sol=garder cle=halte_2_3
poteau_indicateur -6991.2 6289.1 46.2 y=81.19 sol=garder cle=panneau_4
abri_voyageur -8544.9 7761.7 16.6 y=89.28 sol=garder cle=halte_3_0
foyer_marmite -8542.4 7770.3 16.6 y=87.51 sol=garder cle=halte_3_1
banc_bois -8532.5 7768.4 16.6 y=87.10 sol=garder cle=halte_3_2
tas_de_bois -8556.8 7767.3 16.6 y=87.82 sol=garder cle=halte_3_3
poteau_indicateur -8508.8 7757.3 31 y=87.69 sol=garder cle=panneau_5
abri_voyageur -10518.3 7198.1 358.4 y=75.88 sol=garder cle=halte_4_0
foyer_marmite -10518.6 7207.1 358.4 y=75.71 sol=garder cle=halte_4_1
banc_bois -10508.6 7208.4 358.4 y=75.46 sol=garder cle=halte_4_2
tas_de_bois -10531.4 7199.7 358.4 y=74.37 sol=garder cle=halte_4_3
abreuvoir -10506.4 7201.4 358.4 y=75.82 sol=garder cle=halte_4_4
charrette -10531.7 7209.7 358.4 y=74.19 sol=garder cle=halte_4_5
tonneaux_caisses -10505.2 7194.5 358.4 y=75.78 sol=garder cle=halte_4_6
lanterne_bois -10526.7 7208.9 358.4 y=74.42 sol=garder cle=halte_4_7
poteau_indicateur -10480.8 7217.6 5.3 y=70.96 sol=garder cle=panneau_6
abri_voyageur -12576.7 7631.0 50.7 y=66.69 sol=garder cle=halte_5_0
foyer_marmite -12569.7 7636.7 50.7 y=66.87 sol=garder cle=halte_5_1
banc_bois -12562.6 7629.6 50.7 y=67.17 sol=garder cle=halte_5_2
tas_de_bois -12583.4 7642.3 50.7 y=65.69 sol=garder cle=halte_5_3
poteau_indicateur -12535.2 7607.7 31.2 y=65.12 sol=garder cle=panneau_7
abri_voyageur -14168.5 9017.3 32.1 y=51.18 sol=garder cle=halte_6_0
foyer_marmite -14163.7 9024.9 32.1 y=51.63 sol=garder cle=halte_6_1
banc_bois -14154.7 9020.5 32.1 y=51.20 sol=garder cle=halte_6_2
tas_de_bois -14178.4 9025.9 32.1 y=52.26 sol=garder cle=halte_6_3
poteau_indicateur -14125.4 9012.4 35.4 y=53.65 sol=garder cle=panneau_8
pont_arc_culee -1483.8 289.6 229.179 y=47.60 sol=garder cle=pont_0_0
pont_arc_culee -1562.2 380.4 49.1792 y=47.60 sol=garder cle=pont_0_1
pont_arc_travee -1496.9 304.7 229.179 y=47.60 sol=garder cle=pont_0_2
pont_arc_travee -1523.0 335.0 229.179 y=47.60 sol=garder cle=pont_0_3
pont_arc_travee -1549.1 365.3 229.179 y=47.60 sol=garder cle=pont_0_4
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
panneau_0|Selvent|18300
panneau_1|Auréval|21000
panneau_2|Selvent|16100
panneau_3|Selvent|13900
panneau_4|Selvent|11700
panneau_5|Selvent|9600
panneau_6|Selvent|7400
panneau_7|Selvent|5200
panneau_8|Selvent|3000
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
-996 -1000 10
-1019 -979 10
-1043 -957 10
-1065 -934 10
-1084 -908 10
-1101 -881 10
-1121 -856 10
-1146 -837 10
-1174 -822 10
-1201 -803 10
-1222 -779 10
-1240 -753 10
-1260 -728 10
-1278 -701 10
-1292 -673 10
-1305 -644 10
-1318 -615 10
-1331 -585 10
-1346 -557 10
-1365 -531 10
-1380 -503 10
-1393 -474 10
-1412 -448 10
-1427 -421 10
-1431 -389 10
-1431 -357 10
-1437 -326 10
-1448 -296 10
-1459 -266 10
-1467 -235 10
-1474 -204 10
-1480 -172 10
-1479 -140 10
-1471 -109 10
-1462 -79 10
-1459 -47 10
-1463 -15 10
-1467 17 10
-1466 49 10
-1465 81 10
-1467 113 10
-1470 144 10
-1471 176 10
-1473 208 10
-1477 240 10
-1483 271 10
-1496 300 10
-1515 326 10
-1536 350 10
-1555 376 10
-1570 404 10
-1581 434 10
-1591 465 10
-1599 496 10
-1603 527 10
-1605 559 10
-1611 591 10
-1624 620 10
-1641 647 10
-1654 676 10
-1663 707 10
-1673 737 10
-1689 764 10
-1710 789 10
-1730 813 10
-1752 837 10
-1775 860 10
-1795 884 10
-1808 913 10
-1815 944 10
-1826 974 10
-1845 1000 10
-1869 1021 10
-1893 1042 10
-1917 1064 10
-1943 1082 10
-1971 1098 10
-1999 1113 10
-2026 1130 10
-2055 1144 10
-2085 1154 10
-2114 1167 10
-2139 1187 10
-2162 1210 10
-2188 1228 10
-2217 1240 10
-2248 1250 10
-2278 1262 10
-2307 1275 10
-2335 1290 10
-2361 1309 10
-2382 1333 10
-2401 1359 10
-2423 1381 10
-2449 1400 10
-2474 1420 10
-2495 1444 10
-2515 1469 10
-2541 1488 10
-2569 1503 10
-2595 1521 10
-2622 1538 10
-2646 1560 10
-2663 1586 10
-2667 1618 10
-2663 1649 10
-2660 1681 10
-2666 1713 10
-2676 1743 10
-2688 1773 10
-2703 1801 10
-2722 1827 10
-2741 1852 10
-2758 1879 10
-2778 1905 10
-2804 1922 10
-2834 1935 10
-2862 1950 10
-2886 1971 10
-2910 1992 10
-2936 2010 10
-2965 2025 10
-2993 2040 10
-3021 2055 10
-3051 2067 10
-3080 2079 10
-3107 2097 10
-3129 2120 10
-3153 2141 10
-3180 2157 10
-3208 2174 10
-3231 2196 10
-3249 2222 10
-3268 2248 10
-3285 2275 10
-3300 2303 10
-3315 2331 10
-3335 2357 10
-3357 2379 10
-3377 2404 10
-3390 2433 10
-3401 2464 10
-3416 2491 10
-3438 2515 10
-3461 2537 10
-3485 2559 10
-3510 2578 10
-3537 2595 10
-3562 2615 10
-3583 2640 10
-3604 2664 10
-3628 2684 10
-3655 2702 10
-3678 2724 10
-3695 2751 10
-3711 2779 10
-3732 2803 10
-3756 2825 10
-3780 2845 10
-3807 2862 10
-3837 2874 10
-3866 2887 10
-3892 2905 10
-3914 2929 10
-3936 2952 10
-3963 2969 10
-3991 2985 10
-4018 3002 10
-4045 3019 10
-4074 3031 10
-4106 3035 10
-4138 3036 10
-4170 3032 10
-4200 3022 10
-4229 3008 10
-4260 3003 10
-4291 3011 10
-4318 3027 10
-4346 3043 10
-4375 3056 10
-4404 3070 10
-4433 3084 10
-4463 3096 10
-4492 3108 10
-4518 3126 10
-4536 3152 10
-4550 3181 10
-4563 3210 10
-4574 3240 10
-4576 3272 10
-4574 3304 10
-4577 3336 10
-4587 3366 10
-4601 3395 10
-4619 3421 10
-4642 3443 10
-4669 3460 10
-4695 3479 10
-4715 3503 10
-4732 3531 10
-4752 3556 10
-4776 3576 10
-4801 3597 10
-4824 3619 10
-4847 3641 10
-4872 3662 10
-4895 3683 10
-4917 3706 10
-4939 3729 10
-4965 3748 10
-4993 3764 10
-5016 3786 10
-5033 3813 10
-5051 3839 10
-5070 3865 10
-5093 3888 10
-5120 3905 10
-5148 3920 10
-5175 3937 10
-5204 3951 10
-5234 3962 10
-5262 3976 10
-5287 3997 10
-5309 4020 10
-5335 4039 10
-5365 4050 10
-5395 4061 10
-5423 4076 10
-5450 4093 10
-5475 4113 10
-5496 4137 10
-5509 4166 10
-5521 4196 10
-5536 4224 10
-5555 4250 10
-5570 4278 10
-5580 4309 10
-5594 4337 10
-5616 4361 10
-5641 4380 10
-5668 4398 10
-5694 4417 10
-5720 4435 10
-5746 4453 10
-5768 4476 10
-5787 4502 10
-5808 4526 10
-5835 4543 10
-5864 4557 10
-5890 4576 10
-5913 4598 10
-5936 4620 10
-5961 4641 10
-5984 4662 10
-6006 4686 10
-6028 4709 10
-6051 4732 10
-6069 4758 10
-6079 4788 10
-6084 4819 10
-6093 4850 10
-6110 4877 10
-6129 4903 10
-6147 4929 10
-6164 4956 10
-6182 4983 10
-6198 5010 10
-6209 5040 10
-6219 5071 10
-6233 5099 10
-6253 5124 10
-6274 5148 10
-6291 5175 10
-6307 5203 10
-6328 5228 10
-6351 5250 10
-6374 5272 10
-6395 5296 10
-6418 5318 10
-6441 5340 10
-6460 5366 10
-6473 5395 10
-6484 5425 10
-6501 5452 10
-6522 5476 10
-6541 5502 10
-6557 5530 10
-6573 5558 10
-6590 5585 10
-6606 5612 10
-6620 5641 10
-6634 5670 10
-6652 5696 10
-6669 5723 10
-6679 5753 10
-6684 5785 10
-6691 5816 10
-6706 5845 10
-6725 5870 10
-6744 5896 10
-6762 5923 10
-6781 5948 10
-6800 5974 10
-6814 6003 10
-6824 6033 10
-6836 6063 10
-6854 6089 10
-6873 6115 10
-6886 6144 10
-6895 6175 10
-6908 6204 10
-6925 6231 10
-6945 6256 10
-6964 6282 10
-6986 6306 10
-7008 6328 10
-7027 6354 10
-7038 6384 10
-7046 6415 10
-7058 6444 10
-7078 6469 10
-7101 6492 10
-7122 6516 10
-7142 6540 10
-7165 6563 10
-7187 6586 10
-7206 6612 10
-7223 6639 10
-7243 6664 10
-7265 6687 10
-7283 6714 10
-7295 6743 10
-7307 6773 10
-7326 6798 10
-7351 6819 10
-7376 6839 10
-7401 6859 10
-7427 6878 10
-7452 6897 10
-7474 6920 10
-7491 6947 10
-7509 6974 10
-7531 6997 10
-7557 7015 10
-7582 7036 10
-7604 7059 10
-7627 7081 10
-7654 7098 10
-7683 7112 10
-7712 7125 10
-7742 7136 10
-7773 7143 10
-7804 7151 10
-7831 7169 10
-7850 7194 10
-7870 7219 10
-7893 7241 10
-7918 7262 10
-7939 7285 10
-7960 7310 10
-7982 7333 10
-8002 7358 10
-8020 7384 10
-8038 7411 10
-8061 7433 10
-8086 7453 10
-8108 7476 10
-8125 7503 10
-8142 7530 10
-8166 7552 10
-8194 7567 10
-8223 7579 10
-8253 7590 10
-8284 7599 10
-8313 7612 10
-8338 7632 10
-8358 7657 10
-8378 7682 10
-8404 7701 10
-8432 7717 10
-8457 7736 10
-8481 7757 10
-8508 7774 10
-8538 7786 10
-8569 7794 10
-8599 7803 10
-8630 7811 10
-8662 7817 10
-8692 7828 10
-8719 7845 10
-8745 7863 10
-8776 7871 10
-8807 7865 10
-8837 7853 10
-8866 7839 10
-8894 7824 10
-8922 7809 10
-8951 7796 10
-8983 7790 10
-9015 7786 10
-9045 7777 10
-9074 7763 10
-9104 7752 10
-9136 7746 10
-9166 7737 10
-9194 7720 10
-9218 7699 10
-9242 7678 10
-9266 7657 10
-9290 7636 10
-9315 7616 10
-9344 7603 10
-9375 7597 10
-9406 7589 10
-9434 7574 10
-9461 7556 10
-9489 7541 10
-9519 7529 10
-9548 7515 10
-9575 7499 10
-9603 7482 10
-9631 7468 10
-9658 7451 10
-9684 7432 10
-9711 7415 10
-9741 7405 10
-9773 7399 10
-9803 7388 10
-9829 7370 10
-9854 7350 10
-9880 7331 10
-9906 7313 10
-9932 7295 10
-9960 7278 10
-9989 7266 10
-10020 7257 10
-10050 7246 10
-10079 7232 10
-10110 7224 10
-10141 7225 10
-10173 7230 10
-10205 7232 10
-10237 7228 10
-10268 7223 10
-10300 7218 10
-10331 7210 10
-10362 7202 10
-10393 7202 10
-10423 7213 10
-10452 7227 10
-10483 7233 10
-10515 7233 10
-10547 7233 10
-10579 7234 10
-10611 7231 10
-10642 7224 10
-10674 7217 10
-10705 7213 10
-10737 7209 10
-10768 7202 10
-10800 7199 10
-10831 7206 10
-10861 7218 10
-10892 7227 10
-10923 7229 10
-10955 7228 10
-10987 7228 10
-11019 7228 10
-11051 7227 10
-11083 7227 10
-11115 7230 10
-11147 7230 10
-11178 7224 10
-11209 7214 10
-11240 7210 10
-11272 7214 10
-11304 7219 10
-11336 7218 10
-11368 7214 10
-11399 7211 10
-11431 7207 10
-11462 7201 10
-11494 7196 10
-11526 7199 10
-11556 7209 10
-11587 7217 10
-11619 7218 10
-11651 7214 10
-11683 7212 10
-11715 7213 10
-11747 7213 10
-11779 7213 10
-11810 7217 10
-11841 7226 10
-11871 7237 10
-11902 7245 10
-11932 7256 10
-11958 7274 10
-11981 7297 10
-12006 7317 10
-12034 7331 10
-12064 7343 10
-12093 7356 10
-12123 7369 10
-12152 7381 10
-12181 7396 10
-12206 7415 10
-12229 7438 10
-12255 7456 10
-12284 7470 10
-12312 7485 10
-12337 7504 10
-12361 7526 10
-12387 7545 10
-12415 7560 10
-12442 7576 10
-12470 7593 10
-12499 7607 10
-12527 7621 10
-12552 7641 10
-12571 7666 10
-12590 7692 10
-12613 7714 10
-12641 7731 10
-12668 7748 10
-12693 7767 10
-12720 7785 10
-12748 7799 10
-12776 7815 10
-12803 7832 10
-12832 7847 10
-12862 7858 10
-12892 7868 10
-12919 7885 10
-12942 7907 10
-12966 7928 10
-12995 7943 10
-13025 7953 10
-13055 7964 10
-13085 7975 10
-13116 7983 10
-13146 7994 10
-13174 8010 10
-13198 8031 10
-13224 8050 10
-13253 8064 10
-13281 8077 10
-13307 8097 10
-13329 8120 10
-13351 8143 10
-13376 8163 10
-13400 8184 10
-13424 8205 10
-13450 8224 10
-13477 8242 10
-13501 8262 10
-13519 8289 10
-13532 8318 10
-13550 8344 10
-13573 8367 10
-13597 8387 10
-13619 8410 10
-13640 8434 10
-13662 8458 10
-13682 8483 10
-13697 8511 10
-13712 8540 10
-13732 8565 10
-13755 8587 10
-13775 8612 10
-13790 8640 10
-13805 8668 10
-13825 8693 10
-13849 8714 10
-13873 8735 10
-13897 8756 10
-13923 8775 10
-13948 8795 10
-13970 8818 10
-13986 8846 10
-14002 8874 10
-14022 8899 10
-14043 8922 10
-14060 8949 10
-14074 8978 10
-14092 9004 10
-14116 9025 10
-14143 9043 10
-14170 9059 10
-14199 9073 10
-14228 9086 10
-14255 9104 10
-14274 9130 10
-14288 9158 10
-14305 9186 10
-14326 9209 10
-14348 9232 10
-14368 9257 10
-14387 9283 10
-14408 9308 10
-14427 9333 10
-14444 9360 10
-14460 9388 10
-14482 9412 10
-14505 9434 10
-14524 9459 10
-14537 9488 10
-14546 9519 10
-14557 9549 10
-14567 9579 10
-14574 9611 10
-14580 9642 10
-14587 9673 10
-14590 9705 10
-14586 9736 10
-14577 9767 10
-14572 9799 10
-14575 9831 10
-14581 9862 10
-14585 9894 10
-14590 9925 10
-14601 9955 10
-14614 9984 10
-14624 10015 10
-14632 10046 10
-14642 10076 10
-14650 10107 10
-14650 10139 10
-14643 10170 10
-14641 10202 10
-14649 10233 10
-14664 10261 10
-14678 10290 10
-14691 10319 10
-14705 10348 10
-14716 10378 10
-14723 10409 10
-14731 10440 10
-14745 10469 10
-14763 10495 10
-14780 10522 10
-14791 10552 10
-14803 10582 10
-14819 10610 10
-14838 10635 10
-14858 10660 10
-14879 10684 10
-14901 10707 10
-14923 10731 10
-14937 10759 10
-14944 10791 10
-14950 10822 10
-14963 10851 10
-14980 10878 10
-14995 10906 10
-15007 10936 10
-15019 10966 10
-15031 10995 10
-15040 11026 10
-15043 11058 10
-15046 11090 10
-15053 11121 10
-15058 11153 10
-15053 11184 10
-15043 11215 10
-15035 11245 10
-15035 11277 10
-15038 11309 10
-15041 11341 10
-15044 11373 10
-15048 11405 10
-15050 11437 10
-15045 11468 10
-15034 11498 10
-15026 11529 10
-15025 11561 10
-15024 11593 10
-15016 11624 10
-15005 11654 10
-15000 11685 10
-15000 11717 10
-14998 11749 10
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
