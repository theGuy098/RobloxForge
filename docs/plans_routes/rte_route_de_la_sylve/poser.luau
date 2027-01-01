-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_de_la_sylve"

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
borne_pierre -548.8 -4464.0 245.3 y=101.40 sol=garder cle=borne_7
borne_pierre -367.1 -4921.4 79.7 y=100.24 sol=garder cle=borne_8
borne_pierre -322.5 -5412.7 270.7 y=91.98 sol=garder cle=borne_9
borne_pierre -232.4 -5899.6 70.1 y=74.37 sol=garder cle=borne_10
borne_pierre -154.4 -6368.3 266.3 y=88.54 sol=garder cle=borne_11
borne_pierre -185.5 -6851.4 123.5 y=82.77 sol=garder cle=borne_12
borne_pierre -402.7 -7285.3 309.3 y=58.70 sol=garder cle=borne_13
borne_pierre -737.1 -7638.6 121.9 y=72.75 sol=garder cle=borne_14
borne_pierre -1082.7 -7983.3 307.8 y=80.47 sol=garder cle=borne_15
borne_pierre -1327.5 -8401.7 123.1 y=80.19 sol=garder cle=borne_16
borne_pierre -1497.9 -8854.5 265.5 y=72.62 sol=garder cle=borne_17
borne_pierre -1574.6 -9340.2 94.1 y=48.95 sol=garder cle=borne_18
borne_pierre -1481.4 -9819.0 239.7 y=42.30 sol=garder cle=borne_19
lanterne_bois -699.6 -4301.3 50.9 y=101.45 sol=garder cle=lampe_0
lanterne_bois -647.1 -4337.1 237.2 y=101.41 sol=garder cle=lampe_1
lanterne_bois -626.6 -4398.1 42.1 y=101.36 sol=garder cle=lampe_2
lanterne_bois -568.4 -4427.4 238.4 y=101.38 sol=garder cle=lampe_3
lanterne_bois -564.2 -4493.0 65.8 y=101.28 sol=garder cle=lampe_4
lanterne_bois -520.2 -4541.3 256.8 y=101.13 sol=garder cle=lampe_5
lanterne_bois -527.8 -4607.0 65.8 y=101.13 sol=garder cle=lampe_6
lanterne_bois -470.7 -4640.1 225.8 y=101.06 sol=garder cle=lampe_7
lanterne_bois -456.7 -4702.5 66.2 y=100.90 sol=garder cle=lampe_8
lanterne_bois -410.5 -4747.0 243.3 y=100.77 sol=garder cle=lampe_9
lanterne_bois -1583.4 -9497.4 103.6 y=45.43 sol=garder cle=lampe_10
lanterne_bois -1565.2 -9557.5 260.6 y=44.77 sol=garder cle=lampe_11
lanterne_bois -1569.6 -9620.5 69.1 y=44.16 sol=garder cle=lampe_12
lanterne_bois -1529.3 -9670.6 256 y=43.61 sol=garder cle=lampe_13
lanterne_bois -1534.7 -9734.7 71.3 y=43.06 sol=garder cle=lampe_14
lanterne_bois -1495.5 -9785.5 254.9 y=42.56 sol=garder cle=lampe_15
lanterne_bois -1491.9 -9849.9 53.1 y=42.10 sol=garder cle=lampe_16
lanterne_bois -1437.4 -9886.8 244.7 y=41.83 sol=garder cle=lampe_17
lanterne_bois -1439.0 -9953.7 64.6 y=41.66 sol=garder cle=lampe_18
poteau_indicateur -691.2 -4318.0 57.2 y=101.50 sol=garder cle=panneau_0
poteau_indicateur -1420.4 -9924.7 250.9 y=41.77 sol=garder cle=panneau_1
abri_voyageur -118.7 -6272.4 278 y=90.20 sol=garder cle=halte_0_0
foyer_marmite -127.6 -6271.1 278 y=90.19 sol=garder cle=halte_0_1
banc_bois -127.2 -6261.1 278 y=89.59 sol=garder cle=halte_0_2
tas_de_bois -122.5 -6285.0 278 y=90.22 sol=garder cle=halte_0_3
poteau_indicateur -128.3 -6227.3 263.8 y=89.11 sol=garder cle=panneau_2
abri_voyageur -1137.3 -7977.6 119.4 y=81.25 sol=garder cle=halte_1_0
foyer_marmite -1129.5 -7982.0 119.4 y=82.24 sol=garder cle=halte_1_1
banc_bois -1123.7 -7973.8 119.4 y=81.86 sol=garder cle=halte_1_2
tas_de_bois -1142.0 -7989.9 119.4 y=81.10 sol=garder cle=halte_1_3
abreuvoir -1128.8 -7968.6 119.4 y=81.24 sol=garder cle=halte_1_4
charrette -1133.3 -7994.8 119.4 y=82.03 sol=garder cle=halte_1_5
tonneaux_caisses -1134.4 -7964.3 119.4 y=80.97 sol=garder cle=halte_1_6
lanterne_bois -1131.7 -7990.0 119.4 y=82.10 sol=garder cle=halte_1_7
poteau_indicateur -1071.3 -7972.7 310.4 y=81.13 sol=garder cle=panneau_3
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
panneau_0|Hautépine|7300
panneau_1|Auréval|10100
panneau_2|Hautépine|5200
panneau_3|Hautépine|3000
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
-1000 -996 10
-1024 -979 10
-1052 -995 10
-1078 -1014 10
-1107 -1025 10
-1138 -1035 10
-1168 -1045 10
-1199 -1054 10
-1227 -1069 10
-1253 -1087 10
-1280 -1106 10
-1307 -1122 10
-1334 -1140 10
-1354 -1164 10
-1369 -1193 10
-1383 -1221 10
-1401 -1248 10
-1419 -1274 10
-1437 -1300 10
-1456 -1326 10
-1476 -1351 10
-1492 -1379 10
-1498 -1410 10
-1498 -1442 10
-1498 -1474 10
-1502 -1506 10
-1505 -1537 10
-1504 -1569 10
-1501 -1601 10
-1501 -1633 10
-1503 -1665 10
-1504 -1697 10
-1506 -1729 10
-1510 -1761 10
-1517 -1792 10
-1518 -1824 10
-1510 -1855 10
-1497 -1884 10
-1488 -1915 10
-1485 -1947 10
-1483 -1979 10
-1482 -2010 10
-1482 -2042 10
-1485 -2074 10
-1483 -2106 10
-1473 -2137 10
-1461 -2166 10
-1452 -2197 10
-1443 -2228 10
-1428 -2256 10
-1408 -2281 10
-1388 -2306 10
-1372 -2333 10
-1360 -2363 10
-1349 -2393 10
-1338 -2423 10
-1331 -2454 10
-1323 -2485 10
-1309 -2514 10
-1290 -2540 10
-1273 -2567 10
-1264 -2597 10
-1260 -2629 10
-1255 -2661 10
-1248 -2692 10
-1244 -2724 10
-1239 -2755 10
-1230 -2786 10
-1218 -2816 10
-1208 -2846 10
-1201 -2877 10
-1188 -2907 10
-1169 -2932 10
-1146 -2954 10
-1127 -2980 10
-1113 -3009 10
-1102 -3039 10
-1091 -3069 10
-1083 -3100 10
-1079 -3131 10
-1074 -3163 10
-1065 -3194 10
-1057 -3225 10
-1053 -3256 10
-1053 -3288 10
-1048 -3320 10
-1038 -3350 10
-1027 -3380 10
-1022 -3412 10
-1020 -3444 10
-1018 -3476 10
-1017 -3508 10
-1020 -3540 10
-1021 -3571 10
-1013 -3602 10
-999 -3631 10
-986 -3661 10
-979 -3692 10
-973 -3723 10
-961 -3753 10
-947 -3782 10
-935 -3811 10
-923 -3841 10
-909 -3870 10
-895 -3898 10
-884 -3928 10
-875 -3959 10
-863 -3988 10
-843 -4013 10
-821 -4036 10
-802 -4062 10
-788 -4091 10
-776 -4121 10
-764 -4150 10
-754 -4181 10
-745 -4211 10
-733 -4241 10
-714 -4266 10
-693 -4290 10
-674 -4316 10
-658 -4344 10
-638 -4369 10
-615 -4392 10
-593 -4414 10
-575 -4441 10
-561 -4470 10
-548 -4499 10
-537 -4529 10
-529 -4560 10
-521 -4591 10
-507 -4619 10
-485 -4643 10
-464 -4667 10
-447 -4694 10
-435 -4723 10
-422 -4753 10
-407 -4781 10
-394 -4810 10
-383 -4840 10
-372 -4870 10
-359 -4900 10
-352 -4931 10
-353 -4963 10
-354 -4995 10
-350 -5026 10
-340 -5057 10
-333 -5088 10
-332 -5120 10
-334 -5152 10
-337 -5184 10
-341 -5215 10
-347 -5247 10
-352 -5278 10
-349 -5310 10
-341 -5341 10
-336 -5373 10
-336 -5404 10
-335 -5436 10
-328 -5468 10
-318 -5498 10
-308 -5528 10
-299 -5559 10
-288 -5589 10
-278 -5620 10
-274 -5651 10
-273 -5683 10
-267 -5715 10
-255 -5744 10
-245 -5774 10
-240 -5806 10
-238 -5838 10
-229 -5869 10
-218 -5899 10
-210 -5930 10
-204 -5961 10
-198 -5992 10
-197 -6024 10
-203 -6056 10
-209 -6087 10
-202 -6118 10
-183 -6143 10
-163 -6169 10
-150 -6198 10
-144 -6229 10
-143 -6261 10
-149 -6292 10
-160 -6322 10
-168 -6353 10
-166 -6385 10
-160 -6416 10
-156 -6448 10
-158 -6480 10
-158 -6512 10
-157 -6544 10
-161 -6576 10
-171 -6606 10
-178 -6637 10
-179 -6669 10
-177 -6701 10
-175 -6733 10
-168 -6764 10
-158 -6795 10
-159 -6826 10
-172 -6856 10
-191 -6882 10
-211 -6906 10
-235 -6927 10
-264 -6942 10
-290 -6960 10
-307 -6987 10
-319 -7017 10
-331 -7046 10
-339 -7077 10
-343 -7109 10
-348 -7140 10
-359 -7170 10
-372 -7200 10
-384 -7229 10
-399 -7258 10
-418 -7283 10
-437 -7309 10
-450 -7338 10
-462 -7368 10
-479 -7394 10
-501 -7418 10
-520 -7443 10
-534 -7472 10
-547 -7501 10
-565 -7528 10
-586 -7552 10
-610 -7573 10
-638 -7588 10
-668 -7599 10
-697 -7613 10
-719 -7636 10
-736 -7663 10
-754 -7689 10
-778 -7711 10
-803 -7730 10
-829 -7749 10
-855 -7768 10
-881 -7786 10
-905 -7807 10
-926 -7831 10
-947 -7855 10
-974 -7872 10
-1003 -7886 10
-1030 -7903 10
-1052 -7926 10
-1073 -7951 10
-1093 -7975 10
-1110 -8002 10
-1123 -8031 10
-1135 -8061 10
-1149 -8090 10
-1158 -8121 10
-1160 -8152 10
-1166 -8184 10
-1183 -8210 10
-1207 -8231 10
-1231 -8253 10
-1252 -8278 10
-1271 -8303 10
-1287 -8331 10
-1298 -8361 10
-1307 -8391 10
-1323 -8419 10
-1345 -8442 10
-1364 -8468 10
-1377 -8497 10
-1391 -8526 10
-1410 -8552 10
-1430 -8576 10
-1447 -8604 10
-1462 -8632 10
-1477 -8660 10
-1489 -8690 10
-1495 -8721 10
-1497 -8753 10
-1502 -8785 10
-1509 -8816 10
-1512 -8848 10
-1507 -8879 10
-1501 -8911 10
-1500 -8943 10
-1504 -8974 10
-1511 -9005 10
-1521 -9036 10
-1536 -9064 10
-1552 -9092 10
-1560 -9122 10
-1558 -9154 10
-1552 -9186 10
-1553 -9218 10
-1557 -9249 10
-1560 -9281 10
-1560 -9313 10
-1561 -9345 10
-1564 -9377 10
-1566 -9409 10
-1564 -9441 10
-1566 -9473 10
-1572 -9504 10
-1578 -9536 10
-1576 -9567 10
-1565 -9598 10
-1554 -9627 10
-1545 -9658 10
-1537 -9689 10
-1527 -9719 10
-1517 -9750 10
-1510 -9781 10
-1500 -9811 10
-1484 -9839 10
-1465 -9865 10
-1449 -9892 10
-1438 -9922 10
-1426 -9952 10
-1409 -9979 10
-1389 -10004 10
-1372 -10031 10
-1358 -10060 10
-1344 -10089 10
-1331 -10118 10
-1323 -10149 10
-1317 -10180 10
-1307 -10211 10
-1288 -10236 10
-1266 -10260 10
-1247 -10285 10
-1233 -10314 10
-1220 -10343 10
-1205 -10372 10
-1191 -10400 10
-1179 -10430 10
-1166 -10459 10
-1150 -10487 10
-1133 -10514 10
-1121 -10543 10
-1111 -10574 10
-1096 -10602 10
-1074 -10625 10
-1051 -10647 10
-1033 -10674 10
-1020 -10703 10
-1006 -10732 10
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
