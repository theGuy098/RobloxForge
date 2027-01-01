-- Écrit par tools/carte/dernierfeu_ville.py : ne pas retoucher à la main. La forme du terrain ne change jamais
-- (sol=garder) ; seules les rues changent de matière, et VIDER les remet comme avant.
-- En Edit, après la Fabrique (bib = "ModelesDernierFeu"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : mettre VIDER = true et lancer une fois. Rien hors de Workspace.Carte.DernierFeu n'est effacé.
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
	local ville = carte and carte:FindFirstChild("DernierFeu")
	if ville then
		depeindre(ville)
		ville:Destroy()
	end
	return "Dernier-Feu retiré"
end

local POSES = [[
dernier_feu_foyer_commun -9625.0 -9140.0 0 y=81.30 sol=garder cle=lot_1
dernier_feu_tente_de_tarn -9677.3 -9192.1 48 y=82.90 sol=garder cle=lot_2
dernier_feu_marmite_commune -9547.6 -9123.0 256 y=80.40 sol=garder cle=lot_3
dernier_feu_etal_des_reliques -9589.5 -9207.6 336 y=82.00 sol=garder cle=lot_4
dernier_feu_tente_des_blesses -9673.9 -9081.5 152 y=81.20 sol=garder cle=lot_5
dernier_feu_piquet_des_montures -9517.4 -8897.0 292 y=78.80 sol=garder cle=lot_6
dernier_feu_tour_de_guet -9577.1 -9290.9 338 y=83.50 sol=garder cle=lot_7
dernier_feu_forge_bachee -9933.8 -9167.0 85 y=100.40 sol=garder cle=lot_8
dernier_feu_enclos_sans_poids -9411.0 -9209.5 288 y=81.30 sol=garder cle=lot_9
dernier_feu_hutte_dalles -9806.6 -9234.9 281 y=89.80 sol=garder cle=lot_10
dernier_feu_tente_longue -9834.2 -9195.0 204 y=92.00 sol=garder cle=lot_11
dernier_feu_abri_lances -9879.8 -9215.8 112 y=96.70 sol=garder cle=lot_12
dernier_feu_hutte_ossements -9866.3 -9258.7 32 y=96.30 sol=garder cle=lot_13
dernier_feu_yourte_grise -9754.0 -8972.7 3 y=82.30 sol=garder cle=lot_14
dernier_feu_abri_chariot -9719.7 -8947.4 295 y=81.20 sol=garder cle=lot_15
dernier_feu_abri_bouclier -9740.3 -8904.5 201 y=81.40 sol=garder cle=lot_16
dernier_feu_hutte_dalles -9780.9 -8915.6 135 y=83.20 sol=garder cle=lot_17
dernier_feu_tente_rapiecee -9680.7 -9355.3 231 y=89.20 sol=garder cle=lot_18
dernier_feu_yourte_grise -9713.2 -9336.9 176 y=89.40 sol=garder cle=lot_19
dernier_feu_abri_bouclier -9745.5 -9371.4 96 y=92.30 sol=garder cle=lot_20
dernier_feu_hutte_dalles -9719.2 -9409.4 11 y=93.50 sol=garder cle=lot_21
dernier_feu_tente_rapiecee -9477.6 -8997.5 82 y=79.30 sol=garder cle=lot_22
dernier_feu_yourte_grise -9456.3 -9031.6 31 y=79.30 sol=garder cle=lot_23
dernier_feu_abri_chariot -9415.6 -9019.3 307 y=79.20 sol=garder cle=lot_24
dernier_feu_hutte_ossements -9413.2 -8973.4 222 y=79.10 sol=garder cle=lot_25
dernier_feu_abri_lances -9508.5 -9021.8 225 y=79.30 sol=garder cle=lot_26
dernier_feu_tente_longue -9591.9 -8988.1 199 y=79.00 sol=garder cle=lot_27
dernier_feu_hutte_ossements -9639.0 -8983.4 167 y=79.20 sol=garder cle=lot_28
dernier_feu_tente_rapiecee -9673.0 -8990.5 154 y=79.50 sol=garder cle=lot_29
dernier_feu_abri_lances -9729.7 -9009.3 134 y=81.50 sol=garder cle=lot_30
dernier_feu_abri_bouclier -9757.3 -9039.6 125 y=83.10 sol=garder cle=lot_31
dernier_feu_tente_longue -9791.7 -9091.1 105 y=85.60 sol=garder cle=lot_32
dernier_feu_hutte_ossements -9800.7 -9151.3 90 y=87.50 sol=garder cle=lot_33
dernier_feu_abri_chariot -9775.6 -9223.1 61 y=87.20 sol=garder cle=lot_34
dernier_feu_tente_longue -9736.3 -9268.9 38 y=87.00 sol=garder cle=lot_35
dernier_feu_hutte_dalles -9698.6 -9294.3 12 y=86.40 sol=garder cle=lot_36
dernier_feu_abri_chariot -9648.4 -9305.2 354 y=85.30 sol=garder cle=lot_37
dernier_feu_tente_rapiecee -9602.0 -9297.5 336 y=84.10 sol=garder cle=lot_38
dernier_feu_yourte_grise -9546.9 -9276.5 340 y=83.10 sol=garder cle=lot_39
dernier_feu_abri_lances -9514.2 -9249.2 312 y=82.30 sol=garder cle=lot_40
dernier_feu_hutte_ossements -9520.7 -9071.5 54 y=79.30 sol=garder cle=lot_41
dernier_feu_abri_bouclier -9551.1 -9042.3 30 y=79.30 sol=garder cle=lot_42
dernier_feu_yourte_grise -9612.1 -9025.5 358 y=79.50 sol=garder cle=lot_43
dernier_feu_abri_bouclier -9649.1 -9024.5 2 y=79.30 sol=garder cle=lot_44
dernier_feu_abri_chariot -9687.0 -9031.7 325 y=80.20 sol=garder cle=lot_45
dernier_feu_hutte_dalles -9719.9 -9055.7 308 y=81.30 sol=garder cle=lot_46
dernier_feu_hutte_ossements -9737.5 -9079.1 314 y=82.60 sol=garder cle=lot_47
dernier_feu_yourte_grise -9754.7 -9114.8 282 y=84.00 sol=garder cle=lot_48
dernier_feu_tente_rapiecee -9761.1 -9154.5 259 y=84.50 sol=garder cle=lot_49
dernier_feu_abri_lances -9750.0 -9192.8 250 y=85.70 sol=garder cle=lot_50
dernier_feu_abri_bouclier -9728.0 -9223.6 230 y=84.90 sol=garder cle=lot_51
dernier_feu_tente_rapiecee -9708.8 -9248.0 221 y=84.70 sol=garder cle=lot_52
dernier_feu_abri_lances -9676.2 -9259.9 194 y=83.60 sol=garder cle=lot_53
dernier_feu_tente_longue -9627.2 -9265.3 185 y=83.30 sol=garder cle=lot_54
dernier_feu_hutte_ossements -9591.8 -9251.0 148 y=82.50 sol=garder cle=lot_55
dernier_feu_abri_chariot -9561.2 -9239.0 156 y=82.10 sol=garder cle=lot_56
dernier_feu_tente_rapiecee -9534.7 -9220.4 136 y=82.00 sol=garder cle=lot_57
dernier_feu_yourte_grise -9663.2 -9225.3 100 y=82.60 sol=garder cle=lot_58
dernier_feu_abri_chariot -9699.5 -9137.9 355 y=83.00 sol=garder cle=lot_59
dernier_feu_hutte_dalles -9584.8 -9075.6 268 y=79.60 sol=garder cle=lot_60
dernier_feu_yourte_grise -9551.1 -9163.8 208 y=81.10 sol=garder cle=lot_61
dernier_feu_tente_longue -9513.0 -9190.5 238 y=81.10 sol=garder cle=lot_62
epee_geante_droite -9923.8 -9312.5 60 y=100.00 sol=garder cle=lot_63
crane_titan_penche -9318.6 -8882.9 230 y=77.50 sol=garder cle=lot_64
banniere_double_dechiree -9652.1 -9333.1 8 y=84.90 sol=garder cle=lot_65
bouclier_geant_rond -9684.9 -8800.2 170 y=79.40 sol=garder cle=lot_66
chariot_renverse -9325.0 -9140.0 270 y=79.00 sol=garder cle=lot_67
cairn_tombe_epee -9465.0 -8862.9 210 y=77.30 sol=garder cle=lot_68
lance_geante -9435.0 -9469.1 330 y=85.80 sol=garder cle=lot_69
palissade_droite -9922.1 -9098.2 98 y=93.30 sol=garder cle=lot_70
palissade_brisee -9881.9 -9166.1 85 y=92.50 sol=garder cle=lot_71
palissade_droite -9915.5 -9229.7 72 y=96.90 sol=garder cle=lot_72
palissade_droite -9840.8 -9348.4 46 y=94.40 sol=garder cle=lot_73
palissade_brisee -9788.4 -9391.6 33 y=93.10 sol=garder cle=lot_74
palissade_droite -9736.6 -9437.5 20 y=93.40 sol=garder cle=lot_75
palissade_brisee -9661.6 -9437.8 7 y=90.20 sol=garder cle=lot_76
palissade_droite -9593.6 -9438.4 354 y=88.50 sol=garder cle=lot_77
brasero -9847.7 -9228.5 0 y=92.10 sol=garder cle=feu_1
brasero -9757.2 -8936.6 0 y=81.50 sol=garder cle=feu_2
brasero -9710.3 -9378.9 0 y=90.04 sol=garder cle=feu_3
brasero -9438.2 -8997.4 0 y=79.20 sol=garder cle=feu_4
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Terrain }
assert(
	Workspace:Raycast(Vector3.new(-9650, 2500, -9150), Vector3.yAxis * -5000, sonde),
	"pas de terrain à Dernier-Feu : l'écrire d'abord (docs/reprise/branchement/dernierfeu_pose.md)"
)

local ville = enfant(enfant(Workspace, "Carte", "Folder"), "DernierFeu", "Folder")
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
			dossier = "DernierFeu",
			bib = "ModelesDernierFeu",
			portes = "fermees",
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

-- La Forge bâchée reste fermée : la porte qui intrigue ne s'ouvre pas.
for _, d in ville:GetDescendants() do
	if d.Name == "Porte_bache" then
		d:SetAttribute("Ouvrable", false)
		d:SetAttribute("Ouverte", false)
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

-- Marches, pierres de calage sous les abris, rondins des petits feux, lanternes de la Ronde, échelle de la tour.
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
Lueur -9847.7 98.6 -9228.5 1 1 1 0
Tronc -9842.04 92.73 -9234.16 5.6 1.8 1.8 135
Tronc -9853.36 93.75 -9234.16 5.6 1.8 1.8 225
Tronc -9853.36 93.69 -9222.84 5.6 1.8 1.8 315
Lueur -9757.2 88 -8936.6 1 1 1 0
Tronc -9751.54 82.25 -8930.94 5.6 1.8 1.8 45
Tronc -9762.86 82.66 -8942.26 5.6 1.8 1.8 225
Tronc -9762.86 82.48 -8930.94 5.6 1.8 1.8 315
Lueur -9710.3 96.54 -9378.9 1 1 1 0
Tronc -9704.64 90.64 -9373.24 5.6 1.8 1.8 45
Tronc -9704.64 91.3 -9384.56 5.6 1.8 1.8 135
Tronc -9715.96 91.83 -9384.56 5.6 1.8 1.8 225
Tronc -9715.96 91 -9373.24 5.6 1.8 1.8 315
Lueur -9438.2 85.7 -8997.4 1 1 1 0
Tronc -9432.54 80 -8991.74 5.6 1.8 1.8 45
Tronc -9432.54 80.02 -9003.06 5.6 1.8 1.8 135
Tronc -9443.86 80 -8991.74 5.6 1.8 1.8 315
Pieu -9519.5 81.42 -9051.7 0.6 6.4 0.6 0
Lampe -9519.5 85.12 -9051.7 1 1.2 1 0
Pieu -9592.9 81.39 -9000.4 0.6 6.4 0.6 0
Lampe -9592.9 85.09 -9000.4 1 1.2 1 0
Pieu -9758.6 84.8 -9061.9 0.6 6.4 0.6 0
Lampe -9758.6 88.5 -9061.9 1 1.2 1 0
Pieu -9774.1 87.1 -9149.4 0.6 6.4 0.6 0
Lampe -9774.1 90.8 -9149.4 1 1.2 1 0
Pieu -9755.4 88.55 -9236 0.6 6.4 0.6 0
Lampe -9755.4 92.25 -9236 1 1.2 1 0
Pieu -9674.6 86.3 -9274.6 0.6 6.4 0.6 0
Lampe -9674.6 90 -9274.6 1 1.2 1 0
Pieu -9585.4 85.45 -9280.9 0.6 6.4 0.6 0
Lampe -9585.4 89.15 -9280.9 1 1.2 1 0
Socle -9625 80.5 -9140 21 0.8 21 0
Socle -9547.6 79.05 -9123 39 0.9 27 256
Socle -9673.88 79.82 -9081.54 30.58 0.95 20.08 152
Echelle -9579.76 103.5 -9284.32 2 40 2 338
Marche -9924.64 98.28 -9166.2 6 2.25 1.3 85
Marche -9923.44 97.69 -9166.09 6 1.43 1.3 85
Socle -9933.43 98.21 -9166.97 24.78 2.57 20.74 85
Socle -9806.48 88.28 -9234.92 18 1.24 16.84 281
Socle -9834.12 89.92 -9194.82 30 2.35 15.19 204
Marche -9868.12 94.59 -9220.52 6 2.23 1.3 112
Marche -9867 94.06 -9220.97 6 1.27 1.3 112
Socle -9880.39 94.52 -9215.67 20.22 2.55 19.19 112
Marche -9860.15 94.25 -9248.86 6 2.1 1.3 32
Marche -9859.52 93.68 -9247.84 6 1.24 1.3 32
Socle -9866.3 94.25 -9258.7 18 2.3 17.82 32
Socle -9780.99 81.93 -8915.51 18 0.74 16.84 135
Socle -9680.64 87.73 -9355.25 16.78 1.14 13.85 231
Socle -9713.2 87.8 -9336.9 17.85 1.4 17.85 176
Marche -9733.96 90.8 -9372.61 6 1 1.3 96
Socle -9745.55 90.65 -9371.4 22.78 1.5 16 96
Marche -9716.99 92 -9398.01 6 1 1.3 11
Socle -9719.22 92.06 -9409.52 18 1.08 16.84 11
Marche -9747.8 81.6 -9046.25 6 1 1.3 125
Socle -9757.34 81.57 -9039.57 22.78 1.25 16 125
Marche -9781.46 83.97 -9093.84 6 1.25 1.3 105
Socle -9791.89 83.93 -9091.05 30 1.55 15.19 105
Marche -9789.1 85.7 -9151.3 6 1.59 1.3 90
Socle -9800.7 85.8 -9151.3 18 1.6 17.82 90
Marche -9729.77 85.4 -9260.55 6 1.2 1.3 38
Socle -9736.42 85.49 -9269.05 30 1.22 15.19 38
Marche -9696.19 84.62 -9282.95 6 1.55 1.3 12
Socle -9698.63 84.75 -9294.42 18 1.5 16.84 12
Socle -9719.8 80.05 -9055.78 18 0.7 16.84 308
Socle -9737.5 81.34 -9079.1 18 0.73 17.82 314
Socle -9749.48 84.27 -9192.5 20.22 1.06 19.19 250
Socle -9727.97 83.51 -9223.57 22.78 0.97 16 230
Socle -9708.75 83.43 -9247.94 16.78 0.75 13.85 221
Socle -9627.18 82 -9265.1 30 0.8 15.19 185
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

-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = ServerStorage.ModelesDernierFeu, neuf("Arbres")
local absents = {}
lire(
	[[
arbre_tordu_a -9351.5 65.7 -8705.2 275 1.04
arbre_tordu_a -9416.0 82.1 -9329.6 155 0.87
arbre_tordu_a -9311.6 74.2 -9519.6 130 0.87
arbre_tordu_a -9248.0 80.9 -9377.7 75 0.85
arbre_tordu_a -9264.4 79.9 -9203.9 305 1.04
arbre_tordu_a -9189.8 74.9 -9223.5 100 0.91
arbre_tordu_a -9972.2 119.2 -9497.2 140 1.09
arbre_tordu_a -9664.2 75.0 -8701.5 280 1.13
arbre_tordu_a -9625.4 90.8 -9457.3 140 1.08
arbre_tordu_a -10065.2 113.0 -9229.5 265 0.91
arbre_tordu_a -9671.3 79.3 -8895.5 215 1.11
arbre_tordu_a -9389.2 78.5 -8976.4 25 0.91
arbre_tordu_a -9416.7 76.9 -8786.7 135 1.06
arbre_tordu_a -9445.6 77.6 -8892.5 75 1.15
arbre_tordu_a -9915.8 115.4 -9567.1 300 1.18
arbre_tordu_a -9556.9 82.5 -9641.0 145 0.89
arbre_tordu_a -9983.4 108.9 -9346.0 200 1.18
arbre_tordu_a -9589.5 94.0 -9542.4 300 0.88
arbre_tordu_a -9390.8 79.0 -9134.5 270 1.1
arbre_tordu_a -9493.8 78.5 -8963.9 195 0.97
arbre_tordu_a -10053.0 94.2 -8877.9 80 0.93
arbre_tordu_a -9846.8 84.4 -8820.8 270 0.86
arbre_tordu_a -9975.5 105.3 -9249.0 210 0.98
arbre_tordu_a -9342.9 83.4 -9405.7 15 1.17
arbre_tordu_a -9330.8 81.9 -9327.8 40 0.96
arbre_tordu_a -9543.2 86.8 -9436.1 140 1.04
arbre_tordu_a -9883.3 99.6 -9373.2 255 1.09
arbre_tordu_a -9724.6 87.4 -9320.4 115 1.18
arbre_tordu_b -9820.9 84.0 -8935.4 330 1.07
arbre_tordu_b -9896.3 91.8 -9051.5 45 1
arbre_tordu_b -10032.2 104.0 -8988.9 90 1.13
arbre_tordu_b -9386.9 86.2 -9483.7 20 0.89
arbre_tordu_b -9726.0 81.9 -8763.1 165 0.87
arbre_tordu_b -10024.1 105.0 -9080.2 270 1
arbre_tordu_b -9543.9 71.8 -8667.3 240 1.03
arbre_tordu_b -9754.7 99.3 -9518.2 120 0.92
arbre_tordu_b -9878.4 85.6 -8727.8 280 1.19
arbre_tordu_b -10123.9 117.4 -9149.2 335 0.86
arbre_tordu_b -9889.9 97.1 -9288.7 280 1.13
arbre_tordu_b -9996.6 104.2 -9175.5 310 0.9
arbre_tordu_b -9221.0 68.9 -8844.1 60 1.15
arbre_tordu_b -9171.7 71.3 -9034.6 170 0.9
arbre_tordu_b -9273.7 78.1 -9078.2 205 0.88
arbre_tordu_b -9918.8 92.3 -8969.6 340 0.92
arbre_tordu_b -9361.8 81.3 -9243.1 305 0.94
arbre_tordu_b -9950.3 93.3 -8892.7 0 1.09
arbre_tordu_b -10094.7 108.6 -9036.3 325 0.93
arbre_tordu_b -9601.6 78.6 -8941.5 300 0.91
arbre_tordu_b -9840.6 89.8 -9170.4 240 1.11
arbre_tordu_b -9852.8 103.8 -9496.2 5 1.13
arbre_tordu_b -9519.3 82.4 -9292.2 135 0.85
arbre_tordu_b -9397.2 79.0 -9562.5 250 0.97
arbre_tordu_b -9757.2 76.8 -8644.4 130 0.98
arbre_tordu_b -9170.1 73.9 -9143.2 205 0.88
arbre_tordu_b -9322.2 72.3 -8776.4 95 1.01
arbre_tordu_b -9778.9 97.0 -9626.1 130 0.89
arbre_tordu_b -9502.0 90.1 -9530.8 140 1.06
arbre_tordu_b -9627.4 79.3 -8807.7 155 1.08
arbre_tordu_b -9768.5 82.3 -9057.5 320 0.88
arbre_tordu_b -9509.8 76.9 -8745.0 345 1.16
arbre_tordu_b -9707.9 79.9 -8983.9 190 1.09
arbre_tordu_b -9472.7 78.7 -9066.1 10 0.99
arbre_tordu_b -9249.0 69.2 -9469.1 295 1
arbre_tordu_b -9930.2 106.5 -9433.3 165 1.17
arbre_tordu_b -9165.6 63.6 -8898.5 65 1.19
arbre_tordu_b -9467.8 86.5 -9599.9 150 1.03
arbre_tordu_b -9735.0 80.6 -8847.5 40 0.88
arbre_tordu_b -9991.8 93.4 -8799.6 165 0.91
arbre_tordu_b -9667.7 98.3 -9556.5 325 1.15
arbre_tordu_c -9647.9 92.3 -9629.3 75 0.96
arbre_tordu_c -10051.4 113.0 -9309.7 295 1.16
arbre_tordu_c -9905.8 94.8 -9127.6 155 0.86
arbre_tordu_c -9628.1 87.4 -9381.6 330 0.93
arbre_tordu_c -9484.0 83.6 -9372.4 25 0.88
arbre_tordu_c -10036.3 121.2 -9420.9 330 1.05
arbre_tordu_c -9181.3 67.2 -9337.2 80 1.13
arbre_tordu_c -9211.7 74.8 -8968.1 300 1.02
arbre_tordu_c -9781.9 95.9 -9431.1 230 1.01
arbre_tordu_c -9439.2 68.5 -8699.8 230 0.96
arbre_tordu_c -9813.9 92.6 -9332.9 330 1.07
arbre_tordu_c -9309.3 77.7 -9005.1 100 1.1
arbre_tordu_c -9486.6 80.5 -9209.1 315 0.9
arbre_tordu_c -9778.0 87.5 -9265.2 270 1.02
rocher_moyen_b -9626.9 67.2 -8624.4 165 0.92
]],
	function(v)
		local source = bib:FindFirstChild(v[1])
		if not source then
			absents[v[1]] = true
			return
		end
		local x, y, z, lacet, ech =
			tonumber(v[2]), tonumber(v[3]), tonumber(v[4]), tonumber(v[5]), tonumber(v[6])
		local m = source:Clone()
		for _, q in m:GetDescendants() do
			if q:IsA("BasePart") then
				q.CanCollide, q.Anchored = false, true
			end
		end
		m.WorldPivot = CFrame.identity
		m:ScaleTo(ech)
		m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(lacet), 0))
		m.Parent = arbres
		local t = piece(
			m,
			"Tronc_solide",
			Vector3.new(8 * ech, 2.4 * ech, 2.4 * ech),
			CFrame.new(x, y + 4 * ech, z) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.new(),
			Enum.Material.Wood
		)
		t.Shape, t.Transparency, t.CastShadow = Enum.PartType.Cylinder, 1, false
	end
)

