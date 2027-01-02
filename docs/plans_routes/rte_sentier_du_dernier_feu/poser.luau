-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_sentier_du_dernier_feu"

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
borne_pierre -6859.0 -1801.8 326.4 y=99.16 sol=garder cle=borne_13
borne_pierre -7239.3 -2111.4 152.8 y=88.77 sol=garder cle=borne_14
borne_pierre -7676.4 -2340.7 330.3 y=97.36 sol=garder cle=borne_15
borne_pierre -8128.5 -2543.0 143.9 y=75.46 sol=garder cle=borne_16
borne_pierre -8524.3 -2825.2 305.3 y=69.51 sol=garder cle=borne_17
borne_pierre -8882.6 -3168.0 134.1 y=76.23 sol=garder cle=borne_18
borne_pierre -9163.8 -3569.1 291.4 y=74.14 sol=garder cle=borne_19
borne_pierre -9354.4 -4015.7 115 y=73.37 sol=garder cle=borne_20
borne_pierre -9471.0 -4497.8 268.7 y=88.56 sol=garder cle=borne_21
borne_pierre -9422.4 -4988.5 66 y=94.58 sol=garder cle=borne_22
borne_pierre -9210.7 -5431.2 228.6 y=95.62 sol=garder cle=borne_23
borne_pierre -9049.9 -5899.5 80.4 y=104.63 sol=garder cle=borne_24
borne_pierre -8911.2 -6366.1 258.9 y=106.25 sol=garder cle=borne_25
borne_pierre -8926.6 -6858.6 103.6 y=84.61 sol=garder cle=borne_26
borne_pierre -8985.0 -7342.8 305.5 y=68.37 sol=garder cle=borne_27
borne_pierre -9227.4 -7775.3 113.5 y=61.01 sol=garder cle=borne_28
borne_pierre -9335.8 -8254.9 268.4 y=59.40 sol=garder cle=borne_29
borne_pierre -9482.3 -8724.6 96 y=74.21 sol=garder cle=borne_30
lanterne_bois -9404.3 -8417.7 106.6 y=61.28 sol=garder cle=lampe_0
lanterne_bois -9408.6 -8478.8 284.9 y=62.77 sol=garder cle=lampe_1
lanterne_bois -9433.3 -8534.6 100.9 y=64.37 sol=garder cle=lampe_2
lanterne_bois -9439.0 -8595.7 296.5 y=66.17 sol=garder cle=lampe_3
lanterne_bois -9477.5 -8644.2 109.5 y=68.88 sol=garder cle=lampe_4
lanterne_bois -9470.3 -8704.9 266 y=72.53 sol=garder cle=lampe_5
lanterne_bois -9491.2 -8761.7 111.9 y=76.35 sol=garder cle=lampe_6
lanterne_bois -9503.5 -8821.2 289.6 y=77.98 sol=garder cle=lampe_7
poteau_indicateur -9509.1 -8845.0 291.6 y=78.48 sol=garder cle=panneau_0
abri_voyageur -7459.4 -2268.0 338.6 y=97.25 sol=garder cle=halte_0_0
foyer_marmite -7462.7 -2259.6 338.6 y=96.82 sol=garder cle=halte_0_1
banc_bois -7453.7 -2255.0 338.6 y=96.29 sol=garder cle=halte_0_2
tas_de_bois -7472.3 -2270.9 338.6 y=96.75 sol=garder cle=halte_0_3
poteau_indicateur -7425.4 -2247.2 342.8 y=93.68 sol=garder cle=panneau_1
abri_voyageur -9010.8 -3377.1 316.1 y=75.20 sol=garder cle=halte_1_0
foyer_marmite -9017.0 -3370.7 316.1 y=73.91 sol=garder cle=halte_1_1
banc_bois -9010.5 -3363.0 316.1 y=73.97 sol=garder cle=halte_1_2
tas_de_bois -9021.5 -3384.7 316.1 y=73.78 sol=garder cle=halte_1_3
abreuvoir -9004.2 -3366.7 316.1 y=74.83 sol=garder cle=halte_1_4
charrette -9028.5 -3377.5 316.1 y=73.03 sol=garder cle=halte_1_5
tonneaux_caisses -8998.6 -3371.0 316.1 y=75.30 sol=garder cle=halte_1_6
lanterne_bois -9024.2 -3374.8 316.1 y=72.61 sol=garder cle=halte_1_7
poteau_indicateur -8998.3 -3330.1 301.7 y=73.43 sol=garder cle=panneau_2
abri_voyageur -9328.5 -5172.4 243.8 y=98.75 sol=garder cle=halte_2_0
foyer_marmite -9336.6 -5176.4 243.8 y=97.01 sol=garder cle=halte_2_1
banc_bois -9341.9 -5167.8 243.8 y=96.25 sol=garder cle=halte_2_2
tas_de_bois -9324.5 -5185.0 243.8 y=95.90 sol=garder cle=halte_2_3
poteau_indicateur -9347.8 -5141.5 264.5 y=95.41 sol=garder cle=panneau_3
abri_voyageur -8916.3 -7043.9 274.9 y=76.47 sol=garder cle=halte_3_0
foyer_marmite -8925.3 -7043.1 274.9 y=78.44 sol=garder cle=halte_3_1
banc_bois -8925.4 -7033.1 274.9 y=78.83 sol=garder cle=halte_3_2
tas_de_bois -8919.4 -7056.7 274.9 y=76.34 sol=garder cle=halte_3_3
poteau_indicateur -8922.0 -7003.1 273.7 y=79.40 sol=garder cle=panneau_4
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
panneau_0|Auréval|15700
panneau_1|Sentier de cendre / Ash Trail|
panneau_2|Sentier de cendre / Ash Trail|
panneau_3|Dernier-Feu|4200
panneau_4|Dernier-Feu|2300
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
-1002 -994 3
-1033 -1001 3
-1064 -1009 3
-1095 -1019 3
-1125 -1028 3
-1157 -1030 3
-1189 -1027 3
-1219 -1017 3
-1249 -1004 3
-1280 -996 3
-1311 -990 3
-1343 -989 3
-1375 -993 3
-1406 -996 3
-1438 -995 3
-1470 -995 3
-1502 -1002 3
-1532 -1012 3
-1562 -1021 3
-1594 -1027 3
-1626 -1030 3
-1658 -1027 3
-1687 -1015 3
-1714 -997 3
-1742 -982 3
-1773 -974 3
-1804 -970 3
-1835 -961 3
-1865 -949 3
-1895 -939 3
-1926 -931 3
-1957 -923 3
-1989 -919 3
-2021 -919 3
-2053 -917 3
-2084 -909 3
-2109 -890 3
-2130 -865 3
-2155 -846 3
-2181 -828 3
-2205 -807 3
-2228 -784 3
-2250 -760 3
-2269 -735 3
-2284 -707 3
-2295 -677 3
-2311 -649 3
-2331 -624 3
-2350 -599 3
-2366 -571 3
-2382 -543 3
-2401 -517 3
-2422 -494 3
-2442 -469 3
-2460 -442 3
-2478 -416 3
-2496 -389 3
-2510 -361 3
-2519 -330 3
-2530 -300 3
-2548 -274 3
-2573 -253 3
-2599 -235 3
-2625 -216 3
-2652 -200 3
-2681 -186 3
-2710 -171 3
-2737 -155 3
-2766 -141 3
-2797 -134 3
-2829 -129 3
-2859 -120 3
-2890 -111 3
-2922 -106 3
-2953 -110 3
-2985 -117 3
-3016 -121 3
-3048 -125 3
-3080 -128 3
-3112 -128 3
-3143 -123 3
-3174 -115 3
-3206 -114 3
-3237 -122 3
-3267 -133 3
-3298 -142 3
-3329 -151 3
-3358 -165 3
-3385 -182 3
-3412 -198 3
-3440 -214 3
-3467 -230 3
-3495 -247 3
-3524 -259 3
-3556 -265 3
-3587 -271 3
-3617 -283 3
-3642 -302 3
-3668 -321 3
-3695 -338 3
-3723 -354 3
-3750 -371 3
-3778 -385 3
-3808 -397 3
-3838 -408 3
-3867 -422 3
-3894 -439 3
-3923 -453 3
-3954 -461 3
-3985 -470 3
-4013 -485 3
-4038 -504 3
-4064 -523 3
-4091 -541 3
-4118 -558 3
-4145 -574 3
-4175 -585 3
-4207 -591 3
-4238 -598 3
-4267 -611 3
-4295 -626 3
-4325 -636 3
-4357 -639 3
-4389 -641 3
-4421 -646 3
-4453 -649 3
-4484 -652 3
-4516 -656 3
-4547 -663 3
-4579 -668 3
-4611 -665 3
-4642 -659 3
-4674 -657 3
-4706 -662 3
-4737 -668 3
-4769 -667 3
-4801 -663 3
-4832 -659 3
-4864 -651 3
-4894 -640 3
-4918 -620 3
-4943 -600 3
-4973 -589 3
-5004 -593 3
-5033 -606 3
-5064 -611 3
-5095 -606 3
-5127 -605 3
-5159 -605 3
-5191 -602 3
-5223 -598 3
-5255 -593 3
-5285 -584 3
-5315 -572 3
-5346 -565 3
-5378 -569 3
-5408 -578 3
-5439 -588 3
-5468 -600 3
-5496 -615 3
-5524 -631 3
-5555 -640 3
-5586 -645 3
-5618 -652 3
-5649 -659 3
-5680 -665 3
-5712 -670 3
-5742 -682 3
-5768 -700 3
-5793 -720 3
-5821 -735 3
-5850 -749 3
-5878 -764 3
-5907 -777 3
-5938 -787 3
-5968 -797 3
-5996 -812 3
-6022 -831 3
-6037 -859 3
-6036 -890 3
-6037 -922 3
-6041 -954 3
-6049 -985 3
-6068 -1010 3
-6094 -1029 3
-6121 -1046 3
-6146 -1066 3
-6172 -1084 3
-6201 -1098 3
-6229 -1113 3
-6254 -1133 3
-6275 -1157 3
-6293 -1183 3
-6309 -1211 3
-6320 -1241 3
-6331 -1271 3
-6350 -1297 3
-6377 -1314 3
-6405 -1330 3
-6431 -1349 3
-6454 -1371 3
-6478 -1392 3
-6502 -1413 3
-6525 -1435 3
-6548 -1457 3
-6574 -1476 3
-6602 -1492 3
-6628 -1510 3
-6651 -1533 3
-6673 -1556 3
-6698 -1575 3
-6724 -1594 3
-6747 -1617 3
-6763 -1644 3
-6779 -1672 3
-6794 -1700 3
-6810 -1728 3
-6824 -1756 3
-6844 -1781 3
-6869 -1801 3
-6897 -1817 3
-6921 -1838 3
-6941 -1863 3
-6961 -1887 3
-6986 -1908 3
-7011 -1928 3
-7035 -1949 3
-7059 -1971 3
-7083 -1992 3
-7105 -2014 3
-7124 -2040 3
-7143 -2066 3
-7167 -2087 3
-7196 -2100 3
-7226 -2112 3
-7253 -2128 3
-7279 -2147 3
-7305 -2165 3
-7332 -2182 3
-7358 -2201 3
-7384 -2219 3
-7413 -2234 3
-7443 -2244 3
-7473 -2254 3
-7501 -2270 3
-7529 -2286 3
-7560 -2295 3
-7591 -2299 3
-7623 -2306 3
-7652 -2319 3
-7680 -2335 3
-7707 -2351 3
-7733 -2370 3
-7758 -2390 3
-7784 -2408 3
-7815 -2417 3
-7847 -2420 3
-7878 -2425 3
-7908 -2438 3
-7936 -2452 3
-7965 -2465 3
-7995 -2477 3
-8023 -2492 3
-8051 -2509 3
-8079 -2523 3
-8108 -2538 3
-8134 -2556 3
-8159 -2576 3
-8186 -2593 3
-8216 -2602 3
-8248 -2608 3
-8278 -2618 3
-8306 -2633 3
-8333 -2650 3
-8361 -2667 3
-8386 -2686 3
-8410 -2707 3
-8435 -2728 3
-8462 -2745 3
-8488 -2763 3
-8508 -2788 3
-8525 -2815 3
-8545 -2840 3
-8570 -2860 3
-8596 -2879 3
-8618 -2901 3
-8640 -2925 3
-8661 -2949 3
-8681 -2975 3
-8697 -3002 3
-8714 -3029 3
-8737 -3051 3
-8765 -3067 3
-8793 -3083 3
-8816 -3104 3
-8837 -3129 3
-8858 -3153 3
-8881 -3175 3
-8901 -3200 3
-8921 -3225 3
-8942 -3249 3
-8965 -3271 3
-8986 -3295 3
-9004 -3322 3
-9022 -3348 3
-9046 -3369 3
-9073 -3387 3
-9097 -3408 3
-9115 -3434 3
-9129 -3463 3
-9143 -3491 3
-9155 -3521 3
-9165 -3552 3
-9176 -3581 3
-9194 -3608 3
-9214 -3632 3
-9231 -3660 3
-9243 -3689 3
-9255 -3719 3
-9273 -3746 3
-9292 -3771 3
-9309 -3798 3
-9321 -3828 3
-9332 -3858 3
-9340 -3889 3
-9340 -3921 3
-9336 -3953 3
-9337 -3984 3
-9347 -4015 3
-9361 -4044 3
-9371 -4074 3
-9378 -4105 3
-9385 -4136 3
-9394 -4167 3
-9401 -4198 3
-9408 -4229 3
-9417 -4260 3
-9429 -4290 3
-9439 -4320 3
-9443 -4352 3
-9445 -4383 3
-9455 -4414 3
-9468 -4443 3
-9477 -4474 3
-9477 -4506 3
-9473 -4538 3
-9466 -4569 3
-9457 -4599 3
-9445 -4629 3
-9438 -4660 3
-9439 -4692 3
-9445 -4724 3
-9448 -4755 3
-9445 -4787 3
-9442 -4819 3
-9444 -4851 3
-9446 -4883 3
-9443 -4915 3
-9433 -4945 3
-9421 -4975 3
-9408 -5004 3
-9390 -5031 3
-9372 -5057 3
-9360 -5087 3
-9358 -5118 3
-9355 -5150 3
-9345 -5180 3
-9329 -5208 3
-9314 -5236 3
-9302 -5266 3
-9290 -5296 3
-9277 -5325 3
-9265 -5355 3
-9254 -5385 3
-9237 -5412 3
-9216 -5436 3
-9197 -5461 3
-9188 -5492 3
-9183 -5524 3
-9175 -5554 3
-9161 -5583 3
-9146 -5612 3
-9132 -5640 3
-9116 -5668 3
-9100 -5696 3
-9088 -5725 3
-9083 -5757 3
-9079 -5788 3
-9069 -5819 3
-9056 -5848 3
-9047 -5879 3
-9041 -5910 3
-9033 -5941 3
-9020 -5970 3
-9006 -5999 3
-8992 -6028 3
-8975 -6055 3
-8955 -6080 3
-8938 -6107 3
-8930 -6137 3
-8933 -6169 3
-8937 -6201 3
-8937 -6233 3
-8933 -6265 3
-8929 -6296 3
-8925 -6328 3
-8919 -6360 3
-8914 -6391 3
-8914 -6423 3
-8918 -6455 3
-8918 -6487 3
-8914 -6518 3
-8911 -6550 3
-8917 -6582 3
-8928 -6612 3
-8936 -6643 3
-8938 -6675 3
-8938 -6707 3
-8936 -6738 3
-8930 -6770 3
-8922 -6801 3
-8917 -6832 3
-8921 -6864 3
-8929 -6895 3
-8933 -6927 3
-8932 -6959 3
-8930 -6991 3
-8932 -7022 3
-8935 -7054 3
-8935 -7086 3
-8933 -7118 3
-8934 -7150 3
-8936 -7182 3
-8934 -7214 3
-8932 -7246 3
-8940 -7277 3
-8959 -7303 3
-8980 -7327 3
-8999 -7353 3
-9013 -7381 3
-9026 -7411 3
-9039 -7440 3
-9050 -7470 3
-9059 -7500 3
-9071 -7530 3
-9090 -7556 3
-9108 -7582 3
-9122 -7611 3
-9134 -7641 3
-9150 -7668 3
-9170 -7693 3
-9191 -7717 3
-9207 -7745 3
-9220 -7774 3
-9232 -7804 3
-9242 -7834 3
-9248 -7866 3
-9254 -7897 3
-9267 -7926 3
-9286 -7952 3
-9303 -7979 3
-9311 -8009 3
-9315 -8041 3
-9320 -8073 3
-9327 -8104 3
-9331 -8136 3
-9334 -8168 3
-9337 -8199 3
-9342 -8231 3
-9342 -8263 3
-9340 -8295 3
-9345 -8326 3
-9360 -8355 3
-9380 -8380 3
-9395 -8408 3
-9404 -8439 3
-9412 -8470 3
-9420 -8501 3
-9427 -8532 3
-9433 -8563 3
-9444 -8593 3
-9460 -8621 3
-9474 -8650 3
-9478 -8681 3
-9476 -8713 3
-9480 -8745 3
-9491 -8775 3
-9503 -8804 3
-9514 -8834 3
-9526 -8864 3
-9539 -8893 3
-9547 -8924 3
-9552 -8956 3
-9562 -8986 3
-9581 -9012 3
-9602 -9036 3
-9619 -9063 3
-9632 -9092 3
-9646 -9121 3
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
