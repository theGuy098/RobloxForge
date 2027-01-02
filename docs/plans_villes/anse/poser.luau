-- Écrit par tools/carte/anm_ville.py : ne pas retoucher à la main. La forme du terrain ne change jamais
-- (sol=garder) ; seules les rues changent de matière, et VIDER les remet comme avant.
-- En Edit, après la Fabrique (bib = "ModelesAnse"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : mettre VIDER = true et lancer une fois. Rien hors de Workspace.Carte.AnseAuxMouettes n'est effacé.
local VIDER = false
local SECONDES = 90
local ORDRE_RUES = true -- false : ne pas peindre les rues

local depart = os.clock()
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local Terrain = Workspace.Terrain
local VOXEL, BLOC, FOND = 4, 32, 2

local function enfant(parent, nom, classe)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new(classe)
		e.Name, e.Parent = nom, parent
	end
	return e
end
local function lire(t, f)
	for ligne in string.gmatch(t, "[^\n]+") do
		f(string.split(ligne, " "))
	end
end
local function zone(x0, y0, z0, haut)
	return Region3.new(
		Vector3.new(x0, y0 * VOXEL, z0),
		Vector3.new(x0 + BLOC * VOXEL, (y0 + haut) * VOXEL, z0 + BLOC * VOXEL)
	)
end
local CANAUX = { "SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy" }

-- Remet la matière d'origine de chaque case peinte (gardée dans Sol).
local function depeindre(ville)
	local dossier = ville:FindFirstChild("Sol")
	if not dossier then
		return
	end
	for _, v in dossier:GetChildren() do
		local x0, y0, z0, haut = table.unpack(string.split(v.Name, "_"))
		local z = zone(tonumber(x0), tonumber(y0), tonumber(z0), tonumber(haut))
		local lu = Terrain:ReadVoxelChannels(z, VOXEL, CANAUX)
		for a, y, b, m in string.gmatch(v.Value, "(%d+),(%d+),(%d+),(%d+);") do
			lu.SolidMaterialIndex[tonumber(a)][tonumber(y)][tonumber(b)] = tonumber(m)
		end
		Terrain:WriteVoxelChannels(z, VOXEL, lu)
		v:Destroy()
		task.wait()
	end
	dossier:Destroy()
end

if VIDER then
	local carte = Workspace:FindFirstChild("Carte")
	local ville = carte and carte:FindFirstChild("AnseAuxMouettes")
	if ville then
		depeindre(ville)
		ville:Destroy()
	end
	return "Anse retirée"
end

local POSES = [[
ponton -25659.0 11962.0 180 y=-1.20 sol=garder cle=anm_eau_0
ponton -25675.0 11962.0 0 y=-1.20 sol=garder cle=anm_eau_1
ponton -25691.0 11962.0 180 y=-1.20 sol=garder cle=anm_eau_2
ponton -25707.0 11962.0 0 y=-1.20 sol=garder cle=anm_eau_3
ponton -25723.0 11962.0 180 y=-1.20 sol=garder cle=anm_eau_4
ponton -25739.0 11962.0 0 y=-1.20 sol=garder cle=anm_eau_5
ponton -25747.0 11951.0 90 y=-1.20 sol=garder cle=anm_eau_6
ponton -25747.0 11973.0 90 y=-1.20 sol=garder cle=anm_eau_7
barque -25683.0 11948.0 4 y=-1.50 sol=garder cle=anm_eau_8
barque -25709.0 11975.0 176 y=-1.50 sol=garder cle=anm_eau_9
barque -25727.0 11945.0 80 y=-1.50 sol=garder cle=anm_eau_10
barque -25755.0 11977.0 100 y=-1.50 sol=garder cle=anm_eau_11
barque -25773.0 11900.0 40 y=-1.50 sol=garder cle=anm_eau_12
barque -25765.0 12048.0 130 y=-1.50 sol=garder cle=anm_eau_13
barque -25639.0 11918.0 20 y=2.93 sol=garder cle=anm_eau_14
barque -25641.0 11936.0 336 y=3.35 sol=garder cle=anm_eau_15
barque -25582.0 12004.0 350 y=1.69 sol=garder cle=anm_eau_16
barque -25575.0 12030.0 38 y=2.29 sol=garder cle=anm_eau_17
bouee_cloche_15 -25783.0 12002.0 0 y=-1.50 sol=garder cle=anm_eau_18
anse_chapelle -25335.0 12185.0 340 y=6.24 sol=garder cle=anm_1
anse_fumoir -25538.0 11874.0 24 y=3.01 sol=garder cle=anm_2
anse_maison_1 -25492.0 11868.0 12 y=3.03 sol=garder cle=anm_3
anse_maison_3 -25510.0 11918.0 346 y=3.00 sol=garder cle=anm_4
anse_maison_4 -25444.0 11902.0 8 y=3.02 sol=garder cle=anm_5
anse_maison_2 -25428.0 11838.0 342 y=3.02 sol=garder cle=anm_6
anse_maison_5 -25392.0 11884.0 16 y=3.02 sol=garder cle=anm_7
anse_maison_3 -25500.0 12036.0 10 y=3.00 sol=garder cle=anm_8
anse_maison_2 -25446.0 12028.0 22 y=3.00 sol=garder cle=anm_9
anse_maison_1 -25408.0 11978.0 336 y=3.00 sol=garder cle=anm_10
anse_maison_4 -25392.0 12058.0 352 y=3.07 sol=garder cle=anm_11
anse_maison_5 -25462.0 12090.0 6 y=3.00 sol=garder cle=anm_12
anse_maison_2 -25318.0 11856.0 26 y=3.08 sol=garder cle=anm_13
anse_maison_4 -25306.0 12030.0 14 y=4.11 sol=garder cle=anm_14
anse_maison_1 -25344.0 12092.0 348 y=3.94 sol=garder cle=anm_15
anse_maison_3 -25278.0 11906.0 20 y=3.51 sol=garder cle=anm_16
anse_maison_4 -25478.0 11800.0 350 y=3.03 sol=garder cle=anm_17
anse_sechoir_filets -25540.0 12004.0 20 y=3.37 sol=garder cle=anm_18
anse_sechoir_filets -25530.0 12074.0 330 y=3.33 sol=garder cle=anm_19
anse_sechoir_poisson -25528.0 11836.0 70 y=3.02 sol=garder cle=anm_20
anse_sechoir_poisson -25516.0 11838.0 80 y=3.03 sol=garder cle=anm_21
anse_sechoir_poisson -25452.0 11962.0 14 y=3.00 sol=garder cle=anm_22
anse_sechoir_filets -25366.0 11946.0 340 y=2.96 sol=garder cle=anm_23
caisses -25520.0 11948.0 30 y=2.97 sol=garder cle=anm_24
tonneaux -25512.0 11980.0 340 y=2.98 sol=garder cle=anm_25
caisses -25430.0 11868.0 60 y=3.02 sol=garder cle=anm_26
tonneaux -25330.0 11990.0 15 y=3.10 sol=garder cle=anm_27
tas_de_bois -25512.0 11856.0 110 y=3.01 sol=garder cle=anm_28
anse_dune_a -25566.0 12066.0 30 y=4.25 sol=garder cle=anm_29
anse_dune_b -25580.0 12118.0 15 y=3.06 sol=garder cle=anm_30
anse_dune_b -25560.0 11802.0 350 y=3.03 sol=garder cle=anm_31
anse_dune_b -25574.0 12160.0 320 y=3.59 sol=garder cle=anm_32
anse_dune_b -25550.0 11770.0 30 y=3.02 sol=garder cle=anm_33
puits_couvert -25345.0 11972.0 90 y=2.96 sol=garder cle=anm_34
poteau_indicateur -25312.0 11944.0 0 y=3.10 sol=garder cle=anm_35
banc_bois -25346.0 11950.0 0 y=2.95 sol=garder cle=anm_36
banc_bois -25468.0 11948.0 0 y=2.97 sol=garder cle=anm_37
banc_bois -25420.0 12160.0 330 y=3.14 sol=garder cle=anm_38
foyer_forge -25356.0 11908.0 0 y=3.00 sol=garder cle=anm_39
bac_trempe -25330.0 11908.0 0 y=3.02 sol=garder cle=anm_40
tonneaux_caisses -25506.0 11962.0 40 y=2.98 sol=garder cle=anm_41
charrette -25350.0 11990.0 110 y=3.03 sol=garder cle=anm_42
abreuvoir -25300.0 11939.0 0 y=3.18 sol=garder cle=anm_43
ancre_12 -25556.0 11990.0 30 y=3.31 sol=garder cle=anm_44
bouees_flotteurs -25560.0 11916.0 0 y=2.98 sol=garder cle=anm_45
lanterne_bois -25326.0 11932.0 0 y=3.05 sol=garder cle=anm_46
lanterne_bois -25304.0 11978.0 0 y=3.16 sol=garder cle=anm_47
lanterne_bois -25370.0 11955.0 0 y=2.96 sol=garder cle=anm_48
lanterne_bois -25424.0 11930.0 0 y=3.00 sol=garder cle=anm_49
lanterne_bois -25470.0 11968.0 0 y=3.00 sol=garder cle=anm_50
lanterne_bois -25515.0 11952.0 0 y=2.98 sol=garder cle=anm_51
lanterne_bois -25434.0 11852.0 0 y=3.02 sol=garder cle=anm_52
lanterne_bois -25428.0 12010.0 0 y=2.98 sol=garder cle=anm_53
lanterne_bois -25420.0 12095.0 0 y=2.93 sol=garder cle=anm_54
lanterne_bois -25310.0 12047.0 0 y=3.82 sol=garder cle=anm_55
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Terrain }
assert(
	Workspace:Raycast(Vector3.new(-25325, 2500, 11962), Vector3.yAxis * -5000, sonde),
	"pas de terrain à l'Anse : l'écrire d'abord (docs/reprise/branchement/anse_pose.md)"
)

local ville = enfant(enfant(Workspace, "Carte", "Folder"), "AnseAuxMouettes", "Folder")
local poser = require(ServerStorage._Outils_carte.Poseur:Clone())
local restent, paquet = {}, {}
for ligne in string.gmatch(POSES, "[^\n]+") do
	local cle = string.match(ligne, "cle=(%S+)")
	if not ville:FindFirstChild(cle) then
		table.insert(restent, ligne)
	end
end
local total, faits = #restent, 0
for i, ligne in restent do
	table.insert(paquet, ligne)
	if #paquet == 10 or i == total then
		poser({ dossier = "AnseAuxMouettes", bib = "ModelesAnse", poses = table.concat(paquet, "\n") })
		faits += #paquet
		table.clear(paquet)
		if os.clock() - depart > SECONDES and i < total then
			return string.format(
				"à suivre : relancer (%d posés, %d restent)",
				faits,
				total - faits
			)
		end
	end
end

local function neuf(nom)
	local d = ville:FindFirstChild(nom)
	if d then
		d:Destroy()
	end
	return enfant(ville, nom, "Folder")
end
local function piece(parent, nom, taille, cadre, couleur, matiere)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame = nom, true, taille, cadre
	p.Color, p.Material = couleur, matiere
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Socles de pierre sous les bâtiments en pente et marches devant les portes.
local ouvrages = neuf("Ouvrages")
lire(
	[[
Socle -25334.25 5.18 12186.77 29.19 2.13 30.68 340
Socle -25301.87 3.48 12030.01 28.21 1.26 17.35 14
Socle -25343.36 3.29 12092.18 20.49 1.3 26.9 348
Tablier -25659 2.5 11962 16.2 1 5.4 180
Tablier -25675 2.5 11962 16.2 1 5.4 0
Tablier -25691 2.5 11962 16.2 1 5.4 180
Tablier -25707 2.5 11962 16.2 1 5.4 0
Tablier -25723 2.5 11962 16.2 1 5.4 180
Tablier -25739 2.5 11962 16.2 1 5.4 0
Tablier -25747 2.5 11951 16.2 1 5.4 90
Tablier -25747 2.5 11973 16.2 1 5.4 90
]],
	function(v)
		local n = {}
		for i = 2, 8 do
			n[i] = tonumber(v[i])
		end
		local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		local p = piece(
			ouvrages,
			v[1],
			Vector3.new(n[5], n[6], n[7]),
			cadre,
			Color3.fromRGB(148, 136, 118),
			Enum.Material.Cobblestone
		)
		if v[1] == "Tablier" then
			p.Transparency = 1
		end
	end
)

-- Teintes du village : la même maison n'a pas deux fois les mêmes volets.
lire(
	[[
anm_eau_8 Accent 150 92 78
anm_eau_9 Accent 92 124 148
anm_eau_10 Accent 138 158 146
anm_eau_11 Accent 214 196 150
anm_eau_12 Accent 150 92 78
anm_eau_13 Accent 92 124 148
anm_eau_14 Accent 138 158 146
anm_eau_15 Accent 214 196 150
anm_eau_16 Accent 150 92 78
anm_eau_17 Accent 92 124 148
anm_3 Accent 138 158 146
anm_3 Roof 92 88 92
anm_3 Wood 172 158 138
anm_4 Accent 150 92 78
anm_4 Roof 62 78 89
anm_4 Wood 150 134 112
anm_5 Accent 138 158 146
anm_5 Roof 62 78 89
anm_5 Wood 186 172 150
anm_6 Accent 150 92 78
anm_6 Roof 92 88 92
anm_6 Wood 172 158 138
anm_7 Accent 138 158 146
anm_7 Roof 62 78 89
anm_7 Wood 186 172 150
anm_8 Accent 176 150 104
anm_8 Roof 92 88 92
anm_8 Wood 172 158 138
anm_9 Accent 176 150 104
anm_9 Roof 92 88 92
anm_9 Wood 138 126 110
anm_10 Accent 138 158 146
anm_10 Roof 62 78 89
anm_10 Wood 150 134 112
anm_11 Accent 176 150 104
anm_11 Roof 92 88 92
anm_11 Wood 150 134 112
anm_12 Accent 110 134 104
anm_12 Roof 74 92 104
anm_12 Wood 150 134 112
anm_13 Accent 176 150 104
anm_13 Roof 74 92 104
anm_13 Wood 150 134 112
anm_14 Accent 150 92 78
anm_14 Roof 62 78 89
anm_14 Wood 186 172 150
anm_15 Accent 110 134 104
anm_15 Roof 92 88 92
anm_15 Wood 138 126 110
anm_16 Accent 110 134 104
anm_16 Roof 92 88 92
anm_16 Wood 186 172 150
anm_17 Accent 92 124 148
anm_17 Roof 74 92 104
anm_17 Wood 172 158 138
]],
	function(v)
		local modele = ville:FindFirstChild(v[1])
		if not modele then
			return
		end
		local couleur = Color3.fromRGB(tonumber(v[3]), tonumber(v[4]), tonumber(v[5]))
		for _, q in modele:GetDescendants() do
			if q:IsA("BasePart") and (q.Name == v[2] or q.Name == v[2] .. "B") then
				q.Color = couleur
			end
		end
	end
)

-- Repères invisibles des services.
local reperes = neuf("Reperes")
lire(
	[[
service_coffre -25312.04 3.09 11968.06 0
service_marche -25320.74 3.44 11963.09 0
service_passeur -25526.67 2.99 11975.8 0
service_poste -25326 3.17 11946.54 0
]],
	function(v)
		local p = piece(
			reperes,
			v[1],
			Vector3.one,
			CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4]))
				* CFrame.Angles(0, math.rad(tonumber(v[5])), 0),
			Color3.new(1, 1, 0),
			Enum.Material.SmoothPlastic
		)
		p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
	end
)

