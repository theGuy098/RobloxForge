-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_des_roseaux"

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
borne_pierre 444.9 7797.2 129.5 y=106.24 sol=garder cle=borne_1
borne_pierre 716.1 8181.7 270.5 y=182.44 sol=garder cle=borne_2
borne_pierre 798.3 8637.8 114.7 y=256.35 sol=garder cle=borne_3
borne_pierre 748.3 9116.7 243.4 y=321.99 sol=garder cle=borne_4
borne_pierre 541.3 9541.5 42.1 y=390.86 sol=garder cle=borne_5
borne_pierre 525.4 9946.7 289.1 y=471.70 sol=garder cle=borne_6
borne_pierre 659.5 10411.8 120.1 y=512.21 sol=garder cle=borne_7
borne_pierre 959.1 10801.0 323.2 y=558.91 sol=garder cle=borne_8
borne_pierre 1334.1 11115.5 136.2 y=513.49 sol=garder cle=borne_9
borne_pierre 1633.9 11510.5 297.3 y=467.57 sol=garder cle=borne_10
borne_pierre 1653.2 12003.7 90.1 y=413.19 sol=garder cle=borne_11
borne_pierre 1948.0 12399.2 310.1 y=359.71 sol=garder cle=borne_12
borne_pierre 2292.0 12748.1 149.4 y=299.41 sol=garder cle=borne_13
borne_pierre 2605.6 13113.2 286.1 y=241.91 sol=garder cle=borne_14
borne_pierre 3003.2 13299.1 169.7 y=197.37 sol=garder cle=borne_15
borne_pierre 3481.2 13424.8 341.7 y=167.72 sol=garder cle=borne_16
borne_pierre 3893.9 13702.3 150.5 y=134.70 sol=garder cle=borne_17
borne_pierre 4249.8 14041.4 297.6 y=125.33 sol=garder cle=borne_18
borne_pierre 4611.2 14369.6 135.3 y=133.01 sol=garder cle=borne_19
borne_pierre 4968.3 14706.2 328.7 y=111.85 sol=garder cle=borne_20
borne_pierre 5293.1 15072.6 118.5 y=79.34 sol=garder cle=borne_21
borne_pierre 5468.8 15494.9 335.8 y=56.38 sol=garder cle=borne_22
borne_pierre 5774.0 15866.6 117.3 y=62.37 sol=garder cle=borne_23
borne_pierre 6012.1 16303.7 284 y=65.87 sol=garder cle=borne_24
borne_pierre 6229.2 16746.8 126.9 y=78.55 sol=garder cle=borne_25
borne_pierre 6538.6 17131.1 319.9 y=53.22 sol=garder cle=borne_26
borne_pierre 6879.6 17492.1 138.2 y=66.03 sol=garder cle=borne_27
borne_pierre 7318.3 17680.0 348.4 y=70.54 sol=garder cle=borne_28
borne_pierre 7806.4 17723.5 165.9 y=59.38 sol=garder cle=borne_29
borne_pierre 8185.6 18005.4 270 y=85.44 sol=garder cle=borne_30
borne_pierre 8397.2 18429.4 155.1 y=127.88 sol=garder cle=borne_31
borne_pierre 8875.3 18546.1 353.2 y=102.38 sol=garder cle=borne_32
borne_pierre 9360.3 18597.3 187.4 y=59.75 sol=garder cle=borne_33
borne_pierre 9831.5 18469.5 12.4 y=46.81 sol=garder cle=borne_34
borne_pierre 10314.7 18365.7 205 y=39.06 sol=garder cle=borne_35
borne_pierre 10744.6 18118.1 24.9 y=37.97 sol=garder cle=borne_36
borne_pierre 11185.7 17905.8 194 y=52.95 sol=garder cle=borne_37
borne_pierre 11630.1 17690.0 21.7 y=54.03 sol=garder cle=borne_38
borne_pierre 12103.4 17539.3 211 y=56.06 sol=garder cle=borne_39
borne_pierre 12549.6 17325.4 12.4 y=57.48 sol=garder cle=borne_40
borne_pierre 13021.4 17229.9 171 y=55.57 sol=garder cle=borne_41
borne_pierre 13516.2 17208.2 3.3 y=41.65 sol=garder cle=borne_42
borne_pierre 14009.2 17227.1 164.6 y=35.94 sol=garder cle=borne_43
borne_pierre 14497.1 17312.5 347.6 y=64.01 sol=garder cle=borne_44
borne_pierre 14962.4 17420.9 169 y=109.32 sol=garder cle=borne_45
borne_pierre 15293.4 17213.9 347 y=141.32 sol=garder cle=borne_46
borne_pierre 15762.3 17358.1 198.3 y=101.43 sol=garder cle=borne_47
borne_pierre 16193.7 17107.3 28.6 y=93.06 sol=garder cle=borne_48
lanterne_bois 434.6 7754.2 308.3 y=102.82 sol=garder cle=lampe_0
lanterne_bois 459.1 7812.0 132.7 y=108.80 sol=garder cle=lampe_1
lanterne_bois 512.0 7847.2 299.3 y=116.23 sol=garder cle=lampe_2
lanterne_bois 519.8 7911.2 120.6 y=124.91 sol=garder cle=lampe_3
lanterne_bois 577.4 7936.5 329.8 y=133.78 sol=garder cle=lampe_4
lanterne_bois 613.6 7989.3 142 y=143.53 sol=garder cle=lampe_5
lanterne_bois 671.3 8015.0 311.5 y=153.77 sol=garder cle=lampe_6
lanterne_bois 698.5 8067.1 115.6 y=163.36 sol=garder cle=lampe_7
lanterne_bois 711.1 8123.2 262.9 y=173.06 sol=garder cle=lampe_8
lanterne_bois 16028.7 17223.8 202.6 y=94.50 sol=garder cle=lampe_9
lanterne_bois 16073.0 17179.7 34.3 y=94.21 sol=garder cle=lampe_10
lanterne_bois 16133.2 17163.8 206.7 y=93.83 sol=garder cle=lampe_11
lanterne_bois 16176.6 17119.0 32.9 y=93.29 sol=garder cle=lampe_12
lanterne_bois 16237.1 17109.6 191.7 y=92.73 sol=garder cle=lampe_13
lanterne_bois 16292.1 17083.3 16.2 y=92.00 sol=garder cle=lampe_14
lanterne_bois 16350.9 17067.4 220.1 y=91.12 sol=garder cle=lampe_15
lanterne_bois 16389.5 17018.3 30.5 y=90.22 sol=garder cle=lampe_16
poteau_indicateur 451.6 7771.6 306.9 y=105.34 sol=garder cle=panneau_0
poteau_indicateur 16420.4 17023.6 210 y=89.83 sol=garder cle=panneau_1
abri_voyageur 494.5 9716.7 218.7 y=432.79 sol=garder cle=halte_0_0
foyer_marmite 488.9 9709.7 218.7 y=430.16 sol=garder cle=halte_0_1
banc_bois 496.0 9702.6 218.7 y=431.79 sol=garder cle=halte_0_2
tas_de_bois 483.1 9723.3 218.7 y=431.89 sol=garder cle=halte_0_3
poteau_indicateur 488.9 9594.7 37.5 y=402.88 sol=garder cle=panneau_2
abri_voyageur 1489.9 11348.6 126.6 y=487.48 sol=garder cle=halte_1_0
foyer_marmite 1497.1 11343.2 126.6 y=486.93 sol=garder cle=halte_1_1
banc_bois 1492.0 11334.6 126.6 y=487.65 sol=garder cle=halte_1_2
tas_de_bois 1499.2 11357.8 126.6 y=485.38 sol=garder cle=halte_1_3
abreuvoir 1485.2 11337.1 126.6 y=487.86 sol=garder cle=halte_1_4
charrette 1507.3 11351.9 126.6 y=486.24 sol=garder cle=halte_1_5
tonneaux_caisses 1478.9 11340.5 126.6 y=488.36 sol=garder cle=halte_1_6
lanterne_bois 1503.5 11348.4 126.6 y=486.31 sol=garder cle=halte_1_7
poteau_indicateur 1480.0 11309.6 138.7 y=490.52 sol=garder cle=panneau_3
abri_voyageur 2567.5 13068.6 101.1 y=251.64 sol=garder cle=halte_2_0
foyer_marmite 2576.3 13066.9 101.1 y=251.45 sol=garder cle=halte_2_1
banc_bois 2575.4 13056.9 101.1 y=251.94 sol=garder cle=halte_2_2
tas_de_bois 2572.0 13081.0 101.1 y=251.80 sol=garder cle=halte_2_3
poteau_indicateur 2560.6 13039.0 136.7 y=254.22 sol=garder cle=panneau_4
abri_voyageur 4308.2 14152.2 154.2 y=136.58 sol=garder cle=halte_3_0
foyer_marmite 4312.1 14144.1 154.2 y=134.10 sol=garder cle=halte_3_1
banc_bois 4303.5 14138.9 154.2 y=134.07 sol=garder cle=halte_3_2
tas_de_bois 4320.8 14156.1 154.2 y=135.31 sol=garder cle=halte_3_3
poteau_indicateur 4280.0 14115.5 146.7 y=129.21 sol=garder cle=panneau_5
abri_voyageur 5691.0 15674.3 284.7 y=65.96 sol=garder cle=halte_4_0
foyer_marmite 5682.2 15676.6 284.7 y=65.97 sol=garder cle=halte_4_1
banc_bois 5678.7 15667.2 284.7 y=65.29 sol=garder cle=halte_4_2
tas_de_bois 5692.3 15687.4 284.7 y=65.92 sol=garder cle=halte_4_3
abreuvoir 5685.0 15663.5 284.7 y=65.71 sol=garder cle=halte_4_4
charrette 5682.6 15690.0 284.7 y=66.30 sol=garder cle=halte_4_5
tonneaux_caisses 5691.5 15660.8 284.7 y=66.21 sol=garder cle=halte_4_6
lanterne_bois 5682.3 15684.9 284.7 y=66.05 sol=garder cle=halte_4_7
poteau_indicateur 5640.2 15647.5 110.2 y=58.67 sol=garder cle=panneau_6
abri_voyageur 6834.2 17462.1 132.7 y=62.71 sol=garder cle=halte_5_0
foyer_marmite 6840.8 17456.0 132.7 y=62.48 sol=garder cle=halte_5_1
banc_bois 6834.8 17447.9 132.7 y=61.49 sol=garder cle=halte_5_2
tas_de_bois 6844.5 17470.3 132.7 y=63.85 sol=garder cle=halte_5_3
poteau_indicateur 6813.7 17428.4 139.2 y=58.51 sol=garder cle=panneau_7
abri_voyageur 8508.3 18455.8 171.3 y=129.69 sol=garder cle=halte_6_0
foyer_marmite 8509.6 18446.9 171.3 y=129.18 sol=garder cle=halte_6_1
banc_bois 8499.9 18444.4 171.3 y=128.91 sol=garder cle=halte_6_2
tas_de_bois 8521.4 18455.8 171.3 y=128.77 sol=garder cle=halte_6_3
poteau_indicateur 8471.3 18442.9 178.4 y=128.65 sol=garder cle=panneau_8
abri_voyageur 10570.3 18270.9 195.2 y=34.56 sol=garder cle=halte_7_0
foyer_marmite 10568.0 18262.2 195.2 y=34.26 sol=garder cle=halte_7_1
banc_bois 10558.0 18263.8 195.2 y=35.07 sol=garder cle=halte_7_2
tas_de_bois 10582.3 18265.5 195.2 y=33.53 sol=garder cle=halte_7_3
abreuvoir 10558.0 18271.1 195.2 y=35.20 sol=garder cle=halte_7_4
charrette 10579.7 18255.9 195.2 y=34.16 sol=garder cle=halte_7_5
tonneaux_caisses 10558.8 18278.1 195.2 y=34.93 sol=garder cle=halte_7_6
lanterne_bois 10575.2 18258.2 195.2 y=33.74 sol=garder cle=halte_7_7
poteau_indicateur 10524.5 18258.9 188.6 y=34.94 sol=garder cle=panneau_9
abri_voyageur 12501.5 17367.8 192 y=53.41 sol=garder cle=halte_8_0
foyer_marmite 12499.6 17359.0 192 y=55.91 sol=garder cle=halte_8_1
banc_bois 12489.6 17360.1 192 y=55.75 sol=garder cle=halte_8_2
tas_de_bois 12513.8 17363.2 192 y=53.50 sol=garder cle=halte_8_3
poteau_indicateur 12462.5 17368.2 200.6 y=55.73 sol=garder cle=panneau_10
abri_voyageur 14595.0 17364.5 156 y=68.65 sol=garder cle=halte_9_0
foyer_marmite 14598.7 17356.3 156 y=67.85 sol=garder cle=halte_9_1
banc_bois 14589.9 17351.3 156 y=66.87 sol=garder cle=halte_9_2
tas_de_bois 14607.7 17368.0 156 y=69.30 sol=garder cle=halte_9_3
poteau_indicateur 14563.4 17342.0 165.2 y=66.31 sol=garder cle=panneau_11
pont_couvert_culee 5554.9 15532.4 316.235 y=47.20 sol=garder cle=pont_0_0
pont_couvert_culee 5627.1 15601.6 136.235 y=47.20 sol=garder cle=pont_0_1
pont_couvert_travee 5562.1 15539.3 316.235 y=47.20 sol=garder cle=pont_0_2
pont_couvert_travee 5576.6 15553.2 316.235 y=47.20 sol=garder cle=pont_0_3
pont_couvert_travee 5591.0 15567.0 316.235 y=47.20 sol=garder cle=pont_0_4
pont_couvert_travee 5605.4 15580.8 316.235 y=47.20 sol=garder cle=pont_0_5
pont_couvert_travee 5619.9 15594.7 316.235 y=47.20 sol=garder cle=pont_0_6
pont_couvert_culee 17179.3 16659.2 28.9853 y=21.90 sol=garder cle=pont_1_0
pont_couvert_culee 17266.7 16610.8 208.985 y=21.90 sol=garder cle=pont_1_1
pont_couvert_travee 17188.0 16654.4 28.9853 y=21.90 sol=garder cle=pont_1_2
pont_couvert_travee 17205.5 16644.7 28.9853 y=21.90 sol=garder cle=pont_1_3
pont_couvert_travee 17223.0 16635.0 28.9853 y=21.90 sol=garder cle=pont_1_4
pont_couvert_travee 17240.5 16625.3 28.9853 y=21.90 sol=garder cle=pont_1_5
pont_couvert_travee 17258.0 16615.6 28.9853 y=21.90 sol=garder cle=pont_1_6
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
panneau_0|Croquevase|24700
panneau_1|Val d'Aube|24800
panneau_2|Croquevase|22600
panneau_3|Croquevase|20400
panneau_4|Croquevase|18300
panneau_5|Croquevase|16100
panneau_6|Croquevase|13900
panneau_7|Croquevase|11800
panneau_8|Croquevase|9600
panneau_9|Croquevase|7400
panneau_10|Croquevase|5300
panneau_11|Croquevase|3100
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
17271.21 21.09 16607.43 14.00 1.62 6.00 301.31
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
-230 7130 6
-200 7141 6
-169 7148 6
-137 7148 6
-105 7153 6
-76 7165 6
-46 7177 6
-18 7193 6
7 7213 6
32 7233 6
58 7251 6
85 7269 6
105 7293 6
121 7321 6
138 7348 6
159 7372 6
180 7396 6
197 7423 6
211 7452 6
224 7481 6
236 7511 6
247 7541 6
259 7570 6
279 7595 6
304 7615 6
330 7634 6
350 7658 6
367 7686 6
385 7712 6
407 7735 6
428 7759 6
447 7785 6
468 7809 6
490 7832 6
508 7859 6
519 7889 6
534 7917 6
559 7936 6
586 7953 6
610 7975 6
635 7994 6
660 8015 6
681 8038 6
704 8060 6
709 8091 6
703 8122 6
704 8154 6
707 8186 6
702 8217 6
698 8249 6
708 8279 6
725 8306 6
752 8324 6
777 8343 6
793 8370 6
801 8401 6
808 8433 6
814 8464 6
817 8496 6
821 8528 6
821 8559 6
807 8588 6
802 8619 6
815 8648 6
828 8676 6
831 8708 6
826 8740 6
814 8769 6
802 8799 6
800 8831 6
805 8862 6
798 8893 6
786 8923 6
780 8954 6
776 8986 6
769 9017 6
761 9048 6
753 9079 6
742 9109 6
726 9137 6
710 9164 6
703 9195 6
701 9227 6
696 9259 6
685 9289 6
677 9320 6
662 9348 6
645 9374 6
654 9405 6
648 9435 6
629 9461 6
609 9486 6
589 9511 6
566 9533 6
542 9554 6
520 9578 6
499 9601 6
475 9622 6
487 9650 6
472 9676 6
448 9697 6
452 9727 6
432 9752 6
425 9782 6
429 9814 6
430 9846 6
442 9875 6
467 9894 6
493 9913 6
512 9939 6
522 9969 6
529 10000 6
534 10032 6
534 10064 6
532 10096 6
533 10128 6
539 10159 6
543 10191 6
546 10223 6
554 10253 6
571 10280 6
594 10303 6
615 10327 6
633 10353 6
650 10380 6
668 10407 6
682 10436 6
692 10466 6
706 10495 6
724 10521 6
742 10548 6
756 10577 6
767 10606 6
784 10633 6
807 10656 6
829 10679 6
850 10703 6
871 10727 6
894 10749 6
916 10772 6
938 10796 6
964 10815 6
994 10826 6
1025 10833 6
1054 10845 6
1079 10865 6
1102 10888 6
1125 10910 6
1147 10933 6
1167 10958 6
1192 10978 6
1219 10995 6
1242 11017 6
1260 11043 6
1283 11066 6
1309 11084 6
1335 11103 6
1357 11126 6
1378 11151 6
1398 11175 6
1416 11202 6
1431 11230 6
1446 11258 6
1466 11283 6
1491 11304 6
1512 11327 6
1529 11354 6
1546 11382 6
1565 11407 6
1584 11433 6
1600 11461 6
1613 11490 6
1627 11518 6
1640 11548 6
1648 11579 6
1652 11610 6
1660 11641 6
1673 11670 6
1681 11701 6
1682 11733 6
1679 11765 6
1678 11797 6
1677 11829 6
1672 11861 6
1669 11892 6
1670 11924 6
1669 11956 6
1664 11988 6
1664 12020 6
1676 12049 6
1692 12077 6
1707 12105 6
1721 12134 6
1736 12163 6
1749 12192 6
1759 12222 6
1776 12249 6
1800 12270 6
1826 12288 6
1849 12311 6
1869 12336 6
1891 12359 6
1915 12380 6
1938 12402 6
1958 12428 6
1977 12453 6
1998 12477 6
2016 12503 6
2034 12530 6
2060 12549 6
2090 12560 6
2119 12572 6
2146 12589 6
2170 12610 6
2193 12632 6
2214 12657 6
2231 12684 6
2250 12709 6
2276 12728 6
2304 12744 6
2329 12763 6
2354 12784 6
2381 12801 6
2409 12817 6
2434 12836 6
2455 12860 6
2475 12885 6
2492 12912 6
2506 12941 6
2517 12971 6
2533 12999 6
2556 13020 6
2579 13043 6
2590 13072 6
2594 13104 6
2603 13135 6
2613 13165 6
2625 13195 6
2645 13220 6
2668 13242 6
2693 13262 6
2722 13275 6
2753 13276 6
2785 13269 6
2816 13264 6
2848 13263 6
2880 13264 6
2912 13266 6
2943 13272 6
2974 13282 6
3005 13290 6
3037 13293 6
3068 13297 6
3098 13309 6
3126 13325 6
3156 13336 6
3187 13342 6
3219 13347 6
3250 13355 6
3281 13363 6
3311 13372 6
3341 13383 6
3369 13400 6
3397 13415 6
3427 13424 6
3459 13429 6
3489 13438 6
3516 13455 6
3542 13475 6
3569 13492 6
3596 13508 6
3623 13525 6
3651 13541 6
3680 13555 6
3706 13574 6
3727 13597 6
3748 13621 6
3775 13639 6
3805 13650 6
3835 13660 6
3864 13674 6
3892 13690 6
3919 13706 6
3946 13724 6
3970 13745 6
3995 13765 6
4022 13781 6
4051 13796 6
4074 13817 6
4091 13844 6
4107 13872 6
4127 13897 6
4148 13921 6
4168 13946 6
4188 13971 6
4208 13996 6
4227 14022 6
4243 14049 6
4259 14077 6
4280 14101 6
4307 14118 6
4336 14132 6
4363 14149 6
4388 14168 6
4415 14186 6
4442 14203 6
4467 14223 6
4492 14243 6
4518 14262 6
4545 14279 6
4569 14300 6
4588 14325 6
4607 14351 6
4630 14373 6
4655 14394 6
4677 14417 6
4696 14443 6
4715 14468 6
4733 14494 6
4750 14521 6
4766 14549 6
4785 14574 6
4811 14594 6
4837 14613 6
4860 14635 6
4881 14659 6
4905 14680 6
4932 14697 6
4960 14712 6
4987 14730 6
5013 14747 6
5040 14765 6
5065 14785 6
5085 14810 6
5105 14835 6
5129 14856 6
5157 14872 6
5183 14889 6
5206 14912 6
5225 14938 6
5245 14963 6
5263 14989 6
5278 15017 6
5291 15047 6
5305 15075 6
5320 15104 6
5329 15134 6
5334 15166 6
5341 15197 6
5354 15226 6
5367 15255 6
5374 15286 6
5376 15318 6
5378 15350 6
5378 15382 6
5375 15414 6
5379 15446 6
5396 15472 6
5424 15487 6
5454 15499 6
5483 15512 6
5513 15523 6
5543 15535 6
5570 15551 6
5595 15571 6
5616 15595 6
5637 15619 6
5652 15647 6
5660 15678 6
5671 15708 6
5689 15734 6
5713 15756 6
5735 15779 6
5752 15806 6
5767 15834 6
5782 15862 6
5796 15891 6
5806 15922 6
5817 15951 6
5834 15979 6
5852 16005 6
5865 16034 6
5874 16065 6
5886 16095 6
5904 16121 6
5925 16145 6
5943 16171 6
5959 16199 6
5975 16227 6
5989 16256 6
5998 16287 6
6006 16318 6
6018 16347 6
6038 16372 6
6059 16396 6
6076 16423 6
6091 16452 6
6108 16479 6
6127 16504 6
6146 16530 6
6162 16558 6
6177 16586 6
6193 16614 6
6206 16643 6
6213 16674 6
6219 16705 6
6232 16734 6
6253 16759 6
6274 16783 6
6293 16809 6
6310 16836 6
6328 16862 6
6347 16888 6
6363 16916 6
6380 16943 6
6400 16968 6
6422 16991 6
6440 17017 6
6453 17046 6
6466 17076 6
6486 17100 6
6511 17121 6
6535 17141 6
6559 17163 6
6582 17185 6
6604 17208 6
6623 17234 6
6638 17262 6
6656 17288 6
6680 17309 6
6708 17325 6
6734 17343 6
6758 17365 6
6781 17387 6
6806 17407 6
6830 17428 6
6852 17451 6
6874 17474 6
6898 17496 6
6921 17518 6
6940 17544 6
6956 17571 6
6977 17595 6
7004 17611 6
7035 17622 6
7065 17632 6
7095 17644 6
7125 17653 6
7156 17661 6
7187 17671 6
7217 17681 6
7249 17686 6
7281 17686 6
7312 17689 6
7343 17696 6
7375 17704 6
7406 17704 6
7438 17699 6
7470 17694 6
7502 17692 6
7534 17691 6
7565 17690 6
7597 17694 6
7628 17704 6
7659 17712 6
7691 17712 6
7722 17706 6
7754 17704 6
7785 17708 6
7816 17716 6
7848 17723 6
7879 17730 6
7909 17741 6
7939 17753 6
7969 17764 6
7997 17779 6
8021 17800 6
8041 17825 6
8062 17848 6
8089 17866 6
8115 17884 6
8138 17906 6
8155 17933 6
8169 17962 6
8176 17993 6
8175 18025 6
8170 18057 6
8171 18089 6
8179 18120 6
8189 18150 6
8197 18181 6
8207 18212 6
8222 18239 6
8242 18264 6
8263 18288 6
8284 18313 6
8307 18335 6
8331 18356 6
8354 18378 6
8376 18402 6
8401 18421 6
8432 18430 6
8464 18431 6
8496 18433 6
8527 18437 6
8559 18442 6
8591 18445 6
8622 18453 6
8651 18467 6
8680 18480 6
8710 18491 6
8739 18504 6
8766 18521 6
8793 18539 6
8822 18550 6
8854 18554 6
8886 18557 6
8917 18566 6
8947 18577 6
8977 18588 6
9006 18600 6
9036 18613 6
9067 18621 6
9098 18618 6
9129 18608 6
9160 18603 6
9192 18604 6
9224 18604 6
9256 18600 6
9287 18595 6
9319 18592 6
9351 18589 6
9383 18585 6
9415 18583 6
9446 18588 6
9477 18597 6
9509 18600 6
9540 18594 6
9570 18582 6
9599 18570 6
9630 18560 6
9659 18546 6
9687 18532 6
9717 18521 6
9748 18513 6
9778 18501 6
9807 18488 6
9837 18478 6
9869 18475 6
9901 18475 6
9933 18469 6
9963 18458 6
9994 18449 6
10025 18442 6
10056 18435 6
10087 18428 6
10119 18425 6
10151 18425 6
10183 18421 6
10212 18408 6
10238 18390 6
10266 18375 6
10296 18363 6
10325 18350 6
10352 18333 6
10379 18315 6
10407 18300 6
10435 18285 6
10463 18269 6
10492 18255 6
10523 18248 6
10554 18243 6
10585 18233 6
10611 18214 6
10635 18193 6
10661 18175 6
10689 18159 6
10717 18144 6
10745 18128 6
10775 18117 6
10805 18107 6
10835 18095 6
10862 18078 6
10890 18062 6
10920 18051 6
10951 18043 6
10979 18029 6
11003 18008 6
11026 17985 6
11050 17964 6
11075 17945 6
11101 17925 6
11129 17911 6
11160 17902 6
11191 17895 6
11220 17881 6
11246 17862 6
11272 17843 6
11300 17829 6
11329 17816 6
11357 17801 6
11384 17783 6
11412 17768 6
11441 17754 6
11469 17739 6
11497 17723 6
11528 17713 6
11559 17711 6
11591 17710 6
11622 17703 6
11652 17691 6
11683 17682 6
11714 17675 6
11745 17667 6
11776 17658 6
11807 17650 6
11838 17644 6
11869 17635 6
11897 17621 6
11926 17607 6
11957 17600 6
11989 17596 6
12019 17585 6
12046 17567 6
12072 17548 6
12098 17531 6
12126 17515 6
12154 17499 6
12183 17486 6
12214 17480 6
12246 17474 6
12275 17463 6
12301 17444 6
12327 17424 6
12355 17409 6
12384 17396 6
12412 17381 6
12440 17365 6
12470 17354 6
12501 17346 6
12532 17339 6
12563 17333 6
12595 17331 6
12627 17333 6
12659 17332 6
12689 17320 6
12714 17301 6
12740 17282 6
12767 17266 6
12796 17251 6
12825 17238 6
12856 17230 6
12888 17229 6
12920 17230 6
12952 17225 6
12983 17220 6
13015 17219 6
13047 17224 6
13078 17227 6
13110 17224 6
13142 17218 6
13173 17214 6
13205 17212 6
13237 17210 6
13269 17209 6
13300 17216 6
13331 17226 6
13362 17232 6
13394 17229 6
13425 17222 6
13457 17218 6
13489 17218 6
13521 17217 6
13553 17215 6
13585 17215 6
13617 17217 6
13649 17217 6
13680 17215 6
13712 17214 6
13744 17220 6
13774 17229 6
13806 17233 6
13838 17227 6
13869 17220 6
13900 17215 6
13932 17213 6
13964 17212 6
13996 17214 6
14027 17223 6
14057 17233 6
14089 17239 6
14121 17239 6
14152 17242 6
14182 17254 6
14211 17268 6
14241 17277 6
14273 17282 6
14305 17285 6
14336 17289 6
14368 17290 6
14400 17291 6
14432 17298 6
14461 17310 6
14491 17321 6
14523 17325 6
14555 17328 6
14585 17337 6
14615 17350 6
14645 17360 6
14676 17366 6
14707 17375 6
14738 17385 6
14769 17392 6
14800 17400 6
14827 17416 6
14854 17434 6
14884 17431 6
14909 17411 6
14940 17408 6
14972 17413 6
15002 17405 6
15020 17379 6
15030 17348 6
15042 17319 6
15058 17291 6
15071 17262 6
15079 17231 6
15089 17201 6
15110 17177 6
15138 17162 6
15170 17158 6
15200 17169 6
15225 17189 6
15250 17208 6
15280 17220 6
15311 17228 6
15341 17237 6
15371 17250 6
15400 17262 6
15430 17273 6
15460 17285 6
15488 17300 6
15518 17312 6
15549 17319 6
15580 17329 6
15608 17344 6
15635 17360 6
15666 17368 6
15698 17366 6
15729 17358 6
15759 17349 6
15789 17337 6
15817 17321 6
15845 17307 6
15876 17297 6
15906 17287 6
15934 17271 6
15958 17251 6
15985 17233 6
16014 17220 6
16044 17208 6
16071 17191 6
16098 17174 6
16126 17158 6
16154 17143 6
16181 17126 6
16209 17110 6
16239 17101 6
16271 17096 6
16302 17089 6
16330 17073 6
16355 17053 6
16380 17034 6
16408 17018 6
16435 17001 6
16463 16985 6
16492 16972 6
16523 16963 6
16552 16952 6
16580 16935 6
16607 16918 6
16637 16907 6
16668 16899 6
16698 16890 6
16726 16874 6
16754 16858 6
16783 16844 6
16812 16832 6
16841 16818 6
16871 16806 6
16902 16800 6
16934 16796 6
16964 16785 6
16990 16767 6
17016 16748 6
17044 16733 6
17073 16719 6
17100 16702 6
17126 16684 6
17155 16669 6
17184 16656 6
17212 16641 6
17240 16626 6
17268 16610 6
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
