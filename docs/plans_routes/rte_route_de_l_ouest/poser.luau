-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_de_l_ouest"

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
borne_pierre -4435.3 -661.2 352.8 y=109.32 sol=garder cle=borne_7
borne_pierre -4928.6 -622.0 183.3 y=101.06 sol=garder cle=borne_8
borne_pierre -5411.9 -593.7 341.1 y=102.78 sol=garder cle=borne_9
borne_pierre -5880.9 -750.2 151.8 y=110.52 sol=garder cle=borne_10
borne_pierre -6277.2 -1048.3 346.4 y=100.50 sol=garder cle=borne_11
borne_pierre -6653.4 -1359.8 131 y=97.35 sol=garder cle=borne_12
borne_pierre -7036.0 -1669.4 327.6 y=94.86 sol=garder cle=borne_13
borne_pierre -7515.4 -1775.5 173.8 y=83.46 sol=garder cle=borne_14
borne_pierre -8003.8 -1835.7 359.6 y=77.88 sol=garder cle=borne_15
borne_pierre -8499.0 -1863.8 153.3 y=70.19 sol=garder cle=borne_16
borne_pierre -8924.2 -2126.0 340.3 y=75.72 sol=garder cle=borne_17
borne_pierre -9402.7 -2242.8 174.2 y=62.13 sol=garder cle=borne_18
borne_pierre -9835.3 -2489.1 318.5 y=58.73 sol=garder cle=borne_19
borne_pierre -10272.6 -2725.0 150.9 y=57.51 sol=garder cle=borne_20
borne_pierre -10738.7 -2859.1 349.1 y=64.60 sol=garder cle=borne_21
borne_pierre -11200.2 -3017.0 156.9 y=62.98 sol=garder cle=borne_22
borne_pierre -11664.4 -3175.9 343.8 y=67.01 sol=garder cle=borne_23
borne_pierre -12159.1 -3170.1 197.9 y=56.30 sol=garder cle=borne_24
borne_pierre -12657.3 -3191.0 4.5 y=53.27 sol=garder cle=borne_25
borne_pierre -13153.4 -3174.6 173.4 y=53.41 sol=garder cle=borne_26
borne_pierre -13613.6 -3320.1 330.8 y=52.34 sol=garder cle=borne_27
borne_pierre -14089.8 -3415.9 173.7 y=52.72 sol=garder cle=borne_28
borne_pierre -14582.1 -3441.9 357.5 y=58.89 sol=garder cle=borne_29
borne_pierre -15079.5 -3427.1 172.8 y=62.74 sol=garder cle=borne_30
borne_pierre -15575.9 -3422.7 18.6 y=71.30 sol=garder cle=borne_31
borne_pierre -16064.9 -3381.8 182.9 y=76.53 sol=garder cle=borne_32
borne_pierre -16560.1 -3432.1 358.4 y=77.65 sol=garder cle=borne_33
borne_pierre -17039.5 -3503.0 151.6 y=104.62 sol=garder cle=borne_34
borne_pierre -17346.3 -3876.6 295.8 y=136.93 sol=garder cle=borne_35
borne_pierre -17627.3 -4245.0 148.5 y=134.63 sol=garder cle=borne_36
borne_pierre -17975.5 -4596.2 333.7 y=106.08 sol=garder cle=borne_37
borne_pierre -18184.5 -5020.4 88.8 y=119.54 sol=garder cle=borne_38
borne_pierre -18042.6 -5495.1 284.1 y=167.65 sol=garder cle=borne_39
borne_pierre -18390.3 -5845.1 137.3 y=225.99 sol=garder cle=borne_40
borne_pierre -18819.4 -6074.2 323.3 y=271.94 sol=garder cle=borne_41
borne_pierre -19307.1 -6166.1 164.4 y=274.03 sol=garder cle=borne_42
borne_pierre -19726.0 -6436.8 330.5 y=302.59 sol=garder cle=borne_43
borne_pierre -20195.2 -6572.4 184.1 y=286.15 sol=garder cle=borne_44
borne_pierre -20681.1 -6573.8 5.4 y=234.32 sol=garder cle=borne_45
borne_pierre -21097.9 -6347.1 255.8 y=161.30 sol=garder cle=borne_46
borne_pierre -21386.8 -5958.7 50.2 y=101.23 sol=garder cle=borne_47
borne_pierre -21690.6 -5565.2 227.9 y=96.25 sol=garder cle=borne_48
borne_pierre -22086.3 -5295.6 15.3 y=96.94 sol=garder cle=borne_49
borne_pierre -22366.2 -4920.8 251.1 y=85.90 sol=garder cle=borne_50
borne_pierre -22574.0 -4473.0 64.2 y=54.33 sol=garder cle=borne_51
borne_pierre -22692.8 -4000.9 238.1 y=41.71 sol=garder cle=borne_52
borne_pierre -22873.7 -3540.6 85 y=49.55 sol=garder cle=borne_53
borne_pierre -23167.7 -3156.0 188.1 y=53.35 sol=garder cle=borne_54
borne_pierre -23614.1 -2995.5 8.6 y=49.75 sol=garder cle=borne_55
borne_pierre -24048.8 -2769.3 224.4 y=48.18 sol=garder cle=borne_56
borne_pierre -24385.0 -2416.2 55.4 y=33.48 sol=garder cle=borne_57
borne_pierre -24581.3 -1971.1 267.1 y=26.63 sol=garder cle=borne_58
borne_pierre -24717.4 -1494.7 60.5 y=30.09 sol=garder cle=borne_59
borne_pierre -24968.0 -1065.3 225.4 y=30.27 sol=garder cle=borne_60
borne_pierre -25401.1 -819.8 25.9 y=32.65 sol=garder cle=borne_61
borne_pierre -25861.0 -667.6 196.6 y=33.56 sol=garder cle=borne_62
borne_pierre -26329.4 -515.3 12.3 y=16.79 sol=garder cle=borne_63
borne_pierre -26699.7 -191.2 226.5 y=19.67 sol=garder cle=borne_64
lanterne_bois -4287.5 -608.0 150.5 y=109.97 sol=garder cle=lampe_0
lanterne_bois -4336.2 -650.5 353.8 y=109.35 sol=garder cle=lampe_1
lanterne_bois -4398.9 -630.0 173 y=109.49 sol=garder cle=lampe_2
lanterne_bois -4456.0 -662.2 355.7 y=109.46 sol=garder cle=lampe_3
lanterne_bois -4519.0 -643.8 168.4 y=109.72 sol=garder cle=lampe_4
lanterne_bois -4574.1 -680.7 355 y=110.39 sol=garder cle=lampe_5
lanterne_bois -4631.9 -647.9 191.5 y=111.88 sol=garder cle=lampe_6
lanterne_bois -4691.2 -672.1 348 y=112.41 sol=garder cle=lampe_7
lanterne_bois -4752.9 -655.8 180.4 y=111.19 sol=garder cle=lampe_8
lanterne_bois -26519.6 -406.1 43.2 y=17.20 sol=garder cle=lampe_9
lanterne_bois -26542.4 -345.1 229.9 y=16.47 sol=garder cle=lampe_10
lanterne_bois -26602.3 -321.5 36.9 y=15.25 sol=garder cle=lampe_11
lanterne_bois -26631.6 -264.2 225.9 y=17.23 sol=garder cle=lampe_12
lanterne_bois -26690.0 -237.4 45.4 y=18.32 sol=garder cle=lampe_13
lanterne_bois -26712.0 -177.9 235 y=19.68 sol=garder cle=lampe_14
lanterne_bois -26757.6 -133.5 74.7 y=19.94 sol=garder cle=lampe_15
lanterne_bois -26759.1 -68.7 236.6 y=20.80 sol=garder cle=lampe_16
lanterne_bois -26815.2 -34.9 52.9 y=20.58 sol=garder cle=lampe_17
poteau_indicateur -4308.5 -615.5 158.1 y=109.71 sol=garder cle=panneau_0
poteau_indicateur -26805.6 -52.7 53.1 y=20.44 sol=garder cle=panneau_1
abri_voyageur -6179.6 -998.7 311.5 y=100.25 sol=garder cle=halte_0_0
foyer_marmite -6186.3 -992.7 311.5 y=101.66 sol=garder cle=halte_0_1
banc_bois -6180.4 -984.6 311.5 y=102.43 sol=garder cle=halte_0_2
tas_de_bois -6189.7 -1007.1 311.5 y=100.28 sol=garder cle=halte_0_3
poteau_indicateur -6159.9 -962.8 311.8 y=105.48 sol=garder cle=panneau_2
abri_voyageur -7959.2 -1853.1 351.8 y=77.56 sol=garder cle=halte_1_0
foyer_marmite -7960.4 -1844.2 351.8 y=77.79 sol=garder cle=halte_1_1
banc_bois -7950.7 -1841.8 351.8 y=78.35 sol=garder cle=halte_1_2
tas_de_bois -7972.3 -1853.0 351.8 y=77.19 sol=garder cle=halte_1_3
abreuvoir -7947.7 -1848.5 351.8 y=77.80 sol=garder cle=halte_1_4
charrette -7973.7 -1843.1 351.8 y=77.93 sol=garder cle=halte_1_5
tonneaux_caisses -7945.7 -1855.3 351.8 y=77.47 sol=garder cle=halte_1_6
lanterne_bois -7968.6 -1843.4 351.8 y=77.77 sol=garder cle=halte_1_7
poteau_indicateur -7925.6 -1831.6 4.8 y=79.75 sol=garder cle=panneau_3
abri_voyageur -9845.3 -2513.6 317.8 y=60.55 sol=garder cle=halte_2_0
foyer_marmite -9851.3 -2507.0 317.8 y=59.92 sol=garder cle=halte_2_1
banc_bois -9844.6 -2499.5 317.8 y=59.18 sol=garder cle=halte_2_2
tas_de_bois -9856.2 -2520.9 317.8 y=60.53 sol=garder cle=halte_2_3
poteau_indicateur -9822.2 -2480.6 320.5 y=58.87 sol=garder cle=panneau_4
abri_voyageur -11756.3 -3194.5 2.5 y=62.60 sol=garder cle=halte_3_0
foyer_marmite -11756.0 -3185.5 2.5 y=64.44 sol=garder cle=halte_3_1
banc_bois -11745.9 -3185.0 2.5 y=64.73 sol=garder cle=halte_3_2
tas_de_bois -11769.2 -3192.0 2.5 y=62.03 sol=garder cle=halte_3_3
poteau_indicateur -11714.7 -3186.4 357.6 y=65.82 sol=garder cle=panneau_5
abri_voyageur -13747.0 -3397.7 346.8 y=53.62 sol=garder cle=halte_4_0
foyer_marmite -13749.1 -3389.0 346.8 y=53.20 sol=garder cle=halte_4_1
banc_bois -13739.6 -3385.7 346.8 y=53.10 sol=garder cle=halte_4_2
tas_de_bois -13760.1 -3398.8 346.8 y=52.98 sol=garder cle=halte_4_3
abreuvoir -13736.0 -3392.1 346.8 y=53.50 sol=garder cle=halte_4_4
charrette -13762.4 -3389.0 346.8 y=52.96 sol=garder cle=halte_4_5
tonneaux_caisses -13733.4 -3398.6 346.8 y=53.92 sol=garder cle=halte_4_6
lanterne_bois -13757.3 -3388.9 346.8 y=53.01 sol=garder cle=halte_4_7
poteau_indicateur -13712.8 -3371.7 349.4 y=52.17 sol=garder cle=panneau_6
abri_voyageur -15783.6 -3384.4 172.5 y=75.44 sol=garder cle=halte_5_0
foyer_marmite -15782.5 -3393.3 172.5 y=76.45 sol=garder cle=halte_5_1
banc_bois -15772.4 -3393.0 172.5 y=76.13 sol=garder cle=halte_5_2
tas_de_bois -15796.3 -3388.1 172.5 y=76.38 sol=garder cle=halte_5_3
poteau_indicateur -15739.5 -3420.5 355.9 y=76.44 sol=garder cle=panneau_7
abri_voyageur -17414.0 -4144.3 310.7 y=154.11 sol=garder cle=halte_6_0
foyer_marmite -17420.8 -4138.4 310.7 y=151.11 sol=garder cle=halte_6_1
banc_bois -17415.0 -4130.2 310.7 y=151.85 sol=garder cle=halte_6_2
tas_de_bois -17424.0 -4152.8 310.7 y=152.89 sol=garder cle=halte_6_3
poteau_indicateur -17402.1 -4094.4 279.9 y=150.55 sol=garder cle=panneau_8
abri_voyageur -18230.1 -5767.8 298.7 y=208.68 sol=garder cle=halte_7_0
foyer_marmite -18238.0 -5763.5 298.7 y=208.03 sol=garder cle=halte_7_1
banc_bois -18234.1 -5754.2 298.7 y=206.70 sol=garder cle=halte_7_2
tas_de_bois -18238.1 -5778.3 298.7 y=210.08 sol=garder cle=halte_7_3
abreuvoir -18227.0 -5755.8 298.7 y=206.59 sol=garder cle=halte_7_4
charrette -18246.9 -5773.4 298.7 y=209.77 sol=garder cle=halte_7_5
tonneaux_caisses -18220.4 -5758.3 298.7 y=206.21 sol=garder cle=halte_7_6
lanterne_bois -18243.6 -5769.5 298.7 y=208.79 sol=garder cle=halte_7_7
poteau_indicateur -18225.9 -5728.6 310.5 y=204.71 sol=garder cle=panneau_9
abri_voyageur -20092.5 -6597.2 348.2 y=298.43 sol=garder cle=halte_8_0
foyer_marmite -20094.3 -6588.4 348.2 y=297.52 sol=garder cle=halte_8_1
banc_bois -20084.8 -6585.4 348.2 y=297.75 sol=garder cle=halte_8_2
tas_de_bois -20105.6 -6597.9 348.2 y=297.05 sol=garder cle=halte_8_3
poteau_indicateur -20055.1 -6580.4 348 y=298.66 sol=garder cle=panneau_10
abri_voyageur -21711.9 -5625.2 62.3 y=89.96 sol=garder cle=halte_9_0
foyer_marmite -21704.0 -5621.0 62.3 y=89.76 sol=garder cle=halte_9_1
banc_bois -21698.4 -5629.4 62.3 y=90.60 sol=garder cle=halte_9_2
tas_de_bois -21716.2 -5612.7 62.3 y=91.09 sol=garder cle=halte_9_3
poteau_indicateur -21668.3 -5651.7 45.9 y=95.26 sol=garder cle=panneau_11
abri_voyageur -22716.0 -3862.6 253.8 y=43.59 sol=garder cle=halte_10_0
foyer_marmite -22724.6 -3865.1 253.8 y=42.27 sol=garder cle=halte_10_1
banc_bois -22722.8 -3875.0 253.8 y=43.87 sol=garder cle=halte_10_2
tas_de_bois -22721.6 -3850.7 253.8 y=42.06 sol=garder cle=halte_10_3
abreuvoir -22715.5 -3875.0 253.8 y=44.43 sol=garder cle=halte_10_4
charrette -22731.2 -3853.5 253.8 y=42.25 sol=garder cle=halte_10_5
tonneaux_caisses -22708.5 -3874.0 253.8 y=44.54 sol=garder cle=halte_10_6
lanterne_bois -22728.8 -3858.0 253.8 y=42.20 sol=garder cle=halte_10_7
poteau_indicateur -22709.4 -4029.6 59.8 y=40.16 sol=garder cle=panneau_12
abri_voyageur -24242.7 -2601.3 244.5 y=45.55 sol=garder cle=halte_11_0
foyer_marmite -24250.9 -2605.1 244.5 y=42.45 sol=garder cle=halte_11_1
banc_bois -24247.5 -2614.6 244.5 y=41.98 sol=garder cle=halte_11_2
tas_de_bois -24250.1 -2590.4 244.5 y=44.14 sol=garder cle=halte_11_3
poteau_indicateur -24102.7 -2756.9 41.5 y=47.85 sol=garder cle=panneau_13
abri_voyageur -25106.3 -996.8 43 y=35.38 sol=garder cle=halte_12_0
foyer_marmite -25100.1 -990.2 43 y=34.20 sol=garder cle=halte_12_1
banc_bois -25092.1 -996.3 43 y=32.95 sol=garder cle=halte_12_2
tas_de_bois -25114.4 -986.4 43 y=35.75 sol=garder cle=halte_12_3
poteau_indicateur -25072.7 -1018.4 45.1 y=30.70 sol=garder cle=panneau_14
pont_couvert_culee -1979.0 -920.3 181.534 y=49.10 sol=garder cle=pont_0_0
pont_couvert_culee -2079.0 -917.7 1.53448 y=49.10 sol=garder cle=pont_0_1
pont_couvert_travee -1989.0 -920.1 181.534 y=49.10 sol=garder cle=pont_0_2
pont_couvert_travee -2009.0 -919.5 181.534 y=49.10 sol=garder cle=pont_0_3
pont_couvert_travee -2029.0 -919.0 181.534 y=49.10 sol=garder cle=pont_0_4
pont_couvert_travee -2049.0 -918.5 181.534 y=49.10 sol=garder cle=pont_0_5
pont_couvert_travee -2069.0 -917.9 181.534 y=49.10 sol=garder cle=pont_0_6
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
panneau_0|Port-de-Mareval|30100
panneau_1|Auréval|32700
panneau_2|Port-de-Mareval|28000
panneau_3|Port-de-Mareval|26000
panneau_4|Port-de-Mareval|23900
panneau_5|Port-de-Mareval|21800
panneau_6|Port-de-Mareval|19800
panneau_7|Port-de-Mareval|17700
panneau_8|Port-de-Mareval|15700
panneau_9|Port-de-Mareval|13600
panneau_10|Port-de-Mareval|11500
panneau_11|Port-de-Mareval|9500
panneau_12|Port-de-Mareval|7400
panneau_13|Port-de-Mareval|5300
panneau_14|Port-de-Mareval|3300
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
-1002 -994 10
-1029 -981 10
-1056 -997 10
-1084 -1014 10
-1113 -1026 10
-1145 -1030 10
-1177 -1029 10
-1208 -1022 10
-1237 -1008 10
-1267 -999 10
-1298 -992 10
-1330 -988 10
-1362 -992 10
-1394 -996 10
-1426 -996 10
-1458 -994 10
-1489 -998 10
-1520 -1008 10
-1550 -1018 10
-1581 -1025 10
-1613 -1029 10
-1645 -1030 10
-1676 -1021 10
-1703 -1005 10
-1730 -987 10
-1760 -976 10
-1791 -972 10
-1823 -965 10
-1853 -954 10
-1882 -942 10
-1913 -934 10
-1944 -926 10
-1975 -920 10
-2007 -919 10
-2039 -918 10
-2071 -913 10
-2100 -900 10
-2120 -875 10
-2143 -854 10
-2170 -836 10
-2195 -816 10
-2218 -794 10
-2240 -771 10
-2261 -747 10
-2278 -719 10
-2290 -690 10
-2303 -661 10
-2322 -635 10
-2342 -610 10
-2360 -583 10
-2375 -555 10
-2392 -528 10
-2413 -504 10
-2434 -480 10
-2452 -454 10
-2470 -427 10
-2489 -401 10
-2505 -374 10
-2515 -343 10
-2524 -313 10
-2539 -284 10
-2561 -262 10
-2587 -243 10
-2613 -224 10
-2640 -206 10
-2668 -192 10
-2697 -178 10
-2725 -162 10
-2753 -146 10
-2783 -136 10
-2814 -131 10
-2846 -125 10
-2876 -115 10
-2907 -107 10
-2939 -107 10
-2970 -114 10
-3002 -120 10
-3034 -123 10
-3065 -127 10
-3097 -129 10
-3129 -126 10
-3160 -118 10
-3192 -113 10
-3223 -118 10
-3253 -128 10
-3284 -138 10
-3315 -146 10
-3345 -157 10
-3372 -173 10
-3399 -191 10
-3427 -207 10
-3455 -222 10
-3482 -240 10
-3510 -254 10
-3541 -263 10
-3573 -267 10
-3603 -276 10
-3631 -292 10
-3656 -313 10
-3682 -331 10
-3709 -347 10
-3737 -363 10
-3765 -379 10
-3794 -392 10
-3824 -402 10
-3854 -415 10
-3881 -432 10
-3909 -447 10
-3939 -457 10
-3970 -465 10
-4000 -476 10
-4026 -494 10
-4051 -514 10
-4078 -532 10
-4105 -550 10
-4132 -567 10
-4160 -581 10
-4191 -588 10
-4223 -593 10
-4253 -603 10
-4281 -619 10
-4310 -632 10
-4342 -638 10
-4374 -640 10
-4405 -643 10
-4437 -648 10
-4469 -651 10
-4501 -653 10
-4532 -660 10
-4563 -667 10
-4595 -668 10
-4627 -662 10
-4658 -657 10
-4690 -659 10
-4721 -666 10
-4753 -668 10
-4785 -666 10
-4817 -661 10
-4848 -655 10
-4879 -647 10
-4910 -638 10
-4941 -635 10
-4973 -637 10
-5005 -634 10
-5035 -623 10
-5065 -611 10
-5096 -605 10
-5128 -606 10
-5160 -605 10
-5192 -602 10
-5224 -598 10
-5255 -593 10
-5286 -584 10
-5315 -572 10
-5347 -565 10
-5378 -569 10
-5409 -578 10
-5439 -589 10
-5469 -600 10
-5497 -616 10
-5525 -631 10
-5555 -641 10
-5587 -645 10
-5618 -652 10
-5649 -660 10
-5681 -665 10
-5712 -670 10
-5742 -681 10
-5768 -700 10
-5793 -720 10
-5821 -735 10
-5850 -749 10
-5878 -764 10
-5907 -777 10
-5938 -787 10
-5968 -797 10
-5996 -812 10
-6022 -831 10
-6049 -848 10
-6078 -861 10
-6106 -878 10
-6128 -900 10
-6148 -925 10
-6169 -949 10
-6190 -973 10
-6212 -997 10
-6236 -1018 10
-6265 -1031 10
-6296 -1039 10
-6326 -1051 10
-6351 -1070 10
-6372 -1095 10
-6393 -1118 10
-6417 -1140 10
-6439 -1163 10
-6459 -1187 10
-6481 -1211 10
-6505 -1233 10
-6526 -1256 10
-6545 -1283 10
-6565 -1307 10
-6589 -1328 10
-6616 -1345 10
-6641 -1366 10
-6660 -1391 10
-6681 -1415 10
-6704 -1437 10
-6729 -1457 10
-6755 -1476 10
-6783 -1492 10
-6812 -1504 10
-6841 -1518 10
-6866 -1537 10
-6888 -1561 10
-6913 -1581 10
-6941 -1596 10
-6970 -1609 10
-6997 -1626 10
-7023 -1645 10
-7050 -1662 10
-7077 -1679 10
-7104 -1697 10
-7131 -1713 10
-7162 -1723 10
-7193 -1726 10
-7225 -1731 10
-7255 -1743 10
-7283 -1758 10
-7312 -1771 10
-7343 -1778 10
-7375 -1784 10
-7406 -1789 10
-7438 -1790 10
-7470 -1788 10
-7502 -1788 10
-7534 -1792 10
-7566 -1794 10
-7597 -1791 10
-7629 -1786 10
-7661 -1788 10
-7691 -1799 10
-7720 -1811 10
-7751 -1820 10
-7782 -1827 10
-7814 -1831 10
-7846 -1832 10
-7877 -1826 10
-7908 -1818 10
-7940 -1816 10
-7972 -1820 10
-8004 -1822 10
-8036 -1820 10
-8068 -1816 10
-8100 -1816 10
-8131 -1820 10
-8163 -1824 10
-8195 -1827 10
-8226 -1832 10
-8258 -1838 10
-8290 -1839 10
-8321 -1834 10
-8353 -1830 10
-8385 -1834 10
-8415 -1845 10
-8445 -1856 10
-8475 -1868 10
-8504 -1881 10
-8531 -1897 10
-8560 -1911 10
-8590 -1923 10
-8619 -1937 10
-8645 -1955 10
-8671 -1973 10
-8701 -1986 10
-8732 -1993 10
-8762 -2004 10
-8789 -2021 10
-8814 -2040 10
-8840 -2059 10
-8867 -2077 10
-8893 -2095 10
-8921 -2110 10
-8952 -2119 10
-8983 -2125 10
-9014 -2136 10
-9041 -2152 10
-9068 -2170 10
-9097 -2183 10
-9127 -2193 10
-9157 -2205 10
-9186 -2218 10
-9217 -2227 10
-9248 -2233 10
-9279 -2240 10
-9310 -2250 10
-9341 -2255 10
-9373 -2255 10
-9405 -2257 10
-9435 -2267 10
-9462 -2284 10
-9489 -2302 10
-9517 -2318 10
-9544 -2335 10
-9571 -2352 10
-9600 -2366 10
-9630 -2377 10
-9660 -2388 10
-9687 -2404 10
-9714 -2421 10
-9744 -2434 10
-9775 -2442 10
-9805 -2452 10
-9832 -2469 10
-9856 -2490 10
-9880 -2511 10
-9904 -2533 10
-9926 -2555 10
-9951 -2576 10
-9979 -2590 10
-10010 -2599 10
-10040 -2610 10
-10067 -2626 10
-10093 -2645 10
-10121 -2660 10
-10151 -2673 10
-10180 -2687 10
-10207 -2704 10
-10234 -2720 10
-10263 -2735 10
-10290 -2751 10
-10316 -2769 10
-10345 -2784 10
-10376 -2792 10
-10407 -2795 10
-10438 -2803 10
-10467 -2817 10
-10496 -2830 10
-10527 -2838 10
-10559 -2844 10
-10590 -2849 10
-10622 -2850 10
-10654 -2846 10
-10686 -2841 10
-10718 -2842 10
-10749 -2847 10
-10781 -2851 10
-10813 -2852 10
-10845 -2856 10
-10874 -2867 10
-10901 -2885 10
-10928 -2903 10
-10954 -2920 10
-10980 -2939 10
-11007 -2956 10
-11037 -2968 10
-11068 -2973 10
-11100 -2979 10
-11129 -2992 10
-11156 -3009 10
-11184 -3025 10
-11213 -3037 10
-11243 -3050 10
-11271 -3064 10
-11301 -3077 10
-11331 -3085 10
-11363 -3092 10
-11393 -3101 10
-11425 -3107 10
-11457 -3105 10
-11489 -3101 10
-11520 -3103 10
-11550 -3115 10
-11578 -3130 10
-11608 -3143 10
-11638 -3153 10
-11668 -3163 10
-11699 -3170 10
-11731 -3171 10
-11763 -3169 10
-11795 -3172 10
-11827 -3178 10
-11858 -3180 10
-11890 -3175 10
-11922 -3170 10
-11954 -3169 10
-11985 -3174 10
-12017 -3178 10
-12049 -3181 10
-12080 -3186 10
-12112 -3190 10
-12144 -3188 10
-12175 -3179 10
-12205 -3170 10
-12237 -3168 10
-12269 -3173 10
-12300 -3177 10
-12332 -3178 10
-12364 -3181 10
-12396 -3186 10
-12428 -3190 10
-12460 -3191 10
-12491 -3191 10
-12523 -3196 10
-12555 -3199 10
-12587 -3195 10
-12617 -3186 10
-12648 -3178 10
-12680 -3179 10
-12712 -3184 10
-12743 -3189 10
-12775 -3192 10
-12807 -3197 10
-12839 -3200 10
-12870 -3198 10
-12902 -3191 10
-12933 -3186 10
-12965 -3188 10
-12997 -3191 10
-13029 -3190 10
-13060 -3185 10
-13092 -3182 10
-13124 -3184 10
-13156 -3188 10
-13188 -3191 10
-13220 -3195 10
-13251 -3201 10
-13283 -3203 10
-13314 -3197 10
-13345 -3190 10
-13377 -3188 10
-13407 -3198 10
-13436 -3213 10
-13464 -3228 10
-13493 -3242 10
-13520 -3259 10
-13547 -3275 10
-13576 -3289 10
-13606 -3301 10
-13634 -3317 10
-13660 -3335 10
-13689 -3349 10
-13720 -3357 10
-13751 -3363 10
-13781 -3373 10
-13809 -3390 10
-13836 -3406 10
-13865 -3419 10
-13895 -3430 10
-13926 -3438 10
-13958 -3440 10
-13990 -3433 10
-14021 -3426 10
-14053 -3425 10
-14084 -3429 10
-14116 -3430 10
-14148 -3427 10
-14180 -3423 10
-14212 -3424 10
-14244 -3428 10
-14276 -3430 10
-14307 -3433 10
-14339 -3438 10
-14371 -3442 10
-14402 -3439 10
-14433 -3430 10
-14463 -3420 10
-14495 -3419 10
-14527 -3423 10
-14559 -3427 10
-14591 -3429 10
-14623 -3431 10
-14654 -3435 10
-14686 -3435 10
-14718 -3432 10
-14750 -3430 10
-14782 -3433 10
-14814 -3437 10
-14845 -3434 10
-14876 -3425 10
-14908 -3419 10
-14939 -3420 10
-14971 -3424 10
-15003 -3429 10
-15035 -3433 10
-15066 -3439 10
-15098 -3442 10
-15129 -3438 10
-15160 -3429 10
-15191 -3423 10
-15223 -3422 10
-15255 -3423 10
-15287 -3418 10
-15318 -3410 10
-15349 -3405 10
-15381 -3406 10
-15413 -3407 10
-15445 -3408 10
-15477 -3411 10
-15509 -3417 10
-15541 -3417 10
-15572 -3410 10
-15602 -3400 10
-15633 -3394 10
-15665 -3397 10
-15697 -3401 10
-15729 -3404 10
-15761 -3407 10
-15792 -3411 10
-15824 -3413 10
-15856 -3410 10
-15888 -3406 10
-15920 -3406 10
-15951 -3411 10
-15983 -3411 10
-16015 -3405 10
-16046 -3397 10
-16078 -3395 10
-16109 -3399 10
-16141 -3404 10
-16173 -3409 10
-16204 -3416 10
-16235 -3424 10
-16267 -3425 10
-16298 -3419 10
-16329 -3412 10
-16361 -3411 10
-16393 -3414 10
-16425 -3417 10
-16457 -3415 10
-16489 -3414 10
-16521 -3416 10
-16552 -3418 10
-16584 -3419 10
-16616 -3421 10
-16648 -3425 10
-16680 -3430 10
-16711 -3426 10
-16742 -3417 10
-16773 -3409 10
-16805 -3411 10
-16835 -3420 10
-16865 -3433 10
-16894 -3446 10
-16921 -3463 10
-16948 -3480 10
-16977 -3494 10
-17007 -3504 10
-17037 -3517 10
-17063 -3535 10
-17089 -3554 10
-17117 -3568 10
-17147 -3580 10
-17175 -3596 10
-17198 -3617 10
-17219 -3642 10
-17238 -3668 10
-17252 -3696 10
-17263 -3726 10
-17278 -3754 10
-17300 -3777 10
-17323 -3799 10
-17340 -3827 10
-17352 -3856 10
-17366 -3885 10
-17381 -3913 10
-17393 -3943 10
-17402 -3973 10
-17411 -4004 10
-17415 -4036 10
-17416 -4068 10
-17419 -4100 10
-17433 -4128 10
-17457 -4149 10
-17483 -4167 10
-17508 -4187 10
-17534 -4206 10
-17562 -4222 10
-17590 -4237 10
-17617 -4254 10
-17645 -4270 10
-17675 -4280 10
-17705 -4292 10
-17731 -4310 10
-17753 -4334 10
-17775 -4356 10
-17801 -4376 10
-17825 -4397 10
-17846 -4421 10
-17865 -4446 10
-17885 -4471 10
-17903 -4498 10
-17918 -4526 10
-17936 -4553 10
-17960 -4573 10
-17989 -4588 10
-18016 -4605 10
-18037 -4629 10
-18054 -4656 10
-18071 -4682 10
-18089 -4709 10
-18105 -4737 10
-18122 -4764 10
-18140 -4790 10
-18152 -4820 10
-18151 -4851 10
-18147 -4883 10
-18152 -4915 10
-18162 -4945 10
-18169 -4976 10
-18171 -5008 10
-18170 -5040 10
-18167 -5072 10
-18157 -5102 10
-18145 -5132 10
-18136 -5163 10
-18129 -5194 10
-18115 -5223 10
-18094 -5246 10
-18074 -5271 10
-18064 -5301 10
-18060 -5333 10
-18055 -5365 10
-18050 -5396 10
-18049 -5428 10
-18051 -5460 10
-18056 -5492 10
-18071 -5520 10
-18097 -5538 10
-18124 -5555 10
-18144 -5579 10
-18161 -5607 10
-18180 -5632 10
-18198 -5659 10
-18214 -5687 10
-18233 -5712 10
-18253 -5737 10
-18268 -5765 10
-18284 -5793 10
-18310 -5811 10
-18339 -5825 10
-18366 -5842 10
-18390 -5863 10
-18416 -5881 10
-18445 -5896 10
-18473 -5910 10
-18504 -5918 10
-18536 -5920 10
-18568 -5924 10
-18596 -5938 10
-18624 -5954 10
-18654 -5966 10
-18684 -5977 10
-18713 -5990 10
-18740 -6007 10
-18768 -6024 10
-18795 -6040 10
-18821 -6059 10
-18847 -6077 10
-18877 -6088 10
-18909 -6088 10
-18940 -6083 10
-18972 -6082 10
-19004 -6088 10
-19035 -6095 10
-19066 -6102 10
-19097 -6111 10
-19127 -6122 10
-19158 -6130 10
-19190 -6133 10
-19221 -6139 10
-19250 -6153 10
-19277 -6169 10
-19307 -6180 10
-19339 -6187 10
-19369 -6197 10
-19396 -6214 10
-19423 -6232 10
-19449 -6250 10
-19475 -6269 10
-19498 -6290 10
-19524 -6309 10
-19554 -6322 10
-19583 -6335 10
-19609 -6353 10
-19634 -6374 10
-19660 -6391 10
-19689 -6404 10
-19719 -6417 10
-19746 -6433 10
-19774 -6449 10
-19803 -6464 10
-19830 -6481 10
-19855 -6500 10
-19882 -6518 10
-19912 -6528 10
-19944 -6532 10
-19975 -6537 10
-20005 -6547 10
-20035 -6559 10
-20066 -6567 10
-20098 -6573 10
-20129 -6580 10
-20160 -6586 10
-20192 -6586 10
-20224 -6584 10
-20256 -6585 10
-20288 -6587 10
-20320 -6584 10
-20350 -6575 10
-20381 -6567 10
-20413 -6565 10
-20445 -6570 10
-20476 -6577 10
-20507 -6586 10
-20537 -6596 10
-20569 -6601 10
-20599 -6593 10
-20627 -6577 10
-20656 -6565 10
-20688 -6560 10
-20720 -6556 10
-20751 -6549 10
-20782 -6541 10
-20812 -6532 10
-20842 -6519 10
-20870 -6504 10
-20899 -6491 10
-20929 -6480 10
-20956 -6462 10
-20975 -6437 10
-20998 -6415 10
-21028 -6407 10
-21060 -6400 10
-21088 -6387 10
-21108 -6362 10
-21116 -6331 10
-21133 -6305 10
-21150 -6278 10
-21161 -6247 10
-21169 -6217 10
-21172 -6185 10
-21182 -6154 10
-21199 -6128 10
-21215 -6100 10
-21231 -6072 10
-21253 -6049 10
-21280 -6032 10
-21308 -6017 10
-21333 -5997 10
-21355 -5974 10
-21376 -5950 10
-21396 -5924 10
-21413 -5898 10
-21434 -5873 10
-21459 -5853 10
-21482 -5832 10
-21502 -5806 10
-21519 -5779 10
-21538 -5754 10
-21561 -5731 10
-21585 -5710 10
-21609 -5688 10
-21632 -5666 10
-21654 -5644 10
-21675 -5619 10
-21690 -5591 10
-21709 -5566 10
-21738 -5552 10
-21768 -5542 10
-21796 -5526 10
-21823 -5509 10
-21849 -5491 10
-21875 -5471 10
-21899 -5450 10
-21922 -5429 10
-21947 -5409 10
-21972 -5388 10
-21986 -5360 10
-21995 -5329 10
-22014 -5304 10
-22044 -5292 10
-22075 -5285 10
-22106 -5276 10
-22136 -5265 10
-22164 -5249 10
-22188 -5229 10
-22211 -5206 10
-22232 -5182 10
-22252 -5157 10
-22263 -5128 10
-22259 -5096 10
-22258 -5065 10
-22272 -5036 10
-22293 -5013 10
-22317 -4991 10
-22342 -4972 10
-22366 -4950 10
-22380 -4921 10
-22384 -4890 10
-22391 -4858 10
-22406 -4830 10
-22422 -4803 10
-22431 -4772 10
-22438 -4741 10
-22451 -4712 10
-22467 -4684 10
-22482 -4656 10
-22497 -4628 10
-22516 -4601 10
-22533 -4575 10
-22544 -4545 10
-22549 -4513 10
-22556 -4482 10
-22569 -4453 10
-22585 -4425 10
-22593 -4394 10
-22593 -4362 10
-22592 -4330 10
-22590 -4298 10
-22600 -4269 10
-22624 -4248 10
-22647 -4226 10
-22658 -4196 10
-22662 -4164 10
-22665 -4133 10
-22669 -4101 10
-22676 -4070 10
-22687 -4040 10
-22702 -4011 10
-22718 -3984 10
-22730 -3954 10
-22737 -3923 10
-22744 -3892 10
-22753 -3861 10
-22763 -3830 10
-22770 -3799 10
-22775 -3768 10
-22779 -3736 10
-22786 -3705 10
-22794 -3674 10
-22805 -3644 10
-22822 -3616 10
-22842 -3591 10
-22856 -3563 10
-22861 -3531 10
-22864 -3500 10
-22876 -3470 10
-22896 -3445 10
-22918 -3422 10
-22940 -3399 10
-22965 -3378 10
-22990 -3359 10
-23013 -3337 10
-23033 -3311 10
-23052 -3286 10
-23074 -3263 10
-23096 -3239 10
-23112 -3212 10
-23130 -3186 10
-23158 -3171 10
-23189 -3167 10
-23221 -3161 10
-23251 -3150 10
-23280 -3137 10
-23304 -3116 10
-23322 -3089 10
-23339 -3062 10
-23364 -3043 10
-23394 -3033 10
-23425 -3026 10
-23456 -3016 10
-23487 -3007 10
-23518 -3001 10
-23549 -2995 10
-23581 -2988 10
-23612 -2982 10
-23644 -2977 10
-23674 -2968 10
-23703 -2954 10
-23729 -2936 10
-23754 -2916 10
-23780 -2897 10
-23807 -2879 10
-23836 -2866 10
-23867 -2861 10
-23899 -2859 10
-23930 -2851 10
-23959 -2839 10
-23988 -2824 10
-24017 -2810 10
-24043 -2792 10
-24067 -2770 10
-24089 -2748 10
-24115 -2728 10
-24141 -2711 10
-24167 -2692 10
-24193 -2673 10
-24220 -2656 10
-24246 -2638 10
-24265 -2612 10
-24277 -2582 10
-24287 -2552 10
-24304 -2525 10
-24323 -2499 10
-24339 -2472 10
-24353 -2443 10
-24369 -2415 10
-24388 -2389 10
-24406 -2363 10
-24424 -2336 10
-24445 -2312 10
-24469 -2291 10
-24492 -2268 10
-24506 -2240 10
-24514 -2209 10
-24524 -2178 10
-24538 -2150 10
-24552 -2121 10
-24563 -2091 10
-24573 -2061 10
-24584 -2031 10
-24592 -2000 10
-24595 -1968 10
-24598 -1936 10
-24608 -1906 10
-24621 -1877 10
-24632 -1847 10
-24640 -1815 10
-24647 -1784 10
-24655 -1753 10
-24662 -1722 10
-24668 -1691 10
-24674 -1659 10
-24682 -1628 10
-24691 -1598 10
-24694 -1566 10
-24693 -1534 10
-24699 -1503 10
-24714 -1474 10
-24730 -1447 10
-24745 -1418 10
-24759 -1390 10
-24773 -1361 10
-24786 -1332 10
-24798 -1302 10
-24813 -1274 10
-24835 -1251 10
-24859 -1230 10
-24880 -1206 10
-24897 -1179 10
-24914 -1152 10
-24933 -1126 10
-24953 -1101 10
-24975 -1078 10
-24998 -1056 10
-25024 -1037 10
-25050 -1018 10
-25073 -996 10
-25095 -973 10
-25122 -957 10
-25152 -944 10
-25181 -931 10
-25209 -914 10
-25237 -899 10
-25265 -885 10
-25293 -869 10
-25318 -849 10
-25344 -831 10
-25373 -817 10
-25402 -804 10
-25428 -786 10
-25457 -770 10
-25487 -762 10
-25518 -753 10
-25547 -739 10
-25576 -725 10
-25606 -715 10
-25638 -709 10
-25669 -705 10
-25701 -708 10
-25732 -715 10
-25764 -717 10
-25795 -710 10
-25824 -696 10
-25853 -684 10
-25884 -675 10
-25915 -667 10
-25946 -657 10
-25976 -649 10
-26008 -642 10
-26038 -633 10
-26066 -617 10
-26092 -598 10
-26120 -583 10
-26149 -570 10
-26177 -555 10
-26204 -537 10
-26233 -524 10
-26264 -517 10
-26295 -510 10
-26326 -502 10
-26358 -497 10
-26389 -491 10
-26419 -480 10
-26445 -461 10
-26468 -439 10
-26491 -416 10
-26514 -394 10
-26536 -371 10
-26557 -347 10
-26579 -324 10
-26604 -304 10
-26629 -284 10
-26651 -261 10
-26673 -237 10
-26695 -215 10
-26717 -191 10
-26734 -164 10
-26744 -134 10
-26754 -104 10
-26770 -76 10
-26788 -50 10
-26808 -24 10
-26828 1 10
-26850 24 10
-26871 47 10
-26887 75 10
-26896 106 10
-26907 136 10
-26923 164 10
-26940 191 10
-26953 220 10
-26963 250 10
-26976 280 10
-26991 308 10
-27006 336 10
-27021 364 10
-27039 391 10
-27060 414 10
-27079 440 10
-27090 470 10
-27095 502 10
-27102 533 10
-27115 562 10
-27131 590 10
-27147 618 10
-27164 645 10
-27184 669 10
-27206 693 10
-27225 718 10
-27244 744 10
-27267 766 10
-27293 785 10
-27317 806 10
-27334 833 10
-27348 862 10
-27364 889 10
-27385 913 10
-27407 937 10
-27427 962 10
-27445 989 10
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