-- Sentiers : terre battue (matière Ground). Seule la matière des cases de surface change ; l'ancienne est gardée.
if ORDRE_RUES and not ville:FindFirstChild("Sol") then
	local dossier = enfant(ville, "Sol", "Folder")
	-- Numéro de la matière Ground, lu sur un cube écrit tout en bas puis remis comme avant.
	local coin = Vector3.new(-25325, -480, 11962)
	local cube = Region3.new(coin, coin + Vector3.one * VOXEL)
	local avant = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX)
	Terrain:WriteVoxels(cube, VOXEL, { { { Enum.Material.Ground } } }, { { { 1 } } })
	local terre = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX).SolidMaterialIndex[1][1][1]
	Terrain:WriteVoxelChannels(cube, VOXEL, avant)

	local segments, blocs = {}, {}
	local function toucher(x0, x1, z0, z1)
		local c = BLOC * VOXEL
		for a = math.floor(x0 / c), math.floor(x1 / c) do
			for b = math.floor(z0 / c), math.floor(z1 / c) do
				blocs[a * 100000 + b] = { a * c, b * c }
			end
		end
	end
	lire(
		[[
6 -25342 12208 -25352 12202 -25362 12192 -25368 12182 -25368 12172 -25368 12162 -25368 12152 -25368 12142 -25368 12132 -25368 12122 -25368 12112 -25368 12102 -25368 12092 -25368 12082 -25364 12072 -25360 12062 -25354 12052 -25352 12042 -25352 12032 -25348 12022 -25338 12012 -25328 12002 -25324 11992 -25324 11982 -25324 11972 -25324 11962 -25324 11962
6 -25532 11886 -25522 11896 -25512 11906 -25502 11908 -25492 11910 -25482 11920 -25472 11928 -25462 11930 -25452 11932 -25442 11938 -25432 11946 -25422 11946 -25412 11946 -25402 11946 -25392 11950 -25382 11960 -25372 11962 -25362 11962 -25352 11962 -25342 11962 -25332 11962 -25324 11962
6 -25488 11888 -25488 11898 -25478 11908 -25468 11918 -25458 11928 -25448 11934 -25438 11942 -25428 11946 -25418 11946 -25408 11946 -25398 11946 -25388 11954 -25378 11962 -25368 11962 -25358 11962 -25348 11962 -25338 11962 -25328 11962 -25324 11962
6 -25516 11944 -25506 11948 -25496 11948 -25486 11940 -25476 11936 -25466 11936 -25456 11936 -25446 11936 -25436 11944 -25426 11946 -25416 11946 -25406 11946 -25396 11946 -25386 11956 -25376 11962 -25366 11962 -25356 11962 -25346 11962 -25336 11962 -25326 11962 -25324 11962
6 -25438 11916 -25428 11920 -25418 11920 -25408 11920 -25398 11922 -25388 11922 -25378 11922 -25368 11926 -25358 11928 -25348 11932 -25338 11942 -25328 11952 -25324 11962 -25324 11962
6 -25432 11854 -25432 11864 -25424 11874 -25418 11884 -25414 11894 -25404 11904 -25394 11914 -25384 11920 -25374 11924 -25364 11926 -25354 11930 -25344 11936 -25334 11946 -25324 11956 -25324 11962
6 -25388 11900 -25378 11910 -25368 11920 -25358 11928 -25348 11932 -25338 11942 -25328 11952 -25324 11962 -25324 11962
6 -25494 12062 -25484 12064 -25474 12064 -25464 12060 -25454 12060 -25444 12060 -25434 12052 -25424 12042 -25414 12032 -25404 12022 -25394 12012 -25384 12002 -25378 11992 -25370 11982 -25360 11972 -25350 11962 -25340 11962 -25330 11962 -25324 11962
6 -25440 12042 -25430 12042 -25420 12034 -25410 12024 -25400 12014 -25390 12004 -25380 11994 -25372 11984 -25362 11974 -25352 11964 -25342 11962 -25332 11962 -25324 11962
6 -25416 11996 -25406 12000 -25396 12000 -25386 11992 -25376 11982 -25366 11972 -25356 11962 -25346 11962 -25336 11962 -25326 11962 -25324 11962
6 -25390 12074 -25380 12074 -25370 12066 -25360 12056 -25352 12046 -25352 12036 -25352 12026 -25342 12016 -25332 12006 -25324 11996 -25324 11986 -25324 11976 -25324 11966 -25324 11962
6 -25460 12106 -25450 12106 -25440 12098 -25436 12088 -25432 12078 -25432 12068 -25432 12058 -25424 12048 -25418 12038 -25408 12028 -25398 12018 -25388 12008 -25380 11998 -25376 11988 -25366 11978 -25356 11968 -25346 11962 -25336 11962 -25326 11962 -25324 11962
6 -25310 11870 -25310 11880 -25310 11890 -25310 11900 -25310 11910 -25310 11920 -25314 11930 -25320 11940 -25324 11950 -25324 11960 -25324 11962
6 -25298 12044 -25288 12040 -25284 12030 -25284 12020 -25288 12010 -25298 12000 -25308 11990 -25318 11980 -25322 11970 -25324 11962
6 -25348 12112 -25358 12110 -25364 12100 -25364 12090 -25364 12080 -25364 12070 -25360 12060 -25352 12050 -25352 12040 -25352 12030 -25346 12020 -25336 12010 -25326 12000 -25324 11990 -25324 11980 -25324 11970 -25324 11962
6 -25268 11930 -25278 11940 -25288 11950 -25298 11960 -25308 11962 -25318 11962 -25324 11962
6 -25476 11816 -25476 11826 -25470 11836 -25462 11846 -25452 11856 -25442 11866 -25432 11876 -25422 11886 -25412 11896 -25402 11906 -25392 11916 -25382 11920 -25372 11924 -25362 11928 -25352 11930 -25342 11938 -25332 11948 -25324 11958 -25324 11962
6 -25644 11962 -25634 11962 -25624 11962 -25614 11962 -25604 11962 -25594 11962 -25584 11962 -25574 11962 -25564 11962 -25554 11964 -25544 11970 -25534 11974 -25524 11980 -25514 11986 -25504 11994 -25494 11994 -25484 11994 -25474 11994 -25464 11994 -25454 11994 -25444 11994 -25434 11996 -25424 12000 -25414 12002 -25404 12002 -25394 12000 -25384 11990 -25374 11980 -25364 11970 -25354 11962 -25344 11962 -25334 11962 -25324 11962 -25324 11962
6 -25526 11976 -25516 11986 -25506 11992 -25496 11994 -25486 11994 -25476 11994 -25466 11994 -25456 11994 -25446 11994 -25436 11996 -25426 11998 -25416 12002 -25406 12002 -25396 12002 -25386 11992 -25376 11982 -25366 11972 -25356 11962 -25346 11962 -25336 11962 -25326 11962 -25324 11962
6 -25326 11948 -25324 11958 -25324 11962
]],
		function(v)
			local n = {}
			for i, t in v do
				n[i] = tonumber(t)
			end
			for i = 2, #n - 3, 2 do
				local s = { n[i], n[i + 1], n[i + 2], n[i + 3], n[1] / 2 }
				table.insert(segments, s)
				toucher(
					math.min(s[1], s[3]) - s[5] - 4,
					math.max(s[1], s[3]) + s[5] + 4,
					math.min(s[2], s[4]) - s[5] - 4,
					math.max(s[2], s[4]) + s[5] + 4
				)
			end
		end
	)
	for _, bloc in blocs do
		local cases, mini, maxi = {}, math.huge, -math.huge
		for a = 1, BLOC do
			cases[a] = {}
			for b = 1, BLOC do
				local x, z = bloc[1] + (a - 0.5) * VOXEL, bloc[2] + (b - 0.5) * VOXEL
				local grain = math.noise(x * 0.07, z * 0.07, 3.1) * 3 -- bord irrégulier
				local peint = false
				for _, s in segments do
					if peint then
						break
					end
					local dx, dz = s[3] - s[1], s[4] - s[2]
					local t = math.clamp(
						((x - s[1]) * dx + (z - s[2]) * dz) / math.max(dx * dx + dz * dz, 1e-3),
						0,
						1
					)
					local d = math.sqrt((x - s[1] - dx * t) ^ 2 + (z - s[2] - dz * t) ^ 2)
					peint = d < math.max(s[5] * 0.75 + grain * 0.5, 3)
				end
				if peint then
					local r =
						Workspace:Raycast(Vector3.new(x, 2500, z), Vector3.yAxis * -5000, sonde)
					if r then
						cases[a][b] = r.Position.Y
						mini, maxi = math.min(mini, r.Position.Y), math.max(maxi, r.Position.Y)
					end
				end
			end
		end
		if mini < math.huge then
			local y0 = math.floor(mini / VOXEL) - FOND - 1
			local haut = math.ceil(maxi / VOXEL) + 2 - y0
			local z = zone(bloc[1], y0, bloc[2], haut)
			local lu = Terrain:ReadVoxelChannels(z, VOXEL, CANAUX)
			local m, s = lu.SolidMaterialIndex, lu.SolidOccupancy
			local anciennes = {}
			for a = 1, BLOC do
				for b = 1, BLOC do
					local h = cases[a][b]
					if h then
						local bas = math.floor(h / VOXEL) - FOND - y0 + 1
						for y = math.max(bas, 1), haut do
							if s[a][y][b] > 0.004 and m[a][y][b] ~= terre then
								table.insert(
									anciennes,
									string.format("%d,%d,%d,%d;", a, y, b, m[a][y][b])
								)
								m[a][y][b] = terre
							end
						end
					end
				end
			end
			if #anciennes > 0 then
				local v = Instance.new("StringValue")
				v.Name = string.format("%d_%d_%d_%d", bloc[1], y0, bloc[2], haut)
				v.Value = table.concat(anciennes)
				v.Parent = dossier
				Terrain:WriteVoxelChannels(z, VOXEL, lu)
			end
		end
		task.wait()
	end
end

return string.format("Anse-aux-Mouettes posée : %d modèles neufs, %d s", faits, os.clock() - depart)