-- Repères invisibles : services, habitants, points de l'histoire.
local reperes = neuf("Reperes")
lire(
	[[
coffre -9602.74 81.22 -9185.24 -53.29
marche -9596.21 81.15 -9177.64 -53.29
passeur -9543 78.8 -8880.03 -158.38
poste -9576.38 82.72 -9272.01 -30.92
porte_maitre -9666.6 82.9 -9182.46 48
porte_auberge -9566.04 80.4 -9127.6 -104
porte_halle -9595.6 82 -9193.9 -24
porte_hospice -9666.86 81.2 -9094.74 152
porte_ecurie -9532.23 78.8 -8891.01 -68
porte_garde -9581.97 83.5 -9278.85 -22
porte_porte_fermee -9923.24 100.4 -9166.08 85
Veuve_Tarn -9659 82.2 -9177.4 0
cuisinier_du_camp -9570.9 79.93 -9124.8 0
troqueur -9603.6 81.21 -9183.3 0
guérisseur -9660.5 80.1 -9099.2 0
guetteuse -9579.8 82.68 -9272.2 0
passeur -9536.9 78.82 -8885.1 0
c8_01_Le_dernier_camp -9651.4 81.91 -9181.3 0
Veillée -9603 80.43 -9122 0
arrivée_du_passeur -9536.3 78.55 -8870.3 0
c8_table_des_cassures -9634 81.1 -9150 0
c8_dernier_feu_veuve -9650 81.4 -9160 0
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

-- Rues, Rond du Feu et petits feux : terre tassée. Seule la matière des cases de surface change ; l'ancienne est gardée.
if ORDRE_RUES and not ville:FindFirstChild("Sol") then
	local dossier = enfant(ville, "Sol", "Folder")
	-- Numéro de la matière Ground, lu sur un cube écrit tout en bas puis remis comme avant.
	local coin = Vector3.new(-9650, -480, -9150)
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
6 -9650 -9130 -9615 -9054 -9570 -9000 -9557 -8975 -9539 -8893 -9497 -8789 -9478 -8737 -9476 -8709 -9477 -8667 -9474 -8651
8 -9492 -9075 -9513 -9050 -9523 -9041 -9546 -9024 -9565 -9015 -9585 -9008 -9612 -9003 -9640 -9003 -9654 -9005 -9681 -9012 -9701 -9020 -9719 -9031 -9740 -9049 -9754 -9065 -9768 -9089 -9777 -9116 -9780 -9129 -9780 -9157 -9779 -9171 -9771 -9198 -9761 -9217 -9745 -9240 -9724 -9258 -9706 -9269 -9680 -9279 -9666 -9282 -9638 -9285 -9610 -9282 -9597 -9279 -9571 -9268 -9553 -9257 -9536 -9245 -9514 -9222
8 -9636 -9185 -9642 -9240 -9663 -9284
8 -9668 -9125 -9711 -9117 -9725 -9113 -9769 -9088
8 -9610 -9097 -9601 -9046 -9594 -9034 -9578 -9009
8 -9587 -9166 -9541 -9188 -9531 -9197 -9511 -9219
6 -9771 -9199 -9844 -9228
6 -9701 -9019 -9752 -8936
6 -9676 -9281 -9711 -9375
6 -9511 -9051 -9442 -8997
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
-9625 -9140 56
-9844 -9228 23
-9752 -8936 23
-9710 -9375 23
-9442 -8997 23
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
	string.format("Dernier-Feu posé : %d modèles neufs, %d s", faits, os.clock() - depart)
for nom in absents do
	rapport ..= " ; arbre absent de la bibliothèque : " .. nom
end
return rapport
