-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_du_sel"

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
borne_pierre -15835.0 11270.1 346.8 y=31.44 sol=garder cle=borne_1
borne_pierre -16279.1 11046.0 141.9 y=39.22 sol=garder cle=borne_2
borne_pierre -16655.2 10728.8 309.5 y=48.86 sol=garder cle=borne_3
borne_pierre -16953.2 10332.0 340.4 y=47.38 sol=garder cle=borne_4
borne_pierre -17166.3 9975.9 275.4 y=62.93 sol=garder cle=borne_5
borne_pierre -17248.5 9488.2 104 y=57.04 sol=garder cle=borne_6
borne_pierre -17445.8 9033.8 320.5 y=54.26 sol=garder cle=borne_7
borne_pierre -17861.7 8772.1 144.8 y=71.88 sol=garder cle=borne_8
borne_pierre -18292.5 8527.8 343.5 y=76.61 sol=garder cle=borne_9
borne_pierre -18698.6 8254.5 104.2 y=79.03 sol=garder cle=borne_10
borne_pierre -18917.7 7818.9 295.3 y=72.89 sol=garder cle=borne_11
borne_pierre -19102.0 7366.0 125.2 y=81.81 sol=garder cle=borne_12
borne_pierre -19369.3 6956.1 300.6 y=84.73 sol=garder cle=borne_13
borne_pierre -19799.3 6902.7 200.9 y=81.70 sol=garder cle=borne_14
borne_pierre -20271.8 6942.7 28 y=101.40 sol=garder cle=borne_15
borne_pierre -20720.2 7121.3 204.8 y=109.18 sol=garder cle=borne_16
borne_pierre -21138.6 7379.5 44.9 y=78.74 sol=garder cle=borne_17
borne_pierre -21409.4 7785.6 249.5 y=83.81 sol=garder cle=borne_18
borne_pierre -21678.6 8180.3 12 y=135.92 sol=garder cle=borne_19
borne_pierre -22123.4 8407.2 201.6 y=122.57 sol=garder cle=borne_20
borne_pierre -22467.8 8745.8 63.8 y=64.77 sol=garder cle=borne_21
borne_pierre -22724.8 9168.9 227.3 y=29.43 sol=garder cle=borne_22
borne_pierre -22991.0 9582.6 59.7 y=20.08 sol=garder cle=borne_23
borne_pierre -23228.6 10017.5 218.2 y=17.19 sol=garder cle=borne_24
borne_pierre -23566.9 10373.7 44.4 y=18.57 sol=garder cle=borne_25
borne_pierre -23901.3 10741.3 226.4 y=16.89 sol=garder cle=borne_26
borne_pierre -24253.5 11093.6 66.2 y=12.29 sol=garder cle=borne_27
borne_pierre -24575.8 11464.0 226.2 y=8.59 sol=garder cle=borne_28
lanterne_bois -15691.4 11341.0 151.8 y=28.94 sol=garder cle=lampe_0
lanterne_bois -15738.4 11300.9 335.5 y=29.85 sol=garder cle=lampe_1
lanterne_bois -15800.1 11295.9 166 y=30.90 sol=garder cle=lampe_2
lanterne_bois -15853.4 11265.7 339.8 y=31.79 sol=garder cle=lampe_3
lanterne_bois -15911.7 11248.4 143.6 y=32.65 sol=garder cle=lampe_4
lanterne_bois -15956.1 11205.3 338.2 y=33.53 sol=garder cle=lampe_5
lanterne_bois -16017.6 11194.7 149.6 y=34.39 sol=garder cle=lampe_6
lanterne_bois -16060.3 11148.8 329.9 y=35.28 sol=garder cle=lampe_7
lanterne_bois -16120.9 11133.2 147.8 y=36.24 sol=garder cle=lampe_8
lanterne_bois -24566.7 11420.9 59.8 y=9.24 sol=garder cle=lampe_9
lanterne_bois -24592.6 11477.5 217 y=8.61 sol=garder cle=lampe_10
lanterne_bois -24652.5 11497.2 36.3 y=8.05 sol=garder cle=lampe_11
lanterne_bois -24689.7 11547.6 217.4 y=7.48 sol=garder cle=lampe_12
lanterne_bois -24746.5 11574.7 49.6 y=6.86 sol=garder cle=lampe_13
lanterne_bois -24767.1 11634.9 232.6 y=6.30 sol=garder cle=lampe_14
lanterne_bois -24823.7 11659.6 27.1 y=6.00 sol=garder cle=lampe_15
lanterne_bois -24866.6 11704.2 216.2 y=5.72 sol=garder cle=lampe_16
poteau_indicateur -15720.9 11330.6 156.5 y=29.36 sol=garder cle=panneau_0
poteau_indicateur -24891.3 11698.1 37.9 y=5.60 sol=garder cle=panneau_1
abri_voyageur -17185.1 10125.1 96.6 y=73.98 sol=garder cle=halte_0_0
foyer_marmite -17176.2 10124.0 96.6 y=72.05 sol=garder cle=halte_0_1
banc_bois -17174.0 10133.9 96.6 y=72.23 sol=garder cle=halte_0_2
tas_de_bois -17184.6 10111.9 96.6 y=72.04 sol=garder cle=halte_0_3
poteau_indicateur -17126.3 10159.3 272.7 y=61.92 sol=garder cle=panneau_2
abri_voyageur -18248.3 8603.4 148.7 y=86.44 sol=garder cle=halte_1_0
foyer_marmite -18243.6 8595.7 148.7 y=84.33 sol=garder cle=halte_1_1
banc_bois -18234.6 8600.0 148.7 y=83.45 sol=garder cle=halte_1_2
tas_de_bois -18258.4 8594.9 148.7 y=85.90 sol=garder cle=halte_1_3
abreuvoir -18236.5 8607.0 148.7 y=83.89 sol=garder cle=halte_1_4
charrette -18253.2 8586.4 148.7 y=84.99 sol=garder cle=halte_1_5
tonneaux_caisses -18239.3 8613.5 148.7 y=85.45 sol=garder cle=halte_1_6
lanterne_bois -18249.4 8589.8 148.7 y=83.68 sol=garder cle=halte_1_7
poteau_indicateur -18134.6 8611.8 319.9 y=74.54 sol=garder cle=panneau_3
abri_voyageur -19310.5 7067.5 132.8 y=87.49 sol=garder cle=halte_2_0
foyer_marmite -19303.9 7061.4 132.8 y=84.62 sol=garder cle=halte_2_1
banc_bois -19296.3 7068.0 132.8 y=84.06 sol=garder cle=halte_2_2
tas_de_bois -19317.8 7056.6 132.8 y=84.65 sol=garder cle=halte_2_3
poteau_indicateur -19258.0 7070.2 323.2 y=83.64 sol=garder cle=panneau_4
abri_voyageur -21061.3 7290.7 33.3 y=91.36 sol=garder cle=halte_3_0
foyer_marmite -21056.4 7298.2 33.3 y=89.67 sol=garder cle=halte_3_1
banc_bois -21047.4 7293.5 33.3 y=89.94 sol=garder cle=halte_3_2
tas_de_bois -21071.1 7299.5 33.3 y=89.64 sol=garder cle=halte_3_3
poteau_indicateur -21013.7 7287.2 23.6 y=85.46 sol=garder cle=panneau_5
abri_voyageur -22447.2 8639.4 53.8 y=71.92 sol=garder cle=halte_4_0
foyer_marmite -22439.9 8644.8 53.8 y=72.11 sol=garder cle=halte_4_1
banc_bois -22433.2 8637.3 53.8 y=72.44 sol=garder cle=halte_4_2
tas_de_bois -22453.3 8651.1 53.8 y=72.16 sol=garder cle=halte_4_3
abreuvoir -22437.7 8631.5 53.8 y=72.44 sol=garder cle=halte_4_4
charrette -22445.2 8657.0 53.8 y=73.04 sol=garder cle=halte_4_5
tonneaux_caisses -22442.7 8626.6 53.8 y=73.47 sol=garder cle=halte_4_6
lanterne_bois -22443.1 8652.4 53.8 y=71.68 sol=garder cle=halte_4_7
poteau_indicateur -22406.5 8619.6 53.1 y=77.03 sol=garder cle=panneau_6
abri_voyageur -23504.7 10310.1 39.9 y=20.09 sol=garder cle=halte_5_0
foyer_marmite -23498.9 10317.0 39.9 y=18.77 sol=garder cle=halte_5_1
banc_bois -23490.6 10311.3 39.9 y=18.13 sol=garder cle=halte_5_2
tas_de_bois -23513.4 10319.9 39.9 y=19.91 sol=garder cle=halte_5_3
poteau_indicateur -23476.8 10289.6 61.8 y=17.38 sol=garder cle=panneau_7
pont_couvert_culee -16958.1 10336.8 183.048 y=46.10 sol=garder cle=pont_0_0
pont_couvert_culee -17077.9 10343.2 3.04815 y=46.10 sol=garder cle=pont_0_1
pont_couvert_travee -16968.1 10337.3 183.048 y=46.10 sol=garder cle=pont_0_2
pont_couvert_travee -16988.0 10338.4 183.048 y=46.10 sol=garder cle=pont_0_3
pont_couvert_travee -17008.0 10339.5 183.048 y=46.10 sol=garder cle=pont_0_4
pont_couvert_travee -17028.0 10340.5 183.048 y=46.10 sol=garder cle=pont_0_5
pont_couvert_travee -17048.0 10341.6 183.048 y=46.10 sol=garder cle=pont_0_6
pont_couvert_travee -17067.9 10342.7 183.048 y=46.10 sol=garder cle=pont_0_7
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
panneau_0|Anse-aux-Mouettes|14600
panneau_1|Selvent|14900
panneau_2|Anse-aux-Mouettes|12600
panneau_3|Anse-aux-Mouettes|10600
panneau_4|Anse-aux-Mouettes|8500
panneau_5|Anse-aux-Mouettes|6500
panneau_6|Anse-aux-Mouettes|4500
panneau_7|Anse-aux-Mouettes|2500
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
-14998 11770 6
-15001 11738 6
-15025 11718 6
-15053 11703 6
-15078 11683 6
-15100 11660 6
-15123 11637 6
-15148 11617 6
-15177 11603 6
-15206 11592 6
-15234 11575 6
-15257 11554 6
-15281 11532 6
-15308 11516 6
-15337 11502 6
-15365 11487 6
-15393 11472 6
-15423 11459 6
-15453 11447 6
-15481 11433 6
-15509 11417 6
-15538 11404 6
-15569 11397 6
-15600 11389 6
-15629 11375 6
-15654 11356 6
-15680 11338 6
-15709 11323 6
-15738 11310 6
-15768 11297 6
-15798 11288 6
-15829 11281 6
-15860 11272 6
-15888 11256 6
-15913 11237 6
-15941 11221 6
-15970 11209 6
-15999 11195 6
-16027 11179 6
-16054 11162 6
-16082 11146 6
-16110 11130 6
-16137 11113 6
-16164 11096 6
-16192 11082 6
-16222 11069 6
-16250 11055 6
-16276 11036 6
-16301 11015 6
-16325 10995 6
-16350 10974 6
-16375 10954 6
-16401 10936 6
-16430 10923 6
-16460 10911 6
-16488 10895 6
-16514 10877 6
-16540 10858 6
-16566 10841 6
-16592 10822 6
-16614 10799 6
-16633 10773 6
-16652 10747 6
-16673 10722 6
-16693 10698 6
-16715 10675 6
-16740 10654 6
-16765 10635 6
-16787 10611 6
-16803 10584 6
-16820 10557 6
-16839 10531 6
-16857 10504 6
-16870 10475 6
-16881 10445 6
-16894 10416 6
-16910 10388 6
-16927 10361 6
-16953 10342 6
-16984 10338 6
-17016 10340 6
-17048 10340 6
-17078 10332 6
-17102 10310 6
-17114 10281 6
-17122 10250 6
-17130 10219 6
-17136 10188 6
-17138 10156 6
-17140 10124 6
-17146 10092 6
-17155 10062 6
-17166 10032 6
-17173 10001 6
-17176 9969 6
-17180 9937 6
-17184 9905 6
-17185 9873 6
-17189 9842 6
-17198 9811 6
-17205 9779 6
-17204 9748 6
-17199 9716 6
-17196 9684 6
-17198 9652 6
-17202 9621 6
-17208 9589 6
-17215 9558 6
-17225 9528 6
-17236 9497 6
-17243 9466 6
-17250 9435 6
-17263 9406 6
-17280 9379 6
-17295 9350 6
-17303 9320 6
-17310 9288 6
-17321 9258 6
-17333 9229 6
-17345 9199 6
-17357 9170 6
-17375 9143 6
-17394 9117 6
-17412 9090 6
-17430 9064 6
-17452 9041 6
-17479 9024 6
-17505 9006 6
-17528 8984 6
-17549 8959 6
-17571 8936 6
-17596 8916 6
-17621 8897 6
-17649 8882 6
-17680 8874 6
-17712 8869 6
-17741 8855 6
-17764 8834 6
-17786 8810 6
-17812 8791 6
-17839 8775 6
-17866 8757 6
-17892 8739 6
-17919 8722 6
-17948 8708 6
-17976 8693 6
-18005 8678 6
-18035 8668 6
-18066 8662 6
-18097 8653 6
-18124 8636 6
-18148 8615 6
-18174 8597 6
-18201 8580 6
-18228 8563 6
-18257 8549 6
-18287 8539 6
-18318 8529 6
-18345 8513 6
-18370 8493 6
-18396 8475 6
-18425 8460 6
-18453 8444 6
-18476 8422 6
-18498 8399 6
-18523 8379 6
-18551 8363 6
-18578 8347 6
-18607 8333 6
-18637 8322 6
-18664 8306 6
-18682 8279 6
-18690 8248 6
-18701 8218 6
-18717 8191 6
-18735 8164 6
-18752 8137 6
-18771 8111 6
-18792 8088 6
-18813 8063 6
-18831 8037 6
-18850 8011 6
-18871 7987 6
-18889 7961 6
-18899 7931 6
-18902 7899 6
-18908 7867 6
-18920 7837 6
-18933 7808 6
-18948 7780 6
-18966 7754 6
-18986 7729 6
-19002 7702 6
-19010 7670 6
-19013 7639 6
-19022 7608 6
-19036 7579 6
-19048 7550 6
-19055 7519 6
-19060 7487 6
-19066 7456 6
-19072 7424 6
-19079 7393 6
-19092 7364 6
-19112 7339 6
-19134 7316 6
-19151 7289 6
-19160 7258 6
-19168 7227 6
-19180 7198 6
-19195 7169 6
-19209 7140 6
-19226 7113 6
-19249 7091 6
-19274 7072 6
-19298 7050 6
-19318 7026 6
-19341 7003 6
-19363 6980 6
-19381 6954 6
-19394 6924 6
-19409 6896 6
-19431 6874 6
-19457 6855 6
-19486 6840 6
-19517 6832 6
-19548 6833 6
-19580 6837 6
-19612 6836 6
-19644 6833 6
-19676 6836 6
-19704 6850 6
-19732 6866 6
-19761 6879 6
-19792 6890 6
-19821 6901 6
-19852 6910 6
-19883 6918 6
-19913 6929 6
-19939 6948 6
-19964 6968 6
-19992 6982 6
-20024 6984 6
-20056 6980 6
-20087 6973 6
-20117 6961 6
-20145 6946 6
-20174 6934 6
-20206 6933 6
-20237 6940 6
-20267 6951 6
-20293 6970 6
-20314 6994 6
-20337 7016 6
-20366 7029 6
-20397 7035 6
-20428 7043 6
-20459 7054 6
-20490 7062 6
-20521 7069 6
-20551 7079 6
-20583 7085 6
-20615 7085 6
-20646 7083 6
-20678 7090 6
-20706 7104 6
-20735 7117 6
-20765 7128 6
-20796 7139 6
-20824 7153 6
-20852 7168 6
-20881 7183 6
-20906 7202 6
-20926 7227 6
-20944 7254 6
-20966 7276 6
-20994 7292 6
-21024 7305 6
-21051 7321 6
-21076 7341 6
-21102 7360 6
-21126 7381 6
-21148 7404 6
-21167 7429 6
-21190 7452 6
-21215 7472 6
-21235 7497 6
-21249 7525 6
-21263 7554 6
-21284 7579 6
-21308 7599 6
-21332 7621 6
-21354 7644 6
-21375 7668 6
-21393 7694 6
-21405 7724 6
-21411 7755 6
-21420 7786 6
-21436 7814 6
-21455 7839 6
-21469 7868 6
-21479 7898 6
-21488 7929 6
-21500 7958 6
-21513 7987 6
-21527 8017 6
-21544 8044 6
-21564 8068 6
-21583 8094 6
-21595 8124 6
-21609 8153 6
-21631 8175 6
-21661 8186 6
-21692 8193 6
-21723 8202 6
-21753 8212 6
-21783 8224 6
-21812 8238 6
-21838 8257 6
-21864 8275 6
-21894 8287 6
-21924 8295 6
-21954 8308 6
-21980 8326 6
-22008 8343 6
-22037 8354 6
-22067 8366 6
-22095 8382 6
-22123 8397 6
-22153 8408 6
-22179 8426 6
-22202 8449 6
-22228 8468 6
-22257 8481 6
-22283 8499 6
-22305 8522 6
-22329 8544 6
-22353 8565 6
-22373 8590 6
-22390 8617 6
-22410 8642 6
-22429 8668 6
-22442 8697 6
-22450 8728 6
-22463 8757 6
-22484 8781 6
-22507 8803 6
-22529 8827 6
-22549 8852 6
-22569 8877 6
-22587 8903 6
-22601 8932 6
-22612 8962 6
-22626 8990 6
-22645 9016 6
-22662 9043 6
-22675 9072 6
-22686 9102 6
-22702 9130 6
-22723 9154 6
-22745 9177 6
-22765 9203 6
-22785 9228 6
-22804 9253 6
-22817 9282 6
-22824 9313 6
-22830 9345 6
-22843 9374 6
-22863 9399 6
-22883 9423 6
-22901 9450 6
-22917 9478 6
-22935 9505 6
-22953 9531 6
-22968 9559 6
-22983 9587 6
-23001 9614 6
-23018 9640 6
-23031 9670 6
-23037 9701 6
-23045 9732 6
-23061 9760 6
-23082 9784 6
-23103 9808 6
-23121 9835 6
-23139 9861 6
-23156 9888 6
-23170 9917 6
-23181 9947 6
-23196 9975 6
-23219 9998 6
-23244 10018 6
-23266 10041 6
-23284 10067 6
-23303 10092 6
-23326 10115 6
-23350 10136 6
-23372 10159 6
-23394 10182 6
-23417 10205 6
-23438 10229 6
-23452 10258 6
-23463 10288 6
-23480 10315 6
-23504 10336 6
-23530 10354 6
-23555 10375 6
-23577 10397 6
-23601 10419 6
-23625 10440 6
-23647 10463 6
-23668 10488 6
-23690 10510 6
-23715 10531 6
-23738 10553 6
-23755 10580 6
-23771 10608 6
-23791 10632 6
-23817 10651 6
-23842 10670 6
-23866 10692 6
-23888 10715 6
-23911 10738 6
-23931 10763 6
-23947 10790 6
-23963 10818 6
-23985 10841 6
-24011 10860 6
-24035 10881 6
-24056 10905 6
-24076 10930 6
-24100 10951 6
-24125 10971 6
-24150 10991 6
-24173 11013 6
-24197 11034 6
-24220 11057 6
-24238 11083 6
-24251 11112 6
-24266 11140 6
-24288 11163 6
-24315 11181 6
-24341 11199 6
-24365 11220 6
-24389 11242 6
-24413 11263 6
-24436 11285 6
-24455 11310 6
-24476 11335 6
-24500 11356 6
-24525 11377 6
-24545 11401 6
-24561 11429 6
-24580 11455 6
-24604 11475 6
-24631 11493 6
-24657 11511 6
-24682 11531 6
-24708 11551 6
-24732 11571 6
-24752 11596 6
-24769 11623 6
-24790 11648 6
-24816 11665 6
-24845 11680 6
-24872 11697 6
-24897 11717 6
-24924 11734 6
-24953 11748 6
-24982 11762 6
-25010 11777 6
-25038 11791 6
-25067 11805 6
-25094 11822 6
-25116 11845 6
-25137 11870 6
-25162 11890 6
-25191 11902 6
-25221 11913 6
-25249 11928 6
-25278 11942 6
-25307 11955 6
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
