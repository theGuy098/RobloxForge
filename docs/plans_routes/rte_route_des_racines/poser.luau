-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_des_racines"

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
borne_pierre 22600.6 -3187.4 169.3 y=38.33 sol=garder cle=borne_13
borne_pierre 23083.0 -3076.6 335.6 y=41.21 sol=garder cle=borne_14
borne_pierre 23546.7 -2930.5 154.7 y=42.82 sol=garder cle=borne_15
borne_pierre 24042.0 -2912.5 4.9 y=32.75 sol=garder cle=borne_16
borne_pierre 24530.2 -2878.3 158.5 y=32.64 sol=garder cle=borne_17
borne_pierre 24985.5 -2703.0 338.5 y=28.49 sol=garder cle=borne_18
borne_pierre 25439.6 -2690.5 181.2 y=20.68 sol=garder cle=borne_19
borne_pierre 25929.6 -2649.4 358.8 y=20.11 sol=garder cle=borne_20
borne_pierre 26416.4 -2725.8 196.6 y=22.11 sol=garder cle=borne_21
borne_pierre 26886.0 -2870.4 44.8 y=31.63 sol=garder cle=borne_22
borne_pierre 27140.1 -3284.1 246.4 y=53.87 sol=garder cle=borne_23
borne_pierre 27224.1 -3772.8 70.8 y=35.59 sol=garder cle=borne_24
borne_pierre 27346.9 -4251.0 253 y=55.14 sol=garder cle=borne_25
borne_pierre 27258.4 -4731.0 125.7 y=50.41 sol=garder cle=borne_26
borne_pierre 26973.8 -5124.2 311.3 y=59.90 sol=garder cle=borne_27
borne_pierre 26575.6 -5422.6 144.5 y=50.07 sol=garder cle=borne_28
borne_pierre 26284.7 -5821.3 281.4 y=31.95 sol=garder cle=borne_29
borne_pierre 26179.1 -6304.6 110.9 y=34.60 sol=garder cle=borne_30
borne_pierre 25907.3 -6716.5 301.6 y=28.06 sol=garder cle=borne_31
borne_pierre 25557.6 -7066.7 142.2 y=29.29 sol=garder cle=borne_32
borne_pierre 25211.8 -7421.2 320.5 y=20.29 sol=garder cle=borne_33
lanterne_bois 25424.4 -7186.3 141.1 y=27.65 sol=garder cle=lampe_0
lanterne_bois 25388.6 -7237.0 319.4 y=27.37 sol=garder cle=lampe_1
lanterne_bois 25330.7 -7259.7 146.7 y=26.71 sol=garder cle=lampe_2
lanterne_bois 25298.8 -7311.2 301 y=24.97 sol=garder cle=lampe_3
lanterne_bois 25258.3 -7356.5 122.7 y=22.77 sol=garder cle=lampe_4
lanterne_bois 25226.6 -7408.2 322.3 y=20.88 sol=garder cle=lampe_5
lanterne_bois 25171.6 -7436.1 136.7 y=19.21 sol=garder cle=lampe_6
lanterne_bois 25135.2 -7485.9 322.8 y=17.40 sol=garder cle=lampe_7
lanterne_bois 25081.9 -7516.8 129.2 y=15.71 sol=garder cle=lampe_8
poteau_indicateur 25084.8 -7508.7 129.8 y=15.63 sol=garder cle=panneau_0
abri_voyageur 24547.7 -2902.1 339.7 y=33.01 sol=garder cle=halte_0_0
foyer_marmite 24544.6 -2893.7 339.7 y=32.67 sol=garder cle=halte_0_1
banc_bois 24534.9 -2896.2 339.7 y=32.76 sol=garder cle=halte_0_2
tas_de_bois 24559.2 -2895.7 339.7 y=33.25 sol=garder cle=halte_0_3
poteau_indicateur 24500.0 -2889.9 156 y=32.38 sol=garder cle=panneau_1
abri_voyageur 26515.3 -2792.8 12.8 y=31.16 sol=garder cle=halte_1_0
foyer_marmite 26517.3 -2784.0 12.8 y=29.70 sol=garder cle=halte_1_1
banc_bois 26507.8 -2780.8 12.8 y=30.04 sol=garder cle=halte_1_2
tas_de_bois 26528.4 -2793.7 12.8 y=31.17 sol=garder cle=halte_1_3
abreuvoir 26504.3 -2787.2 12.8 y=31.27 sol=garder cle=halte_1_4
charrette 26530.6 -2783.9 12.8 y=30.15 sol=garder cle=halte_1_5
tonneaux_caisses 26501.7 -2793.8 12.8 y=31.55 sol=garder cle=halte_1_6
lanterne_bois 26525.5 -2783.8 12.8 y=29.32 sol=garder cle=halte_1_7
poteau_indicateur 26428.4 -2727.3 196.6 y=21.41 sol=garder cle=panneau_2
abri_voyageur 27363.0 -4350.7 277.1 y=54.23 sol=garder cle=halte_2_0
foyer_marmite 27354.0 -4349.6 277.1 y=56.14 sol=garder cle=halte_2_1
banc_bois 27354.3 -4339.5 277.1 y=55.91 sol=garder cle=halte_2_2
tas_de_bois 27359.4 -4363.3 277.1 y=54.71 sol=garder cle=halte_2_3
poteau_indicateur 27358.2 -4308.8 271.8 y=55.08 sol=garder cle=panneau_3
abri_voyageur 26259.5 -5959.0 284 y=32.59 sol=garder cle=halte_3_0
foyer_marmite 26250.8 -5956.8 284 y=31.92 sol=garder cle=halte_3_1
banc_bois 26252.2 -5946.8 284 y=31.34 sol=garder cle=halte_3_2
tas_de_bois 26254.4 -5971.1 284 y=33.37 sol=garder cle=halte_3_3
poteau_indicateur 26262.3 -5920.1 292.2 y=30.68 sol=garder cle=panneau_4
pont_couvert_culee 25234.4 -2623.7 46.1573 y=17.40 sol=garder cle=pont_0_0
pont_couvert_culee 25317.6 -2710.3 226.157 y=17.40 sol=garder cle=pont_0_1
pont_couvert_travee 25241.4 -2630.9 46.1573 y=17.40 sol=garder cle=pont_0_2
pont_couvert_travee 25255.2 -2645.4 46.1573 y=17.40 sol=garder cle=pont_0_3
pont_couvert_travee 25269.1 -2659.8 46.1573 y=17.40 sol=garder cle=pont_0_4
pont_couvert_travee 25282.9 -2674.2 46.1573 y=17.40 sol=garder cle=pont_0_5
pont_couvert_travee 25296.8 -2688.6 46.1573 y=17.40 sol=garder cle=pont_0_6
pont_couvert_travee 25310.6 -2703.1 46.1573 y=17.40 sol=garder cle=pont_0_7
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
panneau_0|Cruxmont|17200
panneau_1|Feuillancre|9000
panneau_2|Feuillancre|6900
panneau_3|Feuillancre|4900
panneau_4|Feuillancre|2800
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
16676 -4876 5
16702 -4891 5
16734 -4891 5
16765 -4890 5
16797 -4890 5
16829 -4888 5
16861 -4885 5
16893 -4883 5
16925 -4889 5
16955 -4899 5
16986 -4908 5
17018 -4909 5
17050 -4909 5
17081 -4913 5
17112 -4920 5
17144 -4924 5
17176 -4924 5
17208 -4924 5
17240 -4928 5
17272 -4932 5
17304 -4935 5
17335 -4942 5
17364 -4955 5
17393 -4969 5
17424 -4975 5
17456 -4977 5
17488 -4980 5
17519 -4986 5
17551 -4991 5
17583 -4992 5
17615 -4993 5
17647 -4996 5
17679 -4997 5
17710 -4994 5
17742 -4994 5
17773 -5002 5
17801 -5017 5
17830 -5031 5
17862 -5036 5
17894 -5035 5
17925 -5032 5
17956 -5036 5
17982 -5055 5
17996 -5084 5
18004 -5114 5
18003 -5146 5
18000 -5178 5
18002 -5210 5
18010 -5241 5
18022 -5271 5
18042 -5295 5
18072 -5305 5
18102 -5296 5
18130 -5281 5
18156 -5262 5
18178 -5239 5
18207 -5227 5
18234 -5211 5
18251 -5185 5
18269 -5158 5
18295 -5140 5
18316 -5116 5
18329 -5087 5
18342 -5058 5
18359 -5031 5
18376 -5003 5
18389 -4974 5
18401 -4944 5
18414 -4915 5
18426 -4885 5
18437 -4855 5
18454 -4829 5
18483 -4821 5
18512 -4835 5
18544 -4838 5
18576 -4842 5
18607 -4843 5
18633 -4825 5
18654 -4801 5
18675 -4777 5
18693 -4750 5
18710 -4724 5
18735 -4704 5
18766 -4696 5
18798 -4693 5
18830 -4688 5
18861 -4680 5
18892 -4673 5
18922 -4663 5
18951 -4648 5
18979 -4634 5
19010 -4624 5
19040 -4616 5
19070 -4603 5
19096 -4584 5
19122 -4566 5
19150 -4550 5
19178 -4535 5
19205 -4518 5
19231 -4500 5
19258 -4482 5
19285 -4465 5
19310 -4445 5
19336 -4426 5
19364 -4411 5
19395 -4405 5
19427 -4400 5
19457 -4390 5
19486 -4375 5
19514 -4361 5
19543 -4348 5
19572 -4333 5
19600 -4318 5
19630 -4308 5
19662 -4301 5
19693 -4294 5
19723 -4284 5
19754 -4275 5
19786 -4273 5
19817 -4276 5
19849 -4276 5
19881 -4271 5
19912 -4262 5
19942 -4252 5
19971 -4238 5
19999 -4223 5
20030 -4215 5
20062 -4217 5
20093 -4223 5
20125 -4226 5
20157 -4223 5
20189 -4221 5
20221 -4222 5
20253 -4225 5
20285 -4227 5
20317 -4230 5
20347 -4238 5
20379 -4246 5
20410 -4250 5
20442 -4254 5
20473 -4262 5
20503 -4273 5
20534 -4281 5
20566 -4284 5
20598 -4282 5
20630 -4280 5
20662 -4278 5
20693 -4274 5
20725 -4271 5
20757 -4272 5
20789 -4277 5
20821 -4279 5
20852 -4276 5
20884 -4274 5
20916 -4276 5
20948 -4280 5
20980 -4278 5
21011 -4269 5
21040 -4256 5
21068 -4240 5
21094 -4222 5
21120 -4204 5
21151 -4194 5
21182 -4188 5
21214 -4183 5
21244 -4173 5
21269 -4154 5
21297 -4138 5
21328 -4130 5
21358 -4119 5
21385 -4102 5
21411 -4083 5
21437 -4065 5
21462 -4045 5
21486 -4024 5
21512 -4005 5
21541 -3992 5
21570 -3978 5
21594 -3957 5
21615 -3932 5
21636 -3909 5
21659 -3886 5
21681 -3863 5
21703 -3840 5
21728 -3820 5
21754 -3801 5
21776 -3778 5
21794 -3752 5
21813 -3726 5
21837 -3705 5
21863 -3687 5
21888 -3667 5
21912 -3645 5
21935 -3623 5
21958 -3601 5
21978 -3576 5
21998 -3551 5
22022 -3530 5
22050 -3514 5
22076 -3496 5
22099 -3474 5
22121 -3450 5
22145 -3429 5
22171 -3411 5
22198 -3394 5
22225 -3377 5
22252 -3360 5
22278 -3341 5
22299 -3317 5
22316 -3290 5
22337 -3266 5
22363 -3247 5
22394 -3242 5
22426 -3245 5
22457 -3241 5
22487 -3229 5
22517 -3219 5
22548 -3210 5
22579 -3201 5
22610 -3194 5
22642 -3190 5
22673 -3183 5
22701 -3168 5
22727 -3148 5
22755 -3133 5
22786 -3126 5
22817 -3121 5
22848 -3114 5
22879 -3106 5
22911 -3102 5
22943 -3098 5
22974 -3093 5
23006 -3086 5
23037 -3080 5
23068 -3073 5
23097 -3059 5
23121 -3038 5
23146 -3018 5
23175 -3005 5
23206 -2999 5
23238 -2994 5
23270 -2989 5
23301 -2984 5
23333 -2980 5
23364 -2974 5
23395 -2965 5
23427 -2959 5
23459 -2960 5
23490 -2960 5
23521 -2952 5
23550 -2938 5
23580 -2927 5
23612 -2923 5
23644 -2921 5
23676 -2920 5
23708 -2920 5
23740 -2922 5
23772 -2919 5
23802 -2909 5
23832 -2897 5
23863 -2893 5
23895 -2896 5
23927 -2900 5
23959 -2900 5
23991 -2900 5
24023 -2902 5
24055 -2905 5
24087 -2906 5
24119 -2907 5
24150 -2913 5
24181 -2921 5
24213 -2922 5
24244 -2915 5
24275 -2907 5
24307 -2905 5
24339 -2909 5
24370 -2912 5
24402 -2913 5
24434 -2914 5
24466 -2912 5
24497 -2903 5
24526 -2889 5
24556 -2879 5
24588 -2875 5
24620 -2872 5
24651 -2864 5
24680 -2852 5
24711 -2842 5
24742 -2834 5
24772 -2825 5
24802 -2813 5
24832 -2802 5
24862 -2790 5
24889 -2773 5
24910 -2750 5
24931 -2726 5
24957 -2706 5
24986 -2694 5
25016 -2682 5
25044 -2667 5
25073 -2654 5
25104 -2643 5
25134 -2633 5
25165 -2624 5
25196 -2621 5
25227 -2628 5
25254 -2646 5
25276 -2668 5
25300 -2690 5
25328 -2704 5
25360 -2706 5
25392 -2702 5
25423 -2699 5
25455 -2699 5
25487 -2697 5
25518 -2688 5
25549 -2680 5
25580 -2673 5
25610 -2663 5
25639 -2649 5
25670 -2640 5
25702 -2637 5
25734 -2638 5
25766 -2639 5
25798 -2640 5
25830 -2643 5
25862 -2645 5
25894 -2643 5
25925 -2641 5
25957 -2642 5
25989 -2648 5
26019 -2657 5
26050 -2668 5
26079 -2679 5
26108 -2693 5
26138 -2706 5
26169 -2714 5
26200 -2717 5
26232 -2722 5
26264 -2725 5
26296 -2723 5
26328 -2720 5
26360 -2721 5
26391 -2727 5
26422 -2736 5
26452 -2745 5
26483 -2754 5
26514 -2762 5
26545 -2768 5
26577 -2773 5
26609 -2776 5
26640 -2784 5
26669 -2797 5
26699 -2808 5
26731 -2814 5
26762 -2818 5
26794 -2825 5
26825 -2832 5
26855 -2841 5
26883 -2856 5
26905 -2879 5
26928 -2902 5
26954 -2921 5
26979 -2940 5
26999 -2965 5
27013 -2994 5
27025 -3023 5
27038 -3052 5
27051 -3082 5
27062 -3112 5
27077 -3140 5
27095 -3166 5
27110 -3194 5
27118 -3225 5
27123 -3257 5
27132 -3287 5
27146 -3316 5
27158 -3346 5
27164 -3378 5
27167 -3409 5
27170 -3441 5
27170 -3473 5
27167 -3505 5
27167 -3537 5
27175 -3568 5
27185 -3598 5
27191 -3630 5
27193 -3662 5
27199 -3693 5
27211 -3723 5
27225 -3751 5
27236 -3781 5
27246 -3812 5
27258 -3842 5
27268 -3872 5
27272 -3904 5
27276 -3935 5
27285 -3966 5
27300 -3994 5
27311 -4024 5
27315 -4056 5
27315 -4088 5
27317 -4120 5
27321 -4151 5
27324 -4183 5
27328 -4215 5
27336 -4246 5
27345 -4277 5
27348 -4308 5
27344 -4340 5
27342 -4372 5
27345 -4404 5
27348 -4436 5
27344 -4467 5
27334 -4497 5
27321 -4527 5
27310 -4557 5
27298 -4587 5
27287 -4616 5
27282 -4648 5
27283 -4680 5
27278 -4711 5
27263 -4739 5
27242 -4764 5
27223 -4789 5
27203 -4814 5
27180 -4836 5
27154 -4855 5
27129 -4875 5
27104 -4896 5
27079 -4915 5
27056 -4937 5
27040 -4964 5
27035 -4996 5
27030 -5027 5
27018 -5057 5
26999 -5082 5
26978 -5107 5
26957 -5131 5
26934 -5153 5
26909 -5173 5
26887 -5196 5
26867 -5221 5
26845 -5244 5
26817 -5261 5
26789 -5275 5
26762 -5293 5
26739 -5315 5
26715 -5336 5
26689 -5354 5
26662 -5372 5
26637 -5391 5
26611 -5410 5
26584 -5427 5
26559 -5448 5
26541 -5474 5
26527 -5503 5
26510 -5530 5
26487 -5552 5
26464 -5573 5
26442 -5597 5
26422 -5623 5
26401 -5646 5
26379 -5669 5
26359 -5694 5
26341 -5721 5
26321 -5746 5
26299 -5769 5
26283 -5797 5
26275 -5828 5
26271 -5859 5
26263 -5890 5
26251 -5920 5
26241 -5950 5
26234 -5982 5
26227 -6013 5
26220 -6044 5
26216 -6076 5
26217 -6108 5
26215 -6139 5
26206 -6170 5
26197 -6201 5
26194 -6233 5
26195 -6265 5
26191 -6296 5
26179 -6326 5
26164 -6354 5
26148 -6382 5
26128 -6407 5
26106 -6430 5
26085 -6454 5
26071 -6483 5
26058 -6512 5
26041 -6539 5
26018 -6561 5
25994 -6583 5
25974 -6608 5
25956 -6634 5
25936 -6659 5
25917 -6685 5
25900 -6712 5
25882 -6738 5
25859 -6760 5
25833 -6780 5
25811 -6803 5
25795 -6831 5
25780 -6859 5
25760 -6884 5
25736 -6905 5
25712 -6925 5
25688 -6946 5
25662 -6966 5
25637 -6985 5
25615 -7008 5
25597 -7035 5
25578 -7060 5
25553 -7080 5
25526 -7097 5
25501 -7118 5
25481 -7142 5
25459 -7166 5
25435 -7187 5
25411 -7207 5
25387 -7229 5
25362 -7249 5
25335 -7266 5
25309 -7285 5
25290 -7311 5
25276 -7340 5
25260 -7367 5
25238 -7390 5
25213 -7410 5
25188 -7431 5
25165 -7452 5
25140 -7473 5
25115 -7492 5
25093 -7515 5
25073 -7540 5
25050 -7563 5
25025 -7583 5
25002 -7605 5
24987 -7633 5
24978 -7664 5
24966 -7693 5
24950 -7721 5
24932 -7747 5
24915 -7774 5
24896 -7800 5
24876 -7825 5
24859 -7852 5
24850 -7883 5
24843 -7914 5
24833 -7944 5
24816 -7971 5
24799 -7999 5
24787 -8028 5
24776 -8058 5
24762 -8087 5
24745 -8114 5
24729 -8142 5
24714 -8170 5
24699 -8198 5
24685 -8227 5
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
