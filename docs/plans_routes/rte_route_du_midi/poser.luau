-- Écrit par tools/carte/routes.py : ne pas retoucher à la main. Le terrain n'est ni creusé ni repeint (les chaussées
-- sont déjà peintes par l'écrivain du monde). En Edit, après la Fabrique (bib = "ModelesRoutes"), terrain écrit.
-- À relancer tant que la réponse commence par « à suivre ». VIDER = true retire tout et remet la végétation.
local VIDER = false
local SECONDES = 90
local DEGAGER = true -- range la végétation plantée sur la chaussée (remise par VIDER)
local ROUTE = "rte_route_du_midi"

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
borne_pierre -3297.7 5896.9 83 y=56.76 sol=garder cle=borne_1
borne_pierre -3363.7 6398.9 256.4 y=49.34 sol=garder cle=borne_2
borne_pierre -3586.2 6827.2 52.3 y=52.64 sol=garder cle=borne_3
borne_pierre -3926.8 7191.2 220.6 y=51.71 sol=garder cle=borne_4
borne_pierre -4305.9 7508.9 61 y=60.87 sol=garder cle=borne_5
borne_pierre -4442.1 7977.5 270.4 y=58.00 sol=garder cle=borne_6
borne_pierre -4371.9 8469.1 107.5 y=55.28 sol=garder cle=borne_7
borne_pierre -4201.2 8937.6 279.1 y=52.98 sol=garder cle=borne_8
borne_pierre -4189.7 9435.1 86.6 y=59.22 sol=garder cle=borne_9
borne_pierre -4287.9 9920.4 244.3 y=71.97 sol=garder cle=borne_10
borne_pierre -4536.2 10332.1 50.2 y=82.52 sol=garder cle=borne_11
borne_pierre -4709.2 10793.5 251.9 y=79.28 sol=garder cle=borne_12
borne_pierre -4760.5 11262.7 96.1 y=73.51 sol=garder cle=borne_13
borne_pierre -4581.4 11700.9 296.4 y=70.15 sol=garder cle=borne_14
borne_pierre -4408.7 12156.7 95.5 y=66.87 sol=garder cle=borne_15
borne_pierre -4283.8 12625.7 275.8 y=70.89 sol=garder cle=borne_16
borne_pierre -4401.7 13109.6 84.7 y=82.11 sol=garder cle=borne_17
borne_pierre -4491.4 13594.0 247.5 y=81.55 sol=garder cle=borne_18
borne_pierre -4513.1 14079.0 78.8 y=73.02 sol=garder cle=borne_19
borne_pierre -4347.5 14544.2 307.4 y=63.46 sol=garder cle=borne_20
borne_pierre -4191.4 15016.2 113.6 y=65.80 sol=garder cle=borne_21
borne_pierre -4048.9 15481.6 287.5 y=78.34 sol=garder cle=borne_22
borne_pierre -4025.0 15974.8 73.4 y=76.38 sol=garder cle=borne_23
borne_pierre -4067.7 16467.6 257.2 y=78.24 sol=garder cle=borne_24
borne_pierre -4100.3 16963.5 91.5 y=78.85 sol=garder cle=borne_25
borne_pierre -3923.3 17428.8 299.5 y=59.82 sol=garder cle=borne_26
borne_pierre -3758.6 17894.2 111.8 y=42.57 sol=garder cle=borne_27
borne_pierre -3606.6 18363.2 272.5 y=54.20 sol=garder cle=borne_28
borne_pierre -3540.3 18842.1 104.7 y=53.43 sol=garder cle=borne_29
borne_pierre -3467.3 19323.3 103.2 y=54.18 sol=garder cle=borne_30
borne_pierre -3164.5 19700.0 131.1 y=42.91 sol=garder cle=borne_31
borne_pierre -2752.5 19969.6 350.9 y=38.54 sol=garder cle=borne_32
lanterne_bois -3277.2 5442.5 263 y=59.60 sol=garder cle=lampe_0
lanterne_bois -3303.8 5499.3 80.7 y=57.40 sol=garder cle=lampe_1
lanterne_bois -3288.4 5559.5 276.1 y=57.38 sol=garder cle=lampe_2
lanterne_bois -3302.7 5619.2 83 y=56.43 sol=garder cle=lampe_3
lanterne_bois -3296.2 5680.5 261.8 y=55.92 sol=garder cle=lampe_4
lanterne_bois -3312.4 5739.9 94.9 y=55.94 sol=garder cle=lampe_5
lanterne_bois -3290.6 5798.0 276.5 y=56.58 sol=garder cle=lampe_6
lanterne_bois -3297.9 5859.5 99.1 y=57.27 sol=garder cle=lampe_7
lanterne_bois -3283.3 5919.5 258 y=57.79 sol=garder cle=lampe_8
lanterne_bois -3312.0 5975.9 86.7 y=56.15 sol=garder cle=lampe_9
lanterne_bois -2815.0 19965.7 142.9 y=38.84 sol=garder cle=lampe_10
lanterne_bois -2755.4 19987.3 170.9 y=38.49 sol=garder cle=lampe_11
lanterne_bois -2692.7 19986.1 335.6 y=38.17 sol=garder cle=lampe_12
lanterne_bois -2646.1 20028.4 154.7 y=37.13 sol=garder cle=lampe_13
lanterne_bois -2584.7 20040.7 328.9 y=35.91 sol=garder cle=lampe_14
lanterne_bois -2538.3 20083.7 164.5 y=34.69 sol=garder cle=lampe_15
lanterne_bois -2476.0 20072.2 357.1 y=34.23 sol=garder cle=lampe_16
lanterne_bois -2419.4 20099.2 166.9 y=34.14 sol=garder cle=lampe_17
poteau_indicateur -3275.9 5455.1 261.4 y=59.78 sol=garder cle=panneau_0
poteau_indicateur -2407.6 20104.6 170.5 y=34.34 sol=garder cle=panneau_1
abri_voyageur -4000.4 7207.8 27.1 y=50.20 sol=garder cle=halte_0_0
foyer_marmite -3996.3 7215.8 27.1 y=53.06 sol=garder cle=halte_0_1
banc_bois -3986.9 7212.1 27.1 y=52.95 sol=garder cle=halte_0_2
tas_de_bois -4011.0 7215.5 27.1 y=51.35 sol=garder cle=halte_0_3
poteau_indicateur -3964.6 7195.8 39.3 y=52.05 sol=garder cle=panneau_2
abri_voyageur -4144.6 9050.0 273.7 y=61.11 sol=garder cle=halte_1_0
foyer_marmite -4153.6 9050.5 273.7 y=60.80 sol=garder cle=halte_1_1
banc_bois -4155.2 9040.6 273.7 y=59.93 sol=garder cle=halte_1_2
tas_de_bois -4145.8 9063.1 273.7 y=63.71 sol=garder cle=halte_1_3
abreuvoir -4148.4 9038.2 273.7 y=59.68 sol=garder cle=halte_1_4
charrette -4155.8 9063.7 273.7 y=63.18 sol=garder cle=halte_1_5
tonneaux_caisses -4141.5 9036.7 273.7 y=59.91 sol=garder cle=halte_1_6
lanterne_bois -4155.1 9058.7 273.7 y=62.23 sol=garder cle=halte_1_7
poteau_indicateur -4204.5 9014.9 99.5 y=54.68 sol=garder cle=panneau_3
abri_voyageur -4792.8 10865.6 57 y=78.94 sol=garder cle=halte_2_0
foyer_marmite -4785.2 10870.5 57 y=79.68 sol=garder cle=halte_2_1
banc_bois -4778.9 10862.7 57 y=79.27 sol=garder cle=halte_2_2
tas_de_bois -4798.2 10877.6 57 y=78.90 sol=garder cle=halte_2_3
poteau_indicateur -4795.5 10888.8 61.6 y=79.14 sol=garder cle=panneau_4
tente_toile_b -4311.3 12834.1 261.1 y=84.71 sol=garder cle=halte_3_0
foyer_marmite -4320.2 12832.7 261.1 y=83.42 sol=garder cle=halte_3_1
banc_bois -4319.7 12822.6 261.1 y=83.60 sol=garder cle=halte_3_2
tas_de_bois -4315.3 12846.6 261.1 y=82.72 sol=garder cle=halte_3_3
poteau_indicateur -4346.9 12788.0 80.8 y=76.21 sol=garder cle=panneau_5
tente_toile_b -4247.9 14779.7 294.9 y=66.06 sol=garder cle=halte_4_0
foyer_marmite -4256.1 14783.5 294.9 y=65.51 sol=garder cle=halte_4_1
banc_bois -4261.2 14774.8 294.9 y=65.16 sol=garder cle=halte_4_2
tas_de_bois -4244.3 14792.3 294.9 y=65.35 sol=garder cle=halte_4_3
abreuvoir -4255.7 14770.1 294.9 y=65.85 sol=garder cle=halte_4_4
charrette -4253.3 14796.5 294.9 y=65.33 sol=garder cle=halte_4_5
tonneaux_caisses -4249.7 14766.2 294.9 y=65.86 sol=garder cle=halte_4_6
lanterne_bois -4254.5 14791.6 294.9 y=65.34 sol=garder cle=halte_4_7
poteau_indicateur -4296.6 14755.1 95.3 y=59.96 sol=garder cle=panneau_6
tente_toile_b -4063.6 16770.0 274.5 y=85.97 sol=garder cle=halte_5_0
foyer_marmite -4072.5 16770.7 274.5 y=85.21 sol=garder cle=halte_5_1
banc_bois -4074.3 16760.8 274.5 y=83.91 sol=garder cle=halte_5_2
tas_de_bois -4064.5 16783.1 274.5 y=85.61 sol=garder cle=halte_5_3
poteau_indicateur -4100.7 16733.4 97.4 y=80.37 sol=garder cle=panneau_7
abri_voyageur -3572.1 18691.6 85 y=52.39 sol=garder cle=halte_6_0
foyer_marmite -3563.1 18692.4 85 y=52.45 sol=garder cle=halte_6_1
banc_bois -3561.2 18682.6 85 y=51.79 sol=garder cle=halte_6_2
tas_de_bois -3571.2 18704.8 85 y=52.43 sol=garder cle=halte_6_3
poteau_indicateur -3551.9 18651.2 71.3 y=50.64 sol=garder cle=panneau_8
pont_couvert_culee -1776.3 20061.8 308.99 y=39.70 sol=garder cle=pont_1_0
pont_couvert_culee -1675.7 20186.2 128.99 y=39.70 sol=garder cle=pont_1_1
pont_couvert_travee -1770.0 20069.6 308.99 y=39.70 sol=garder cle=pont_1_2
pont_couvert_travee -1757.5 20085.1 308.99 y=39.70 sol=garder cle=pont_1_3
pont_couvert_travee -1744.9 20100.7 308.99 y=39.70 sol=garder cle=pont_1_4
pont_couvert_travee -1732.3 20116.2 308.99 y=39.70 sol=garder cle=pont_1_5
pont_couvert_travee -1719.7 20131.8 308.99 y=39.70 sol=garder cle=pont_1_6
pont_couvert_travee -1707.1 20147.3 308.99 y=39.70 sol=garder cle=pont_1_7
pont_couvert_travee -1694.5 20162.9 308.99 y=39.70 sol=garder cle=pont_1_8
pont_couvert_travee -1682.0 20178.4 308.99 y=39.70 sol=garder cle=pont_1_9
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
panneau_0|Cantelame|17300
panneau_1|Brèchemoulin|16900
panneau_2|Cantelame|15300
panneau_3|Cantelame|13200
panneau_4|Cantelame|11200
panneau_5|Cantelame|9100
panneau_6|Cantelame|7100
panneau_7|Cantelame|5000
panneau_8|Cantelame|3000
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
-2938 5060 6
-2960 5083 6
-2984 5105 6
-3009 5125 6
-3034 5144 6
-3061 5162 6
-3087 5179 6
-3111 5201 6
-3134 5223 6
-3161 5241 6
-3190 5254 6
-3217 5270 6
-3238 5295 6
-3253 5323 6
-3265 5352 6
-3276 5382 6
-3282 5414 6
-3286 5445 6
-3291 5477 6
-3297 5509 6
-3298 5541 6
-3295 5572 6
-3293 5604 6
-3297 5636 6
-3303 5667 6
-3306 5699 6
-3305 5731 6
-3302 5763 6
-3299 5795 6
-3295 5827 6
-3290 5858 6
-3288 5890 6
-3292 5922 6
-3300 5953 6
-3304 5984 6
-3302 6016 6
-3300 6048 6
-3301 6080 6
-3303 6112 6
-3303 6144 6
-3304 6176 6
-3311 6207 6
-3320 6238 6
-3329 6269 6
-3340 6299 6
-3354 6327 6
-3364 6358 6
-3371 6389 6
-3379 6420 6
-3384 6451 6
-3391 6483 6
-3400 6513 6
-3410 6544 6
-3422 6573 6
-3437 6602 6
-3453 6630 6
-3468 6658 6
-3481 6687 6
-3496 6716 6
-3513 6742 6
-3532 6768 6
-3551 6794 6
-3569 6820 6
-3589 6845 6
-3609 6870 6
-3630 6895 6
-3651 6919 6
-3674 6941 6
-3698 6962 6
-3723 6982 6
-3746 7004 6
-3768 7027 6
-3790 7050 6
-3813 7072 6
-3836 7095 6
-3857 7119 6
-3880 7141 6
-3905 7162 6
-3930 7181 6
-3954 7202 6
-3980 7221 6
-4009 7235 6
-4038 7249 6
-4065 7265 6
-4090 7285 6
-4114 7306 6
-4138 7328 6
-4161 7349 6
-4184 7372 6
-4206 7395 6
-4229 7417 6
-4253 7438 6
-4274 7463 6
-4287 7492 6
-4302 7520 6
-4320 7547 6
-4339 7573 6
-4353 7601 6
-4364 7631 6
-4373 7662 6
-4380 7693 6
-4384 7725 6
-4390 7756 6
-4403 7785 6
-4422 7811 6
-4438 7839 6
-4446 7870 6
-4449 7902 6
-4451 7934 6
-4452 7966 6
-4451 7998 6
-4449 8029 6
-4448 8061 6
-4448 8093 6
-4446 8125 6
-4438 8156 6
-4427 8187 6
-4419 8217 6
-4416 8249 6
-4413 8281 6
-4405 8312 6
-4397 8343 6
-4391 8375 6
-4383 8406 6
-4373 8436 6
-4363 8466 6
-4355 8497 6
-4348 8529 6
-4339 8559 6
-4329 8590 6
-4321 8620 6
-4313 8652 6
-4304 8682 6
-4293 8712 6
-4282 8742 6
-4272 8773 6
-4260 8802 6
-4245 8830 6
-4229 8858 6
-4217 8888 6
-4213 8919 6
-4208 8951 6
-4200 8982 6
-4193 9013 6
-4190 9045 6
-4188 9077 6
-4184 9109 6
-4182 9141 6
-4182 9173 6
-4181 9205 6
-4177 9236 6
-4173 9268 6
-4172 9300 6
-4175 9332 6
-4177 9364 6
-4178 9396 6
-4180 9428 6
-4181 9460 6
-4182 9492 6
-4184 9524 6
-4188 9555 6
-4193 9587 6
-4195 9619 6
-4200 9650 6
-4212 9680 6
-4228 9708 6
-4241 9737 6
-4249 9768 6
-4256 9799 6
-4265 9830 6
-4275 9860 6
-4285 9891 6
-4298 9920 6
-4314 9948 6
-4325 9978 6
-4327 10009 6
-4326 10041 6
-4334 10072 6
-4350 10100 6
-4367 10127 6
-4380 10156 6
-4394 10185 6
-4411 10212 6
-4428 10239 6
-4445 10266 6
-4465 10291 6
-4491 10310 6
-4517 10327 6
-4538 10351 6
-4552 10380 6
-4565 10409 6
-4582 10436 6
-4600 10463 6
-4617 10490 6
-4635 10516 6
-4654 10542 6
-4668 10571 6
-4675 10602 6
-4680 10634 6
-4693 10663 6
-4707 10692 6
-4714 10723 6
-4714 10755 6
-4717 10787 6
-4730 10816 6
-4749 10842 6
-4768 10867 6
-4785 10894 6
-4798 10924 6
-4803 10955 6
-4800 10987 6
-4793 11018 6
-4789 11050 6
-4789 11082 6
-4786 11114 6
-4779 11145 6
-4772 11176 6
-4765 11208 6
-4756 11238 6
-4751 11270 6
-4761 11300 6
-4774 11329 6
-4775 11361 6
-4767 11392 6
-4757 11422 6
-4746 11452 6
-4732 11481 6
-4716 11509 6
-4701 11537 6
-4687 11566 6
-4671 11593 6
-4649 11616 6
-4626 11639 6
-4608 11665 6
-4595 11694 6
-4580 11723 6
-4563 11749 6
-4547 11777 6
-4536 11807 6
-4526 11838 6
-4519 11869 6
-4515 11900 6
-4513 11932 6
-4505 11963 6
-4489 11990 6
-4467 12014 6
-4445 12037 6
-4430 12065 6
-4417 12095 6
-4406 12125 6
-4399 12156 6
-4398 12188 6
-4394 12219 6
-4384 12250 6
-4372 12280 6
-4363 12310 6
-4353 12341 6
-4336 12368 6
-4314 12390 6
-4295 12416 6
-4288 12447 6
-4286 12479 6
-4286 12511 6
-4288 12543 6
-4293 12575 6
-4295 12607 6
-4292 12639 6
-4292 12670 6
-4303 12701 6
-4318 12729 6
-4330 12758 6
-4336 12790 6
-4341 12821 6
-4345 12853 6
-4348 12885 6
-4351 12917 6
-4358 12948 6
-4371 12977 6
-4382 13007 6
-4387 13039 6
-4389 13071 6
-4392 13103 6
-4395 13134 6
-4397 13166 6
-4400 13198 6
-4407 13229 6
-4420 13258 6
-4433 13288 6
-4443 13318 6
-4451 13349 6
-4461 13380 6
-4469 13410 6
-4470 13442 6
-4465 13474 6
-4465 13506 6
-4474 13536 6
-4488 13565 6
-4502 13594 6
-4513 13624 6
-4523 13654 6
-4528 13686 6
-4525 13718 6
-4516 13748 6
-4510 13780 6
-4508 13812 6
-4505 13843 6
-4497 13875 6
-4492 13906 6
-4491 13938 6
-4492 13970 6
-4492 14002 6
-4494 14034 6
-4500 14065 6
-4506 14097 6
-4502 14128 6
-4487 14156 6
-4469 14183 6
-4455 14211 6
-4445 14242 6
-4435 14272 6
-4427 14303 6
-4422 14335 6
-4419 14366 6
-4412 14398 6
-4401 14427 6
-4390 14457 6
-4383 14489 6
-4374 14519 6
-4358 14547 6
-4338 14572 6
-4321 14599 6
-4310 14629 6
-4301 14660 6
-4292 14691 6
-4287 14722 6
-4285 14754 6
-4279 14785 6
-4264 14814 6
-4247 14840 6
-4233 14869 6
-4225 14900 6
-4216 14931 6
-4204 14960 6
-4192 14990 6
-4179 15020 6
-4165 15048 6
-4150 15076 6
-4141 15107 6
-4139 15139 6
-4134 15170 6
-4119 15199 6
-4100 15224 6
-4084 15252 6
-4076 15283 6
-4073 15314 6
-4072 15346 6
-4073 15378 6
-4073 15410 6
-4070 15442 6
-4062 15473 6
-4052 15504 6
-4046 15535 6
-4044 15567 6
-4039 15598 6
-4030 15629 6
-4024 15661 6
-4022 15693 6
-4021 15725 6
-4019 15757 6
-4018 15789 6
-4021 15820 6
-4024 15852 6
-4019 15884 6
-4011 15915 6
-4009 15946 6
-4016 15978 6
-4024 16008 6
-4027 16040 6
-4025 16072 6
-4023 16104 6
-4019 16136 6
-4014 16168 6
-4016 16199 6
-4028 16229 6
-4042 16258 6
-4048 16289 6
-4048 16321 6
-4050 16353 6
-4057 16384 6
-4065 16415 6
-4073 16446 6
-4080 16477 6
-4086 16509 6
-4090 16540 6
-4090 16572 6
-4088 16604 6
-4088 16636 6
-4091 16668 6
-4092 16700 6
-4089 16732 6
-4085 16764 6
-4083 16796 6
-4084 16828 6
-4084 16860 6
-4085 16892 6
-4088 16923 6
-4091 16955 6
-4088 16987 6
-4080 17018 6
-4067 17047 6
-4055 17077 6
-4044 17107 6
-4031 17136 6
-4018 17166 6
-4009 17196 6
-4004 17228 6
-3996 17259 6
-3985 17289 6
-3975 17319 6
-3969 17351 6
-3961 17381 6
-3946 17410 6
-3930 17437 6
-3918 17467 6
-3913 17498 6
-3907 17530 6
-3901 17561 6
-3896 17593 6
-3890 17624 6
-3879 17654 6
-3861 17681 6
-3844 17708 6
-3833 17737 6
-3824 17768 6
-3809 17797 6
-3790 17822 6
-3771 17848 6
-3756 17876 6
-3744 17906 6
-3734 17936 6
-3727 17967 6
-3725 17999 6
-3720 18031 6
-3706 18059 6
-3686 18084 6
-3669 18111 6
-3658 18141 6
-3649 18172 6
-3637 18202 6
-3628 18232 6
-3624 18264 6
-3623 18296 6
-3620 18328 6
-3616 18360 6
-3615 18392 6
-3613 18424 6
-3605 18454 6
-3590 18483 6
-3571 18508 6
-3554 18535 6
-3542 18565 6
-3535 18596 6
-3534 18628 6
-3542 18659 6
-3551 18690 6
-3551 18721 6
-3547 18753 6
-3541 18785 6
-3536 18816 6
-3529 18847 6
-3516 18876 6
-3498 18903 6
-3485 18932 6
-3478 18963 6
-3473 18995 6
-3471 19027 6
-3477 19059 6
-3486 19089 6
-3491 19121 6
-3486 19152 6
-3477 19183 6
-3471 19214 6
-3469 19246 6
-3467 19278 6
-3461 19309 6
-3454 19341 6
-3446 19372 6
-3435 19402 6
-3419 19429 6
-3402 19457 6
-3390 19486 6
-3377 19515 6
-3357 19540 6
-3330 19557 6
-3301 19570 6
-3273 19586 6
-3247 19604 6
-3221 19622 6
-3197 19643 6
-3176 19668 6
-3157 19694 6
-3134 19715 6
-3106 19731 6
-3079 19749 6
-3057 19772 6
-3036 19796 6
-3012 19817 6
-2986 19835 6
-2959 19853 6
-2933 19871 6
-2906 19888 6
-2877 19903 6
-2851 19922 6
-2828 19943 6
-2803 19963 6
-2774 19975 6
-2742 19981 6
-2711 19988 6
-2682 20001 6
-2653 20015 6
-2624 20029 6
-2596 20044 6
-2569 20061 6
-2540 20074 6
-2508 20080 6
-2476 20081 6
-2445 20085 6
-2414 20092 6
-2382 20095 6
-2350 20090 6
-2319 20082 6
-2288 20077 6
-2256 20076 6
-2224 20076 6
-2192 20077 6
-2160 20084 6
-2130 20093 6
-2098 20097 6
-2067 20093 6
-2035 20085 6
-2004 20083 6
-1972 20084 6
-1940 20083 6
-1908 20078 6
-1877 20072 6
-1845 20068 6
-1813 20067 6
-1782 20075 6
-1755 20092 6
-1733 20115 6
-1713 20140 6
-1693 20165 6
-1672 20189 6
-1645 20207 6
-1618 20223 6
-1591 20241 6
-1565 20259 6
-1538 20277 6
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
