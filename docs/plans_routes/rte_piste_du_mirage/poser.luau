-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_piste_du_mirage"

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
borne_pierre -794.8 19622.2 218.6 y=38.15 sol=garder cle=borne_1
borne_pierre -368.1 19374.1 15 y=37.55 sol=garder cle=borne_2
borne_pierre 110.1 19287.6 189.5 y=38.30 sol=garder cle=borne_3
borne_pierre 606.9 19263.1 2.9 y=38.25 sol=garder cle=borne_4
borne_pierre 1101.4 19205.9 198.9 y=40.70 sol=garder cle=borne_5
borne_pierre 1523.3 18943.8 37.6 y=45.39 sol=garder cle=borne_6
borne_pierre 1946.0 18697.6 202.7 y=47.24 sol=garder cle=borne_7
borne_pierre 2419.5 18577.0 13.2 y=51.52 sol=garder cle=borne_8
borne_pierre 2856.5 18356.4 212.9 y=58.12 sol=garder cle=borne_9
borne_pierre 3321.7 18209.5 11.5 y=47.76 sol=garder cle=borne_10
borne_pierre 3820.3 18218.2 186.2 y=36.28 sol=garder cle=borne_11
borne_pierre 4314.8 18193.0 351.6 y=34.49 sol=garder cle=borne_12
borne_pierre 4806.0 18219.7 174 y=35.49 sol=garder cle=borne_13
borne_pierre 5301.1 18191.8 2.5 y=37.01 sol=garder cle=borne_14
borne_pierre 5792.8 18193.1 165.6 y=51.59 sol=garder cle=borne_15
borne_pierre 6288.5 18185.6 7.9 y=54.06 sol=garder cle=borne_16
borne_pierre 6786.3 18186.7 189.9 y=50.54 sol=garder cle=borne_17
borne_pierre 7275.5 18105.9 6.6 y=51.27 sol=garder cle=borne_18
borne_pierre 7766.6 18140.6 157.1 y=64.42 sol=garder cle=borne_19
borne_pierre 9589.8 18775.4 184.3 y=46.01 sol=garder cle=borne_23
borne_pierre 10084.9 18772.8 2.9 y=34.85 sol=garder cle=borne_24
borne_pierre 10575.8 18836.8 159.1 y=33.94 sol=garder cle=borne_25
borne_pierre 11071.3 18851.2 5.1 y=38.14 sol=garder cle=borne_26
borne_pierre 11551.6 18940.7 154.7 y=36.80 sol=garder cle=borne_27
borne_pierre 12014.2 19105.9 341.2 y=32.47 sol=garder cle=borne_28
borne_pierre 12476.7 19284.0 166.4 y=26.84 sol=garder cle=borne_29
borne_pierre 12953.0 19418.1 348.1 y=26.63 sol=garder cle=borne_30
borne_pierre 13416.6 19586.3 143.5 y=26.61 sol=garder cle=borne_31
borne_pierre 13901.9 19659.8 358 y=28.35 sol=garder cle=borne_32
borne_pierre 14396.0 19695.4 174.2 y=30.21 sol=garder cle=borne_33
borne_pierre 14889.1 19712.3 345.8 y=30.19 sol=garder cle=borne_34
borne_pierre 15353.6 19877.3 170.5 y=39.69 sol=garder cle=borne_35
borne_pierre 15814.3 20040.5 345.4 y=68.39 sol=garder cle=borne_36
borne_pierre 16199.7 20351.9 138.9 y=64.18 sol=garder cle=borne_37
borne_pierre 16570.7 20672.9 302.8 y=52.83 sol=garder cle=borne_38
borne_pierre 17047.9 20714.2 200.5 y=40.52 sol=garder cle=borne_39
borne_pierre 17358.7 20364.7 66 y=24.74 sol=garder cle=borne_40
borne_pierre 17426.3 19882.9 277.1 y=23.82 sol=garder cle=borne_41
borne_pierre 17409.2 19389.9 93.7 y=30.94 sol=garder cle=borne_42
borne_pierre 17366.8 18900.1 277.7 y=32.50 sol=garder cle=borne_43
borne_pierre 17435.8 18412.6 78.7 y=29.49 sol=garder cle=borne_44
borne_pierre 17433.1 17920.8 275.8 y=18.64 sol=garder cle=borne_45
lanterne_bois -834.9 19637.0 43.6 y=38.28 sol=garder cle=lampe_0
lanterne_bois -779.8 19609.8 214.7 y=38.23 sol=garder cle=lampe_1
lanterne_bois -738.3 19564.9 36.9 y=38.25 sol=garder cle=lampe_2
lanterne_bois -682.5 19540.8 210.4 y=38.18 sol=garder cle=lampe_3
lanterne_bois -631.3 19508.1 12.4 y=37.78 sol=garder cle=lampe_4
lanterne_bois -571.0 19497.0 217.1 y=37.31 sol=garder cle=lampe_5
lanterne_bois -533.5 19446.9 35.1 y=37.57 sol=garder cle=lampe_6
lanterne_bois -474.3 19427.9 211 y=37.54 sol=garder cle=lampe_7
lanterne_bois 17418.5 17941.7 91.3 y=19.09 sol=garder cle=lampe_8
lanterne_bois 17427.4 17881.1 276.2 y=17.95 sol=garder cle=lampe_9
lanterne_bois 17404.9 17823.8 100.7 y=16.85 sol=garder cle=lampe_10
lanterne_bois 17410.0 17763.3 270.1 y=16.02 sol=garder cle=lampe_11
lanterne_bois 17408.4 17702.8 72.1 y=15.67 sol=garder cle=lampe_12
lanterne_bois 17431.3 17645.6 274.5 y=15.54 sol=garder cle=lampe_13
lanterne_bois 17410.7 17586.6 91.2 y=15.84 sol=garder cle=lampe_14
lanterne_bois 17427.0 17526.2 272.1 y=16.47 sol=garder cle=lampe_15
poteau_indicateur -842.7 19640.3 43.2 y=38.47 sol=garder cle=panneau_0
poteau_indicateur 17429.6 17518.0 272.9 y=16.60 sol=garder cle=panneau_1
tente_toile_b 1078.8 19226.1 199.1 y=41.21 sol=garder cle=halte_0_0
foyer_marmite 1075.8 19217.6 199.1 y=40.78 sol=garder cle=halte_0_1
banc_bois 1066.1 19219.9 199.1 y=39.94 sol=garder cle=halte_0_2
tas_de_bois 1090.4 19219.9 199.1 y=41.66 sol=garder cle=halte_0_3
poteau_indicateur 1036.9 19229.3 195.7 y=38.99 sol=garder cle=panneau_2
tente_toile_b 2846.4 18316.1 37.8 y=55.02 sol=garder cle=halte_1_0
foyer_marmite 2851.9 18323.3 37.8 y=55.16 sol=garder cle=halte_1_1
banc_bois 2844.6 18330.2 37.8 y=56.30 sol=garder cle=halte_1_2
tas_de_bois 2857.9 18309.8 37.8 y=54.77 sol=garder cle=halte_1_3
abreuvoir 2838.8 18325.9 37.8 y=55.56 sol=garder cle=halte_1_4
charrette 2864.0 18317.7 37.8 y=56.55 sol=garder cle=halte_1_5
tonneaux_caisses 2833.7 18320.9 37.8 y=54.74 sol=garder cle=halte_1_6
lanterne_bois 2859.5 18319.9 37.8 y=55.10 sol=garder cle=halte_1_7
poteau_indicateur 2834.4 18369.8 202.1 y=58.73 sol=garder cle=panneau_3
tente_toile_b 4873.6 18227.6 188.6 y=38.98 sol=garder cle=halte_2_0
foyer_marmite 4872.3 18218.7 188.6 y=37.80 sol=garder cle=halte_2_1
banc_bois 4862.2 18219.2 188.6 y=36.86 sol=garder cle=halte_2_2
tas_de_bois 4886.2 18223.7 188.6 y=38.66 sol=garder cle=halte_2_3
poteau_indicateur 4831.2 18222.6 181.6 y=36.14 sol=garder cle=panneau_4
tente_toile_b 6894.7 18179.1 179.2 y=51.66 sol=garder cle=halte_3_0
foyer_marmite 6894.8 18170.1 179.2 y=50.70 sol=garder cle=halte_3_1
banc_bois 6884.8 18169.0 179.2 y=50.24 sol=garder cle=halte_3_2
tas_de_bois 6907.7 18177.3 179.2 y=51.79 sol=garder cle=halte_3_3
poteau_indicateur 6857.7 18173.9 192.9 y=50.23 sol=garder cle=panneau_5
abri_voyageur 10781.5 18861.7 182.3 y=33.58 sol=garder cle=halte_4_0
foyer_marmite 10781.2 18852.7 182.3 y=33.28 sol=garder cle=halte_4_1
banc_bois 10771.1 18852.1 182.3 y=33.61 sol=garder cle=halte_4_2
tas_de_bois 10794.4 18859.2 182.3 y=33.66 sol=garder cle=halte_4_3
abreuvoir 10769.4 18859.2 182.3 y=33.74 sol=garder cle=halte_4_4
charrette 10794.0 18849.2 182.3 y=33.68 sol=garder cle=halte_4_5
tonneaux_caisses 10768.7 18866.2 182.3 y=33.55 sol=garder cle=halte_4_6
lanterne_bois 10789.1 18850.4 182.3 y=33.41 sol=garder cle=halte_4_7
poteau_indicateur 10740.8 18844.1 182.2 y=34.30 sol=garder cle=panneau_6
abri_voyageur 12712.2 19368.6 162.2 y=27.40 sol=garder cle=halte_5_0
foyer_marmite 12715.0 19360.0 162.2 y=26.88 sol=garder cle=halte_5_1
banc_bois 12705.8 19356.0 162.2 y=26.74 sol=garder cle=halte_5_2
tas_de_bois 12725.2 19370.7 162.2 y=26.92 sol=garder cle=halte_5_3
poteau_indicateur 12677.0 19350.2 166 y=25.43 sol=garder cle=panneau_7
abri_voyageur 14695.1 19717.3 187.4 y=29.87 sol=garder cle=halte_6_0
foyer_marmite 14693.9 19708.3 187.4 y=29.44 sol=garder cle=halte_6_1
banc_bois 14683.9 19708.6 187.4 y=28.78 sol=garder cle=halte_6_2
tas_de_bois 14707.7 19713.6 187.4 y=29.87 sol=garder cle=halte_6_3
poteau_indicateur 14654.7 19714.3 189.1 y=27.65 sol=garder cle=panneau_8
abri_voyageur 16498.0 20537.3 309.8 y=60.02 sol=garder cle=halte_7_0
foyer_marmite 16491.1 20543.0 309.8 y=58.44 sol=garder cle=halte_7_1
banc_bois 16483.9 20536.0 309.8 y=57.35 sol=garder cle=halte_7_2
tas_de_bois 16504.8 20548.5 309.8 y=59.91 sol=garder cle=halte_7_3
abreuvoir 16488.0 20530.0 309.8 y=57.89 sol=garder cle=halte_7_4
charrette 16497.1 20554.9 309.8 y=58.42 sol=garder cle=halte_7_5
tonneaux_caisses 16492.8 20524.7 309.8 y=57.98 sol=garder cle=halte_7_6
lanterne_bois 16494.7 20550.4 309.8 y=57.96 sol=garder cle=halte_7_7
poteau_indicateur 16442.5 20531.2 128.5 y=54.52 sol=garder cle=panneau_9
abri_voyageur 17447.3 19499.1 263.2 y=27.01 sol=garder cle=halte_8_0
foyer_marmite 17438.4 19498.0 263.2 y=28.40 sol=garder cle=halte_8_1
banc_bois 17436.2 19507.8 263.2 y=28.26 sol=garder cle=halte_8_2
tas_de_bois 17446.9 19485.9 263.2 y=26.46 sol=garder cle=halte_8_3
poteau_indicateur 17427.8 19538.9 250.5 y=27.05 sol=garder cle=panneau_10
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
panneau_0|Croquevase|23500
panneau_1|Cantelame|23400
panneau_2|Croquevase|21400
panneau_3|Croquevase|19400
panneau_4|Croquevase|17300
panneau_5|Croquevase|15300
panneau_6|Croquevase|11200
panneau_7|Croquevase|9100
panneau_8|Croquevase|7100
panneau_9|Croquevase|5000
panneau_10|Croquevase|3000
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
-1523 20287 5
-1494 20274 5
-1465 20260 5
-1438 20242 5
-1419 20217 5
-1400 20191 5
-1379 20167 5
-1358 20143 5
-1336 20120 5
-1310 20101 5
-1283 20085 5
-1256 20066 5
-1235 20043 5
-1215 20017 5
-1192 19995 5
-1166 19977 5
-1141 19957 5
-1120 19933 5
-1101 19907 5
-1080 19883 5
-1059 19859 5
-1038 19835 5
-1015 19813 5
-988 19796 5
-959 19782 5
-933 19763 5
-914 19738 5
-897 19711 5
-877 19686 5
-853 19664 5
-830 19642 5
-806 19621 5
-781 19601 5
-754 19584 5
-727 19566 5
-703 19546 5
-676 19529 5
-645 19519 5
-614 19511 5
-585 19498 5
-560 19478 5
-536 19458 5
-509 19440 5
-482 19424 5
-454 19408 5
-424 19395 5
-393 19388 5
-362 19381 5
-333 19368 5
-307 19350 5
-280 19332 5
-251 19320 5
-220 19309 5
-191 19297 5
-161 19287 5
-129 19280 5
-98 19275 5
-66 19272 5
-34 19270 5
-2 19272 5
29 19278 5
61 19283 5
93 19282 5
125 19277 5
156 19273 5
188 19272 5
220 19271 5
252 19270 5
284 19271 5
316 19274 5
348 19275 5
380 19274 5
412 19272 5
444 19274 5
476 19278 5
508 19279 5
540 19277 5
571 19274 5
603 19272 5
635 19270 5
667 19269 5
699 19268 5
731 19268 5
763 19269 5
795 19267 5
827 19262 5
858 19256 5
890 19252 5
922 19247 5
953 19241 5
984 19233 5
1015 19224 5
1046 19216 5
1076 19206 5
1106 19195 5
1137 19186 5
1167 19177 5
1198 19166 5
1226 19152 5
1254 19135 5
1281 19119 5
1309 19103 5
1336 19086 5
1363 19069 5
1391 19053 5
1418 19037 5
1445 19019 5
1470 18999 5
1494 18978 5
1519 18958 5
1544 18938 5
1567 18916 5
1589 18892 5
1611 18869 5
1634 18847 5
1658 18826 5
1683 18806 5
1711 18791 5
1742 18784 5
1773 18778 5
1803 18765 5
1828 18746 5
1855 18728 5
1883 18714 5
1913 18702 5
1943 18690 5
1973 18679 5
2004 18674 5
2036 18672 5
2068 18668 5
2100 18665 5
2132 18667 5
2163 18672 5
2195 18674 5
2226 18666 5
2255 18652 5
2284 18638 5
2313 18626 5
2342 18613 5
2371 18600 5
2402 18590 5
2433 18582 5
2463 18571 5
2490 18555 5
2517 18538 5
2547 18526 5
2578 18516 5
2606 18503 5
2631 18483 5
2654 18461 5
2678 18439 5
2702 18418 5
2726 18397 5
2753 18380 5
2784 18371 5
2815 18365 5
2845 18353 5
2871 18335 5
2897 18316 5
2925 18301 5
2955 18289 5
2984 18277 5
3015 18266 5
3046 18260 5
3077 18255 5
3108 18248 5
3139 18238 5
3171 18234 5
3202 18237 5
3234 18240 5
3266 18234 5
3296 18225 5
3327 18217 5
3359 18213 5
3391 18210 5
3423 18208 5
3455 18212 5
3486 18219 5
3517 18224 5
3549 18222 5
3581 18218 5
3613 18218 5
3645 18223 5
3676 18226 5
3708 18222 5
3740 18217 5
3772 18214 5
3803 18211 5
3835 18208 5
3867 18208 5
3898 18215 5
3929 18225 5
3960 18230 5
3992 18227 5
4023 18220 5
4055 18215 5
4086 18212 5
4118 18208 5
4150 18204 5
4182 18203 5
4214 18205 5
4246 18204 5
4278 18201 5
4310 18201 5
4341 18208 5
4372 18216 5
4403 18219 5
4435 18213 5
4466 18207 5
4498 18202 5
4530 18199 5
4562 18196 5
4594 18197 5
4625 18203 5
4656 18211 5
4688 18213 5
4719 18209 5
4751 18206 5
4783 18208 5
4815 18212 5
4847 18211 5
4879 18207 5
4910 18203 5
4942 18201 5
4974 18198 5
5006 18196 5
5038 18199 5
5068 18208 5
5099 18217 5
5131 18218 5
5162 18213 5
5194 18207 5
5226 18205 5
5258 18203 5
5289 18201 5
5321 18200 5
5353 18203 5
5385 18206 5
5417 18204 5
5449 18199 5
5481 18200 5
5512 18204 5
5544 18205 5
5576 18198 5
5606 18188 5
5637 18181 5
5669 18176 5
5701 18173 5
5733 18171 5
5764 18176 5
5795 18185 5
5826 18190 5
5858 18188 5
5890 18183 5
5922 18183 5
5954 18186 5
5986 18187 5
6017 18183 5
6049 18180 5
6081 18178 5
6113 18176 5
6145 18173 5
6177 18173 5
6208 18180 5
6238 18190 5
6270 18195 5
6302 18192 5
6333 18185 5
6365 18182 5
6397 18182 5
6429 18182 5
6461 18183 5
6492 18187 5
6524 18192 5
6556 18191 5
6587 18185 5
6619 18183 5
6651 18187 5
6682 18193 5
6714 18192 5
6746 18186 5
6777 18180 5
6809 18174 5
6840 18167 5
6871 18161 5
6903 18160 5
6935 18164 5
6966 18168 5
6998 18164 5
7029 18155 5
7059 18147 5
7091 18142 5
7122 18136 5
7153 18128 5
7185 18122 5
7217 18120 5
7249 18118 5
7280 18114 5
7312 18113 5
7344 18120 5
7374 18130 5
7405 18135 5
7437 18132 5
7468 18126 5
7500 18121 5
7532 18118 5
7564 18116 5
7596 18114 5
7628 18117 5
7659 18123 5
7691 18126 5
7723 18125 5
7755 18128 5
7784 18140 5
7812 18156 5
7841 18168 5
7873 18174 5
7904 18177 5
7936 18178 5
7968 18176 5
8000 18175 5
8031 18183 5
8058 18200 5
8084 18218 5
8113 18233 5
8141 18248 5
8167 18266 5
8188 18291 5
8207 18316 5
8232 18336 5
8257 18356 5
8286 18369 5
8318 18371 5
8349 18377 5
8373 18398 5
8397 18418 5
8427 18429 5
8459 18431 5
8491 18433 5
8523 18437 5
8555 18441 5
8586 18445 5
8617 18452 5
8647 18465 5
8676 18479 5
8706 18490 5
8735 18502 5
8764 18515 5
8791 18533 5
8820 18547 5
8851 18554 5
8883 18557 5
8914 18565 5
8944 18576 5
8974 18587 5
9003 18599 5
9033 18612 5
9063 18620 5
9095 18618 5
9126 18611 5
9158 18606 5
9190 18606 5
9222 18609 5
9253 18616 5
9280 18633 5
9303 18655 5
9329 18674 5
9357 18690 5
9386 18703 5
9414 18719 5
9439 18739 5
9464 18758 5
9493 18770 5
9525 18772 5
9557 18769 5
9589 18767 5
9621 18764 5
9653 18761 5
9685 18761 5
9716 18767 5
9747 18774 5
9779 18776 5
9811 18774 5
9843 18775 5
9874 18782 5
9906 18788 5
9938 18789 5
9970 18787 5
10001 18785 5
10033 18785 5
10065 18783 5
10097 18781 5
10129 18786 5
10159 18797 5
10190 18805 5
10222 18806 5
10254 18802 5
10286 18802 5
10317 18805 5
10349 18809 5
10381 18810 5
10413 18812 5
10445 18816 5
10477 18818 5
10509 18816 5
10541 18818 5
10571 18826 5
10601 18837 5
10633 18842 5
10665 18840 5
10696 18836 5
10728 18834 5
10760 18833 5
10792 18831 5
10824 18834 5
10855 18843 5
10885 18854 5
10917 18858 5
10949 18855 5
10980 18854 5
11012 18857 5
11044 18860 5
11076 18859 5
11108 18855 5
11140 18853 5
11172 18851 5
11204 18849 5
11235 18848 5
11266 18856 5
11294 18872 5
11321 18889 5
11351 18900 5
11383 18904 5
11414 18907 5
11446 18912 5
11478 18915 5
11510 18918 5
11541 18927 5
11570 18940 5
11599 18953 5
11629 18964 5
11659 18975 5
11685 18993 5
11709 19014 5
11735 19032 5
11765 19043 5
11797 19050 5
11828 19056 5
11860 19060 5
11892 19062 5
11923 19068 5
11952 19081 5
11979 19099 5
12008 19113 5
12038 19122 5
12069 19131 5
12098 19145 5
12127 19159 5
12157 19168 5
12188 19175 5
12219 19183 5
12250 19191 5
12282 19197 5
12313 19202 5
12343 19215 5
12368 19234 5
12394 19252 5
12424 19264 5
12455 19271 5
12486 19278 5
12517 19286 5
12549 19292 5
12580 19299 5
12610 19310 5
12639 19324 5
12668 19337 5
12699 19345 5
12730 19353 5
12758 19368 5
12785 19385 5
12814 19398 5
12846 19405 5
12877 19410 5
12908 19417 5
12940 19424 5
12971 19431 5
13000 19443 5
13027 19460 5
13054 19477 5
13084 19488 5
13116 19493 5
13147 19501 5
13177 19513 5
13206 19525 5
13237 19533 5
13268 19540 5
13299 19548 5
13331 19554 5
13363 19558 5
13394 19564 5
13422 19579 5
13446 19600 5
13472 19619 5
13502 19630 5
13533 19635 5
13565 19639 5
13597 19642 5
13629 19642 5
13661 19643 5
13692 19649 5
13723 19656 5
13755 19659 5
13787 19656 5
13819 19654 5
13851 19659 5
13882 19666 5
13914 19668 5
13945 19666 5
13977 19662 5
14009 19661 5
14041 19658 5
14073 19656 5
14105 19658 5
14136 19667 5
14166 19677 5
14198 19679 5
14230 19676 5
14262 19674 5
14293 19677 5
14325 19682 5
14357 19684 5
14389 19686 5
14421 19689 5
14453 19690 5
14484 19687 5
14516 19684 5
14548 19688 5
14578 19698 5
14609 19706 5
14641 19706 5
14673 19700 5
14704 19696 5
14736 19693 5
14768 19691 5
14800 19691 5
14831 19699 5
14861 19712 5
14891 19721 5
14923 19725 5
14955 19728 5
14985 19736 5
15015 19747 5
15046 19755 5
15078 19759 5
15110 19765 5
15140 19774 5
15171 19782 5
15202 19791 5
15230 19806 5
15255 19826 5
15279 19847 5
15308 19861 5
15339 19867 5
15371 19872 5
15401 19882 5
15431 19894 5
15461 19904 5
15491 19915 5
15521 19928 5
15551 19937 5
15583 19940 5
15615 19944 5
15642 19960 5
15665 19983 5
15688 20004 5
15717 20019 5
15747 20029 5
15778 20039 5
15808 20048 5
15839 20056 5
15868 20070 5
15893 20090 5
15914 20113 5
15938 20134 5
15965 20153 5
15989 20173 5
16009 20198 5
16028 20224 5
16051 20246 5
16077 20265 5
16103 20284 5
16129 20302 5
16157 20317 5
16186 20332 5
16211 20351 5
16232 20375 5
16253 20399 5
16279 20417 5
16308 20431 5
16337 20444 5
16365 20461 5
16392 20477 5
16419 20494 5
16443 20515 5
16463 20541 5
16483 20565 5
16506 20587 5
16528 20610 5
16544 20638 5
16557 20667 5
16577 20693 5
16604 20709 5
16635 20717 5
16667 20721 5
16699 20719 5
16730 20715 5
16762 20715 5
16793 20722 5
16824 20729 5
16856 20731 5
16888 20727 5
16920 20724 5
16952 20725 5
16984 20725 5
17015 20717 5
17045 20706 5
17075 20696 5
17105 20684 5
17133 20669 5
17161 20654 5
17191 20643 5
17222 20633 5
17248 20616 5
17266 20590 5
17278 20560 5
17290 20530 5
17302 20501 5
17313 20471 5
17324 20441 5
17340 20413 5
17357 20386 5
17371 20357 5
17380 20326 5
17390 20296 5
17405 20268 5
17419 20239 5
17425 20208 5
17424 20176 5
17420 20144 5
17416 20112 5
17411 20081 5
17405 20049 5
17404 20017 5
17411 19986 5
17420 19955 5
17422 19924 5
17419 19892 5
17416 19860 5
17419 19828 5
17422 19796 5
17420 19764 5
17417 19732 5
17416 19700 5
17414 19668 5
17409 19637 5
17404 19605 5
17406 19573 5
17415 19543 5
17425 19512 5
17428 19481 5
17424 19449 5
17420 19417 5
17417 19385 5
17414 19354 5
17410 19322 5
17409 19290 5
17413 19258 5
17417 19226 5
17414 19194 5
17410 19163 5
17410 19131 5
17414 19099 5
17415 19067 5
17407 19037 5
17394 19007 5
17382 18978 5
17371 18947 5
17362 18917 5
17357 18885 5
17362 18854 5
17375 18825 5
17388 18795 5
17394 18764 5
17399 18732 5
17407 18701 5
17417 18671 5
17425 18640 5
17429 18608 5
17434 18577 5
17438 18545 5
17437 18513 5
17434 18481 5
17436 18449 5
17443 18418 5
17446 18386 5
17440 18355 5
17429 18325 5
17422 18294 5
17417 18262 5
17412 18231 5
17408 18199 5
17410 18167 5
17415 18136 5
17417 18104 5
17414 18072 5
17411 18040 5
17415 18008 5
17422 17977 5
17426 17946 5
17424 17914 5
17420 17882 5
17417 17850 5
17411 17819 5
17405 17787 5
17403 17755 5
17409 17724 5
17419 17694 5
17424 17662 5
17422 17630 5
17419 17598 5
17419 17566 5
17420 17535 5
17418 17503 5
17415 17471 5
17415 17439 5
17415 17407 5
17412 17375 5
17406 17343 5
17406 17312 5
17414 17281 5
17424 17250 5
17428 17219 5
17425 17187 5
17421 17155 5
17417 17123 5
17411 17092 5
17402 17061 5
17395 17030 5
17391 16998 5
17383 16967 5
17367 16940 5
17347 16915 5
17330 16888 5
17315 16859 5
17298 16832 5
17277 16808 5
17257 16783 5
17241 16756 5
17231 16725 5
17225 16694 5
17219 16662 5
17226 16634 5
17254 16618 5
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
