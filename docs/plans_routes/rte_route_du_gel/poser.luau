-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_du_gel"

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
borne_pierre -989.6 -11725.9 264.2 y=43.37 sol=garder cle=borne_1
borne_pierre -922.4 -12213.1 69.4 y=50.51 sol=garder cle=borne_2
borne_pierre -768.7 -12656.4 216.6 y=75.38 sol=garder cle=borne_3
borne_pierre -510.3 -13079.4 53.5 y=56.76 sol=garder cle=borne_4
borne_pierre -170.7 -13436.8 220.3 y=50.13 sol=garder cle=borne_5
borne_pierre 88.2 -13858.4 66.9 y=75.20 sol=garder cle=borne_6
borne_pierre 362.8 -14272.5 248.6 y=108.14 sol=garder cle=borne_7
borne_pierre 560.8 -14722.3 70 y=156.29 sol=garder cle=borne_8
borne_pierre 644.9 -15198.0 249.9 y=184.20 sol=garder cle=borne_9
borne_pierre 432.9 -15624.4 136.1 y=245.20 sol=garder cle=borne_10
borne_pierre 180.0 -16024.7 268.8 y=317.31 sol=garder cle=borne_11
borne_pierre 143.5 -16500.0 96.9 y=398.42 sol=garder cle=borne_12
borne_pierre 365.1 -16927.2 234.4 y=422.56 sol=garder cle=borne_13
borne_pierre 659.5 -17318.7 339.8 y=344.13 sol=garder cle=borne_14
borne_pierre 830.5 -17656.0 305 y=272.42 sol=garder cle=borne_15
borne_pierre 411.5 -17910.8 139.6 y=205.51 sol=garder cle=borne_16
borne_pierre 148.0 -18291.2 280.3 y=146.07 sol=garder cle=borne_17
borne_pierre 67.1 -18769.1 119.3 y=98.88 sol=garder cle=borne_18
borne_pierre -74.6 -19220.2 248.9 y=70.78 sol=garder cle=borne_19
borne_pierre -52.5 -19708.3 92.5 y=70.55 sol=garder cle=borne_20
borne_pierre 17.8 -20179.6 228 y=79.86 sol=garder cle=borne_21
borne_pierre 327.9 -20561.4 55.6 y=60.85 sol=garder cle=borne_22
borne_pierre 726.9 -20857.7 211.9 y=41.37 sol=garder cle=borne_23
borne_pierre 1188.4 -21011.3 21.8 y=34.86 sol=garder cle=borne_24
borne_pierre 1669.2 -21130.1 186.4 y=25.08 sol=garder cle=borne_25
borne_pierre 2114.5 -21349.3 31.7 y=18.36 sol=garder cle=borne_26
borne_pierre 2548.6 -21581.2 204.9 y=29.09 sol=garder cle=borne_27
borne_pierre 2981.3 -21814.5 33.5 y=31.62 sol=garder cle=borne_28
borne_pierre 3390.7 -22086.5 213.3 y=14.53 sol=garder cle=borne_29
borne_pierre 3860.2 -22207.2 10.7 y=4.99 sol=garder cle=borne_30
borne_pierre 4347.3 -22125.4 151.4 y=5.51 sol=garder cle=borne_31
borne_pierre 4754.8 -21847.1 321.3 y=7.48 sol=garder cle=borne_32
borne_pierre 5145.1 -21543.7 140 y=31.98 sol=garder cle=borne_33
lanterne_bois -1010.0 -11686.7 92 y=44.01 sol=garder cle=lampe_0
lanterne_bois -988.8 -11746.1 265.8 y=43.03 sol=garder cle=lampe_1
lanterne_bois -997.8 -11808.6 72.8 y=42.16 sol=garder cle=lampe_2
lanterne_bois -959.9 -11859.5 252.6 y=41.89 sol=garder cle=lampe_3
lanterne_bois -974.4 -11919.7 100.3 y=42.52 sol=garder cle=lampe_4
lanterne_bois -965.4 -11980.7 270.5 y=43.79 sol=garder cle=lampe_5
lanterne_bois -979.1 -12041.2 85.5 y=45.43 sol=garder cle=lampe_6
lanterne_bois -950.8 -12095.8 247.8 y=47.10 sol=garder cle=lampe_7
lanterne_bois 4718.4 -21878.0 320.5 y=1.63 sol=garder cle=lampe_8
lanterne_bois 4743.6 -21833.0 141.3 y=7.16 sol=garder cle=lampe_9
lanterne_bois 4801.7 -21810.7 325.7 y=9.76 sol=garder cle=lampe_10
lanterne_bois 4847.2 -21768.7 159.1 y=12.27 sol=garder cle=lampe_11
lanterne_bois 4908.0 -21753.8 316.5 y=14.95 sol=garder cle=lampe_12
lanterne_bois 4933.6 -21695.5 132 y=16.72 sol=garder cle=lampe_13
lanterne_bois 4991.4 -21671.6 328.5 y=19.75 sol=garder cle=lampe_14
lanterne_bois 5030.5 -21622.8 141.6 y=23.12 sol=garder cle=lampe_15
lanterne_bois 5090.0 -21604.2 331.3 y=27.03 sol=garder cle=lampe_16
lanterne_bois 5130.5 -21557.4 139.9 y=30.74 sol=garder cle=lampe_17
lanterne_bois 5188.4 -21536.3 332 y=35.13 sol=garder cle=lampe_18
lanterne_bois 5234.3 -21496.3 148.2 y=39.16 sol=garder cle=lampe_19
lanterne_bois 5289.5 -21471.1 321 y=43.51 sol=garder cle=lampe_20
lanterne_bois 5336.6 -21431.5 171.4 y=47.96 sol=garder cle=lampe_21
poteau_indicateur -1012.7 -11678.3 93.5 y=44.09 sol=garder cle=panneau_0
poteau_indicateur 5357.4 -21426.7 177.8 y=49.42 sol=garder cle=panneau_1
abri_voyageur -188.0 -13408.2 221.1 y=49.12 sol=garder cle=halte_0_0
foyer_marmite -193.9 -13415.0 221.1 y=50.33 sol=garder cle=halte_0_1
banc_bois -202.1 -13409.2 221.1 y=50.27 sol=garder cle=halte_0_2
tas_de_bois -179.5 -13418.2 221.1 y=48.12 sol=garder cle=halte_0_3
poteau_indicateur -218.9 -13387.9 235.8 y=50.56 sol=garder cle=panneau_2
abri_voyageur 669.5 -15202.8 251.7 y=187.58 sol=garder cle=halte_1_0
foyer_marmite 660.9 -15205.6 251.7 y=186.89 sol=garder cle=halte_1_1
banc_bois 656.9 -15196.4 251.7 y=184.83 sol=garder cle=halte_1_2
tas_de_bois 671.7 -15215.7 251.7 y=188.12 sol=garder cle=halte_1_3
abreuvoir 662.9 -15192.3 251.7 y=184.79 sol=garder cle=halte_1_4
charrette 662.2 -15218.9 251.7 y=188.06 sol=garder cle=halte_1_5
tonneaux_caisses 669.2 -15189.2 251.7 y=184.37 sol=garder cle=halte_1_6
lanterne_bois 661.6 -15213.8 251.7 y=187.54 sol=garder cle=halte_1_7
poteau_indicateur 638.2 -15171.8 255.3 y=182.04 sol=garder cle=panneau_3
abri_voyageur 338.7 -16942.7 51 y=424.96 sol=garder cle=halte_2_0
foyer_marmite 345.7 -16937.0 51 y=423.78 sol=garder cle=halte_2_1
banc_bois 340.2 -16928.6 51 y=425.36 sol=garder cle=halte_2_2
tas_de_bois 348.4 -16951.6 51 y=423.87 sol=garder cle=halte_2_3
poteau_indicateur 375.9 -16942.3 248.4 y=420.30 sol=garder cle=panneau_4
abri_voyageur 97.3 -18390.5 78.4 y=132.99 sol=garder cle=halte_3_0
foyer_marmite 106.1 -18388.7 78.4 y=133.70 sol=garder cle=halte_3_1
banc_bois 105.0 -18378.7 78.4 y=135.28 sol=garder cle=halte_3_2
tas_de_bois 101.8 -18402.8 78.4 y=131.94 sol=garder cle=halte_3_3
poteau_indicateur 139.3 -18346.2 278.7 y=140.38 sol=garder cle=panneau_5
abri_voyageur 75.9 -20326.2 35.5 y=85.31 sol=garder cle=halte_4_0
foyer_marmite 81.2 -20318.9 35.5 y=84.32 sol=garder cle=halte_4_1
banc_bois 73.6 -20312.3 35.5 y=83.56 sol=garder cle=halte_4_2
tas_de_bois 87.7 -20332.1 35.5 y=85.08 sol=garder cle=halte_4_3
abreuvoir 67.9 -20316.8 35.5 y=84.57 sol=garder cle=halte_4_4
charrette 93.5 -20324.0 35.5 y=83.95 sol=garder cle=halte_4_5
tonneaux_caisses 63.0 -20321.9 35.5 y=85.02 sol=garder cle=halte_4_6
lanterne_bois 88.8 -20321.9 35.5 y=83.55 sol=garder cle=halte_4_7
poteau_indicateur 77.1 -20257.3 220.1 y=75.79 sol=garder cle=panneau_6
abri_voyageur 1840.6 -21206.3 210.7 y=21.22 sol=garder cle=halte_5_0
foyer_marmite 1836.0 -21214.1 210.7 y=20.69 sol=garder cle=halte_5_1
banc_bois 1826.9 -21209.8 210.7 y=21.02 sol=garder cle=halte_5_2
tas_de_bois 1850.8 -21214.7 210.7 y=20.30 sol=garder cle=halte_5_3
poteau_indicateur 1802.4 -21193.0 212.2 y=21.97 sol=garder cle=panneau_7
abri_voyageur 3599.1 -22159.1 196.6 y=6.87 sol=garder cle=halte_6_0
foyer_marmite 3596.5 -22167.7 196.6 y=8.74 sol=garder cle=halte_6_1
banc_bois 3586.7 -22165.8 196.6 y=8.94 sol=garder cle=halte_6_2
tas_de_bois 3611.0 -22164.7 196.6 y=6.86 sol=garder cle=halte_6_3
poteau_indicateur 3559.1 -22154.8 198.7 y=8.32 sol=garder cle=panneau_8
pont_couvert_culee 4657.4 -21919.0 318.698 y=4.70 sol=garder cle=pont_1_0
pont_couvert_culee 4732.6 -21853.0 138.698 y=4.70 sol=garder cle=pont_1_1
pont_couvert_travee 4665.0 -21912.4 318.698 y=4.70 sol=garder cle=pont_1_2
pont_couvert_travee 4680.0 -21899.2 318.698 y=4.70 sol=garder cle=pont_1_3
pont_couvert_travee 4695.0 -21886.0 318.698 y=4.70 sol=garder cle=pont_1_4
pont_couvert_travee 4710.0 -21872.8 318.698 y=4.70 sol=garder cle=pont_1_5
pont_couvert_travee 4725.0 -21859.6 318.698 y=4.70 sol=garder cle=pont_1_6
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
panneau_0|Vigile-sur-Neige|17000
panneau_1|Hautépine|17300
panneau_2|Vigile-sur-Neige|15000
panneau_3|Vigile-sur-Neige|12900
panneau_4|Vigile-sur-Neige|10900
panneau_5|Vigile-sur-Neige|8900
panneau_6|Vigile-sur-Neige|6800
panneau_7|Vigile-sur-Neige|4800
panneau_8|Vigile-sur-Neige|2700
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
-1003 -10737 6
-999 -10769 6
-996 -10801 6
-998 -10833 6
-999 -10865 6
-997 -10897 6
-997 -10929 6
-997 -10961 6
-993 -10992 6
-990 -11024 6
-991 -11056 6
-994 -11088 6
-992 -11120 6
-983 -11151 6
-975 -11182 6
-976 -11214 6
-981 -11245 6
-985 -11277 6
-986 -11309 6
-987 -11341 6
-988 -11373 6
-984 -11404 6
-974 -11435 6
-968 -11466 6
-969 -11498 6
-975 -11530 6
-979 -11561 6
-986 -11592 6
-994 -11623 6
-999 -11655 6
-1001 -11687 6
-1000 -11719 6
-997 -11751 6
-994 -11783 6
-987 -11814 6
-975 -11843 6
-965 -11874 6
-964 -11905 6
-969 -11937 6
-973 -11969 6
-973 -12001 6
-971 -12033 6
-968 -12064 6
-960 -12095 6
-946 -12124 6
-932 -12153 6
-922 -12183 6
-912 -12213 6
-898 -12242 6
-882 -12270 6
-872 -12300 6
-872 -12332 6
-877 -12364 6
-882 -12395 6
-884 -12427 6
-886 -12459 6
-884 -12491 6
-872 -12520 6
-853 -12547 6
-836 -12574 6
-824 -12603 6
-809 -12631 6
-787 -12654 6
-762 -12674 6
-739 -12696 6
-719 -12721 6
-700 -12747 6
-684 -12774 6
-670 -12803 6
-657 -12832 6
-637 -12858 6
-612 -12877 6
-589 -12899 6
-572 -12926 6
-562 -12956 6
-551 -12986 6
-537 -13015 6
-522 -13043 6
-505 -13071 6
-484 -13094 6
-459 -13114 6
-435 -13135 6
-415 -13160 6
-395 -13185 6
-371 -13206 6
-344 -13223 6
-319 -13244 6
-301 -13270 6
-285 -13298 6
-268 -13325 6
-252 -13352 6
-237 -13381 6
-219 -13407 6
-196 -13429 6
-171 -13449 6
-150 -13474 6
-136 -13502 6
-123 -13532 6
-106 -13559 6
-88 -13585 6
-72 -13613 6
-58 -13642 6
-43 -13670 6
-26 -13697 6
-12 -13725 6
3 -13754 6
23 -13779 6
48 -13798 6
73 -13818 6
92 -13844 6
104 -13873 6
115 -13903 6
130 -13932 6
145 -13960 6
161 -13988 6
180 -14014 6
202 -14036 6
224 -14060 6
241 -14087 6
256 -14115 6
275 -14140 6
298 -14163 6
319 -14187 6
333 -14216 6
343 -14246 6
354 -14276 6
365 -14306 6
376 -14336 6
391 -14364 6
413 -14388 6
436 -14409 6
455 -14435 6
465 -14465 6
472 -14496 6
482 -14527 6
495 -14556 6
507 -14586 6
521 -14615 6
537 -14642 6
553 -14670 6
563 -14700 6
574 -14730 6
590 -14758 6
607 -14785 6
618 -14815 6
618 -14847 6
612 -14878 6
608 -14910 6
605 -14942 6
602 -14974 6
602 -15006 6
607 -15037 6
617 -15068 6
623 -15099 6
623 -15131 6
625 -15163 6
633 -15194 6
643 -15224 6
647 -15256 6
645 -15288 6
640 -15319 6
632 -15350 6
619 -15379 6
603 -15407 6
592 -15437 6
584 -15468 6
571 -15497 6
550 -15521 6
526 -15542 6
504 -15566 6
483 -15590 6
460 -15612 6
437 -15634 6
415 -15658 6
394 -15682 6
369 -15701 6
340 -15714 6
314 -15733 6
295 -15759 6
276 -15784 6
252 -15806 6
232 -15830 6
217 -15859 6
204 -15888 6
200 -15920 6
197 -15951 6
181 -15979 6
171 -16009 6
171 -16041 6
173 -16073 6
170 -16105 6
164 -16136 6
158 -16168 6
149 -16198 6
144 -16229 6
154 -16260 6
167 -16289 6
164 -16320 6
154 -16351 6
140 -16379 6
146 -16410 6
155 -16440 6
166 -16468 6
153 -16497 6
168 -16520 6
190 -16540 6
204 -16569 6
211 -16600 6
214 -16632 6
219 -16664 6
225 -16695 6
228 -16727 6
235 -16758 6
252 -16785 6
276 -16806 6
297 -16830 6
311 -16859 6
324 -16888 6
342 -16915 6
362 -16939 6
375 -16968 6
401 -16986 6
418 -17012 6
425 -17043 6
437 -17073 6
451 -17102 6
465 -17131 6
484 -17156 6
509 -17177 6
534 -17197 6
555 -17221 6
573 -17247 6
593 -17272 6
618 -17291 6
645 -17309 6
674 -17300 6
697 -17279 6
726 -17270 6
747 -17292 6
764 -17320 6
778 -17348 6
791 -17378 6
804 -17407 6
817 -17436 6
822 -17468 6
820 -17500 6
821 -17531 6
831 -17562 6
842 -17591 6
838 -17623 6
823 -17651 6
803 -17675 6
779 -17697 6
754 -17717 6
733 -17741 6
717 -17769 6
696 -17792 6
668 -17807 6
640 -17823 6
613 -17841 6
585 -17855 6
555 -17867 6
525 -17879 6
495 -17890 6
464 -17896 6
434 -17906 6
409 -17926 6
386 -17948 6
358 -17965 6
330 -17979 6
303 -17996 6
276 -18014 6
250 -18032 6
228 -18056 6
210 -18082 6
189 -18106 6
166 -18129 6
150 -18156 6
150 -18187 6
153 -18219 6
147 -18250 6
140 -18282 6
134 -18313 6
128 -18344 6
127 -18376 6
134 -18407 6
141 -18439 6
140 -18471 6
134 -18502 6
130 -18534 6
131 -18566 6
130 -18598 6
126 -18629 6
122 -18661 6
117 -18693 6
108 -18723 6
91 -18750 6
74 -18777 6
62 -18807 6
52 -18837 6
38 -18866 6
18 -18891 6
-4 -18915 6
-23 -18940 6
-41 -18966 6
-60 -18992 6
-75 -19020 6
-83 -19051 6
-86 -19083 6
-91 -19115 6
-98 -19146 6
-98 -19178 6
-89 -19209 6
-78 -19239 6
-72 -19270 6
-73 -19302 6
-76 -19334 6
-82 -19365 6
-91 -19396 6
-96 -19427 6
-90 -19459 6
-75 -19487 6
-60 -19515 6
-51 -19546 6
-47 -19577 6
-43 -19609 6
-40 -19641 6
-40 -19673 6
-43 -19705 6
-43 -19737 6
-41 -19769 6
-43 -19801 6
-49 -19832 6
-52 -19864 6
-49 -19896 6
-44 -19927 6
-44 -19959 6
-50 -19990 6
-54 -20022 6
-53 -20054 6
-50 -20086 6
-42 -20117 6
-28 -20145 6
-6 -20169 6
16 -20192 6
34 -20218 6
51 -20245 6
73 -20269 6
99 -20287 6
124 -20307 6
145 -20332 6
163 -20357 6
182 -20383 6
199 -20411 6
213 -20439 6
232 -20465 6
257 -20485 6
284 -20501 6
310 -20521 6
329 -20546 6
348 -20572 6
370 -20595 6
393 -20617 6
415 -20641 6
438 -20662 6
465 -20680 6
491 -20698 6
514 -20720 6
536 -20744 6
560 -20764 6
589 -20778 6
619 -20791 6
645 -20808 6
670 -20829 6
695 -20848 6
722 -20866 6
749 -20882 6
779 -20894 6
811 -20898 6
843 -20896 6
874 -20899 6
904 -20910 6
934 -20922 6
965 -20928 6
997 -20928 6
1029 -20931 6
1060 -20938 6
1091 -20947 6
1121 -20958 6
1148 -20975 6
1174 -20993 6
1203 -21007 6
1235 -21012 6
1266 -21016 6
1297 -21024 6
1326 -21039 6
1355 -21051 6
1386 -21061 6
1416 -21072 6
1445 -21085 6
1475 -21096 6
1506 -21104 6
1537 -21112 6
1566 -21124 6
1596 -21135 6
1628 -21139 6
1660 -21139 6
1692 -21144 6
1721 -21158 6
1748 -21174 6
1776 -21190 6
1803 -21207 6
1830 -21224 6
1859 -21238 6
1890 -21245 6
1922 -21248 6
1953 -21256 6
1981 -21271 6
2008 -21288 6
2037 -21300 6
2067 -21312 6
2096 -21326 6
2123 -21343 6
2151 -21359 6
2179 -21374 6
2205 -21392 6
2231 -21412 6
2259 -21427 6
2290 -21433 6
2322 -21438 6
2352 -21449 6
2378 -21467 6
2403 -21487 6
2429 -21506 6
2453 -21526 6
2477 -21548 6
2502 -21568 6
2530 -21583 6
2559 -21597 6
2586 -21614 6
2612 -21633 6
2641 -21646 6
2672 -21653 6
2703 -21661 6
2732 -21675 6
2759 -21692 6
2786 -21710 6
2812 -21728 6
2837 -21748 6
2862 -21768 6
2891 -21780 6
2923 -21785 6
2954 -21791 6
2983 -21804 6
3010 -21822 6
3037 -21840 6
3063 -21857 6
3088 -21878 6
3110 -21901 6
3133 -21923 6
3156 -21945 6
3178 -21968 6
3198 -21993 6
3222 -22014 6
3251 -22027 6
3282 -22035 6
3312 -22046 6
3339 -22063 6
3365 -22081 6
3392 -22099 6
3418 -22117 6
3445 -22136 6
3473 -22150 6
3504 -22156 6
3536 -22160 6
3567 -22170 6
3597 -22180 6
3629 -22184 6
3660 -22180 6
3692 -22175 6
3724 -22176 6
3755 -22181 6
3787 -22185 6
3819 -22190 6
3850 -22196 6
3882 -22201 6
3914 -22204 6
3946 -22203 6
3978 -22202 6
4010 -22203 6
4041 -22203 6
4073 -22200 6
4105 -22196 6
4137 -22193 6
4169 -22188 6
4200 -22182 6
4231 -22174 6
4262 -22167 6
4293 -22159 6
4323 -22148 6
4352 -22134 6
4380 -22118 6
4409 -22104 6
4438 -22091 6
4466 -22077 6
4495 -22062 6
4523 -22047 6
4551 -22031 6
4576 -22011 6
4599 -21989 6
4621 -21965 6
4642 -21942 6
4663 -21918 6
4686 -21895 6
4710 -21874 6
4734 -21853 6
4758 -21832 6
4784 -21813 6
4810 -21795 6
4839 -21781 6
4869 -21769 6
4896 -21753 6
4918 -21730 6
4937 -21704 6
4960 -21682 6
4987 -21664 6
5014 -21647 6
5039 -21627 6
5065 -21609 6
5093 -21593 6
5120 -21576 6
5145 -21556 6
5171 -21537 6
5199 -21522 6
5228 -21509 6
5255 -21491 6
5278 -21470 6
5304 -21451 6
5334 -21441 6
5366 -21438 6
5398 -21439 6
5429 -21445 6
5459 -21456 6
5488 -21469 6
5519 -21479 6
5549 -21488 6
5577 -21504 6
5600 -21526 6
5621 -21550 6
5646 -21570 6
5671 -21590 6
5693 -21613 6
5711 -21640 6
5726 -21668 6
5740 -21696 6
5750 -21727 6
5758 -21758 6
5771 -21787 6
5792 -21811 6
5812 -21835 6
5826 -21864 6
5839 -21893 6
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
