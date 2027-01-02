-- Écrit par tools/carte/brm_ville.py : ne pas retoucher à la main. La forme du terrain ne change jamais
-- (sol=garder) ; seules les rues changent de matière, et VIDER les remet comme avant.
-- En Edit, après la Fabrique (bib = "ModelesBrechemoulin"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : mettre VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Brechemoulin n'est effacé.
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
	local ville = carte and carte:FindFirstChild("Brechemoulin")
	if ville then
		depeindre(ville)
		ville:Destroy()
	end
	return "Brèchemoulin retiré"
end

local POSES = [[
cave_entree -2870.4 5008.2 335 y=73.10 sol=garder cle=brm_0
grand_moulin -2836.0 4927.0 335 y=88.60 sol=garder cle=brm_1
ecurie_de_nell -2985.0 4999.0 90 y=77.90 sol=garder cle=brm_3
poste_d_ulric -2868.0 5069.0 270 y=71.00 sol=garder cle=brm_4
auberge_de_la_meule -3010.0 5075.0 90 y=79.50 sol=garder cle=brm_5
forge_du_rhabilleur -2901.0 5123.0 180 y=79.50 sol=garder cle=brm_6
halle_au_grain -2947.6 5150.5 219.5 y=79.10 sol=garder cle=brm_2
moulin_brechemoulin -3016.0 4946.0 45 y=72.60 sol=garder cle=brm_7
maison_du_four -3023.5 5000.0 98.7 y=80.50 sol=garder cle=brm_8
maison_meuniere -2914.6 4956.4 251.1 y=75.20 sol=garder cle=brm_9
maison_longue -2969.6 4949.3 75.7 y=73.30 sol=garder cle=brm_10
maison_des_toiles -2963.8 4875.9 93.7 y=71.90 sol=garder cle=brm_11
maison_charretier -3024.0 5164.7 214.5 y=74.40 sol=garder cle=brm_12
maison_grainetiere -2918.1 5175.6 149.7 y=84.70 sol=garder cle=brm_13
maison_haute -2806.7 5109.7 156.5 y=82.40 sol=garder cle=brm_14
maison_des_girouettes -2813.2 5069.7 333.1 y=78.50 sol=garder cle=brm_15
maison_du_tailleur_de_meules -2775.8 5169.3 163.3 y=89.20 sol=garder cle=brm_16
maison_des_veilleurs -3052.5 5069.1 154.8 y=81.70 sol=garder cle=brm_17
maison_au_pigeonnier -3058.9 5014.2 26.1 y=79.40 sol=garder cle=brm_18
maison_ancien_moulin -3054.1 5123.3 34.5 y=77.80 sol=garder cle=brm_19
grenier_sur_pilotis -3050.8 5177.1 211 y=73.30 sol=garder cle=brm_20
bascule_a_grain -2978.0 5064.8 42.7 y=77.00 sol=garder cle=brm_21
pile_de_sacs -2884.3 4908.9 327.3 y=80.80 sol=garder cle=brm_22
girouette_coq -2902.0 5073.4 325.5 y=70.90 sol=garder cle=brm_23
girouette_epi -2930.1 5021.8 279.8 y=71.80 sol=garder cle=brm_24
girouette_chat -2932.7 5005.2 334.8 y=71.60 sol=garder cle=brm_25
girouette_moulinet -2901.4 4900.4 349 y=79.90 sol=garder cle=brm_26
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Terrain }
assert(
	Workspace:Raycast(Vector3.new(-2938, 2500, 5062), Vector3.yAxis * -5000, sonde),
	"pas de terrain à Brèchemoulin : voir docs/reprise/POSE_DES_VILLES.md"
)

local ville = enfant(enfant(Workspace, "Carte", "Folder"), "Brechemoulin", "Folder")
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
		poser({
			dossier = "Brechemoulin",
			bib = "ModelesBrechemoulin",
			poses = table.concat(paquet, "\n"),
		})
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

-- Couleurs d'Atelier, maison par maison.
lire(
	[[

]],
	function(v)
		local m = ville:FindFirstChild(v[1])
		local p = m and m.Visuel:FindFirstChild(v[2])
		if p then
			p.Color = Color3.fromRGB(tonumber(v[3]), tonumber(v[4]), tonumber(v[5]))
		end
	end
)

-- Les canaux suivent la pente : chaque module penche autour de son milieu (marqué pour ne pas pencher deux fois).
lire(
	[[

]],
	function(v)
		local m = ville:FindFirstChild(v[1])
		if m and not m:GetAttribute("Tangage") then
			local angle = tonumber(v[2])
			m:PivotTo(m:GetPivot() * CFrame.Angles(math.rad(angle), 0, 0))
			m:SetAttribute("Tangage", angle)
		end
	end
)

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

-- Marches et socles de pierre sous les bâtiments, lueur des lampadaires et des braseros.
local STYLES = {
	Marche = { Color3.fromRGB(104, 86, 70), Enum.Material.WoodPlanks },
	Socle = { Color3.fromRGB(128, 122, 112), Enum.Material.Slate },
	Tronc = { Color3.fromRGB(98, 82, 68), Enum.Material.Wood },
	Pieu = { Color3.fromRGB(70, 58, 46), Enum.Material.Wood },
	Lampe = { Color3.fromRGB(248, 178, 66), Enum.Material.Neon },
	Lueur = { Color3.fromRGB(255, 140, 60), Enum.Material.SmoothPlastic },
}
local ouvrages = neuf("Ouvrages")
lire(
	[[
Marche -2845.3 83.64 4946.94 6 8.52 1.3 335
Marche -2845.8 82.97 4948.03 6 7.86 1.3 335
Marche -2846.31 82.31 4949.11 6 7.18 1.3 335
Marche -2846.82 81.64 4950.2 6 6.52 1.3 335
Marche -2847.33 80.83 4951.29 6 6.13 1.3 335
Marche -2847.83 80.31 4952.38 6 5.18 1.3 335
Marche -2848.34 79.54 4953.46 6 4.72 1.3 335
Marche -2848.85 78.95 4954.55 6 3.9 1.3 335
Marche -2849.35 78.34 4955.64 6 3.12 1.3 335
Marche -2849.86 77.75 4956.73 6 2.3 1.3 335
Marche -2850.37 77.17 4957.81 6 1.46 1.3 335
Marche -2845.3 83.64 4946.94 6 8.52 1.3 335
Marche -2845.8 82.97 4948.03 6 7.86 1.3 335
Marche -2846.31 82.31 4949.11 6 7.18 1.3 335
Marche -2846.82 81.64 4950.2 6 6.52 1.3 335
Marche -2847.33 80.83 4951.29 6 6.13 1.3 335
Marche -2847.83 80.31 4952.38 6 5.18 1.3 335
Marche -2848.34 79.54 4953.46 6 4.72 1.3 335
Marche -2848.85 78.95 4954.55 6 3.9 1.3 335
Marche -2849.35 78.34 4955.64 6 3.12 1.3 335
Marche -2849.86 77.75 4956.73 6 2.3 1.3 335
Marche -2850.37 77.17 4957.81 6 1.46 1.3 335
Socle -2844.31 82.96 4923.12 55.06 9.49 36.71 335
Marche -2971.6 75.88 4999 6 2.75 1.3 90
Marche -2970.4 75.33 4999 6 1.85 1.3 90
Marche -2969.2 74.7 4999 6 1.1 1.3 90
Marche -2971.6 75.88 4999 6 2.75 1.3 90
Marche -2970.4 75.33 4999 6 1.85 1.3 90
Marche -2969.2 74.7 4999 6 1.1 1.3 90
Socle -2984.95 75.28 4999 21 3.45 25.1 90
Marche -2876.4 69.66 5066 6 1.38 1.3 270
Socle -2867 69.49 5065 15 1.22 13 270
Socle -3011 77.76 5078.5 28 1.67 17 90
Marche -2892.4 76.81 5118.6 6 4.07 1.3 180
Marche -2892.4 76.25 5117.4 6 3.19 1.3 180
Marche -2892.4 75.69 5116.2 6 2.31 1.3 180
Marche -2892.4 75.11 5115 6 1.48 1.3 180
Socle -2899 76.05 5128 21 5.1 13 180
Marche -2958.92 76.08 5136.77 6 4.65 1.3 219.5
Marche -2959.69 75.5 5135.84 6 3.8 1.3 219.5
Marche -2960.45 75 5134.91 6 2.79 1.3 219.5
Marche -2961.21 74.49 5133.99 6 1.81 1.3 219.5
Marche -2961.98 74.01 5133.06 6 0.79 1.3 219.5
Socle -2947.6 75.44 5150.5 55.6 5.52 33.6 219.5
Socle -3014.2 69.25 4945.13 36.37 5.97 44.94 45
Marche -3009.76 78.33 5002.55 6 2.55 1.3 98.7
Marche -3008.57 77.79 5002.37 6 1.61 1.3 98.7
Socle -3023.47 76.76 4996.2 24.49 5.67 24.19 98.7
Marche -2922.39 73.15 4950.14 6 2.8 1.3 251.1
Marche -2923.53 72.64 4949.75 6 1.81 1.3 251.1
Marche -2924.66 72.14 4949.36 6 0.83 1.3 251.1
Socle -2912.03 73.26 4951.99 23 2.08 15 251.1
Marche -2957.79 71.85 4954.79 6 1.1 1.3 75.7
Socle -2967.88 70.14 4949.72 34.82 4.52 21.04 75.7
Socle -2963.29 68.16 4875.82 24.18 5.69 22.69 93.7
Marche -3031.47 72.94 5158.43 6 1.63 1.3 214.5
Marche -3032.15 72.37 5157.44 6 0.76 1.3 214.5
Socle -3020.42 72.51 5162.85 27 1.98 14 214.5
Marche -2914.39 81.34 5161.32 6 4.92 1.3 149.7
Marche -2913.78 80.67 5160.29 6 4.26 1.3 149.7
Marche -2913.18 80.01 5159.25 6 3.58 1.3 149.7
Marche -2912.57 79.37 5158.21 6 2.85 1.3 149.7
Marche -2911.97 78.74 5157.18 6 2.11 1.3 149.7
Marche -2911.36 78.12 5156.14 6 1.35 1.3 149.7
Socle -2917.01 81.2 5173.56 17.03 5.2 23.32 149.7
Marche -2797.97 80.71 5104.15 6 1.37 1.3 66.5
Socle -2805.83 79.46 5107.69 17.39 4.09 25.44 156.5
Marche -2815.51 77 5083.1 6 1.2 1.3 333.1
Socle -2811.81 74.85 5072.68 34.18 5.5 21.37 333.1
Marche -2765.44 87.3 5164.68 6 2.49 1.3 163.3
Marche -2765.09 86.71 5163.53 6 1.69 1.3 163.3
Marche -2764.75 86.03 5162.38 6 1.05 1.3 163.3
Socle -2789.5 86.52 5166.23 11 3.56 11 163.3
Socle -3051.13 79.66 5070.3 28.5 2.28 16 154.8
Marche -3050.57 78.09 5023.7 6 0.82 1.3 26.1
Socle -3058.29 77.05 5014.52 34.17 2.9 22.16 26.1
Marche -3045.75 75.11 5135.46 6 3.58 1.3 34.5
Marche -3045.07 74.45 5136.44 6 2.9 1.3 34.5
Marche -3044.39 73.75 5137.43 6 2.3 1.3 34.5
Marche -3043.71 73.05 5138.42 6 1.7 1.3 34.5
Socle -3051.97 74.79 5125.48 31.83 4.22 22.57 34.5
Marche -3055.23 71.98 5169.73 6 0.85 1.3 211
Socle -3051.23 71.83 5176.46 12.28 1.15 14.94 211
]],
	function(v)
		local n = {}
		for i = 2, 8 do
			n[i] = tonumber(v[i])
		end
		local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		local taille = Vector3.new(n[5], n[6], n[7])
		if v[1] == "Echelle" then
			local t = Instance.new("TrussPart")
			t.Name, t.Anchored, t.Size, t.CFrame = "Echelle", true, taille, cadre
			t.Color, t.Parent = STYLES.Pieu[1], ouvrages
			return
		end
		local s = STYLES[v[1]]
		local p = piece(ouvrages, v[1], taille, cadre, s[1], s[2])
		if v[1] == "Tronc" then
			p.Shape = Enum.PartType.Cylinder
		elseif v[1] == "Lampe" or v[1] == "Lueur" then
			-- Attache « lumiere » : allumée le soir par NightLights, comme les lanternes des modèles.
			p.CanCollide, p.CastShadow = false, false
			local a = Instance.new("Attachment")
			a.Name = "lumiere"
			local feu = v[1] == "Lueur"
			a:SetAttribute("Portee", if feu then 30 else 22)
			a:SetAttribute("Intensite", if feu then 1.6 else 1)
			a:SetAttribute(
				"Couleur",
				Color3.fromRGB(255, if feu then 140 else 170, if feu then 60 else 90)
			)
			if feu then
				p.Transparency = 1
			end
			a.Parent = p
			a:AddTag("PointCarte")
		end
	end
)

-- Repères invisibles : services, habitants, points de l'histoire.
local reperes = neuf("Reperes")
lire(
	[[
coffre -2972 74.7 5120 0
passeur -2956 72.65 5022 0
poste -2893 68.55 5051 0
Jorna -2880 68.35 5023 0
Ulric -2912 71.5 5062 0
Nell -2962 73.3 5018 0
halle_aux_farines -2925 71.68 5035 0
porte_de_la_cave -2864 73.05 4992 0
porte_de_Brèchemoulin -2782 81 5138 0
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

-- Rues et carrefour : terre battue. Seule la matière des cases de surface change ; l'ancienne est gardée.
if ORDRE_RUES and not ville:FindFirstChild("Sol") then
	local dossier = enfant(ville, "Sol", "Folder")
	-- Numéro de la matière Ground, lu sur un cube écrit tout en bas puis remis comme avant.
	local coin = Vector3.new(-2938, -480, 5062)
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
20.0 -2940 5060 -2942 5046 -2945 5032 -2947 5018 -2949 5005 -2950 4991 -2949 4977 -2946 4963 -2941 4950 -2937 4937 -2934 4923 -2933 4909 -2934 4895 -2935 4881 -2936 4867 -2935 4853 -2934 4839 -2930 4826 -2926 4812 -2920 4799 -2915 4786 -2910 4773 -2904 4760 -2898 4748 -2891 4736 -2883 4724 -2874 4714 -2864 4704 -2854 4694 -2844 4684 -2834 4674 -2825 4663
13.0 -2615 5321 -2624 5311 -2633 5300 -2640 5288 -2647 5276 -2654 5263 -2661 5251 -2668 5240 -2676 5228 -2684 5216 -2692 5205 -2700 5193 -2708 5182 -2718 5171 -2728 5162 -2740 5154 -2752 5148 -2765 5144 -2779 5140 -2792 5136 -2806 5131 -2818 5126 -2831 5119 -2844 5113 -2856 5108 -2870 5104 -2883 5100 -2896 5095 -2908 5088 -2920 5079 -2930 5070 -2940 5060
12.0 -2938 5060 -2947 5071 -2957 5081 -2967 5090 -2977 5100 -2988 5109 -2999 5117 -3010 5126 -3021 5135 -3032 5143 -3044 5151 -3056 5159 -3068 5166 -3079 5174 -3091 5182 -3101 5191 -3111 5201 -3121 5211 -3131 5221 -3142 5230 -3154 5237 -3166 5244 -3179 5249 -3192 5255 -3204 5261 -3216 5269 -3226 5279 -3235 5290 -3242 5302 -3248 5314 -3254 5327
8 -2936 4925 -2900 4932 -2872 4950 -2852 4964
9 -2926 5044 -2902 5046 -2884 5034 -2872 5016 -2866 4996
8 -2938 5058 -2966 5046 -3000 5030 -3040 5028 -3085 5050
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
	local ronds = {}
	lire(
		[[
-2938 5062 30
]],
		function(v)
			local r = { tonumber(v[1]), tonumber(v[2]), tonumber(v[3]) }
			table.insert(ronds, r)
			toucher(r[1] - r[3] - 6, r[1] + r[3] + 6, r[2] - r[3] - 6, r[2] + r[3] + 6)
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
				for _, r in ronds do
					peint = peint or (x - r[1]) ^ 2 + (z - r[2]) ^ 2 < (r[3] + grain) ^ 2
				end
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

local rapport =
	string.format("Brasillon posé : %d modèles neufs, %d s", faits, os.clock() - depart)
return rapport
