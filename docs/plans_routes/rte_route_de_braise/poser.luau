-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_de_braise"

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
borne_pierre 17099.1 15648.7 286.6 y=21.15 sol=garder cle=borne_1
borne_pierre 17062.0 15159.0 97.3 y=18.33 sol=garder cle=borne_2
borne_pierre 17086.6 14662.7 264.7 y=23.45 sol=garder cle=borne_3
borne_pierre 17073.0 14166.8 88.4 y=31.87 sol=garder cle=borne_4
borne_pierre 16997.9 13687.4 267.5 y=55.74 sol=garder cle=borne_5
borne_pierre 16960.1 13195.5 103.4 y=102.44 sol=garder cle=borne_6
borne_pierre 16676.6 12803.3 311.8 y=137.22 sol=garder cle=borne_7
borne_pierre 16326.0 12462.6 131.4 y=156.85 sol=garder cle=borne_8
borne_pierre 16295.0 11970.1 262.3 y=202.50 sol=garder cle=borne_9
borne_pierre 16311.0 11478.7 81.8 y=261.84 sol=garder cle=borne_10
borne_pierre 16352.8 10988.5 280.4 y=303.18 sol=garder cle=borne_11
borne_pierre 16296.6 10500.6 94.7 y=310.18 sol=garder cle=borne_12
borne_pierre 16253.9 10009.6 303 y=300.77 sol=garder cle=borne_13
borne_pierre 15960.8 9616.6 126.9 y=288.20 sol=garder cle=borne_14
borne_pierre 15616.6 9258.9 317.3 y=325.56 sol=garder cle=borne_15
borne_pierre 15198.6 9018.4 195.7 y=405.20 sol=garder cle=borne_16
borne_pierre 14927.6 8946.0 281.1 y=485.57 sol=garder cle=borne_17
borne_pierre 14558.2 8628.2 150.8 y=565.46 sol=garder cle=borne_18
lanterne_bois 17086.9 15690.3 87.1 y=21.59 sol=garder cle=lampe_0
lanterne_bois 17092.0 15629.6 288.5 y=21.06 sol=garder cle=lampe_1
lanterne_bois 17065.4 15573.2 87 y=20.73 sol=garder cle=lampe_2
lanterne_bois 17087.8 15514.1 268.8 y=20.33 sol=garder cle=lampe_3
lanterne_bois 17070.1 15453.7 88.8 y=20.10 sol=garder cle=lampe_4
lanterne_bois 17091.8 15394.5 267 y=19.58 sol=garder cle=lampe_5
lanterne_bois 17074.1 15333.9 88.4 y=19.37 sol=garder cle=lampe_6
lanterne_bois 17098.9 15276.1 260.5 y=18.91 sol=garder cle=lampe_7
lanterne_bois 17079.7 15217.6 105 y=18.62 sol=garder cle=lampe_8
lanterne_bois 14865.5 8841.7 321.8 y=504.44 sol=garder cle=lampe_9
lanterne_bois 14810.8 8814.1 137.9 y=514.98 sol=garder cle=lampe_10
lanterne_bois 14771.1 8767.3 335.6 y=523.80 sol=garder cle=lampe_11
lanterne_bois 14710.8 8752.7 147.3 y=533.01 sol=garder cle=lampe_12
lanterne_bois 14669.8 8706.5 323.6 y=542.83 sol=garder cle=lampe_13
lanterne_bois 14616.7 8675.1 125.7 y=552.30 sol=garder cle=lampe_14
lanterne_bois 14584.6 8622.3 329.6 y=562.44 sol=garder cle=lampe_15
lanterne_bois 14524.1 8604.7 141.2 y=568.37 sol=garder cle=lampe_16
lanterne_bois 14492.5 8550.3 314.9 y=571.06 sol=garder cle=lampe_17
poteau_indicateur 17084.1 15683.2 92.3 y=21.47 sol=garder cle=panneau_0
poteau_indicateur 14505.8 8559.7 314.1 y=571.33 sol=garder cle=panneau_1
abri_voyageur 16933.6 13580.1 90.5 y=51.80 sol=garder cle=halte_0_0
foyer_marmite 16942.6 13580.0 90.5 y=53.04 sol=garder cle=halte_0_1
banc_bois 16943.6 13590.0 90.5 y=52.51 sol=garder cle=halte_0_2
tas_de_bois 16935.4 13567.0 90.5 y=52.06 sol=garder cle=halte_0_3
poteau_indicateur 16993.6 13617.6 279.3 y=62.21 sol=garder cle=panneau_2
abri_voyageur 16257.3 11702.0 92.5 y=236.26 sol=garder cle=halte_1_0
foyer_marmite 16266.3 11701.7 92.5 y=234.64 sol=garder cle=halte_1_1
banc_bois 16267.7 11711.6 92.5 y=233.83 sol=garder cle=halte_1_2
tas_de_bois 16258.7 11689.0 92.5 y=237.31 sol=garder cle=halte_1_3
abreuvoir 16260.8 11713.9 92.5 y=234.76 sol=garder cle=halte_1_4
charrette 16268.7 11688.5 92.5 y=236.99 sol=garder cle=halte_1_5
tonneaux_caisses 16253.9 11715.2 92.5 y=234.55 sol=garder cle=halte_1_6
lanterne_bois 16267.9 11693.6 92.5 y=235.08 sol=garder cle=halte_1_7
poteau_indicateur 16311.5 11741.0 265.1 y=228.29 sol=garder cle=panneau_3
abri_voyageur 16019.5 9634.8 322.6 y=286.90 sol=garder cle=halte_2_0
foyer_marmite 16014.0 9642.0 322.6 y=288.57 sol=garder cle=halte_2_1
banc_bois 16021.3 9648.9 322.6 y=288.80 sol=garder cle=halte_2_2
tas_de_bois 16007.9 9628.5 322.6 y=286.61 sol=garder cle=halte_2_3
poteau_indicateur 16046.8 9662.3 329 y=288.90 sol=garder cle=panneau_4
pont_couvert_culee 15063.0 9135.3 179.678 y=443.60 sol=garder cle=pont_0_0
pont_couvert_culee 14963.0 9134.7 359.678 y=443.60 sol=garder cle=pont_0_1
pont_couvert_travee 15053.0 9135.2 179.678 y=443.60 sol=garder cle=pont_0_2
pont_couvert_travee 15033.0 9135.1 179.678 y=443.60 sol=garder cle=pont_0_3
pont_couvert_travee 15013.0 9135.0 179.678 y=443.60 sol=garder cle=pont_0_4
pont_couvert_travee 14993.0 9134.9 179.678 y=443.60 sol=garder cle=pont_0_5
pont_couvert_travee 14973.0 9134.8 179.678 y=443.60 sol=garder cle=pont_0_6
pont_couvert_culee 13900.1 8213.1 216.725 y=604.30 sol=garder cle=pont_1_0
pont_couvert_culee 13835.9 8260.9 36.7247 y=604.30 sol=garder cle=pont_1_1
pont_couvert_travee 13892.0 8219.1 216.725 y=604.30 sol=garder cle=pont_1_2
pont_couvert_travee 13876.0 8231.0 216.725 y=604.30 sol=garder cle=pont_1_3
pont_couvert_travee 13860.0 8243.0 216.725 y=604.30 sol=garder cle=pont_1_4
pont_couvert_travee 13844.0 8254.9 216.725 y=604.30 sol=garder cle=pont_1_5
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
panneau_0|Brasillon|9600
panneau_1|Croquevase|9600
panneau_2|Brasillon|7400
panneau_3|Brasillon|5200
panneau_4|Brasillon|3100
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
15083.14 436.86 9127.17 14.00 13.49 28.00 282.93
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
17261 16613 6
17255 16582 6
17246 16551 6
17235 16521 6
17223 16492 6
17211 16462 6
17202 16431 6
17196 16400 6
17186 16370 6
17168 16343 6
17150 16317 6
17136 16288 6
17131 16256 6
17129 16225 6
17129 16193 6
17131 16161 6
17133 16129 6
17129 16097 6
17117 16067 6
17104 16038 6
17096 16007 6
17092 15976 6
17087 15944 6
17081 15913 6
17076 15881 6
17075 15849 6
17077 15817 6
17080 15785 6
17084 15754 6
17091 15722 6
17095 15691 6
17092 15659 6
17083 15629 6
17075 15598 6
17075 15566 6
17078 15534 6
17079 15502 6
17078 15470 6
17079 15438 6
17082 15406 6
17084 15374 6
17083 15342 6
17084 15310 6
17090 15279 6
17093 15247 6
17088 15215 6
17078 15185 6
17071 15154 6
17071 15122 6
17075 15090 6
17079 15058 6
17083 15027 6
17088 14995 6
17092 14963 6
17089 14932 6
17082 14900 6
17080 14868 6
17083 14837 6
17085 14805 6
17082 14773 6
17076 14742 6
17074 14710 6
17076 14678 6
17078 14646 6
17081 14614 6
17087 14583 6
17094 14551 6
17095 14519 6
17088 14488 6
17078 14458 6
17073 14426 6
17075 14395 6
17078 14363 6
17079 14331 6
17079 14299 6
17082 14267 6
17085 14235 6
17084 14203 6
17082 14171 6
17085 14139 6
17089 14107 6
17087 14076 6
17074 14047 6
17057 14019 6
17044 13990 6
17036 13959 6
17030 13928 6
17025 13896 6
17024 13864 6
17023 13832 6
17015 13801 6
17001 13773 6
16990 13743 6
16987 13711 6
16989 13679 6
16987 13647 6
16982 13615 6
16979 13584 6
16980 13552 6
16983 13520 6
16985 13488 6
16989 13456 6
16996 13425 6
17000 13393 6
16995 13362 6
16985 13332 6
16977 13301 6
16976 13269 6
16976 13237 6
16972 13205 6
16964 13174 6
16956 13143 6
16946 13113 6
16929 13085 6
16910 13060 6
16893 13033 6
16876 13006 6
16854 12983 6
16826 12966 6
16798 12951 6
16773 12931 6
16751 12908 6
16729 12884 6
16708 12861 6
16689 12835 6
16669 12810 6
16645 12789 6
16617 12774 6
16588 12760 6
16563 12740 6
16541 12718 6
16516 12697 6
16490 12679 6
16465 12659 6
16444 12635 6
16424 12609 6
16405 12584 6
16390 12556 6
16379 12526 6
16366 12496 6
16347 12471 6
16325 12447 6
16309 12420 6
16300 12389 6
16295 12358 6
16291 12326 6
16291 12294 6
16294 12262 6
16295 12230 6
16292 12199 6
16288 12167 6
16289 12135 6
16295 12103 6
16295 12072 6
16289 12040 6
16284 12009 6
16285 11977 6
16289 11945 6
16296 11914 6
16307 11884 6
16316 11853 6
16315 11822 6
16305 11791 6
16299 11760 6
16301 11728 6
16302 11696 6
16298 11664 6
16295 11633 6
16296 11601 6
16297 11569 6
16302 11537 6
16313 11507 6
16321 11476 6
16316 11445 6
16307 11414 6
16304 11382 6
16309 11351 6
16316 11319 6
16323 11288 6
16333 11258 6
16343 11227 6
16348 11196 6
16347 11164 6
16347 11132 6
16351 11100 6
16356 11069 6
16354 11037 6
16347 11006 6
16341 10974 6
16341 10942 6
16343 10911 6
16346 10879 6
16350 10847 6
16358 10816 6
16363 10784 6
16360 10753 6
16351 10722 6
16342 10691 6
16339 10659 6
16336 10628 6
16328 10597 6
16317 10567 6
16310 10536 6
16306 10504 6
16304 10472 6
16302 10440 6
16306 10408 6
16312 10377 6
16314 10345 6
16307 10314 6
16297 10284 6
16291 10252 6
16291 10220 6
16291 10188 6
16290 10156 6
16288 10124 6
16285 10093 6
16276 10062 6
16259 10035 6
16242 10008 6
16229 9979 6
16218 9949 6
16204 9920 6
16184 9895 6
16163 9871 6
16146 9844 6
16131 9815 6
16116 9787 6
16101 9759 6
16088 9730 6
16073 9702 6
16051 9679 6
16024 9662 6
15997 9644 6
15976 9620 6
15956 9595 6
15936 9571 6
15914 9547 6
15894 9522 6
15873 9498 6
15852 9474 6
15830 9451 6
15807 9428 6
15786 9404 6
15763 9382 6
15738 9362 6
15711 9345 6
15685 9327 6
15659 9307 6
15634 9287 6
15610 9266 6
15588 9243 6
15568 9218 6
15548 9193 6
15521 9175 6
15494 9159 6
15468 9140 6
15445 9118 6
15419 9100 6
15389 9088 6
15359 9077 6
15330 9063 6
15303 9046 6
15274 9032 6
15246 9017 6
15216 9007 6
15186 9015 6
15168 9041 6
15158 9071 6
15139 9096 6
15112 9114 6
15083 9127 6
15052 9133 6
15020 9135 6
14988 9134 6
14956 9130 6
14931 9113 6
14932 9082 6
14931 9051 6
14928 9019 6
14927 8987 6
14920 8956 6
14914 8924 6
14904 8894 6
14885 8868 6
14860 8848 6
14838 8826 6
14816 8802 6
14789 8785 6
14760 8772 6
14732 8756 6
14705 8739 6
14678 8722 6
14652 8703 6
14631 8680 6
14612 8654 6
14587 8634 6
14559 8618 6
14533 8601 6
14509 8579 6
14486 8556 6
14463 8534 6
14439 8513 6
14414 8493 6
14390 8473 6
14364 8454 6
14337 8436 6
14311 8418 6
14286 8398 6
14260 8379 6
14232 8364 6
14202 8352 6
14173 8339 6
14145 8323 6
14117 8307 6
14090 8290 6
14064 8272 6
14037 8254 6
14010 8238 6
13980 8227 6
13949 8220 6
13917 8217 6
13886 8226 6
13860 8244 6
13837 8266 6
13814 8289 6
13789 8309 6
13761 8324 6
13733 8339 6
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
