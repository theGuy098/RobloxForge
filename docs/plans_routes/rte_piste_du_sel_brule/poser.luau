-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_piste_du_sel_brule"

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
borne_pierre -14320.0 12493.0 147.2 y=33.05 sol=garder cle=borne_1
borne_pierre -13984.7 12853.8 302.5 y=35.14 sol=garder cle=borne_2
borne_pierre -13666.0 13229.7 139.7 y=33.00 sol=garder cle=borne_3
borne_pierre -13294.1 13554.0 321.4 y=33.79 sol=garder cle=borne_4
borne_pierre -12975.8 13931.7 116.2 y=54.06 sol=garder cle=borne_5
borne_pierre -12512.7 14089.3 336.6 y=68.53 sol=garder cle=borne_6
borne_pierre -12078.1 14327.1 156.8 y=75.55 sol=garder cle=borne_7
borne_pierre -11604.0 14476.2 334.5 y=58.33 sol=garder cle=borne_8
borne_pierre -11215.0 14785.2 138.4 y=47.04 sol=garder cle=borne_9
borne_pierre -10819.1 15076.7 332.1 y=45.44 sol=garder cle=borne_10
borne_pierre -10428.7 15377.9 130.6 y=39.09 sol=garder cle=borne_11
borne_pierre -10027.6 15672.1 332.3 y=38.48 sol=garder cle=borne_12
borne_pierre -9590.4 15908.1 155.6 y=44.58 sol=garder cle=borne_13
borne_pierre -9105.4 16004.5 357.9 y=57.37 sol=garder cle=borne_14
borne_pierre -8615.9 16048.2 172.6 y=78.59 sol=garder cle=borne_15
borne_pierre -8151.0 16174.8 331.7 y=100.84 sol=garder cle=borne_16
borne_pierre -7745.4 16447.2 119 y=69.57 sol=garder cle=borne_17
borne_pierre -7411.8 16814.5 302.8 y=55.64 sol=garder cle=borne_18
borne_pierre -7055.3 17159.6 151.8 y=49.96 sol=garder cle=borne_19
borne_pierre -6574.0 17273.5 5.5 y=54.21 sol=garder cle=borne_20
borne_pierre -6079.0 17288.2 177.3 y=61.86 sol=garder cle=borne_21
borne_pierre -5611.7 17442.9 340.4 y=59.48 sol=garder cle=borne_22
borne_pierre -5173.4 17664.2 143.3 y=53.60 sol=garder cle=borne_23
borne_pierre -4734.7 17893.9 321.1 y=44.08 sol=garder cle=borne_24
borne_pierre -4299.3 18122.6 151.1 y=43.73 sol=garder cle=borne_25
borne_pierre -3884.8 18384.9 315.9 y=49.54 sol=garder cle=borne_26
borne_pierre -2932.1 19826.6 338.3 y=40.09 sol=garder cle=borne_30
lanterne_bois -14428.3 12372.7 319 y=34.27 sol=garder cle=lampe_0
lanterne_bois -14392.4 12422.1 135.6 y=33.90 sol=garder cle=lampe_1
lanterne_bois -14341.2 12455.7 314.1 y=33.47 sol=garder cle=lampe_2
lanterne_bois -14302.5 12502.8 147.4 y=32.98 sol=garder cle=lampe_3
lanterne_bois -14249.8 12534.4 300.6 y=32.43 sol=garder cle=lampe_4
lanterne_bois -14232.6 12594.7 125.7 y=31.73 sol=garder cle=lampe_5
lanterne_bois -14180.6 12628.7 316.2 y=31.44 sol=garder cle=lampe_6
lanterne_bois -14147.2 12681.3 140 y=31.35 sol=garder cle=lampe_7
lanterne_bois -2815.9 19930.0 338.2 y=38.98 sol=garder cle=lampe_8
lanterne_bois -2765.0 19963.7 328.2 y=38.63 sol=garder cle=lampe_9
poteau_indicateur -14437.7 12360.0 315.9 y=34.43 sol=garder cle=panneau_0
abri_voyageur -12991.5 13924.3 111.8 y=53.26 sol=garder cle=halte_0_0
foyer_marmite -12983.1 13921.0 111.8 y=53.61 sol=garder cle=halte_0_1
banc_bois -12985.9 13911.3 111.8 y=53.21 sol=garder cle=halte_0_2
tas_de_bois -12984.8 13935.7 111.8 y=53.92 sol=garder cle=halte_0_3
poteau_indicateur -12998.1 13885.9 121.2 y=51.65 sol=garder cle=panneau_1
abri_voyageur -11077.9 14912.4 154.7 y=45.83 sol=garder cle=halte_1_0
foyer_marmite -11074.0 14904.2 154.7 y=45.31 sol=garder cle=halte_1_1
banc_bois -11082.6 14899.0 154.7 y=45.63 sol=garder cle=halte_1_2
tas_de_bois -11065.3 14916.1 154.7 y=46.14 sol=garder cle=halte_1_3
abreuvoir -11087.4 14904.5 154.7 y=45.88 sol=garder cle=halte_1_4
charrette -11061.0 14907.1 154.7 y=45.35 sol=garder cle=halte_1_5
tonneaux_caisses -11091.3 14910.4 154.7 y=45.84 sol=garder cle=halte_1_6
lanterne_bois -11065.9 14905.8 154.7 y=44.69 sol=garder cle=halte_1_7
poteau_indicateur -11106.1 14875.4 147.3 y=45.74 sol=garder cle=panneau_2
tente_toile_b -9232.1 16014.6 179.6 y=53.37 sol=garder cle=halte_2_0
foyer_marmite -9232.1 16005.6 179.6 y=53.38 sol=garder cle=halte_2_1
banc_bois -9242.1 16004.5 179.6 y=52.92 sol=garder cle=halte_2_2
tas_de_bois -9219.1 16012.7 179.6 y=52.70 sol=garder cle=halte_2_3
poteau_indicateur -9272.5 16005.0 177.2 y=51.41 sol=garder cle=panneau_3
tente_toile_b -7393.8 16878.2 134.5 y=53.58 sol=garder cle=halte_3_0
foyer_marmite -7387.4 16871.9 134.5 y=54.68 sol=garder cle=halte_3_1
banc_bois -7393.7 16864.0 134.5 y=54.41 sol=garder cle=halte_3_2
tas_de_bois -7383.3 16886.0 134.5 y=53.69 sol=garder cle=halte_3_3
poteau_indicateur -7415.0 16841.9 130.3 y=54.28 sol=garder cle=panneau_4
tente_toile_b -5398.6 17549.7 137 y=59.44 sol=garder cle=halte_4_0
foyer_marmite -5392.4 17543.1 137 y=58.75 sol=garder cle=halte_4_1
banc_bois -5399.1 17535.6 137 y=58.57 sol=garder cle=halte_4_2
tas_de_bois -5387.7 17557.1 137 y=57.54 sol=garder cle=halte_4_3
abreuvoir -5405.3 17539.3 137 y=59.40 sol=garder cle=halte_4_4
charrette -5380.9 17549.8 137 y=57.44 sol=garder cle=halte_4_5
tonneaux_caisses -5410.8 17543.8 137 y=59.50 sol=garder cle=halte_4_6
lanterne_bois -5385.2 17547.1 137 y=57.85 sol=garder cle=halte_4_7
poteau_indicateur -5414.8 17513.8 154.5 y=56.67 sol=garder cle=panneau_5
pont_couvert_culee -3771.9 18487.8 357.696 y=44.00 sol=garder cle=pont_0_0
pont_couvert_culee -3612.1 18494.2 177.696 y=44.00 sol=garder cle=pont_0_1
pont_couvert_travee -3761.9 18488.2 357.696 y=44.00 sol=garder cle=pont_0_2
pont_couvert_travee -3742.0 18489.0 357.696 y=44.00 sol=garder cle=pont_0_3
pont_couvert_travee -3722.0 18489.8 357.696 y=44.00 sol=garder cle=pont_0_4
pont_couvert_travee -3702.0 18490.6 357.696 y=44.00 sol=garder cle=pont_0_5
pont_couvert_travee -3682.0 18491.4 357.696 y=44.00 sol=garder cle=pont_0_6
pont_couvert_travee -3662.0 18492.2 357.696 y=44.00 sol=garder cle=pont_0_7
pont_couvert_travee -3642.0 18493.0 357.696 y=44.00 sol=garder cle=pont_0_8
pont_couvert_travee -3622.1 18493.8 357.696 y=44.00 sol=garder cle=pont_0_9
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
panneau_0|Cantelame|16300
panneau_1|Cantelame|14100
panneau_2|Cantelame|11900
panneau_3|Cantelame|9700
panneau_4|Cantelame|7500
panneau_5|Cantelame|5300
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
-14998 11770 5
-14977 11794 5
-14956 11819 5
-14934 11841 5
-14908 11860 5
-14882 11879 5
-14861 11903 5
-14845 11931 5
-14828 11957 5
-14806 11980 5
-14783 12003 5
-14764 12029 5
-14749 12057 5
-14730 12083 5
-14709 12106 5
-14686 12129 5
-14662 12150 5
-14636 12169 5
-14608 12185 5
-14582 12203 5
-14563 12228 5
-14548 12257 5
-14530 12283 5
-14508 12306 5
-14484 12328 5
-14462 12350 5
-14439 12373 5
-14415 12394 5
-14390 12414 5
-14368 12437 5
-14347 12461 5
-14322 12481 5
-14295 12499 5
-14271 12519 5
-14252 12545 5
-14237 12573 5
-14219 12600 5
-14197 12623 5
-14174 12645 5
-14151 12668 5
-14127 12688 5
-14101 12707 5
-14078 12729 5
-14062 12757 5
-14048 12786 5
-14030 12812 5
-14009 12836 5
-13990 12862 5
-13975 12890 5
-13959 12918 5
-13938 12942 5
-13917 12966 5
-13895 12989 5
-13871 13010 5
-13843 13027 5
-13816 13043 5
-13793 13066 5
-13777 13093 5
-13762 13121 5
-13742 13146 5
-13718 13168 5
-13695 13190 5
-13672 13213 5
-13648 13233 5
-13623 13253 5
-13599 13275 5
-13579 13299 5
-13556 13322 5
-13531 13341 5
-13505 13359 5
-13483 13383 5
-13467 13411 5
-13450 13438 5
-13429 13462 5
-13406 13484 5
-13383 13506 5
-13357 13525 5
-13330 13541 5
-13302 13558 5
-13280 13580 5
-13261 13606 5
-13239 13630 5
-13214 13649 5
-13188 13668 5
-13165 13690 5
-13145 13715 5
-13124 13739 5
-13102 13762 5
-13081 13787 5
-13061 13811 5
-13037 13833 5
-13012 13853 5
-12991 13877 5
-12977 13906 5
-12965 13935 5
-12946 13961 5
-12920 13980 5
-12892 13996 5
-12863 14007 5
-12831 14011 5
-12799 14012 5
-12767 14015 5
-12737 14024 5
-12706 14033 5
-12674 14036 5
-12642 14038 5
-12612 14047 5
-12584 14062 5
-12556 14079 5
-12527 14092 5
-12498 14105 5
-12468 14118 5
-12438 14128 5
-12407 14134 5
-12376 14142 5
-12348 14158 5
-12323 14178 5
-12295 14194 5
-12265 14204 5
-12235 14214 5
-12207 14230 5
-12181 14249 5
-12155 14268 5
-12129 14286 5
-12103 14304 5
-12075 14319 5
-12044 14328 5
-12012 14334 5
-11983 14345 5
-11956 14363 5
-11930 14381 5
-11901 14394 5
-11871 14406 5
-11842 14420 5
-11812 14432 5
-11781 14439 5
-11750 14443 5
-11719 14451 5
-11689 14462 5
-11658 14470 5
-11626 14477 5
-11597 14490 5
-11572 14510 5
-11550 14532 5
-11525 14552 5
-11498 14570 5
-11471 14588 5
-11445 14605 5
-11416 14619 5
-11387 14632 5
-11360 14650 5
-11339 14674 5
-11318 14699 5
-11293 14718 5
-11265 14734 5
-11239 14752 5
-11215 14773 5
-11191 14794 5
-11166 14814 5
-11141 14834 5
-11116 14855 5
-11090 14873 5
-11061 14887 5
-11034 14903 5
-11011 14925 5
-10994 14952 5
-10976 14979 5
-10954 15002 5
-10930 15023 5
-10905 15042 5
-10878 15060 5
-10849 15073 5
-10820 15086 5
-10794 15105 5
-10771 15128 5
-10746 15148 5
-10718 15164 5
-10692 15181 5
-10669 15204 5
-10648 15228 5
-10625 15250 5
-10599 15268 5
-10572 15286 5
-10545 15303 5
-10515 15315 5
-10485 15325 5
-10456 15339 5
-10433 15360 5
-10412 15384 5
-10388 15406 5
-10362 15425 5
-10337 15445 5
-10313 15466 5
-10289 15486 5
-10262 15505 5
-10237 15524 5
-10213 15545 5
-10189 15566 5
-10161 15581 5
-10132 15595 5
-10106 15614 5
-10084 15638 5
-10062 15660 5
-10035 15678 5
-10007 15692 5
-9978 15706 5
-9948 15718 5
-9917 15726 5
-9886 15734 5
-9858 15748 5
-9832 15767 5
-9805 15784 5
-9775 15796 5
-9745 15808 5
-9718 15824 5
-9692 15843 5
-9665 15861 5
-9637 15875 5
-9608 15890 5
-9580 15904 5
-9549 15913 5
-9517 15917 5
-9486 15923 5
-9457 15937 5
-9430 15953 5
-9401 15967 5
-9370 15975 5
-9339 15982 5
-9308 15990 5
-9276 15994 5
-9244 15995 5
-9212 15996 5
-9181 16002 5
-9150 16009 5
-9118 16013 5
-9086 16014 5
-9055 16021 5
-9025 16034 5
-8995 16045 5
-8964 16050 5
-8932 16051 5
-8900 16051 5
-8868 16048 5
-8837 16040 5
-8806 16033 5
-8774 16033 5
-8742 16038 5
-8711 16043 5
-8679 16041 5
-8647 16038 5
-8615 16040 5
-8583 16045 5
-8551 16048 5
-8519 16049 5
-8487 16050 5
-8456 16052 5
-8424 16052 5
-8392 16049 5
-8360 16052 5
-8331 16064 5
-8305 16083 5
-8279 16102 5
-8251 16118 5
-8224 16135 5
-8199 16154 5
-8172 16172 5
-8144 16188 5
-8117 16204 5
-8091 16222 5
-8063 16239 5
-8033 16249 5
-8002 16255 5
-7972 16266 5
-7946 16285 5
-7922 16306 5
-7898 16327 5
-7872 16345 5
-7846 16364 5
-7819 16381 5
-7790 16396 5
-7763 16412 5
-7742 16436 5
-7728 16465 5
-7713 16493 5
-7692 16517 5
-7669 16540 5
-7648 16564 5
-7629 16590 5
-7608 16614 5
-7586 16637 5
-7565 16661 5
-7544 16685 5
-7519 16705 5
-7492 16722 5
-7466 16740 5
-7447 16766 5
-7433 16795 5
-7417 16822 5
-7396 16847 5
-7374 16870 5
-7351 16892 5
-7327 16913 5
-7301 16932 5
-7277 16953 5
-7256 16977 5
-7236 17002 5
-7212 17023 5
-7185 17040 5
-7160 17060 5
-7139 17084 5
-7118 17108 5
-7093 17128 5
-7065 17144 5
-7037 17159 5
-7008 17172 5
-6977 17179 5
-6945 17184 5
-6915 17194 5
-6887 17209 5
-6858 17223 5
-6827 17230 5
-6795 17233 5
-6763 17239 5
-6733 17249 5
-6702 17258 5
-6671 17265 5
-6640 17273 5
-6609 17281 5
-6577 17282 5
-6546 17278 5
-6514 17274 5
-6482 17279 5
-6452 17288 5
-6420 17295 5
-6389 17297 5
-6357 17297 5
-6325 17297 5
-6293 17294 5
-6262 17287 5
-6230 17281 5
-6198 17282 5
-6166 17285 5
-6134 17284 5
-6103 17280 5
-6071 17280 5
-6040 17288 5
-6009 17297 5
-5978 17306 5
-5947 17315 5
-5918 17326 5
-5887 17336 5
-5855 17341 5
-5824 17346 5
-5795 17358 5
-5769 17378 5
-5743 17397 5
-5714 17410 5
-5684 17420 5
-5655 17433 5
-5626 17447 5
-5596 17457 5
-5565 17466 5
-5534 17476 5
-5504 17486 5
-5472 17491 5
-5441 17495 5
-5410 17504 5
-5384 17522 5
-5360 17544 5
-5335 17564 5
-5308 17581 5
-5281 17598 5
-5254 17615 5
-5226 17629 5
-5196 17641 5
-5168 17657 5
-5144 17678 5
-5119 17698 5
-5091 17713 5
-5061 17725 5
-5034 17741 5
-5009 17762 5
-4984 17782 5
-4957 17799 5
-4930 17815 5
-4902 17831 5
-4872 17842 5
-4841 17848 5
-4809 17854 5
-4780 17868 5
-4755 17888 5
-4730 17908 5
-4703 17924 5
-4674 17938 5
-4646 17953 5
-4618 17969 5
-4589 17982 5
-4559 17993 5
-4530 18007 5
-4502 18022 5
-4471 18031 5
-4439 18035 5
-4408 18041 5
-4379 18055 5
-4355 18075 5
-4329 18095 5
-4302 18111 5
-4274 18127 5
-4246 18141 5
-4216 18152 5
-4184 18160 5
-4154 18169 5
-4127 18185 5
-4102 18206 5
-4076 18224 5
-4047 18239 5
-4019 18255 5
-3995 18276 5
-3974 18299 5
-3951 18322 5
-3929 18345 5
-3909 18370 5
-3888 18394 5
-3862 18413 5
-3835 18429 5
-3813 18452 5
-3790 18475 5
-3760 18486 5
-3729 18490 5
-3697 18491 5
-3665 18492 5
-3633 18489 5
-3601 18487 5
-3575 18503 5
-3557 18530 5
-3544 18559 5
-3536 18590 5
-3534 18622 5
-3540 18653 5
-3549 18684 5
-3551 18715 5
-3548 18747 5
-3542 18779 5
-3537 18810 5
-3530 18842 5
-3518 18871 5
-3502 18898 5
-3487 18927 5
-3479 18958 5
-3474 18989 5
-3472 19021 5
-3475 19053 5
-3484 19084 5
-3489 19115 5
-3487 19147 5
-3479 19178 5
-3472 19209 5
-3469 19241 5
-3467 19273 5
-3461 19304 5
-3439 19327 5
-3414 19347 5
-3403 19376 5
-3405 19408 5
-3402 19440 5
-3387 19467 5
-3363 19488 5
-3339 19509 5
-3319 19535 5
-3296 19556 5
-3266 19567 5
-3237 19581 5
-3213 19602 5
-3184 19615 5
-3152 19615 5
-3122 19621 5
-3096 19640 5
-3078 19666 5
-3070 19697 5
-3064 19728 5
-3046 19755 5
-3024 19778 5
-3002 19801 5
-2977 19821 5
-2947 19831 5
-2918 19844 5
-2899 19870 5
-2882 19897 5
-2857 19916 5
-2830 19932 5
-2801 19946 5
-2775 19965 5
-2747 19980 5
-2716 19987 5
-2686 19999 5
-2658 20013 5
-2629 20027 5
-2600 20042 5
-2573 20058 5
-2543 20070 5
-2513 20079 5
-2481 20081 5
-2449 20084 5
-2418 20091 5
-2386 20095 5
-2354 20091 5
-2323 20083 5
-2292 20078 5
-2260 20076 5
-2228 20076 5
-2196 20077 5
-2164 20083 5
-2134 20092 5
-2102 20097 5
-2070 20093 5
-2039 20086 5
-2007 20083 5
-1976 20084 5
-1944 20083 5
-1912 20078 5
-1880 20073 5
-1849 20068 5
-1817 20067 5
-1786 20074 5
-1758 20090 5
-1735 20112 5
-1715 20137 5
-1695 20162 5
-1674 20186 5
-1648 20205 5
-1621 20221 5
-1594 20239 5
-1568 20257 5
-1542 20275 5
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
