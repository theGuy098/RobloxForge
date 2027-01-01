-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_corniche_des_brisants"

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
borne_pierre -27876.8 2179.8 305.9 y=45.80 sol=garder cle=borne_2
borne_pierre -27549.6 2537.8 142.7 y=49.00 sol=garder cle=borne_3
borne_pierre -27494.6 2985.9 325.5 y=79.92 sol=garder cle=borne_4
borne_pierre -27088.1 3190.6 95.8 y=44.07 sol=garder cle=borne_5
borne_pierre -27279.3 3619.2 238.4 y=48.53 sol=garder cle=borne_6
borne_pierre -27289.6 4069.4 88.1 y=33.83 sol=garder cle=borne_7
borne_pierre -27232.0 4554.7 302.4 y=16.50 sol=garder cle=borne_8
borne_pierre -27082.1 5022.3 94.9 y=4.03 sol=garder cle=borne_9
borne_pierre -26925.4 5490.8 289.4 y=0.76 sol=garder cle=borne_10
borne_pierre -26740.3 5949.3 109.6 y=5.27 sol=garder cle=borne_11
borne_pierre -26500.4 6381.8 296.7 y=11.08 sol=garder cle=borne_12
borne_pierre -26369.2 6846.4 87.9 y=36.21 sol=garder cle=borne_13
borne_pierre -26179.0 7301.8 300.7 y=51.56 sol=garder cle=borne_14
borne_pierre -25905.4 7709.6 153.3 y=34.18 sol=garder cle=borne_15
borne_pierre -25729.0 8157.4 260.2 y=15.55 sol=garder cle=borne_16
borne_pierre -25758.2 8650.6 90.8 y=15.21 sol=garder cle=borne_17
borne_pierre -25734.2 9145.1 263.4 y=17.62 sol=garder cle=borne_18
borne_pierre -25753.5 9636.5 85.5 y=14.96 sol=garder cle=borne_19
borne_pierre -25740.9 10133.5 262.8 y=17.49 sol=garder cle=borne_20
borne_pierre -25767.5 10628.4 92.7 y=13.64 sol=garder cle=borne_21
borne_pierre -25589.0 11082.8 313 y=11.08 sol=garder cle=borne_22
lanterne_bois -27902.3 2128.0 292.7 y=45.08 sol=garder cle=lampe_0
lanterne_bois -27891.4 2190.3 125.9 y=45.54 sol=garder cle=lampe_1
lanterne_bois -27835.9 2220.7 317.9 y=47.34 sol=garder cle=lampe_2
lanterne_bois -27816.4 2279.0 110.5 y=48.41 sol=garder cle=lampe_3
lanterne_bois -27780.1 2328.3 297.7 y=49.42 sol=garder cle=lampe_4
lanterne_bois -27761.0 2387.1 126.9 y=50.44 sol=garder cle=lampe_5
lanterne_bois -27708.2 2418.5 323.7 y=52.21 sol=garder cle=lampe_6
lanterne_bois -27665.1 2462.0 150.3 y=52.92 sol=garder cle=lampe_7
lanterne_bois -27607.9 2484.0 322.4 y=52.58 sol=garder cle=lampe_8
lanterne_bois -27564.7 2527.6 153.6 y=50.17 sol=garder cle=lampe_9
lanterne_bois -27515.2 2561.5 284 y=48.75 sol=garder cle=lampe_10
lanterne_bois -27534.2 2622.4 84 y=52.79 sol=garder cle=lampe_11
lanterne_bois -27525.4 2684.3 258.9 y=58.06 sol=garder cle=lampe_12
lanterne_bois -25629.9 11065.4 128.6 y=11.03 sol=garder cle=lampe_13
lanterne_bois -25576.2 11099.4 306.7 y=10.28 sol=garder cle=lampe_14
lanterne_bois -25568.0 11161.7 105.4 y=9.31 sol=garder cle=lampe_15
lanterne_bois -25533.7 11213.8 289.2 y=7.53 sol=garder cle=lampe_16
lanterne_bois -25532.1 11276.3 106.3 y=5.43 sol=garder cle=lampe_17
lanterne_bois -25492.0 11324.1 299.9 y=4.22 sol=garder cle=lampe_18
lanterne_bois -25486.6 11384.6 94.9 y=3.48 sol=garder cle=lampe_19
lanterne_bois -25469.0 11443.0 275.3 y=3.19 sol=garder cle=lampe_20
lanterne_bois -25467.9 11504.0 111.2 y=3.08 sol=garder cle=lampe_21
poteau_indicateur -27895.8 2125.3 292.7 y=46.23 sol=garder cle=panneau_0
poteau_indicateur -25475.8 11503.0 111.8 y=3.06 sol=garder cle=panneau_1
tente_toile_b -27352.4 3671.5 55.8 y=46.25 sol=garder cle=halte_0_0
foyer_marmite -27345.0 3676.5 55.8 y=48.78 sol=garder cle=halte_0_1
banc_bois -27338.5 3668.8 55.8 y=48.51 sol=garder cle=halte_0_2
tas_de_bois -27358.1 3683.3 55.8 y=47.06 sol=garder cle=halte_0_3
poteau_indicateur -27288.3 3594.2 55.7 y=46.95 sol=garder cle=panneau_2
tente_toile_b -26913.2 5635.9 127.8 y=1.14 sol=garder cle=halte_1_0
foyer_marmite -26906.1 5630.4 127.8 y=1.16 sol=garder cle=halte_1_1
banc_bois -26911.4 5621.9 127.8 y=0.98 sol=garder cle=halte_1_2
tas_de_bois -26903.6 5644.9 127.8 y=1.34 sol=garder cle=halte_1_3
abreuvoir -26918.2 5624.6 127.8 y=0.85 sol=garder cle=halte_1_4
charrette -26895.7 5638.8 127.8 y=1.65 sol=garder cle=halte_1_5
tonneaux_caisses -26924.3 5628.1 127.8 y=0.73 sol=garder cle=halte_1_6
lanterne_bois -26899.6 5635.5 127.8 y=1.32 sol=garder cle=halte_1_7
poteau_indicateur -26918.4 5585.7 109.6 y=1.00 sol=garder cle=panneau_3
tente_toile_b -26084.2 7523.7 115.6 y=50.43 sol=garder cle=halte_2_0
foyer_marmite -26076.1 7519.8 115.6 y=51.70 sol=garder cle=halte_2_1
banc_bois -26079.5 7510.4 115.6 y=51.90 sol=garder cle=halte_2_2
tas_de_bois -26076.8 7534.6 115.6 y=49.66 sol=garder cle=halte_2_3
poteau_indicateur -26094.9 7486.2 122.4 y=51.74 sol=garder cle=panneau_4
tente_toile_b -25775.0 9497.6 102.9 y=15.26 sol=garder cle=halte_3_0
foyer_marmite -25766.2 9495.5 102.9 y=15.25 sol=garder cle=halte_3_1
banc_bois -25767.5 9485.6 102.9 y=15.99 sol=garder cle=halte_3_2
tas_de_bois -25770.1 9509.8 102.9 y=15.26 sol=garder cle=halte_3_3
poteau_indicateur -25769.6 9452.4 85.9 y=16.64 sol=garder cle=panneau_5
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
panneau_0|Anse-aux-Mouettes|11000
panneau_1|Port-de-Mareval|12000
panneau_2|Anse-aux-Mouettes|8900
panneau_3|Anse-aux-Mouettes|6800
panneau_4|Anse-aux-Mouettes|4700
panneau_5|Anse-aux-Mouettes|2600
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
-27450 998 6
-27478 1014 6
-27506 1029 6
-27534 1045 6
-27558 1066 6
-27583 1086 6
-27610 1103 6
-27636 1122 6
-27660 1143 6
-27683 1165 6
-27708 1185 6
-27730 1208 6
-27746 1236 6
-27760 1264 6
-27780 1290 6
-27806 1309 6
-27833 1325 6
-27858 1345 6
-27882 1367 6
-27905 1388 6
-27929 1410 6
-27950 1434 6
-27969 1460 6
-27991 1483 6
-28014 1505 6
-28034 1529 6
-28045 1559 6
-28050 1591 6
-28057 1622 6
-28067 1653 6
-28071 1684 6
-28069 1716 6
-28065 1748 6
-28058 1779 6
-28046 1809 6
-28030 1837 6
-28017 1866 6
-28010 1897 6
-28003 1928 6
-27991 1957 6
-27974 1985 6
-27960 2013 6
-27949 2044 6
-27937 2073 6
-27923 2102 6
-27910 2131 6
-27898 2161 6
-27882 2189 6
-27860 2211 6
-27836 2232 6
-27816 2258 6
-27805 2287 6
-27794 2318 6
-27780 2346 6
-27761 2372 6
-27742 2398 6
-27720 2421 6
-27693 2438 6
-27664 2453 6
-27638 2470 6
-27613 2491 6
-27586 2508 6
-27557 2522 6
-27533 2542 6
-27522 2571 6
-27524 2603 6
-27527 2635 6
-27531 2667 6
-27537 2698 6
-27541 2730 6
-27541 2762 6
-27542 2794 6
-27551 2825 6
-27565 2854 6
-27570 2885 6
-27560 2915 6
-27544 2943 6
-27526 2969 6
-27503 2991 6
-27476 3007 6
-27446 3020 6
-27416 3030 6
-27384 3032 6
-27353 3026 6
-27322 3018 6
-27290 3020 6
-27261 3031 6
-27233 3047 6
-27205 3062 6
-27178 3080 6
-27153 3100 6
-27129 3120 6
-27104 3141 6
-27085 3167 6
-27078 3198 6
-27078 3230 6
-27076 3262 6
-27075 3293 6
-27080 3325 6
-27094 3353 6
-27115 3378 6
-27138 3400 6
-27164 3419 6
-27188 3439 6
-27205 3466 6
-27214 3497 6
-27224 3527 6
-27241 3554 6
-27262 3578 6
-27281 3604 6
-27298 3631 6
-27316 3658 6
-27335 3683 6
-27350 3712 6
-27357 3743 6
-27361 3774 6
-27360 3806 6
-27350 3836 6
-27330 3861 6
-27307 3884 6
-27291 3911 6
-27283 3942 6
-27280 3974 6
-27278 4006 6
-27279 4038 6
-27280 4070 6
-27278 4102 6
-27271 4133 6
-27265 4164 6
-27266 4196 6
-27270 4228 6
-27271 4260 6
-27266 4291 6
-27262 4323 6
-27264 4355 6
-27269 4387 6
-27271 4418 6
-27271 4450 6
-27269 4482 6
-27264 4514 6
-27251 4543 6
-27234 4570 6
-27221 4599 6
-27217 4631 6
-27218 4663 6
-27214 4695 6
-27206 4726 6
-27198 4757 6
-27190 4788 6
-27177 4817 6
-27161 4845 6
-27148 4874 6
-27137 4904 6
-27123 4933 6
-27104 4958 6
-27085 4984 6
-27074 5014 6
-27072 5045 6
-27073 5077 6
-27070 5109 6
-27064 5141 6
-27056 5172 6
-27044 5201 6
-27026 5228 6
-27008 5254 6
-26996 5284 6
-26991 5315 6
-26983 5346 6
-26971 5376 6
-26959 5405 6
-26950 5436 6
-26943 5467 6
-26933 5498 6
-26922 5528 6
-26914 5559 6
-26905 5589 6
-26889 5617 6
-26868 5642 6
-26851 5668 6
-26840 5698 6
-26833 5730 6
-26822 5760 6
-26809 5789 6
-26796 5818 6
-26784 5848 6
-26769 5876 6
-26752 5903 6
-26737 5931 6
-26726 5961 6
-26713 5990 6
-26693 6016 6
-26672 6039 6
-26655 6066 6
-26645 6097 6
-26637 6128 6
-26627 6158 6
-26616 6188 6
-26605 6218 6
-26590 6247 6
-26570 6272 6
-26549 6295 6
-26532 6322 6
-26521 6352 6
-26511 6383 6
-26495 6410 6
-26478 6437 6
-26464 6466 6
-26453 6496 6
-26442 6526 6
-26429 6555 6
-26417 6585 6
-26407 6616 6
-26392 6644 6
-26373 6669 6
-26356 6696 6
-26349 6727 6
-26352 6759 6
-26357 6791 6
-26359 6823 6
-26360 6855 6
-26361 6887 6
-26358 6918 6
-26347 6949 6
-26334 6978 6
-26323 7008 6
-26313 7038 6
-26298 7066 6
-26277 7090 6
-26257 7116 6
-26245 7145 6
-26236 7176 6
-26227 7206 6
-26216 7236 6
-26205 7267 6
-26193 7296 6
-26175 7323 6
-26153 7346 6
-26133 7371 6
-26120 7400 6
-26110 7430 6
-26097 7459 6
-26081 7487 6
-26065 7515 6
-26052 7544 6
-26038 7572 6
-26020 7599 6
-26000 7624 6
-25980 7649 6
-25958 7672 6
-25930 7688 6
-25901 7701 6
-25875 7719 6
-25856 7745 6
-25842 7774 6
-25829 7803 6
-25815 7832 6
-25803 7861 6
-25791 7891 6
-25776 7919 6
-25760 7947 6
-25752 7978 6
-25751 8010 6
-25751 8042 6
-25744 8073 6
-25737 8104 6
-25736 8136 6
-25740 8168 6
-25746 8199 6
-25750 8231 6
-25754 8263 6
-25758 8294 6
-25756 8326 6
-25748 8357 6
-25738 8388 6
-25736 8419 6
-25741 8451 6
-25745 8483 6
-25744 8515 6
-25743 8547 6
-25745 8579 6
-25748 8610 6
-25749 8642 6
-25749 8674 6
-25752 8706 6
-25755 8738 6
-25752 8770 6
-25743 8800 6
-25734 8831 6
-25733 8863 6
-25739 8894 6
-25745 8926 6
-25748 8958 6
-25751 8989 6
-25755 9021 6
-25754 9053 6
-25748 9085 6
-25743 9116 6
-25744 9148 6
-25748 9180 6
-25747 9212 6
-25741 9243 6
-25736 9275 6
-25738 9307 6
-25744 9338 6
-25748 9370 6
-25751 9402 6
-25756 9433 6
-25758 9465 6
-25754 9497 6
-25743 9527 6
-25736 9558 6
-25737 9590 6
-25742 9621 6
-25745 9653 6
-25744 9685 6
-25745 9717 6
-25748 9749 6
-25750 9781 6
-25748 9813 6
-25749 9845 6
-25753 9877 6
-25755 9909 6
-25749 9940 6
-25739 9970 6
-25733 10002 6
-25735 10034 6
-25742 10065 6
-25746 10097 6
-25750 10128 6
-25754 10160 6
-25756 10192 6
-25752 10224 6
-25745 10255 6
-25741 10286 6
-25744 10318 6
-25748 10350 6
-25745 10382 6
-25739 10413 6
-25738 10445 6
-25742 10477 6
-25746 10509 6
-25749 10541 6
-25753 10572 6
-25758 10604 6
-25757 10636 6
-25749 10667 6
-25738 10697 6
-25733 10728 6
-25734 10760 6
-25735 10792 6
-25728 10824 6
-25718 10854 6
-25708 10884 6
-25696 10914 6
-25680 10942 6
-25665 10970 6
-25652 10999 6
-25642 11029 6
-25626 11057 6
-25604 11081 6
-25583 11104 6
-25568 11133 6
-25559 11163 6
-25550 11194 6
-25539 11224 6
-25529 11255 6
-25520 11285 6
-25507 11314 6
-25491 11342 6
-25480 11372 6
-25477 11404 6
-25478 11436 6
-25473 11467 6
-25461 11497 6
-25451 11528 6
-25446 11559 6
-25440 11591 6
-25433 11622 6
-25427 11653 6
-25422 11685 6
-25412 11715 6
-25395 11742 6
-25376 11768 6
-25362 11796 6
-25357 11828 6
-25353 11860 6
-25346 11891 6
-25338 11922 6
-25330 11953 6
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
