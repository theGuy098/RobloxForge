-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_montee_des_pelerins"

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
borne_pierre 6313.0 -21059.2 133.8 y=91.87 sol=garder cle=borne_1
borne_pierre 6668.4 -20715.5 326.5 y=118.82 sol=garder cle=borne_2
borne_pierre 7040.2 -20430.1 157.5 y=150.03 sol=garder cle=borne_3
borne_pierre 7363.9 -20350.6 69.3 y=176.97 sol=garder cle=borne_4
borne_pierre 7692.0 -20485.0 123.3 y=206.21 sol=garder cle=borne_5
borne_pierre 8054.8 -20477.7 36.9 y=216.31 sol=garder cle=borne_6
borne_pierre 8512.3 -20644.9 190 y=245.64 sol=garder cle=borne_7
borne_pierre 8991.0 -20743.5 358.4 y=251.14 sol=garder cle=borne_8
borne_pierre 9469.5 -20642.7 172.6 y=284.78 sol=garder cle=borne_9
borne_pierre 9942.7 -20529.6 352.6 y=329.13 sol=garder cle=borne_10
borne_pierre 10335.8 -20256.1 112.6 y=394.35 sol=garder cle=borne_11
borne_pierre 10553.3 -19811.2 290.5 y=450.87 sol=garder cle=borne_12
borne_pierre 10906.4 -19473.7 147.1 y=482.83 sol=garder cle=borne_13
borne_pierre 10630.8 -19265.8 194.3 y=581.51 sol=garder cle=borne_14
borne_pierre 10959.2 -19118.4 166.3 y=697.80 sol=garder cle=borne_15
borne_pierre 11443.9 -18999.5 341.7 y=818.23 sol=garder cle=borne_16
borne_pierre 10998.0 -18831.9 17.9 y=943.18 sol=garder cle=borne_17
borne_pierre 10622.7 -18661.2 340.1 y=1062.09 sol=garder cle=borne_18
borne_pierre 11098.7 -18515.0 163.3 y=1188.27 sol=garder cle=borne_19
borne_pierre 11370.0 -18362.2 203.6 y=1308.38 sol=garder cle=borne_20
borne_pierre 10890.3 -18221.1 20.9 y=1433.41 sol=garder cle=borne_21
borne_pierre 11238.4 -17909.5 159.5 y=1553.99 sol=garder cle=borne_23
borne_pierre 10777.7 -17606.3 24.1 y=1794.76 sol=garder cle=borne_25
borne_pierre 11378.4 -17302.7 158.7 y=1860.61 sol=garder cle=borne_27
borne_pierre 11156.9 -17136.5 204.5 y=1973.17 sol=garder cle=borne_28
borne_pierre 10720.7 -16969.7 57.9 y=2000.16 sol=garder cle=borne_29
borne_pierre 10372.5 -16617.0 205.4 y=2000.06 sol=garder cle=borne_30
lanterne_bois 6142.2 -21278.0 309.5 y=76.56 sol=garder cle=lampe_0
lanterne_bois 6166.6 -21220.6 129.5 y=79.43 sol=garder cle=lampe_1
lanterne_bois 6222.4 -21193.3 325.8 y=82.36 sol=garder cle=lampe_2
lanterne_bois 6254.9 -21142.0 122.2 y=85.72 sol=garder cle=lampe_3
lanterne_bois 6298.1 -21099.1 306.9 y=89.30 sol=garder cle=lampe_4
lanterne_bois 6327.7 -21045.5 134.4 y=92.99 sol=garder cle=lampe_5
lanterne_bois 6380.9 -21015.5 324.5 y=96.11 sol=garder cle=lampe_6
lanterne_bois 6422.9 -20971.7 142.6 y=98.88 sol=garder cle=lampe_7
lanterne_bois 6470.8 -20934.6 299.5 y=101.95 sol=garder cle=lampe_8
lanterne_bois 10462.0 -16727.3 39.8 y=2000.07 sol=garder cle=lampe_9
lanterne_bois 10433.8 -16672.3 235.7 y=2000.18 sol=garder cle=lampe_10
lanterne_bois 10383.3 -16639.5 29.8 y=2000.04 sol=garder cle=lampe_11
lanterne_bois 10335.7 -16601.6 206.2 y=2000.04 sol=garder cle=lampe_12
lanterne_bois 10277.7 -16582.0 34.3 y=2000.07 sol=garder cle=lampe_13
lanterne_bois 10237.8 -16535.8 221.9 y=2000.09 sol=garder cle=lampe_14
lanterne_bois 10185.8 -16504.7 38.1 y=2000.06 sol=garder cle=lampe_15
lanterne_bois 10134.4 -16474.2 180 y=2000.03 sol=garder cle=lampe_16
lanterne_bois 10074.0 -16490.1 3.9 y=2000.02 sol=garder cle=lampe_17
lanterne_bois 10014.5 -16471.5 178 y=2000.01 sol=garder cle=lampe_18
poteau_indicateur 6139.0 -21286.3 312.4 y=76.06 sol=garder cle=panneau_0
poteau_indicateur 10033.9 -16489.1 4.5 y=1999.83 sol=garder cle=panneau_1
abri_voyageur 7580.9 -20526.7 176.9 y=216.97 sol=garder cle=halte_0_0
foyer_marmite 7581.4 -20535.7 176.9 y=214.22 sol=garder cle=halte_0_1
banc_bois 7571.5 -20537.2 176.9 y=214.88 sol=garder cle=halte_0_2
tas_de_bois 7594.0 -20528.0 176.9 y=215.96 sol=garder cle=halte_0_3
poteau_indicateur 7547.8 -20552.5 200.1 y=207.98 sol=garder cle=panneau_2
abri_voyageur 9502.4 -20618.9 180 y=287.91 sol=garder cle=halte_1_0
foyer_marmite 9502.4 -20627.9 180 y=287.70 sol=garder cle=halte_1_1
banc_bois 9492.4 -20628.9 180 y=286.93 sol=garder cle=halte_1_2
tas_de_bois 9515.4 -20620.9 180 y=288.42 sol=garder cle=halte_1_3
abreuvoir 9490.4 -20621.9 180 y=287.03 sol=garder cle=halte_1_4
charrette 9515.4 -20630.9 180 y=288.39 sol=garder cle=halte_1_5
tonneaux_caisses 9489.4 -20614.9 180 y=287.04 sol=garder cle=halte_1_6
lanterne_bois 9510.4 -20629.9 180 y=288.26 sol=garder cle=halte_1_7
poteau_indicateur 9460.9 -20642.0 169.9 y=284.81 sol=garder cle=panneau_3
abri_voyageur 10942.4 -19387.3 135.9 y=502.52 sol=garder cle=halte_2_0
foyer_marmite 10948.6 -19393.7 135.9 y=501.71 sol=garder cle=halte_2_1
banc_bois 10942.1 -19401.4 135.9 y=500.26 sol=garder cle=halte_2_2
tas_de_bois 10953.1 -19379.7 135.9 y=502.26 sol=garder cle=halte_2_3
poteau_indicateur 10943.9 -19374.8 22.2 y=502.93 sol=garder cle=panneau_4
foyer_marmite 10637.5 -18703.0 16.4 y=1034.11 sol=garder cle=halte_3_0
banc_bois 10645.2 -18705.2 16.4 y=1032.04 sol=garder cle=halte_3_1
poteau_indicateur 10675.2 -18715.4 18.3 y=1022.58 sol=garder cle=panneau_5
foyer_marmite 10811.8 -18015.7 158.5 y=1522.97 sol=garder cle=halte_4_0
banc_bois 10804.4 -18018.6 158.5 y=1522.07 sol=garder cle=halte_4_1
poteau_indicateur 10774.5 -18030.5 157.6 y=1519.94 sol=garder cle=panneau_6
abri_voyageur 11189.0 -17382.7 347.8 y=1838.28 sol=garder cle=halte_5_0
foyer_marmite 11187.1 -17373.9 347.8 y=1839.71 sol=garder cle=halte_5_1
banc_bois 11177.2 -17375.0 347.8 y=1840.23 sol=garder cle=halte_5_2
tas_de_bois 11201.3 -17378.0 347.8 y=1838.00 sol=garder cle=halte_5_3
poteau_indicateur 11083.9 -17372.2 162.8 y=1848.14 sol=garder cle=panneau_7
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
panneau_0|La Cathédrale / The Cathedral|15700
panneau_1|Vigile-sur-Neige|15900
panneau_2|La Cathédrale / The Cathedral|13500
panneau_3|La Cathédrale / The Cathedral|11400
panneau_4|La Cathédrale / The Cathedral|9200
panneau_5|La Cathédrale / The Cathedral|7000
panneau_6|La Cathédrale / The Cathedral|4800
panneau_7|La Cathédrale / The Cathedral|2700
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
5840 -21896 4.5
5827 -21867 4.5
5830 -21837 4.5
5849 -21811 4.5
5868 -21785 4.5
5876 -21754 4.5
5880 -21722 4.5
5886 -21691 4.5
5896 -21661 4.5
5909 -21631 4.5
5922 -21602 4.5
5938 -21574 4.5
5959 -21550 4.5
5980 -21526 4.5
5996 -21499 4.5
6004 -21468 4.5
6011 -21437 4.5
6023 -21407 4.5
6041 -21381 4.5
6060 -21355 4.5
6080 -21330 4.5
6103 -21307 4.5
6126 -21285 4.5
6146 -21261 4.5
6165 -21234 4.5
6186 -21211 4.5
6212 -21192 4.5
6238 -21173 4.5
6259 -21149 4.5
6275 -21122 4.5
6293 -21095 4.5
6313 -21071 4.5
6336 -21048 4.5
6358 -21025 4.5
6383 -21005 4.5
6411 -20988 4.5
6436 -20970 4.5
6457 -20945 4.5
6473 -20917 4.5
6491 -20891 4.5
6515 -20869 4.5
6538 -20848 4.5
6559 -20824 4.5
6578 -20798 4.5
6599 -20774 4.5
6621 -20751 4.5
6643 -20727 4.5
6667 -20707 4.5
6697 -20695 4.5
6728 -20688 4.5
6756 -20672 4.5
6773 -20645 4.5
6783 -20615 4.5
6794 -20585 4.5
6808 -20556 4.5
6825 -20529 4.5
6849 -20508 4.5
6878 -20495 4.5
6908 -20485 4.5
6937 -20472 4.5
6966 -20458 4.5
6997 -20449 4.5
7028 -20443 4.5
7057 -20430 4.5
7080 -20408 4.5
7097 -20380 4.5
7111 -20352 4.5
7122 -20322 4.5
7131 -20291 4.5
7147 -20263 4.5
7170 -20241 4.5
7196 -20223 4.5
7225 -20226 4.5
7250 -20247 4.5
7277 -20262 4.5
7307 -20274 4.5
7334 -20292 4.5
7354 -20316 4.5
7370 -20344 4.5
7377 -20375 4.5
7374 -20407 4.5
7372 -20439 4.5
7381 -20469 4.5
7401 -20494 4.5
7427 -20513 4.5
7454 -20529 4.5
7484 -20541 4.5
7515 -20550 4.5
7544 -20562 4.5
7575 -20570 4.5
7606 -20565 4.5
7634 -20548 4.5
7659 -20528 4.5
7683 -20508 4.5
7703 -20483 4.5
7715 -20453 4.5
7725 -20423 4.5
7738 -20393 4.5
7756 -20367 4.5
7778 -20344 4.5
7806 -20330 4.5
7838 -20329 4.5
7868 -20340 4.5
7898 -20350 4.5
7928 -20362 4.5
7953 -20381 4.5
7975 -20405 4.5
7998 -20427 4.5
8024 -20446 4.5
8050 -20464 4.5
8076 -20483 4.5
8103 -20500 4.5
8131 -20515 4.5
8158 -20532 4.5
8182 -20554 4.5
8207 -20573 4.5
8237 -20583 4.5
8269 -20584 4.5
8301 -20582 4.5
8333 -20585 4.5
8364 -20592 4.5
8395 -20601 4.5
8424 -20614 4.5
8452 -20630 4.5
8480 -20645 4.5
8511 -20653 4.5
8543 -20657 4.5
8574 -20665 4.5
8604 -20676 4.5
8635 -20682 4.5
8667 -20681 4.5
8699 -20677 4.5
8731 -20675 4.5
8763 -20676 4.5
8794 -20680 4.5
8825 -20688 4.5
8853 -20704 4.5
8878 -20723 4.5
8907 -20736 4.5
8939 -20740 4.5
8971 -20737 4.5
9003 -20735 4.5
9035 -20737 4.5
9067 -20737 4.5
9099 -20735 4.5
9131 -20736 4.5
9163 -20738 4.5
9195 -20738 4.5
9226 -20733 4.5
9258 -20729 4.5
9290 -20727 4.5
9321 -20721 4.5
9349 -20706 4.5
9374 -20686 4.5
9401 -20669 4.5
9431 -20659 4.5
9463 -20652 4.5
9494 -20648 4.5
9526 -20650 4.5
9558 -20654 4.5
9590 -20653 4.5
9621 -20645 4.5
9651 -20635 4.5
9683 -20629 4.5
9714 -20626 4.5
9745 -20617 4.5
9773 -20601 4.5
9800 -20584 4.5
9828 -20569 4.5
9856 -20554 4.5
9885 -20539 4.5
9914 -20527 4.5
9946 -20521 4.5
9977 -20517 4.5
10008 -20507 4.5
10036 -20492 4.5
10065 -20478 4.5
10096 -20470 4.5
10127 -20463 4.5
10156 -20450 4.5
10184 -20435 4.5
10211 -20418 4.5
10235 -20397 4.5
10255 -20371 4.5
10273 -20345 4.5
10294 -20321 4.5
10317 -20299 4.5
10336 -20274 4.5
10348 -20244 4.5
10358 -20213 4.5
10369 -20184 4.5
10382 -20155 4.5
10396 -20126 4.5
10412 -20098 4.5
10432 -20073 4.5
10454 -20049 4.5
10471 -20022 4.5
10481 -19992 4.5
10491 -19962 4.5
10505 -19933 4.5
10520 -19905 4.5
10531 -19875 4.5
10537 -19843 4.5
10544 -19812 4.5
10557 -19783 4.5
10572 -19755 4.5
10592 -19730 4.5
10619 -19712 4.5
10647 -19698 4.5
10671 -19677 4.5
10692 -19653 4.5
10717 -19633 4.5
10744 -19615 4.5
10768 -19595 4.5
10795 -19576 4.5
10822 -19560 4.5
10846 -19539 4.5
10866 -19514 4.5
10890 -19493 4.5
10917 -19476 4.5
10940 -19454 4.5
10961 -19430 4.5
10983 -19406 4.5
10977 -19379 4.5
10948 -19366 4.5
10918 -19354 4.5
10887 -19345 4.5
10856 -19337 4.5
10825 -19330 4.5
10794 -19321 4.5
10764 -19311 4.5
10733 -19301 4.5
10703 -19292 4.5
10672 -19284 4.5
10641 -19276 4.5
10610 -19268 4.5
10579 -19258 4.5
10563 -19235 4.5
10588 -19216 4.5
10618 -19205 4.5
10649 -19196 4.5
10680 -19188 4.5
10711 -19182 4.5
10743 -19176 4.5
10774 -19168 4.5
10805 -19160 4.5
10836 -19152 4.5
10867 -19145 4.5
10898 -19138 4.5
10930 -19133 4.5
10961 -19126 4.5
10992 -19117 4.5
11022 -19107 4.5
11052 -19094 4.5
11081 -19082 4.5
11111 -19070 4.5
11141 -19061 4.5
11172 -19053 4.5
11204 -19046 4.5
11235 -19040 4.5
11266 -19032 4.5
11297 -19024 4.5
11328 -19016 4.5
11359 -19009 4.5
11391 -19003 4.5
11422 -18997 4.5
11450 -18985 4.5
11433 -18964 4.5
11405 -18950 4.5
11376 -18936 4.5
11346 -18923 4.5
11316 -18913 4.5
11285 -18904 4.5
11255 -18896 4.5
11224 -18887 4.5
11193 -18877 4.5
11163 -18867 4.5
11132 -18858 4.5
11101 -18849 4.5
11070 -18842 4.5
11039 -18835 4.5
11008 -18827 4.5
10978 -18816 4.5
10948 -18804 4.5
10920 -18790 4.5
10891 -18776 4.5
10862 -18763 4.5
10832 -18752 4.5
10801 -18743 4.5
10770 -18734 4.5
10739 -18726 4.5
10709 -18716 4.5
10678 -18706 4.5
10648 -18696 4.5
10617 -18687 4.5
10586 -18679 4.5
10593 -18663 4.5
10624 -18652 4.5
10653 -18641 4.5
10683 -18628 4.5
10713 -18616 4.5
10743 -18605 4.5
10774 -18597 4.5
10805 -18590 4.5
10836 -18583 4.5
10867 -18575 4.5
10898 -18567 4.5
10929 -18558 4.5
10960 -18550 4.5
10991 -18544 4.5
11023 -18539 4.5
11054 -18534 4.5
11086 -18527 4.5
11116 -18518 4.5
11146 -18506 4.5
11176 -18494 4.5
11205 -18482 4.5
11235 -18471 4.5
11266 -18462 4.5
11297 -18454 4.5
11328 -18447 4.5
11359 -18439 4.5
11390 -18431 4.5
11421 -18422 4.5
11452 -18414 4.5
11462 -18400 4.5
11431 -18392 4.5
11400 -18383 4.5
11370 -18371 4.5
11341 -18358 4.5
11313 -18344 4.5
11284 -18330 4.5
11254 -18318 4.5
11223 -18308 4.5
11193 -18299 4.5
11162 -18290 4.5
11132 -18281 4.5
11101 -18270 4.5
11071 -18260 4.5
11040 -18251 4.5
11009 -18243 4.5
10978 -18237 4.5
10947 -18230 4.5
10916 -18222 4.5
10886 -18211 4.5
10856 -18198 4.5
10828 -18184 4.5
10799 -18170 4.5
10769 -18158 4.5
10739 -18148 4.5
10708 -18138 4.5
10678 -18129 4.5
10647 -18119 4.5
10617 -18109 4.5
10595 -18092 4.5
10624 -18080 4.5
10656 -18076 4.5
10687 -18070 4.5
10718 -18062 4.5
10749 -18052 4.5
10778 -18040 4.5
10808 -18028 4.5
10838 -18016 4.5
10868 -18006 4.5
10899 -17998 4.5
10930 -17990 4.5
10961 -17982 4.5
10992 -17974 4.5
11023 -17965 4.5
11054 -17956 4.5
11085 -17949 4.5
11116 -17944 4.5
11148 -17940 4.5
11180 -17934 4.5
11211 -17927 4.5
11241 -17917 4.5
11271 -17905 4.5
11301 -17893 4.5
11330 -17882 4.5
11361 -17872 4.5
11392 -17863 4.5
11423 -17855 4.5
11454 -17847 4.5
11480 -17831 4.5
11458 -17813 4.5
11427 -17805 4.5
11395 -17799 4.5
11364 -17793 4.5
11333 -17785 4.5
11303 -17775 4.5
11273 -17763 4.5
11244 -17749 4.5
11215 -17736 4.5
11186 -17723 4.5
11155 -17712 4.5
11125 -17702 4.5
11094 -17693 4.5
11064 -17683 4.5
11034 -17672 4.5
11004 -17661 4.5
10973 -17651 4.5
10942 -17643 4.5
10911 -17637 4.5
10880 -17631 4.5
10848 -17624 4.5
10818 -17614 4.5
10788 -17602 4.5
10759 -17589 4.5
10730 -17575 4.5
10701 -17563 4.5
10671 -17552 4.5
10640 -17542 4.5
10612 -17529 4.5
10625 -17508 4.5
10656 -17498 4.5
10687 -17491 4.5
10718 -17485 4.5
10750 -17481 4.5
10782 -17476 4.5
10813 -17470 4.5
10844 -17461 4.5
10874 -17451 4.5
10904 -17439 4.5
10933 -17427 4.5
10964 -17417 4.5
10994 -17407 4.5
11025 -17399 4.5
11056 -17391 4.5
11087 -17382 4.5
11117 -17372 4.5
11148 -17363 4.5
11179 -17355 4.5
11210 -17349 4.5
11242 -17344 4.5
11274 -17340 4.5
11305 -17334 4.5
11336 -17326 4.5
11366 -17316 4.5
11396 -17304 4.5
11426 -17293 4.5
11456 -17282 4.5
11487 -17272 4.5
11491 -17252 4.5
11462 -17239 4.5
11432 -17228 4.5
11402 -17217 4.5
11371 -17208 4.5
11340 -17200 4.5
11309 -17195 4.5
11277 -17189 4.5
11246 -17181 4.5
11216 -17171 4.5
11186 -17159 4.5
11157 -17145 4.5
11128 -17132 4.5
11098 -17121 4.5
11068 -17111 4.5
11036 -17109 4.5
11004 -17110 4.5
10972 -17111 4.5
10940 -17108 4.5
10908 -17105 4.5
10876 -17105 4.5
10845 -17101 4.5
10816 -17086 4.5
10792 -17066 4.5
10770 -17042 4.5
10752 -17016 4.5
10739 -16987 4.5
10723 -16959 4.5
10700 -16937 4.5
10673 -16920 4.5
10645 -16904 4.5
10621 -16883 4.5
10598 -16860 4.5
10576 -16838 4.5
10553 -16815 4.5
10534 -16790 4.5
10514 -16765 4.5
10491 -16742 4.5
10467 -16722 4.5
10444 -16699 4.5
10426 -16673 4.5
10406 -16648 4.5
10380 -16629 4.5
10351 -16616 4.5
10322 -16602 4.5
10295 -16585 4.5
10268 -16567 4.5
10242 -16549 4.5
10219 -16527 4.5
10196 -16504 4.5
10170 -16487 4.5
10138 -16481 4.5
10106 -16483 4.5
10074 -16483 4.5
10043 -16480 4.5
10011 -16479 4.5
9979 -16482 4.5
9947 -16485 4.5
9915 -16485 4.5
9883 -16484 4.5
9851 -16486 4.5
9819 -16484 4.5
9788 -16477 4.5
9757 -16469 4.5
9726 -16466 4.5
9694 -16472 4.5
9664 -16481 4.5
9632 -16486 4.5
9600 -16484 4.5
9568 -16482 4.5
9536 -16481 4.5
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
