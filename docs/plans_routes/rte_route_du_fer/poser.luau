-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_du_fer"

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
borne_pierre 15380.9 8807.9 144.8 y=412.25 sol=garder cle=borne_3
borne_pierre 15827.0 9003.0 2.9 y=346.13 sol=garder cle=borne_4
borne_pierre 16289.4 8861.6 208.2 y=282.72 sol=garder cle=borne_5
borne_pierre 16664.9 8569.4 47.3 y=221.49 sol=garder cle=borne_6
borne_pierre 17062.1 8273.1 210.1 y=165.96 sol=garder cle=borne_7
borne_pierre 17257.2 7825.5 60.4 y=124.84 sol=garder cle=borne_8
borne_pierre 17580.3 7454.6 224.7 y=96.60 sol=garder cle=borne_9
borne_pierre 17894.7 7073.2 63.9 y=92.36 sol=garder cle=borne_10
borne_pierre 18246.5 6723.4 221.7 y=76.61 sol=garder cle=borne_11
borne_pierre 18507.9 6304.1 60.9 y=54.00 sol=garder cle=borne_12
borne_pierre 18720.7 5861.2 243.6 y=37.73 sol=garder cle=borne_13
borne_pierre 18824.2 5385.7 80.9 y=49.34 sol=garder cle=borne_14
borne_pierre 18850.9 4892.5 267.1 y=67.41 sol=garder cle=borne_15
borne_pierre 18940.3 4417.4 97 y=85.04 sol=garder cle=borne_16
borne_pierre 18996.4 3926.5 271.2 y=102.61 sol=garder cle=borne_17
borne_pierre 19239.9 3501.0 42.1 y=88.66 sol=garder cle=borne_18
borne_pierre 19577.2 3140.4 233 y=91.22 sol=garder cle=borne_19
borne_pierre 19893.4 2764.7 29.1 y=140.65 sol=garder cle=borne_20
borne_pierre 20288.6 2473.3 229.1 y=160.58 sol=garder cle=borne_21
borne_pierre 20471.2 2019.4 81 y=102.24 sol=garder cle=borne_22
borne_pierre 20548.9 1536.8 251.3 y=63.15 sol=garder cle=borne_23
borne_pierre 20512.5 1040.4 86.3 y=68.06 sol=garder cle=borne_24
borne_pierre 20371.1 579.2 309.2 y=62.04 sol=garder cle=borne_25
borne_pierre 20356.4 106.8 73.5 y=41.85 sol=garder cle=borne_26
borne_pierre 20596.8 -328.0 245.5 y=39.70 sol=garder cle=borne_27
borne_pierre 20680.7 -808.1 99.5 y=47.29 sol=garder cle=borne_28
borne_pierre 20777.3 -1293.1 254.3 y=43.28 sol=garder cle=borne_29
borne_pierre 21050.5 -1671.4 6.2 y=41.67 sol=garder cle=borne_30
borne_pierre 21531.4 -1774.6 211.9 y=42.92 sol=garder cle=borne_31
borne_pierre 21929.8 -2056.4 45.9 y=42.61 sol=garder cle=borne_32
borne_pierre 22289.1 -2392.3 231.5 y=36.93 sol=garder cle=borne_33
borne_pierre 22386.8 -2870.5 90.8 y=40.75 sol=garder cle=borne_34
borne_pierre 22301.0 -3329.9 306.9 y=55.43 sol=garder cle=borne_35
borne_pierre 21907.2 -3635.8 135.9 y=68.58 sol=garder cle=borne_36
borne_pierre 21559.9 -3994.2 334.3 y=64.25 sol=garder cle=borne_37
borne_pierre 21109.0 -4197.6 142 y=66.66 sol=garder cle=borne_38
borne_pierre 20637.9 -4289.5 356.3 y=59.71 sol=garder cle=borne_39
borne_pierre 20144.0 -4214.9 173.8 y=61.47 sol=garder cle=borne_40
borne_pierre 19664.0 -4310.8 350.2 y=86.29 sol=garder cle=borne_41
borne_pierre 19210.1 -4502.6 144.3 y=93.26 sol=garder cle=borne_42
borne_pierre 18761.2 -4706.3 351.3 y=119.66 sol=garder cle=borne_43
borne_pierre 18399.9 -4922.3 113.9 y=199.82 sol=garder cle=borne_44
borne_pierre 18111.7 -5302.3 331.6 y=279.61 sol=garder cle=borne_45
borne_pierre 17825.5 -5019.5 201.9 y=305.33 sol=garder cle=borne_46
lanterne_bois 14889.2 8852.9 34.3 y=500.07 sol=garder cle=lampe_0
lanterne_bois 17965.8 -5051.3 54 y=284.50 sol=garder cle=lampe_1
lanterne_bois 17920.0 -5024.1 175.5 y=293.23 sol=garder cle=lampe_2
lanterne_bois 17860.6 -5045.0 1.4 y=300.76 sol=garder cle=lampe_3
lanterne_bois 17808.6 -5011.8 210.8 y=306.83 sol=garder cle=lampe_4
lanterne_bois 17748.5 -5002.6 10.7 y=312.16 sol=garder cle=lampe_5
lanterne_bois 17689.6 -4987.9 174.9 y=317.87 sol=garder cle=lampe_6
lanterne_bois 17629.8 -5002.7 5.3 y=323.19 sol=garder cle=lampe_7
lanterne_bois 17570.7 -4983.7 180.8 y=329.03 sol=garder cle=lampe_8
lanterne_bois 17509.4 -4992.7 13.2 y=334.70 sol=garder cle=lampe_9
poteau_indicateur 17520.7 -4998.3 11.6 y=334.55 sol=garder cle=panneau_0
abri_voyageur 16282.5 8877.9 203.3 y=284.20 sol=garder cle=halte_0_0
foyer_marmite 16278.9 8869.6 203.3 y=284.09 sol=garder cle=halte_0_1
banc_bois 16269.3 8872.6 203.3 y=285.17 sol=garder cle=halte_0_2
tas_de_bois 16293.6 8870.9 203.3 y=284.18 sol=garder cle=halte_0_3
poteau_indicateur 16242.6 8884.3 207.2 y=287.69 sol=garder cle=panneau_1
abri_voyageur 17644.6 7400.8 241.8 y=96.59 sol=garder cle=halte_1_0
foyer_marmite 17636.7 7396.6 241.8 y=96.11 sol=garder cle=halte_1_1
banc_bois 17631.1 7404.9 241.8 y=97.11 sol=garder cle=halte_1_2
tas_de_bois 17649.0 7388.4 241.8 y=94.83 sol=garder cle=halte_1_3
abreuvoir 17636.3 7410.0 241.8 y=97.61 sol=garder cle=halte_1_4
charrette 17640.2 7383.7 241.8 y=94.95 sol=garder cle=halte_1_5
tonneaux_caisses 17642.0 7414.2 241.8 y=97.25 sol=garder cle=halte_1_6
lanterne_bois 17638.7 7388.6 241.8 y=95.20 sol=garder cle=halte_1_7
poteau_indicateur 17606.6 7427.3 234.8 y=96.06 sol=garder cle=panneau_2
abri_voyageur 18794.5 5720.8 243.3 y=37.46 sol=garder cle=halte_2_0
foyer_marmite 18786.5 5716.8 243.3 y=37.55 sol=garder cle=halte_2_1
banc_bois 18781.1 5725.3 243.3 y=37.20 sol=garder cle=halte_2_2
tas_de_bois 18798.5 5708.3 243.3 y=37.41 sol=garder cle=halte_2_3
poteau_indicateur 18772.8 5751.7 255 y=35.74 sol=garder cle=panneau_3
abri_voyageur 19127.2 3724.1 249.2 y=104.64 sol=garder cle=halte_3_0
foyer_marmite 19118.7 3720.9 249.2 y=103.06 sol=garder cle=halte_3_1
banc_bois 19114.2 3729.9 249.2 y=102.98 sol=garder cle=halte_3_2
tas_de_bois 19129.9 3711.2 249.2 y=103.90 sol=garder cle=halte_3_3
poteau_indicateur 19091.4 3755.0 240.2 y=98.70 sol=garder cle=panneau_4
abri_voyageur 20461.9 2196.9 244.7 y=125.57 sol=garder cle=halte_4_0
foyer_marmite 20453.7 2193.0 244.7 y=124.16 sol=garder cle=halte_4_1
banc_bois 20448.6 2201.7 244.7 y=123.74 sol=garder cle=halte_4_2
tas_de_bois 20465.6 2184.3 244.7 y=124.95 sol=garder cle=halte_4_3
abreuvoir 20454.0 2206.5 244.7 y=124.43 sol=garder cle=halte_4_4
charrette 20456.6 2180.0 244.7 y=124.09 sol=garder cle=halte_4_5
tonneaux_caisses 20459.9 2210.4 244.7 y=124.63 sol=garder cle=halte_4_6
lanterne_bois 20455.3 2185.0 244.7 y=123.76 sol=garder cle=halte_4_7
poteau_indicateur 20425.0 2224.9 239.3 y=124.26 sol=garder cle=panneau_5
abri_voyageur 20361.3 198.3 246.8 y=45.77 sol=garder cle=halte_5_0
foyer_marmite 20353.0 194.7 246.8 y=45.32 sol=garder cle=halte_5_1
banc_bois 20348.1 203.5 246.8 y=44.99 sol=garder cle=halte_5_2
tas_de_bois 20364.6 185.5 246.8 y=44.34 sol=garder cle=halte_5_3
poteau_indicateur 20339.5 230.0 257.6 y=45.27 sol=garder cle=panneau_6
abri_voyageur 21053.8 -1641.1 186.2 y=46.88 sol=garder cle=halte_6_0
foyer_marmite 21052.8 -1650.0 186.2 y=44.05 sol=garder cle=halte_6_1
banc_bois 21042.8 -1649.9 186.2 y=44.21 sol=garder cle=halte_6_2
tas_de_bois 21066.5 -1644.5 186.2 y=44.57 sol=garder cle=halte_6_3
poteau_indicateur 21015.5 -1643.4 196.2 y=44.83 sol=garder cle=panneau_7
abri_voyageur 22431.2 -2957.7 276.2 y=41.83 sol=garder cle=halte_7_0
foyer_marmite 22422.2 -2956.7 276.2 y=40.68 sol=garder cle=halte_7_1
banc_bois 22422.3 -2946.6 276.2 y=40.87 sol=garder cle=halte_7_2
tas_de_bois 22427.8 -2970.4 276.2 y=41.28 sol=garder cle=halte_7_3
abreuvoir 22429.5 -2945.4 276.2 y=41.26 sol=garder cle=halte_7_4
charrette 22417.8 -2969.3 276.2 y=42.31 sol=garder cle=halte_7_5
tonneaux_caisses 22436.5 -2945.2 276.2 y=42.06 sol=garder cle=halte_7_6
lanterne_bois 22419.4 -2964.4 276.2 y=41.27 sol=garder cle=halte_7_7
poteau_indicateur 22411.6 -2913.2 263.6 y=40.57 sol=garder cle=panneau_8
abri_voyageur 20965.6 -4259.3 175.5 y=69.15 sol=garder cle=halte_8_0
foyer_marmite 20966.3 -4268.3 175.5 y=68.22 sol=garder cle=halte_8_1
banc_bois 20976.4 -4268.5 175.5 y=66.38 sol=garder cle=halte_8_2
tas_de_bois 20952.8 -4262.3 175.5 y=68.96 sol=garder cle=halte_8_3
poteau_indicateur 21010.3 -4282.1 338.4 y=66.45 sol=garder cle=panneau_9
abri_voyageur 18997.9 -4648.8 342.3 y=94.56 sol=garder cle=halte_9_0
foyer_marmite 18995.2 -4640.3 342.3 y=92.26 sol=garder cle=halte_9_1
banc_bois 19004.4 -4636.3 342.3 y=91.53 sol=garder cle=halte_9_2
tas_de_bois 18984.9 -4650.9 342.3 y=91.43 sol=garder cle=halte_9_3
poteau_indicateur 19033.2 -4630.0 345.3 y=93.12 sol=garder cle=panneau_10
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
panneau_0|Brasillon|23800
panneau_1|Cruxmont|21700
panneau_2|Cruxmont|19600
panneau_3|Cruxmont|17500
panneau_4|Cruxmont|15400
panneau_5|Cruxmont|13300
panneau_6|Cruxmont|11300
panneau_7|Cruxmont|9200
panneau_8|Cruxmont|7100
panneau_9|Cruxmont|5000
panneau_10|Cruxmont|2900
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
13713 8349 6
13741 8334 6
13770 8320 6
13797 8303 6
13821 8282 6
13844 8259 6
13868 8238 6
13895 8222 6
13927 8217 6
13958 8222 6
13989 8230 6
14018 8243 6
14046 8260 6
14072 8278 6
14099 8295 6
14126 8312 6
14154 8328 6
14182 8343 6
14211 8355 6
14241 8368 6
14268 8385 6
14294 8404 6
14319 8424 6
14346 8442 6
14372 8460 6
14397 8479 6
14422 8499 6
14447 8520 6
14471 8541 6
14493 8563 6
14516 8586 6
14541 8606 6
14568 8623 6
14595 8640 6
14618 8662 6
14637 8688 6
14660 8710 6
14687 8728 6
14714 8745 6
14741 8761 6
14770 8776 6
14798 8790 6
14824 8810 6
14845 8834 6
14869 8855 6
14894 8860 6
14922 8844 6
14946 8824 6
14956 8794 6
14983 8780 6
15011 8779 6
15037 8796 6
15067 8807 6
15097 8797 6
15126 8783 6
15155 8771 6
15186 8761 6
15217 8760 6
15249 8766 6
15280 8771 6
15312 8774 6
15344 8779 6
15373 8791 6
15399 8810 6
15426 8827 6
15454 8842 6
15482 8857 6
15511 8872 6
15541 8882 6
15572 8889 6
15603 8899 6
15629 8917 6
15651 8939 6
15675 8961 6
15702 8977 6
15731 8991 6
15761 9004 6
15792 9012 6
15824 9013 6
15855 9011 6
15887 9010 6
15918 9002 6
15947 8988 6
15976 8976 6
16008 8973 6
16040 8976 6
16072 8974 6
16103 8965 6
16132 8952 6
16159 8936 6
16184 8916 6
16208 8894 6
16234 8876 6
16263 8863 6
16292 8849 6
16317 8829 6
16339 8806 6
16364 8786 6
16391 8769 6
16415 8749 6
16436 8724 6
16456 8699 6
16475 8673 6
16493 8647 6
16518 8628 6
16550 8625 6
16582 8628 6
16613 8623 6
16640 8606 6
16663 8584 6
16685 8561 6
16710 8540 6
16738 8526 6
16767 8512 6
16792 8492 6
16812 8468 6
16836 8446 6
16863 8430 6
16891 8414 6
16916 8394 6
16940 8373 6
16965 8352 6
16988 8331 6
17009 8307 6
17031 8283 6
17057 8265 6
17085 8249 6
17108 8227 6
17124 8200 6
17140 8172 6
17157 8145 6
17171 8116 6
17179 8085 6
17186 8054 6
17193 8023 6
17198 7991 6
17200 7959 6
17204 7927 6
17216 7898 6
17236 7873 6
17255 7847 6
17271 7820 6
17287 7792 6
17303 7764 6
17319 7737 6
17332 7707 6
17346 7679 6
17366 7653 6
17387 7630 6
17406 7604 6
17423 7576 6
17442 7551 6
17467 7532 6
17495 7515 6
17521 7497 6
17545 7475 6
17568 7453 6
17590 7430 6
17608 7404 6
17623 7376 6
17642 7350 6
17667 7330 6
17693 7312 6
17716 7290 6
17736 7264 6
17755 7239 6
17778 7217 6
17801 7194 6
17822 7170 6
17844 7147 6
17868 7125 6
17889 7101 6
17905 7074 6
17919 7045 6
17938 7020 6
17964 7001 6
17991 6984 6
18016 6964 6
18040 6942 6
18063 6921 6
18085 6897 6
18103 6871 6
18121 6844 6
18144 6822 6
18169 6802 6
18191 6779 6
18210 6753 6
18229 6728 6
18253 6706 6
18278 6687 6
18301 6665 6
18322 6640 6
18342 6615 6
18359 6588 6
18371 6559 6
18380 6528 6
18391 6498 6
18410 6473 6
18432 6449 6
18449 6422 6
18463 6393 6
18479 6365 6
18497 6339 6
18514 6312 6
18529 6284 6
18544 6256 6
18560 6228 6
18572 6199 6
18579 6167 6
18584 6136 6
18596 6106 6
18616 6081 6
18636 6057 6
18654 6030 6
18668 6002 6
18682 5972 6
18692 5942 6
18698 5911 6
18704 5879 6
18716 5850 6
18733 5823 6
18748 5795 6
18758 5764 6
18766 5733 6
18780 5704 6
18796 5677 6
18810 5648 6
18821 5618 6
18830 5587 6
18836 5556 6
18835 5524 6
18827 5493 6
18821 5462 6
18823 5430 6
18831 5399 6
18836 5367 6
18835 5335 6
18835 5303 6
18837 5271 6
18839 5239 6
18837 5208 6
18836 5176 6
18838 5144 6
18839 5112 6
18833 5080 6
18825 5049 6
18820 5018 6
18825 4986 6
18834 4955 6
18839 4924 6
18841 4892 6
18843 4860 6
18844 4828 6
18841 4796 6
18838 4764 6
18843 4733 6
18857 4705 6
18874 4677 6
18886 4648 6
18896 4617 6
18909 4588 6
18925 4560 6
18937 4531 6
18944 4500 6
18949 4468 6
18951 4436 6
18948 4404 6
18939 4374 6
18930 4343 6
18929 4311 6
18936 4280 6
18944 4249 6
18947 4217 6
18950 4185 6
18958 4154 6
18967 4124 6
18974 4092 6
18980 4061 6
18987 4030 6
18993 3998 6
18992 3966 6
18987 3935 6
18989 3903 6
19001 3874 6
19020 3848 6
19038 3822 6
19055 3794 6
19071 3767 6
19087 3739 6
19100 3709 6
19111 3679 6
19127 3652 6
19149 3629 6
19172 3606 6
19190 3580 6
19206 3552 6
19226 3527 6
19249 3505 6
19272 3483 6
19293 3458 6
19313 3434 6
19333 3409 6
19350 3382 6
19362 3352 6
19376 3323 6
19397 3299 6
19423 3281 6
19449 3262 6
19472 3240 6
19494 3217 6
19517 3195 6
19540 3172 6
19560 3147 6
19580 3122 6
19602 3100 6
19626 3078 6
19645 3052 6
19660 3024 6
19678 2998 6
19703 2978 6
19731 2962 6
19758 2945 6
19781 2924 6
19803 2900 6
19821 2874 6
19833 2844 6
19846 2815 6
19867 2791 6
19895 2775 6
19922 2758 6
19948 2740 6
19976 2724 6
20005 2712 6
20034 2698 6
20061 2681 6
20088 2664 6
20114 2644 6
20134 2620 6
20149 2592 6
20167 2565 6
20191 2544 6
20218 2528 6
20244 2508 6
20266 2485 6
20287 2461 6
20307 2436 6
20324 2409 6
20340 2382 6
20361 2357 6
20379 2331 6
20384 2300 6
20389 2268 6
20403 2240 6
20419 2212 6
20434 2184 6
20448 2155 6
20462 2126 6
20473 2096 6
20478 2065 6
20479 2033 6
20485 2001 6
20497 1972 6
20506 1941 6
20512 1910 6
20517 1878 6
20526 1847 6
20535 1817 6
20540 1785 6
20541 1753 6
20544 1721 6
20546 1689 6
20541 1658 6
20532 1627 6
20526 1596 6
20530 1564 6
20540 1534 6
20548 1503 6
20553 1471 6
20556 1439 6
20557 1407 6
20554 1376 6
20545 1345 6
20538 1314 6
20536 1282 6
20534 1250 6
20527 1219 6
20517 1188 6
20512 1157 6
20515 1125 6
20519 1093 6
20521 1061 6
20523 1029 6
20525 997 6
20523 965 6
20514 934 6
20505 904 6
20500 872 6
20502 840 6
20501 809 6
20491 778 6
20476 750 6
20461 721 6
20445 694 6
20426 669 6
20405 644 6
20386 618 6
20369 592 6
20348 567 6
20327 543 6
20315 514 6
20314 482 6
20320 450 6
20325 419 6
20328 387 6
20330 355 6
20332 323 6
20330 291 6
20326 259 6
20328 228 6
20339 197 6
20351 168 6
20359 137 6
20367 106 6
20380 77 6
20399 51 6
20417 25 6
20434 -2 6
20451 -30 6
20467 -57 6
20479 -87 6
20485 -118 6
20491 -150 6
20503 -179 6
20522 -205 6
20541 -231 6
20556 -259 6
20568 -288 6
20581 -318 6
20595 -347 6
20605 -377 6
20615 -407 6
20628 -437 6
20639 -466 6
20642 -498 6
20638 -530 6
20635 -562 6
20641 -593 6
20654 -622 6
20667 -651 6
20679 -681 6
20689 -711 6
20696 -742 6
20696 -774 6
20691 -806 6
20687 -837 6
20691 -869 6
20696 -901 6
20696 -933 6
20695 -965 6
20699 -996 6
20709 -1027 6
20722 -1056 6
20733 -1086 6
20744 -1116 6
20756 -1146 6
20763 -1177 6
20763 -1209 6
20760 -1241 6
20762 -1272 6
20770 -1303 6
20778 -1335 6
20781 -1366 6
20785 -1398 6
20794 -1429 6
20809 -1457 6
20827 -1483 6
20850 -1506 6
20876 -1524 6
20900 -1545 6
20917 -1572 6
20931 -1601 6
20951 -1625 6
20979 -1642 6
21008 -1653 6
21040 -1661 6
21071 -1663 6
21103 -1666 6
21134 -1676 6
21161 -1692 6
21189 -1709 6
21218 -1721 6
21248 -1733 6
21276 -1747 6
21306 -1759 6
21337 -1764 6
21369 -1764 6
21401 -1764 6
21433 -1765 6
21465 -1766 6
21497 -1770 6
21526 -1783 6
21552 -1802 6
21577 -1821 6
21607 -1833 6
21638 -1841 6
21669 -1850 6
21698 -1863 6
21727 -1877 6
21755 -1891 6
21782 -1909 6
21806 -1929 6
21832 -1949 6
21859 -1966 6
21885 -1984 6
21907 -2007 6
21924 -2034 6
21945 -2058 6
21972 -2076 6
22000 -2090 6
22028 -2106 6
22055 -2124 6
22080 -2143 6
22103 -2166 6
22120 -2193 6
22136 -2220 6
22156 -2245 6
22181 -2265 6
22204 -2287 6
22221 -2314 6
22237 -2342 6
22256 -2368 6
22277 -2392 6
22296 -2418 6
22312 -2445 6
22328 -2473 6
22341 -2502 6
22345 -2533 6
22343 -2565 6
22342 -2597 6
22349 -2628 6
22363 -2657 6
22375 -2687 6
22385 -2717 6
22394 -2748 6
22401 -2779 6
22402 -2811 6
22398 -2843 6
22396 -2875 6
22399 -2907 6
22401 -2938 6
22398 -2970 6
22391 -3001 6
22389 -3033 6
22395 -3065 6
22403 -3096 6
22408 -3127 6
22408 -3159 6
22404 -3191 6
22390 -3220 6
22368 -3242 6
22342 -3261 6
22320 -3284 6
22302 -3311 6
22283 -3336 6
22258 -3357 6
22231 -3373 6
22204 -3390 6
22177 -3408 6
22150 -3425 6
22125 -3445 6
22104 -3469 6
22082 -3492 6
22056 -3510 6
22028 -3526 6
22003 -3546 6
21983 -3570 6
21963 -3596 6
21940 -3618 6
21917 -3640 6
21894 -3662 6
21869 -3683 6
21843 -3701 6
21818 -3720 6
21798 -3746 6
21781 -3773 6
21760 -3797 6
21734 -3816 6
21708 -3834 6
21686 -3857 6
21664 -3881 6
21641 -3903 6
21620 -3927 6
21599 -3951 6
21576 -3973 6
21548 -3989 6
21519 -4001 6
21492 -4018 6
21468 -4040 6
21444 -4060 6
21418 -4079 6
21392 -4098 6
21365 -4115 6
21336 -4127 6
21305 -4135 6
21274 -4146 6
21245 -4159 6
21215 -4169 6
21184 -4175 6
21153 -4183 6
21124 -4198 6
21099 -4218 6
21074 -4237 6
21046 -4253 6
21017 -4267 6
20987 -4277 6
20955 -4280 6
20923 -4277 6
20892 -4274 6
20860 -4276 6
20828 -4279 6
20796 -4278 6
20764 -4273 6
20733 -4270 6
20701 -4273 6
20669 -4277 6
20637 -4280 6
20605 -4282 6
20573 -4284 6
20541 -4283 6
20510 -4275 6
20480 -4265 6
20450 -4255 6
20418 -4251 6
20386 -4248 6
20355 -4240 6
20324 -4232 6
20293 -4227 6
20261 -4225 6
20229 -4223 6
20197 -4220 6
20165 -4222 6
20133 -4226 6
20101 -4224 6
20070 -4218 6
20038 -4214 6
20007 -4220 6
19978 -4234 6
19950 -4249 6
19920 -4260 6
19889 -4269 6
19858 -4276 6
19826 -4277 6
19794 -4273 6
19762 -4273 6
19731 -4281 6
19701 -4292 6
19670 -4300 6
19639 -4306 6
19608 -4315 6
19580 -4329 6
19551 -4344 6
19522 -4358 6
19493 -4371 6
19465 -4386 6
19436 -4398 6
19404 -4404 6
19372 -4409 6
19343 -4421 6
19317 -4440 6
19293 -4460 6
19266 -4478 6
19239 -4494 6
19212 -4513 6
19186 -4531 6
19158 -4546 6
19130 -4561 6
19103 -4579 6
19078 -4598 6
19049 -4613 6
19019 -4622 6
18988 -4630 6
18959 -4644 6
18931 -4659 6
18901 -4671 6
18870 -4678 6
18839 -4686 6
18808 -4692 6
18776 -4695 6
18744 -4700 6
18717 -4716 6
18698 -4741 6
18681 -4769 6
18662 -4794 6
18640 -4817 6
18618 -4841 6
18591 -4857 6
18559 -4858 6
18529 -4849 6
18502 -4832 6
18474 -4819 6
18447 -4834 6
18434 -4863 6
18423 -4893 6
18410 -4923 6
18398 -4952 6
18386 -4982 6
18372 -5011 6
18355 -5037 6
18338 -5065 6
18326 -5094 6
18312 -5123 6
18289 -5144 6
18263 -5163 6
18249 -5191 6
18229 -5215 6
18202 -5226 6
18176 -5241 6
18155 -5265 6
18128 -5282 6
18100 -5298 6
18070 -5306 6
18041 -5295 6
18021 -5270 6
18009 -5240 6
18002 -5209 6
17999 -5177 6
18003 -5145 6
18005 -5113 6
17996 -5083 6
17982 -5054 6
17960 -5032 6
17929 -5032 6
17897 -5034 6
17865 -5036 6
17833 -5032 6
17804 -5019 6
17777 -5003 6
17746 -4994 6
17714 -4994 6
17682 -4997 6
17650 -4996 6
17619 -4993 6
17587 -4992 6
17555 -4992 6
17523 -4987 6
17492 -4980 6
17460 -4977 6
17428 -4976 6
17397 -4970 6
17367 -4957 6
17339 -4943 6
17308 -4935 6
17276 -4932 6
17244 -4929 6
17212 -4925 6
17180 -4923 6
17148 -4924 6
17117 -4921 6
17085 -4914 6
17054 -4909 6
17022 -4909 6
16990 -4909 6
16959 -4901 6
16929 -4890 6
16898 -4883 6
16866 -4884 6
16834 -4888 6
16802 -4890 6
16770 -4891 6
16738 -4891 6
16706 -4893 6
16679 -4881 6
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
