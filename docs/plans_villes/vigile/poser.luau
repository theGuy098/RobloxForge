-- Écrit par tools/carte/vigile_ville.py : ne pas retoucher à la main. La forme du terrain ne change jamais
-- (sol=garder) ; seules les rues changent de matière, et VIDER les remet comme avant.
-- En Edit, après la Fabrique (bib = "ModelesVigile"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : mettre VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Vigile n'est effacé.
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
	local ville = carte and carte:FindFirstChild("Vigile")
	if ville then
		depeindre(ville)
		ville:Destroy()
	end
	return "Vigile retirée"
end

local POSES = [[
vigile_poste_veilleurs 5848.0 -21972.0 0 y=105.38 sol=garder cle=poste_veilleurs
vigile_maison_soins_lunne 5796.0 -21919.0 90 y=102.55 sol=garder cle=maison_soins
vigile_maison_7_doyenne 5916.0 -21923.0 270 y=99.39 sol=garder cle=maison_doyenne
montee_mat_cloches_a 5888.0 -21879.0 0 y=95.57 sol=garder cle=mat_place
vigile_bains_vapeur 5634.0 -21640.9 295.85 y=80.50 sol=garder cle=bains
vigile_maison_1_foyer 5940.4 -22389.2 282.21 y=122.80 sol=garder cle=maison_1
vigile_maison_2_tisserande 5950.2 -22339.1 282.21 y=123.03 sol=garder cle=maison_2
vigile_maison_4_croupe 5883.9 -22373.3 102.21 y=119.47 sol=garder cle=maison_3
vigile_maison_3_tourelle 5990.3 -22325.2 346.03 y=123.15 sol=garder cle=maison_4
vigile_maison_5_en_l 5935.9 -22268.7 166.03 y=122.07 sol=garder cle=maison_5
vigile_maison_6_caves 5978.9 -22265.9 166.03 y=122.17 sol=garder cle=maison_6
vigile_maison_7_doyenne 6026.4 -22354.1 47.93 y=124.03 sol=garder cle=maison_7
vigile_maison_1_foyer 6048.6 -22287.9 227.93 y=120.20 sol=garder cle=maison_8
vigile_maison_2_tisserande 6076.8 -22320.6 227.93 y=119.85 sol=garder cle=maison_9
vigile_maison_5_en_l 5809.4 -22377.4 275.44 y=112.35 sol=garder cle=maison_10
vigile_maison_6_caves 5805.8 -22334.9 275.44 y=111.63 sol=garder cle=maison_11
vigile_maison_3_tourelle 5811.2 -22277.2 275.44 y=112.05 sol=garder cle=maison_12
vigile_maison_7_doyenne 5815.4 -22227.3 275.44 y=112.45 sol=garder cle=maison_13
vigile_maison_4_croupe 5818.6 -22170.4 275.44 y=112.07 sol=garder cle=maison_14
vigile_maison_5_en_l 5734.1 -22370.7 95.44 y=107.90 sol=garder cle=maison_15
vigile_maison_7_doyenne 5746.8 -22323.9 95.44 y=107.99 sol=garder cle=maison_16
vigile_maison_6_caves 5750.5 -22278.2 95.44 y=108.60 sol=garder cle=maison_17
vigile_maison_1_foyer 5753.4 -22237.6 95.44 y=108.35 sol=garder cle=maison_18
vigile_maison_2_tisserande 5758.4 -22194.7 95.44 y=108.60 sol=garder cle=maison_19
vigile_maison_3_tourelle 5762.7 -22151.0 95.44 y=108.90 sol=garder cle=maison_20
vigile_maison_5_en_l 5859.0 -22144.2 330.7 y=113.75 sol=garder cle=maison_21
vigile_maison_4_croupe 5898.4 -22110.2 330.7 y=112.96 sol=garder cle=maison_22
vigile_maison_6_caves 5792.5 -22103.5 150.7 y=110.45 sol=garder cle=maison_23
vigile_maison_7_doyenne 5830.3 -22083.0 150.7 y=111.00 sol=garder cle=maison_24
vigile_maison_1_foyer 5868.7 -22059.7 150.7 y=110.67 sol=garder cle=maison_25
vigile_maison_2_tisserande 5947.1 -22118.2 28.82 y=113.50 sol=garder cle=maison_26
vigile_maison_6_caves 5990.0 -22141.8 28.82 y=112.82 sol=garder cle=maison_27
vigile_maison_4_croupe 5953.9 -22056.2 208.82 y=108.80 sol=garder cle=maison_28
vigile_maison_3_tourelle 6016.0 -22170.4 46.86 y=114.03 sol=garder cle=maison_29
vigile_maison_1_foyer 6049.4 -22207.7 46.86 y=115.17 sol=garder cle=maison_30
vigile_maison_7_doyenne 6093.5 -22252.5 46.86 y=114.37 sol=garder cle=maison_31
vigile_maison_4_croupe 6134.1 -22292.5 46.86 y=113.60 sol=garder cle=maison_32
vigile_maison_5_en_l 6052.5 -22110.0 226.86 y=107.60 sol=garder cle=maison_33
vigile_maison_2_tisserande 6078.2 -22148.6 226.86 y=108.30 sol=garder cle=maison_34
vigile_maison_3_tourelle 6132.7 -22207.0 226.86 y=108.57 sol=garder cle=maison_35
vigile_maison_5_en_l 6167.5 -22232.9 226.86 y=108.91 sol=garder cle=maison_36
vigile_maison_2_tisserande 5576.7 -22323.2 273.18 y=90.30 sol=garder cle=maison_37
vigile_maison_4_croupe 5577.1 -22265.1 273.18 y=90.13 sol=garder cle=maison_38
vigile_maison_3_tourelle 5582.5 -22216.3 273.18 y=90.31 sol=garder cle=maison_39
vigile_maison_6_caves 5585.2 -22170.4 273.18 y=90.70 sol=garder cle=maison_40
vigile_maison_7_doyenne 5587.7 -22114.4 273.18 y=91.79 sol=garder cle=maison_41
vigile_maison_1_foyer 5592.1 -22062.6 273.18 y=92.60 sol=garder cle=maison_42
vigile_maison_2_tisserande 5594.0 -22011.6 273.18 y=92.20 sol=garder cle=maison_43
vigile_maison_6_caves 5596.7 -21962.7 273.18 y=90.90 sol=garder cle=maison_44
vigile_maison_4_croupe 5519.4 -22315.9 93.18 y=85.40 sol=garder cle=maison_45
vigile_maison_3_tourelle 5519.4 -22267.4 93.18 y=85.42 sol=garder cle=maison_46
vigile_maison_5_en_l 5514.1 -22224.3 93.18 y=86.03 sol=garder cle=maison_47
vigile_maison_7_doyenne 5524.9 -22177.1 93.18 y=85.55 sol=garder cle=maison_48
vigile_maison_1_foyer 5525.8 -22132.1 93.18 y=85.95 sol=garder cle=maison_49
vigile_maison_2_tisserande 5529.2 -22089.1 93.18 y=86.70 sol=garder cle=maison_50
vigile_maison_4_croupe 5537.4 -21990.9 93.18 y=86.15 sol=garder cle=maison_51
vigile_maison_3_tourelle 5615.4 -21928.4 296.25 y=91.95 sol=garder cle=maison_52
vigile_maison_5_en_l 5647.1 -21881.6 296.25 y=92.75 sol=garder cle=maison_53
vigile_maison_6_caves 5658.9 -21840.6 296.25 y=90.85 sol=garder cle=maison_54
vigile_maison_7_doyenne 5549.8 -21926.5 116.25 y=85.97 sol=garder cle=maison_55
vigile_maison_1_foyer 5568.3 -21885.5 116.25 y=86.63 sol=garder cle=maison_56
vigile_maison_2_tisserande 5588.3 -21847.2 116.25 y=86.05 sol=garder cle=maison_57
vigile_maison_4_croupe 5611.4 -21806.8 116.25 y=85.67 sol=garder cle=maison_58
vigile_maison_4_croupe 5684.5 -21805.4 318.58 y=90.26 sol=garder cle=maison_59
vigile_maison_3_tourelle 5723.0 -21775.0 318.58 y=89.69 sol=garder cle=maison_60
vigile_maison_5_en_l 5636.9 -21760.4 138.58 y=87.10 sol=garder cle=maison_61
vigile_maison_6_caves 5673.7 -21738.0 138.58 y=87.25 sol=garder cle=maison_62
vigile_maison_6_caves 5830.7 -21788.6 12.24 y=90.20 sol=garder cle=maison_63
vigile_maison_7_doyenne 5784.9 -21717.5 192.24 y=87.75 sol=garder cle=maison_64
vigile_maison_1_foyer 5840.9 -21728.0 192.24 y=85.50 sol=garder cle=maison_65
vigile_maison_2_tisserande 5880.4 -21817.8 29.92 y=91.35 sol=garder cle=maison_66
vigile_maison_3_tourelle 5928.1 -21845.1 29.92 y=90.90 sol=garder cle=maison_67
vigile_maison_5_en_l 5972.8 -21879.7 29.92 y=91.82 sol=garder cle=maison_68
vigile_maison_7_doyenne 6016.8 -21895.6 29.92 y=90.38 sol=garder cle=maison_69
vigile_maison_1_foyer 6061.1 -21922.9 29.92 y=91.00 sol=garder cle=maison_70
vigile_maison_4_croupe 5909.2 -21767.9 209.92 y=86.05 sol=garder cle=maison_71
vigile_maison_2_tisserande 6011.4 -21823.4 209.92 y=85.63 sol=garder cle=maison_72
vigile_maison_3_tourelle 6049.4 -21845.4 209.92 y=85.75 sol=garder cle=maison_73
vigile_maison_5_en_l 6090.2 -21860.0 209.92 y=85.30 sol=garder cle=maison_74
vigile_maison_6_caves 6123.2 -21887.8 209.92 y=85.20 sol=garder cle=maison_75
vigile_maison_7_doyenne 6116.2 -21955.7 36.92 y=91.25 sol=garder cle=maison_76
vigile_maison_1_foyer 6156.8 -21988.2 36.92 y=91.28 sol=garder cle=maison_77
vigile_maison_2_tisserande 6198.1 -22018.1 36.92 y=91.25 sol=garder cle=maison_78
vigile_maison_4_croupe 6170.9 -21925.6 216.92 y=85.27 sol=garder cle=maison_79
vigile_maison_3_tourelle 6211.3 -21952.5 216.92 y=85.64 sol=garder cle=maison_80
vigile_maison_5_en_l 6250.0 -21972.0 216.92 y=85.70 sol=garder cle=maison_81
vigile_maison_6_caves 6229.1 -22046.9 50.79 y=90.35 sol=garder cle=maison_82
vigile_maison_7_doyenne 6264.9 -22089.9 50.79 y=90.35 sol=garder cle=maison_83
vigile_maison_1_foyer 6296.6 -22131.2 50.79 y=90.28 sol=garder cle=maison_84
vigile_maison_2_tisserande 6277.2 -22010.3 230.79 y=85.65 sol=garder cle=maison_85
vigile_maison_4_croupe 6304.4 -22048.1 230.79 y=86.20 sol=garder cle=maison_86
vigile_maison_3_tourelle 6337.1 -22083.9 230.79 y=85.70 sol=garder cle=maison_87
vigile_maison_6_caves 5692.9 -21570.3 311.64 y=78.09 sol=garder cle=maison_88
vigile_maison_1_foyer 5718.8 -21544.7 311.64 y=76.72 sol=garder cle=maison_89
vigile_maison_7_doyenne 5755.5 -21553.5 12.9 y=76.40 sol=garder cle=maison_90
vigile_maison_5_en_l 5793.1 -21599.6 33.13 y=78.13 sol=garder cle=maison_91
vigile_maison_6_caves 5831.8 -21615.8 33.13 y=77.15 sol=garder cle=maison_92
vigile_maison_7_doyenne 5865.5 -21637.0 33.13 y=76.76 sol=garder cle=maison_93
vigile_maison_1_foyer 5924.3 -21677.3 33.13 y=77.40 sol=garder cle=maison_94
vigile_maison_2_tisserande 5958.8 -21698.6 33.13 y=77.30 sol=garder cle=maison_95
vigile_maison_4_croupe 5998.1 -21721.0 33.13 y=77.50 sol=garder cle=maison_96
vigile_maison_3_tourelle 6032.0 -21746.3 33.13 y=77.45 sol=garder cle=maison_97
vigile_maison_6_caves 6065.5 -21768.3 33.13 y=77.15 sol=garder cle=maison_98
vigile_maison_4_croupe 6102.1 -21788.8 33.13 y=77.65 sol=garder cle=maison_99
vigile_maison_4_croupe 6156.6 -21824.4 33.13 y=77.60 sol=garder cle=maison_100
vigile_maison_4_croupe 6211.0 -21859.9 33.13 y=77.95 sol=garder cle=maison_101
vigile_maison_4_croupe 6266.4 -21900.5 42.65 y=78.17 sol=garder cle=maison_102
vigile_maison_3_tourelle 6331.0 -21963.6 42.65 y=78.67 sol=garder cle=maison_103
vigile_maison_7_doyenne 6363.9 -21993.3 42.65 y=78.42 sol=garder cle=maison_104
vigile_galerie_escalier 5825.0 -21924.0 270 y=101.88 sol=garder cle=galerie_1_0
vigile_galerie_droite 5556.0 -22295.0 273.18 y=87.70 sol=garder cle=galerie_2_0
vigile_galerie_droite 5914.9 -21812.0 29.92 y=88.20 sol=garder cle=galerie_3_0
tente_toile_b 5760.0 -22003.0 0 y=105.05 sol=garder cle=tente_toile_b_tente_des_murmurants
panneau_affichage 5900.0 -21935.0 0 y=99.32 sol=garder cle=panneau_affichage_lettre_d_odile
abri_voyageur 5969.0 -21842.0 270 y=88.21 sol=garder cle=abri_voyageur_halte_blanche
foyer_marmite 5857.0 -21913.0 281.31 y=99.47 sol=garder cle=foyer_marmite_vigile_sur_neige_habitant
banc_bois 5800.0 -21865.0 0 y=97.00 sol=garder cle=banc_bois_rue_des_apaises
puits_couvert 5836.0 -21903.0 149.744 y=97.80 sol=garder cle=place_0
foyer_marmite 5862.0 -21909.0 215.538 y=98.85 sol=garder cle=place_1
foyer_marmite 5820.0 -21885.0 143.13 y=97.90 sol=garder cle=place_2
banc_bois 5868.0 -21903.0 219.289 y=97.98 sol=garder cle=place_3
banc_bois 5852.0 -21897.0 184.086 y=97.53 sol=garder cle=place_4
tonneaux_caisses 5810.0 -21949.0 59.0362 y=103.42 sol=garder cle=place_5
etal_etoffes 5950.0 -21776.0 116.565 y=83.89 sol=garder cle=marche_0
etal_poteries 5966.0 -21766.0 180 y=81.95 sol=garder cle=marche_1
etal_fruits 5982.0 -21778.0 249.444 y=81.80 sol=garder cle=marche_2
tonneaux_caisses 5984.0 -21796.0 303.69 y=83.38 sol=garder cle=marche_3
foyer_forge 6006.0 -22084.0 0 y=107.35 sol=garder cle=forge_0
enclume_forge 6006.0 -22076.0 0 y=106.35 sol=garder cle=forge_1
etabli_artisan 5996.0 -22080.0 45 y=107.47 sol=garder cle=forge_2
bac_trempe 6015.0 -22078.0 311.634 y=106.05 sol=garder cle=forge_3
tas_de_bois 5996.0 -22068.0 101.31 y=106.67 sol=garder cle=forge_4
abreuvoir 5764.0 -21572.0 270 y=76.72 sol=garder cle=relais_abreuvoir
charrette 5728.0 -21558.0 40 y=76.57 sol=garder cle=relais_charrette
poteau_indicateur 5760.0 -21596.0 0 y=77.75 sol=garder cle=relais_poteau
montee_mat_cloches_b 5714.0 -21625.0 0 y=80.95 sol=garder cle=mat_route_du_gel
montee_mat_cloches_b 5942.0 -21588.0 0 y=71.80 sol=garder cle=mat_montee_des_pelerins
tas_de_bois 5796.0 -21946.0 180 y=102.81 sol=garder cle=bois_0
tas_de_bois 6011.8 -22319.8 76.03 y=122.80 sol=garder cle=bois_1
tas_de_bois 6063.1 -22305.5 317.93 y=118.74 sol=garder cle=bois_2
tas_de_bois 5820.9 -22146.5 5.44 y=111.50 sol=garder cle=bois_3
tas_de_bois 5756.5 -22215.0 185.44 y=107.50 sol=garder cle=bois_4
tas_de_bois 5810.5 -22094.2 240.7 y=110.22 sol=garder cle=bois_5
tas_de_bois 6031.1 -22186.6 136.86 y=113.75 sol=garder cle=bois_6
tas_de_bois 6064.2 -22133.7 316.86 y=106.75 sol=garder cle=bois_7
tas_de_bois 5583.7 -22194.2 3.18 y=89.80 sol=garder cle=bois_8
tas_de_bois 5597.7 -21945.2 3.18 y=90.11 sol=garder cle=bois_9
tas_de_bois 5524.7 -22152.1 183.18 y=84.60 sol=garder cle=bois_10
tas_de_bois 5666.6 -21824.9 26.25 y=89.94 sol=garder cle=bois_11
tas_de_bois 5702.5 -21789.5 48.58 y=89.50 sol=garder cle=bois_12
tas_de_bois 5762.6 -21712.6 282.24 y=87.22 sol=garder cle=bois_13
tas_de_bois 6036.6 -21906.9 119.92 y=89.85 sol=garder cle=bois_14
tas_de_bois 6070.3 -21848.6 299.92 y=83.44 sol=garder cle=bois_15
tas_de_bois 6151.8 -21911.2 306.92 y=84.47 sol=garder cle=bois_16
tas_de_bois 6309.2 -22146.7 140.79 y=89.75 sol=garder cle=bois_17
tas_de_bois 5730.1 -21531.7 41.64 y=75.67 sol=garder cle=bois_18
tas_de_bois 5941.0 -21688.2 123.13 y=76.95 sol=garder cle=bois_19
tas_de_bois 6122.2 -21802.0 123.13 y=77.30 sol=garder cle=bois_20
tas_de_bois 6380.7 -22008.7 132.65 y=78.00 sol=garder cle=bois_21
lanterne_bois 6067.4 -22337.8 227.93 y=119.78 sol=garder cle=lampe_0
lanterne_bois 6022.9 -22307.9 47.93 y=121.40 sol=garder cle=lampe_1
lanterne_bois 5981.6 -22283.8 166.029 y=122.13 sol=garder cle=lampe_2
lanterne_bois 5936.3 -22308.9 346.029 y=121.81 sol=garder cle=lampe_3
lanterne_bois 5906.8 -22341.9 102.206 y=120.17 sol=garder cle=lampe_4
lanterne_bois 5908.5 -22395.4 282.206 y=120.34 sol=garder cle=lampe_5
lanterne_bois 6165.9 -22269.3 226.862 y=108.60 sol=garder cle=lampe_6
lanterne_bois 6120.9 -22240.3 46.8621 y=110.58 sol=garder cle=lampe_7
lanterne_bois 6094.8 -22193.5 226.862 y=109.20 sol=garder cle=lampe_8
lanterne_bois 6049.8 -22164.4 46.8621 y=110.10 sol=garder cle=lampe_9
lanterne_bois 6023.7 -22117.6 226.862 y=107.90 sol=garder cle=lampe_10
lanterne_bois 5972.8 -22099.4 28.8218 y=110.71 sol=garder cle=lampe_11
lanterne_bois 5933.5 -22062.9 208.822 y=108.82 sol=garder cle=lampe_12
lanterne_bois 5888.2 -22086.0 330.7 y=110.90 sol=garder cle=lampe_13
lanterne_bois 5836.5 -22100.1 150.7 y=111.26 sol=garder cle=lampe_14
lanterne_bois 5797.5 -22136.9 330.7 y=109.97 sol=garder cle=lampe_15
lanterne_bois 5778.5 -22179.5 95.4375 y=108.78 sol=garder cle=lampe_16
lanterne_bois 5786.5 -22232.5 275.437 y=110.03 sol=garder cle=lampe_17
lanterne_bois 5768.6 -22283.0 95.4375 y=108.56 sol=garder cle=lampe_18
lanterne_bois 5776.6 -22336.0 275.437 y=109.03 sol=garder cle=lampe_19
lanterne_bois 5758.8 -22386.6 95.4375 y=108.20 sol=garder cle=lampe_20
lanterne_bois 6330.1 -22104.4 230.786 y=86.05 sol=garder cle=lampe_21
lanterne_bois 6287.1 -22072.3 50.7864 y=87.53 sol=garder cle=lampe_22
lanterne_bois 6264.3 -22023.8 230.786 y=85.55 sol=garder cle=lampe_23
lanterne_bois 6218.4 -21997.1 36.9248 y=87.17 sol=garder cle=lampe_24
lanterne_bois 6184.6 -21955.5 216.925 y=85.69 sol=garder cle=lampe_25
lanterne_bois 6135.3 -21934.6 36.9248 y=87.12 sol=garder cle=lampe_26
lanterne_bois 6099.1 -21895.3 209.918 y=85.60 sol=garder cle=lampe_27
lanterne_bois 6047.5 -21880.6 29.9185 y=86.90 sol=garder cle=lampe_28
lanterne_bois 6008.9 -21843.4 209.918 y=85.94 sol=garder cle=lampe_29
lanterne_bois 5957.4 -21828.7 29.9185 y=86.67 sol=garder cle=lampe_30
lanterne_bois 5918.8 -21791.5 209.918 y=86.20 sol=garder cle=lampe_31
lanterne_bois 5865.2 -21774.8 29.9185 y=86.76 sol=garder cle=lampe_32
lanterne_bois 5824.7 -21744.4 192.241 y=85.88 sol=garder cle=lampe_33
lanterne_bois 5771.1 -21746.1 12.2413 y=88.40 sol=garder cle=lampe_34
lanterne_bois 5719.0 -21723.1 155.009 y=87.75 sol=garder cle=lampe_35
lanterne_bois 5687.0 -21768.3 318.581 y=88.20 sol=garder cle=lampe_36
lanterne_bois 5639.4 -21793.0 138.581 y=86.39 sol=garder cle=lampe_37
lanterne_bois 5624.2 -21845.5 296.254 y=87.15 sol=garder cle=lampe_38
lanterne_bois 5589.6 -21886.4 116.254 y=86.75 sol=garder cle=lampe_39
lanterne_bois 5578.2 -21938.8 296.254 y=87.63 sol=garder cle=lampe_40
lanterne_bois 5553.5 -21985.0 93.1752 y=86.15 sol=garder cle=lampe_41
lanterne_bois 5563.6 -22037.6 273.175 y=88.25 sol=garder cle=lampe_42
lanterne_bois 5547.7 -22088.8 93.1752 y=87.09 sol=garder cle=lampe_43
lanterne_bois 5557.8 -22141.5 273.175 y=87.30 sol=garder cle=lampe_44
lanterne_bois 5542.0 -22192.7 93.1752 y=86.10 sol=garder cle=lampe_45
lanterne_bois 5552.1 -22245.3 273.175 y=86.80 sol=garder cle=lampe_46
lanterne_bois 5536.2 -22296.5 93.1752 y=85.84 sol=garder cle=lampe_47
lanterne_bois 6402.1 -21972.3 222.645 y=75.17 sol=garder cle=lampe_48
lanterne_bois 6355.0 -21946.6 42.645 y=75.72 sol=garder cle=lampe_49
lanterne_bois 6325.6 -21901.8 222.645 y=74.92 sol=garder cle=lampe_50
lanterne_bois 6278.5 -21876.2 42.645 y=75.60 sol=garder cle=lampe_51
lanterne_bois 6244.7 -21835.2 213.13 y=73.97 sol=garder cle=lampe_52
lanterne_bois 6194.1 -21817.7 33.13 y=74.40 sol=garder cle=lampe_53
lanterne_bois 6157.6 -21778.4 213.13 y=74.35 sol=garder cle=lampe_54
lanterne_bois 6107.0 -21760.8 33.13 y=74.45 sol=garder cle=lampe_55
lanterne_bois 6070.6 -21721.5 213.13 y=74.10 sol=garder cle=lampe_56
lanterne_bois 6019.9 -21704.0 33.13 y=74.97 sol=garder cle=lampe_57
lanterne_bois 5983.5 -21664.7 213.13 y=73.70 sol=garder cle=lampe_58
lanterne_bois 5932.8 -21647.2 33.13 y=74.17 sol=garder cle=lampe_59
lanterne_bois 5896.4 -21607.9 213.13 y=73.75 sol=garder cle=lampe_60
lanterne_bois 5845.7 -21590.3 33.13 y=74.92 sol=garder cle=lampe_61
lanterne_bois 5809.3 -21551.0 213.13 y=74.70 sol=garder cle=lampe_62
lanterne_bois 5759.4 -21535.4 12.8986 y=75.05 sol=garder cle=lampe_63
lanterne_bois 5711.7 -21513.1 192.899 y=75.10 sol=garder cle=lampe_64
lanterne_bois 5675.4 -21546.5 311.636 y=75.92 sol=garder cle=lampe_65
lanterne_bois 5631.1 -21576.7 131.636 y=75.40 sol=garder cle=lampe_66
lanterne_bois 5608.8 -21623.8 295.851 y=75.88 sol=garder cle=lampe_67
lanterne_bois 5574.5 -21664.9 115.851 y=74.83 sol=garder cle=lampe_68
lanterne_bois 5563.5 -21717.4 295.851 y=76.25 sol=garder cle=lampe_69
lanterne_bois 5529.1 -21758.5 115.851 y=75.38 sol=garder cle=lampe_70
lanterne_bois 5518.1 -21811.0 295.851 y=75.80 sol=garder cle=lampe_71
lanterne_bois 5483.8 -21852.1 115.851 y=75.39 sol=garder cle=lampe_72
lanterne_bois 5472.8 -21904.6 295.851 y=76.51 sol=garder cle=lampe_73
lanterne_bois 5446.9 -21950.3 101.685 y=74.18 sol=garder cle=lampe_74
lanterne_bois 5449.1 -22003.8 281.685 y=75.69 sol=garder cle=lampe_75
lanterne_bois 5428.0 -22053.6 90.3239 y=74.40 sol=garder cle=lampe_76
lanterne_bois 5440.7 -22105.7 270.324 y=75.40 sol=garder cle=lampe_77
lanterne_bois 5427.4 -22157.6 90.3239 y=74.15 sol=garder cle=lampe_78
lanterne_bois 5440.1 -22209.7 270.324 y=75.40 sol=garder cle=lampe_79
lanterne_bois 5426.8 -22261.6 90.3239 y=74.10 sol=garder cle=lampe_80
lanterne_bois 5736.5 -21713.0 72.646 y=86.30 sol=garder cle=lampe_81
lanterne_bois 5779.2 -21810.2 47.1747 y=92.05 sol=garder cle=lampe_82
lanterne_bois 5830.7 -21896.0 65.6235 y=96.85 sol=garder cle=lampe_83
lanterne_bois 5825.0 -21832.9 123.69 y=94.17 sol=garder cle=lampe_84
lanterne_bois 5867.3 -21798.9 304.824 y=88.65 sol=garder cle=lampe_85
lanterne_bois 5870.3 -21744.9 99.0579 y=84.04 sol=garder cle=lampe_86
lanterne_bois 5892.3 -21695.7 279.058 y=79.55 sol=garder cle=lampe_87
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Terrain }
assert(
	Workspace:Raycast(Vector3.new(5850, 2500, -21900), Vector3.yAxis * -5000, sonde),
	"pas de terrain à Vigile : l'écrire d'abord (docs/reprise/branchement/vigile_pose.md)"
)

local ville = enfant(enfant(Workspace, "Carte", "Folder"), "Vigile", "Folder")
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
		poser({ dossier = "Vigile", bib = "ModelesVigile", poses = table.concat(paquet, "\n") })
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
Socle 5849 103.53 -21968.7 45.6 3.66 28.2 0
Socle 5798.35 100.29 -21917.4 44.8 4.48 32.3 90
Socle 5916 97.36 -21923.7 34.6 4.02 23.2 270
Socle 5888 94.95 -21879 4.4 1.19 4.4 0
Socle 5633.29 78.55 -21642.34 38.8 3.86 27.6 295.85
Socle 5937.81 121.63 -22390.24 30.8 2.31 26.3 282.21
Socle 5950.17 122.2 -22339.5 29.2 1.63 26.4 282.21
Socle 5884.27 117.78 -22371.7 38.8 3.34 19.6 102.21
Socle 5990.7 122.44 -22323.31 30.14 1.37 22.44 346.03
Socle 5938.34 120.63 -22272.78 36.3 2.85 32.6 166.03
Socle 5981.15 120.77 -22267.9 25.96 2.75 25.6 166.03
Socle 6025.98 122.91 -22353.55 34.6 2.21 23.2 47.93
Socle 6047.93 118.36 -22290.63 30.8 3.64 26.3 227.93
Socle 6077.07 117.61 -22320.9 29.2 4.45 26.4 227.93
Socle 5804.75 111.1 -22378.36 36.3 2.46 32.6 275.44
Socle 5803.13 110.45 -22336.34 25.96 2.33 25.6 275.44
Socle 5809.55 111.13 -22276.13 30.14 1.8 22.44 275.44
Socle 5815.35 111.33 -22228.04 34.6 2.2 23.2 275.44
Socle 5818.48 111.11 -22171.97 38.8 1.87 19.6 275.44
Socle 5738.68 105.53 -22369.75 36.3 4.7 32.6 95.44
Socle 5746.83 106.23 -22323.16 34.6 3.49 23.2 95.44
Socle 5753.15 106.77 -22276.78 25.96 3.63 25.6 95.44
Socle 5755.85 106.49 -22236.23 30.8 3.68 26.3 95.44
Socle 5758.49 106.8 -22194.29 29.2 3.56 26.4 95.44
Socle 5764.34 107.21 -22152.03 30.14 3.35 22.44 95.44
Socle 5855.58 112.33 -22140.98 36.3 2.8 32.6 330.7
Socle 5896.95 111.83 -22110.99 38.8 2.23 19.6 330.7
Socle 5795.23 109.03 -22104.9 25.96 2.8 25.6 150.7
Socle 5830.95 109.92 -22082.68 34.6 2.12 23.2 150.7
Socle 5871.26 109.57 -22060.92 30.8 2.17 26.3 150.7
Socle 5946.76 112.15 -22118.03 29.2 2.65 26.4 28.82
Socle 5989.78 111.48 -22138.84 25.96 2.64 25.6 28.82
Socle 5955.33 107.21 -22057.01 38.8 3.15 19.6 208.82
Socle 6017.82 112.29 -22169.88 30.14 3.43 22.44 46.86
Socle 6049.97 113.28 -22204.89 30.8 3.74 26.3 46.86
Socle 6093.05 112.82 -22251.95 34.6 3.07 23.2 46.86
Socle 6133.02 111.91 -22291.38 38.8 3.33 19.6 46.86
Socle 6050.1 105.48 -22114.11 36.3 4.2 32.6 226.86
Socle 6078.43 106.41 -22148.89 29.2 3.75 26.4 226.86
Socle 6130.87 106.92 -22207.51 30.14 3.27 22.44 226.86
Socle 6165.17 106.29 -22236.93 36.3 5.19 32.6 226.86
Socle 5576.68 88.52 -22323.56 29.2 3.52 26.4 273.18
Socle 5577.02 88.7 -22266.69 38.8 2.83 19.6 273.18
Socle 5580.85 88.73 -22215.36 30.14 3.11 22.44 273.18
Socle 5582.58 89.04 -22171.93 25.96 3.27 25.6 273.18
Socle 5587.63 90.02 -22115.14 34.6 3.5 23.2 273.18
Socle 5589.71 90.5 -22064.08 30.8 4.15 26.3 273.18
Socle 5593.96 90.42 -22012.04 29.2 3.52 26.4 273.18
Socle 5594.1 89.13 -21964.25 25.96 3.5 25.6 273.18
Socle 5519.5 83.99 -22314.27 38.8 2.78 19.6 93.18
Socle 5521.07 84.09 -22268.36 30.14 2.62 22.44 93.18
Socle 5518.64 83.9 -22223.24 36.3 4.23 32.6 93.18
Socle 5524.95 84.01 -22176.36 34.6 3.05 23.2 93.18
Socle 5528.24 84.37 -22130.67 30.8 3.13 26.3 93.18
Socle 5529.21 85.18 -22088.67 29.2 3 26.4 93.18
Socle 5537.53 84.57 -21989.27 38.8 3.12 19.6 93.18
Socle 5614.29 90.3 -21926.87 30.14 3.25 22.44 296.25
Socle 5642.5 90.38 -21880.82 36.3 4.71 32.6 296.25
Socle 5655.91 89.06 -21840.97 25.96 3.55 25.6 296.25
Socle 5550.14 84.3 -21925.86 34.6 3.29 23.2 116.25
Socle 5571.08 84.8 -21885.11 30.8 3.63 26.3 116.25
Socle 5588.45 84.3 -21846.85 29.2 3.45 26.4 116.25
Socle 5612.06 84.39 -21805.32 38.8 2.52 19.6 116.25
Socle 5683.26 89.01 -21806.44 38.8 2.45 19.6 318.58
Socle 5722.5 88.64 -21773.12 30.14 2.06 22.44 318.58
Socle 5640.9 85.02 -21762.87 36.3 4.13 32.6 138.58
Socle 5676.64 85.89 -21738.8 25.96 2.68 25.6 138.58
Socle 5829.58 88.53 -21785.8 25.96 3.3 25.6 12.24
Socle 5785.61 86.08 -21717.63 34.6 3.3 23.2 192.24
Socle 5841.95 83.83 -21730.62 30.8 3.3 26.3 192.24
Socle 5880.07 89.61 -21817.58 29.2 3.45 26.4 29.92
Socle 5929.75 89.4 -21844.07 30.14 2.96 22.44 29.92
Socle 5973.91 89.64 -21875.16 36.3 4.32 32.6 29.92
Socle 6016.19 88.82 -21895.22 34.6 3.08 23.2 29.92
Socle 6060.86 89.23 -21920.06 30.8 3.5 26.3 29.92
Socle 5910.63 84.5 -21768.71 38.8 3.06 19.6 209.92
Socle 6011.7 83.59 -21823.64 29.2 4.03 26.4 209.92
Socle 6047.74 83.95 -21846.48 30.14 3.56 22.44 209.92
Socle 6089.13 83.16 -21864.62 36.3 4.25 32.6 209.92
Socle 6123.37 83.45 -21890.78 25.96 3.45 25.6 209.92
Socle 6115.6 89.43 -21955.28 34.6 3.6 23.2 36.92
Socle 6156.9 89.12 -21985.38 30.8 4.28 26.3 36.92
Socle 6197.82 89.35 -22017.82 29.2 3.76 26.4 36.92
Socle 6172.23 83.78 -21926.53 38.8 2.95 19.6 216.92
Socle 6209.53 84.38 -21953.34 30.14 2.48 22.44 216.92
Socle 6248.4 83.66 -21976.4 36.3 4.05 32.6 216.92
Socle 6229.93 88.53 -22043.98 25.96 3.6 25.6 50.79
Socle 6264.48 88.96 -22089.33 34.6 2.73 23.2 50.79
Socle 6297.36 88.83 -22128.44 30.8 2.87 26.3 50.79
Socle 6277.43 84.28 -22010.61 29.2 2.7 26.4 230.79
Socle 6305.41 84.89 -22049.34 38.8 2.58 19.6 230.79
Socle 6335.21 84.61 -22084.3 30.14 2.15 22.44 230.79
Socle 5689.87 76.71 -21569.91 25.96 2.72 25.6 311.64
Socle 5715.96 75.68 -21544.29 30.8 2.04 26.3 311.64
Socle 5754.86 75.28 -21553.38 34.6 2.2 23.2 12.9
Socle 5794.47 76.32 -21595.09 36.3 3.58 32.6 33.13
Socle 5831.76 75.83 -21612.74 25.96 2.6 25.6 33.13
Socle 5864.87 75.55 -21636.62 34.6 2.37 23.2 33.13
Socle 5924.23 75.87 -21674.47 30.8 3.03 26.3 33.13
Socle 5958.42 75.82 -21698.39 29.2 2.92 26.4 33.13
Socle 5996.8 76.02 -21720.1 38.8 2.93 19.6 33.13
Socle 6033.67 76.06 -21745.33 30.14 2.73 22.44 33.13
Socle 6065.49 75.71 -21765.28 25.96 2.85 25.6 33.13
Socle 6100.81 76.07 -21787.98 38.8 3.12 19.6 33.13
Socle 6155.24 76.32 -21823.5 38.8 2.53 19.6 33.13
Socle 6209.67 76.61 -21859.03 38.8 2.64 19.6 33.13
Socle 6265.27 76.89 -21899.44 38.8 2.52 19.6 42.65
Socle 6332.78 77.36 -21962.93 30.14 2.57 22.44 42.65
Socle 6363.38 77.07 -21992.79 34.6 2.67 23.2 42.65
Socle 5825 100.83 -21924.8 14 2.06 8.6 270
Socle 5556.03 87.03 -22294.97 15.6 1.3 8.6 273.18
Socle 5914.9 87.45 -21812.01 15.6 1.45 8.6 29.92
Socle 5760 103.91 -22003 16.64 2.25 16.69 0
Socle 5969 87.17 -21842 13 2.03 7.8 270
Socle 5857 98.88 -21913 4.2 1.15 4.2 281.31
Socle 5836 96.93 -21903 6.8 1.7 5.05 149.74
Socle 5862 98.28 -21909 4.2 1.09 4.2 215.54
Socle 5820 97.03 -21885 4.2 1.7 4.2 143.13
Socle 5852.01 96.89 -21896.83 6.2 1.24 1.95 184.09
Socle 5810.11 102.84 -21948.89 6.86 1.12 4.02 59.04
Socle 5949.92 83.11 -21775.96 8 1.52 3.88 116.57
Socle 5966 81.18 -21765.91 8 1.5 3.88 180
Socle 5982.08 81.08 -21777.97 8 1.4 3.88 249.44
Socle 5983.85 82.73 -21795.94 6.86 1.25 4.02 303.69
Socle 6007.6 106.58 -22084 8.6 1.5 3.8 0
Socle 6006.77 105.79 -22076 3.75 1.07 2.2 0
Socle 5995.96 106.93 -22080.04 6.9 1.04 2.6 45
Socle 6015.22 105.39 -22078.2 4.6 1.27 2.9 311.63
Socle 5996.07 105.7 -22069.03 9.2 1.89 3.25 101.31
Socle 5764 76.12 -21572.55 8.3 1.15 2.5 270
Socle 5729 75.94 -21556.81 5.6 1.22 11.3 40
Socle 5942 71.13 -21588 4.4 1.3 4.4 0
Socle 6012.26 122.22 -22320.75 9.2 1.12 3.25 76.03
Socle 6063.69 117.89 -22304.58 9.2 1.67 3.25 317.93
Socle 5821.93 110.92 -22146.31 9.2 1.12 3.25 5.44
Socle 5755.49 106.64 -22215.18 9.2 1.68 3.25 185.44
Socle 5809.73 109.67 -22093.44 9.2 1.07 3.25 240.7
Socle 6030.57 112.94 -22187.46 9.2 1.57 3.25 136.86
Socle 6064.75 106.03 -22132.83 9.2 1.4 3.25 316.86
Socle 5584.76 88.96 -22193.99 9.2 1.65 3.25 3.18
Socle 5598.67 89.29 -21945.02 9.2 1.61 3.25 3.18
Socle 5523.68 83.88 -22152.33 9.2 1.4 3.25 183.18
Socle 5667.65 89.15 -21825.07 9.2 1.54 3.25 26.25
Socle 5762.59 86.54 -21711.61 9.2 1.32 3.25 282.24
Socle 6036.3 88.99 -21907.95 9.2 1.69 3.25 119.92
Socle 6070.53 82.62 -21847.57 9.2 1.59 3.25 299.92
Socle 6152.14 83.67 -21910.19 9.2 1.57 3.25 306.92
Socle 6308.59 89.07 -22147.51 9.2 1.31 3.25 140.79
Socle 5940.72 76.25 -21689.23 9.2 1.35 3.25 123.13
Socle 6121.93 76.62 -21802.95 9.2 1.33 3.25 123.13
Socle 6380.18 77.31 -22009.63 9.2 1.35 3.25 132.65
Marche 5843 103.8 -21953.7 6.4 2.35 1.5 0
Marche 5843 103.27 -21952.3 6.4 1.43 1.5 0
Marche 5815.4 101.1 -21919 6.4 2.1 1.5 90
Marche 5816.8 100.59 -21919 6.4 1.12 1.5 90
Marche 5903.5 98.29 -21923 6.4 1.39 1.5 -90
Marche 5616.03 78.31 -21642.2 6.4 3.57 1.5 -64.15
Marche 5614.77 77.74 -21641.59 6.4 2.72 1.5 -64.15
Marche 5613.51 77.19 -21640.98 6.4 1.82 1.5 -64.15
Marche 5612.25 76.64 -21640.37 6.4 0.92 1.5 -64.15
Marche 5924.42 121.42 -22385.7 6.4 1.96 1.5 -77.79
Marche 5923.05 120.88 -22385.41 6.4 1.03 1.5 -77.79
Marche 5936.68 122.12 -22335.15 6.4 1.02 1.5 -77.79
Marche 6035.73 122.95 -22345.69 6.4 1.35 1.5 47.93
Marche 5787.19 110.91 -22381.36 6.4 2.07 1.5 -84.56
Marche 5785.8 110.34 -22381.22 6.4 1.23 1.5 -84.56
Marche 5789 110.21 -22335 6.4 2.03 1.5 -84.56
Marche 5787.6 109.69 -22334.86 6.4 1.08 1.5 -84.56
Marche 5797.21 110.94 -22277.84 6.4 1.43 1.5 -84.56
Marche 5802.98 111.18 -22226.15 6.4 1.75 1.5 -84.56
Marche 5801.58 110.65 -22226.02 6.4 0.8 1.5 -84.56
Marche 5806.61 110.93 -22174.26 6.4 1.47 1.5 -84.56
Marche 5843.11 112.26 -22128.25 6.4 2.18 1.5 -29.3
Marche 5842.42 111.74 -22127.03 6.4 1.22 1.5 -29.3
Marche 5888.31 111.89 -22102.54 6.4 1.34 1.5 -29.3
Marche 5802.18 109.57 -22117.28 6.4 0.95 1.5 150.7
Marche 5954.78 112.1 -22106.35 6.4 1.99 1.5 28.82
Marche 5955.46 111.51 -22105.12 6.4 1.18 1.5 28.82
Marche 5996.62 111.26 -22126.4 6.4 2.32 1.5 28.82
Marche 5997.3 110.68 -22125.17 6.4 1.47 1.5 28.82
Marche 6024.7 112.06 -22159.5 6.4 3.14 1.5 46.86
Marche 6025.72 111.5 -22158.54 6.4 2.25 1.5 46.86
Marche 6026.74 110.94 -22157.58 6.4 1.39 1.5 46.86
Marche 6061.32 113.11 -22196.45 6.4 3.32 1.5 46.86
Marche 6062.34 112.52 -22195.49 6.4 2.49 1.5 46.86
Marche 6063.36 111.92 -22194.53 6.4 1.7 1.5 46.86
Marche 6064.38 111.32 -22193.57 6.4 0.89 1.5 46.86
Marche 6102.65 112.7 -22243.91 6.4 2.54 1.5 46.86
Marche 6103.67 112.15 -22242.96 6.4 1.65 1.5 46.86
Marche 6104.69 111.58 -22242 6.4 0.77 1.5 46.86
Marche 6139.16 112.24 -22280.97 6.4 1.92 1.5 46.86
Marche 6140.18 111.69 -22280.01 6.4 1.02 1.5 46.86
Marche 5562.68 88.3 -22321.38 6.4 3.2 1.5 -86.82
Marche 5561.28 87.78 -22321.3 6.4 2.25 1.5 -86.82
Marche 5559.88 87.23 -22321.22 6.4 1.34 1.5 -86.82
Marche 5565.25 88.44 -22269.44 6.4 2.58 1.5 -86.82
Marche 5563.85 87.9 -22269.36 6.4 1.66 1.5 -86.82
Marche 5562.45 87.33 -22269.28 6.4 0.8 1.5 -86.82
Marche 5568.59 88.49 -22217.55 6.4 2.85 1.5 -86.82
Marche 5567.19 87.95 -22217.47 6.4 1.93 1.5 -86.82
Marche 5565.79 87.38 -22217.39 6.4 1.06 1.5 -86.82
Marche 5568.4 88.85 -22171.14 6.4 2.9 1.5 -86.82
Marche 5567 88.3 -22171.06 6.4 2 1.5 -86.82
Marche 5565.61 87.71 -22170.98 6.4 1.17 1.5 -86.82
Marche 5575.19 89.89 -22113.75 6.4 3.01 1.5 -86.82
Marche 5573.79 89.29 -22113.67 6.4 2.19 1.5 -86.82
Marche 5572.39 88.74 -22113.59 6.4 1.29 1.5 -86.82
Marche 5575.78 90.42 -22061.7 6.4 3.56 1.5 -86.82
Marche 5574.38 89.88 -22061.62 6.4 2.65 1.5 -86.82
Marche 5572.98 89.33 -22061.54 6.4 1.74 1.5 -86.82
Marche 5571.58 88.74 -22061.47 6.4 0.91 1.5 -86.82
Marche 5579.96 90.18 -22009.86 6.4 3.25 1.5 -86.82
Marche 5578.56 89.55 -22009.78 6.4 2.5 1.5 -86.82
Marche 5577.16 88.99 -22009.7 6.4 1.62 1.5 -86.82
Marche 5575.76 88.36 -22009.63 6.4 0.87 1.5 -86.82
Marche 5579.92 88.92 -21963.46 6.4 3.15 1.5 -86.82
Marche 5578.52 88.35 -21963.38 6.4 2.3 1.5 -86.82
Marche 5577.13 87.82 -21963.3 6.4 1.36 1.5 -86.82
Marche 5602.15 90.05 -21924.08 6.4 3 1.5 -63.75
Marche 5600.9 89.48 -21923.46 6.4 2.15 1.5 -63.75
Marche 5599.64 88.91 -21922.84 6.4 1.27 1.5 -63.75
Marche 5625.01 90.19 -21877.38 6.4 4.31 1.5 -63.75
Marche 5623.76 89.64 -21876.76 6.4 3.42 1.5 -63.75
Marche 5622.5 89.09 -21876.15 6.4 2.53 1.5 -63.75
Marche 5621.25 88.54 -21875.53 6.4 1.63 1.5 -63.75
Marche 5643.17 88.77 -21834.69 6.4 3.35 1.5 -63.75
Marche 5641.91 88.21 -21834.07 6.4 2.48 1.5 -63.75
Marche 5640.66 87.65 -21833.45 6.4 1.6 1.5 -63.75
Marche 5673.04 88.95 -21799.99 6.4 1.82 1.5 -41.42
Marche 5672.11 88.4 -21798.94 6.4 0.91 1.5 -41.42
Marche 5712.33 88.52 -21765.93 6.4 1.54 1.5 -41.42
Marche 5832.59 88.27 -21771.92 6.4 3.06 1.5 12.24
Marche 5832.89 87.71 -21770.56 6.4 2.17 1.5 12.24
Marche 5833.18 87.15 -21769.19 6.4 1.3 1.5 12.24
Marche 5888.32 89.44 -21806.06 6.4 3.02 1.5 29.92
Marche 5889.02 88.89 -21804.84 6.4 2.11 1.5 29.92
Marche 5889.72 88.35 -21803.63 6.4 1.2 1.5 29.92
Marche 5933.31 89.12 -21832.14 6.4 2.75 1.5 29.92
Marche 5934.01 88.55 -21830.92 6.4 1.9 1.5 29.92
Marche 5934.71 87.97 -21829.71 6.4 1.05 1.5 29.92
Marche 5978.46 89.49 -21857.93 6.4 3.87 1.5 29.92
Marche 5979.16 88.94 -21856.72 6.4 2.96 1.5 29.92
Marche 5979.86 88.38 -21855.5 6.4 2.07 1.5 29.92
Marche 5980.56 87.82 -21854.29 6.4 1.2 1.5 29.92
Marche 6023.03 88.62 -21884.74 6.4 2.72 1.5 29.92
Marche 6023.73 88.07 -21883.52 6.4 1.83 1.5 29.92
Marche 6024.43 87.51 -21882.31 6.4 0.94 1.5 29.92
Marche 6069.25 89.03 -21908.68 6.4 3.13 1.5 29.92
Marche 6069.95 88.5 -21907.46 6.4 2.2 1.5 29.92
Marche 6070.65 87.96 -21906.25 6.4 1.28 1.5 29.92
Marche 6123.67 89.45 -21945.71 6.4 2.8 1.5 36.92
Marche 6124.51 88.89 -21944.59 6.4 1.92 1.5 36.92
Marche 6125.35 88.32 -21943.47 6.4 1.06 1.5 36.92
Marche 6166.62 88.92 -21975.11 6.4 3.92 1.5 36.92
Marche 6167.46 88.36 -21973.99 6.4 3.03 1.5 36.92
Marche 6168.3 87.81 -21972.87 6.4 2.15 1.5 36.92
Marche 6169.14 87.24 -21971.75 6.4 1.28 1.5 36.92
Marche 6207.41 89.3 -22007.39 6.4 3.1 1.5 36.92
Marche 6208.25 88.75 -22006.27 6.4 2.2 1.5 36.92
Marche 6209.09 88.19 -22005.15 6.4 1.32 1.5 36.92
Marche 6240.93 88.43 -22035 6.4 3.05 1.5 50.79
Marche 6242.01 87.85 -22034.12 6.4 2.2 1.5 50.79
Marche 6243.1 87.27 -22033.23 6.4 1.35 1.5 50.79
Marche 6274.61 88.88 -22081.97 6.4 2.15 1.5 50.79
Marche 6275.69 88.31 -22081.08 6.4 1.27 1.5 50.79
Marche 6309.26 88.65 -22120.8 6.4 2.45 1.5 50.79
Marche 6310.34 88.08 -22119.92 6.4 1.6 1.5 50.79
Marche 5679.25 76.69 -21560.48 6.4 1.99 1.5 -48.36
Marche 5678.21 76.17 -21559.55 6.4 1.04 1.5 -48.36
Marche 5706.52 75.6 -21533.76 6.4 1.43 1.5 -48.36
Marche 5758.33 75.19 -21541.36 6.4 1.61 1.5 12.9
Marche 5799.98 76.11 -21578.15 6.4 3.23 1.5 33.13
Marche 5800.74 75.59 -21576.98 6.4 2.28 1.5 33.13
Marche 5801.51 75.07 -21575.8 6.4 1.33 1.5 33.13
Marche 5839.52 75.7 -21600.85 6.4 2.1 1.5 33.13
Marche 5840.29 75.17 -21599.68 6.4 1.15 1.5 33.13
Marche 5872.29 75.32 -21626.53 6.4 2.08 1.5 33.13
Marche 5873.06 74.77 -21625.36 6.4 1.18 1.5 33.13
Marche 5933.25 75.88 -21663.58 6.4 2.25 1.5 33.13
Marche 5934.02 75.32 -21662.4 6.4 1.36 1.5 33.13
Marche 5967.29 75.69 -21687.35 6.4 2.43 1.5 33.13
Marche 5968.06 75.16 -21686.18 6.4 1.47 1.5 33.13
Marche 6000.29 75.99 -21708.52 6.4 2.22 1.5 33.13
Marche 6001.06 75.46 -21707.35 6.4 1.28 1.5 33.13
Marche 6037.89 76.08 -21733.61 6.4 1.94 1.5 33.13
Marche 6038.65 75.55 -21732.43 6.4 1 1.5 33.13
Marche 6073.25 75.5 -21753.39 6.4 2.5 1.5 33.13
Marche 6074.02 74.96 -21752.22 6.4 1.59 1.5 33.13
Marche 6104.3 76 -21776.4 6.4 2.49 1.5 33.13
Marche 6105.07 75.42 -21775.23 6.4 1.67 1.5 33.13
Marche 6158.73 76.22 -21811.92 6.4 1.95 1.5 33.13
Marche 6159.5 75.66 -21810.75 6.4 1.07 1.5 33.13
Marche 6213.16 76.35 -21847.45 6.4 2.4 1.5 33.13
Marche 6213.93 75.79 -21846.28 6.4 1.52 1.5 33.13
Marche 6270.63 76.79 -21888.6 6.4 1.96 1.5 42.65
Marche 6271.58 76.25 -21887.57 6.4 1.03 1.5 42.65
Marche 6338.88 77.22 -21952.08 6.4 2.09 1.5 42.65
Marche 6339.82 76.66 -21951.05 6.4 1.22 1.5 42.65
Marche 6372.36 76.84 -21984.07 6.4 2.37 1.5 42.65
Marche 6373.31 76.29 -21983.04 6.4 1.47 1.5 42.65
]],
	function(v)
		local n = {}
		for i = 2, 8 do
			n[i] = tonumber(v[i])
		end
		local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		piece(
			ouvrages,
			v[1],
			Vector3.new(n[5], n[6], n[7]),
			cadre,
			Color3.fromRGB(150, 156, 166),
			Enum.Material.Cobblestone
		)
	end
)

-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = ServerStorage.ModelesVigile, neuf("Arbres")
local absents = {}
lire(
	[[
sapin_neige_petit 5976.9 123.1 -22379.6 18 1.12
givre_buisson 5884.7 115.4 -22197.9 211 0.92
sapin_neige_grand 6174.5 97.9 -22129.3 283 0.92
givre_buisson 5711.3 102.3 -22347.6 351 1.13
sapin_neige_grand 6140.2 72.5 -21745.6 209 0.98
givre_buisson 5865.3 115.3 -22361.0 23 0.95
givre_buisson 5648.2 96.8 -22050.5 249 1.17
givre_buisson 5394.9 70.7 -22160.1 14 1.03
sapin_neige_petit 5675.4 98.8 -22119.3 301 0.96
givre_buisson 6120.1 69.4 -21672.7 59 1.03
givre_buisson 5637.9 95.7 -22096.5 247 0.92
givre_buisson 5918.7 69.4 -21527.7 96 1.03
sapin_neige_petit 5865.0 106.9 -22008.9 343 1.05
sapin_neige_petit 5638.2 95.2 -22124.5 148 1.03
sapin_neige_grand 6213.4 64.9 -21553.1 304 0.91
sapin_neige_petit 5842.3 112.7 -22255.3 45 0.94
sapin_neige_petit 6182.6 101.3 -22192.3 194 1.01
sapin_neige_grand 5694.9 74.6 -21480.9 348 0.92
sapin_neige_petit 6135.9 68.0 -21644.4 257 0.92
sapin_neige_petit 5372.0 61.3 -21774.8 215 1.19
givre_buisson 5646.4 96.2 -22229.9 156 0.98
sapin_neige_petit 5612.7 92.1 -22192.4 317 1.08
sapin_neige_petit 5561.7 72.1 -21640.4 249 1.08
sapin_neige_petit 5822.5 110.5 -22135.5 319 1.05
sapin_neige_grand 5722.6 96.6 -21883.0 291 1.06
sapin_neige_petit 6186.5 66.6 -21638.9 254 1.19
sapin_neige_grand 5934.3 106.2 -22035.8 137 0.9
givre_buisson 5592.6 89.9 -22147.4 268 1.13
sapin_neige_grand 5492.4 77.5 -21906.3 74 0.98
sapin_neige_petit 5740.4 104.4 -22161.3 321 0.9
sapin_neige_grand 5633.5 95.8 -22308.3 236 1.08
sapin_neige_petit 6069.7 66.9 -21573.7 334 1.17
givre_buisson 5435.5 67.9 -21796.0 96 1.07
givre_buisson 6141.9 99.3 -22113.4 285 1
sapin_neige_grand 5777.4 73.3 -21491.2 149 1.14
sapin_neige_petit 6267.0 66.3 -21683.0 242 0.95
sapin_neige_grand 5397.1 61.5 -21714.3 127 1.1
sapin_neige_petit 5837.3 112.4 -22372.6 26 0.98
sapin_neige_petit 6264.7 87.3 -22060.3 80 1.16
givre_buisson 6145.5 65.5 -21586.9 37 0.88
sapin_neige_grand 5546.6 67.4 -21509.6 76 1.03
givre_grand 6031.2 66.6 -21515.5 198 1.05
givre_buisson 5996.2 123.5 -22409.1 64 1.05
sapin_neige_grand 6240.7 81.9 -21941.1 291 1.13
sapin_neige_petit 5506.2 66.9 -21628.3 4 1.03
givre_grand 5434.7 60.4 -21613.2 69 1.15
sapin_neige_grand 5837.7 112.3 -22199.5 84 1.19
givre_grand 6241.8 71.0 -21772.1 188 0.89
sapin_neige_grand 5737.1 101.9 -22002.4 115 1.13
givre_buisson 5379.1 61.0 -21731.5 25 1.19
givre_buisson 5808.0 107.0 -22020.3 217 1.2
sapin_neige_petit 5685.6 98.6 -22154.2 334 0.93
givre_buisson 5410.8 72.0 -22000.4 169 1.15
givre_buisson 5657.2 97.0 -22174.9 14 0.89
sapin_neige_petit 5572.8 71.9 -21591.5 26 1
sapin_neige_petit 5792.0 94.5 -21838.5 1 0.87
sapin_neige_grand 5618.2 93.4 -22073.6 279 0.89
sapin_neige_petit 6063.5 66.8 -21457.3 219 1.19
sapin_neige_petit 5469.5 78.1 -22085.5 129 1.17
sapin_neige_grand 6170.1 64.7 -21553.6 53 1.12
givre_buisson 5891.5 118.1 -22307.0 329 1.01
sapin_neige_petit 6019.2 101.7 -22049.0 5 1.15
sapin_neige_grand 5711.3 85.7 -21699.5 301 0.95
sapin_neige_petit 5891.9 113.5 -22144.6 118 1.07
sapin_neige_petit 5996.0 99.0 -21997.5 75 0.99
givre_grand 5345.9 66.1 -21988.1 249 1.03
sapin_neige_petit 6280.1 91.4 -22157.6 302 1.14
givre_tordu 6237.1 73.0 -21822.5 79 1.1
givre_buisson 6008.3 119.3 -22261.5 44 1.09
sapin_neige_grand 6070.0 73.0 -21705.3 125 1.19
sapin_neige_petit 6105.1 69.6 -21668.3 314 1.07
sapin_neige_grand 6184.8 64.6 -21537.0 74 1.05
givre_buisson 5926.5 102.3 -21994.7 31 1.01
sapin_neige_grand 6340.3 73.8 -21890.2 319 0.98
sapin_neige_petit 6134.3 65.3 -21572.6 240 1.08
givre_grand 5832.3 112.5 -22386.7 77 1.16
sapin_neige_grand 6127.5 70.6 -21712.8 65 1.16
sapin_neige_grand 5692.5 100.1 -22251.2 204 1.02
givre_buisson 5895.2 116.5 -22206.9 231 1.16
givre_buisson 5390.6 70.7 -22092.8 127 0.87
sapin_neige_grand 5633.0 95.3 -22274.4 253 1.03
givre_tordu 5642.5 74.4 -21489.6 78 0.96
sapin_neige_petit 5801.7 79.6 -21654.1 191 1.1
givre_tordu 5939.8 68.7 -21489.5 182 0.85
sapin_neige_petit 6071.0 99.0 -22038.8 318 1.16
givre_tordu 5979.3 95.7 -21948.6 224 0.92
sapin_neige_grand 5799.7 73.1 -21511.5 329 1.02
givre_grand 5470.9 76.0 -21933.9 184 0.94
sapin_neige_petit 5743.0 78.0 -21600.5 279 0.88
sapin_neige_petit 5491.3 68.5 -21710.4 258 0.87
sapin_neige_grand 5496.5 72.3 -21781.5 180 1.09
givre_buisson 5661.6 80.8 -21650.7 39 1.15
givre_buisson 6113.0 65.3 -21546.4 6 1.08
sapin_neige_grand 6212.3 66.2 -21635.4 15 1.05
givre_buisson 6123.5 65.1 -21529.2 167 0.93
sapin_neige_petit 6234.7 99.3 -22233.7 249 1.06
sapin_neige_grand 5928.7 78.0 -21715.3 71 0.93
sapin_neige_petit 5540.0 71.7 -21672.3 331 1.05
sapin_neige_grand 5776.4 72.8 -21454.2 115 1.05
givre_buisson 6298.1 79.8 -21973.5 161 0.86
sapin_neige_petit 5717.5 101.3 -22147.6 82 1.16
sapin_neige_petit 5621.0 78.7 -21670.0 36 1.13
sapin_neige_grand 5352.0 59.1 -21775.7 55 1.15
givre_buisson 5941.6 92.7 -21889.5 263 1.19
sapin_neige_grand 5338.0 65.3 -22013.3 245 1.17
givre_buisson 6081.9 73.1 -21720.7 274 0.93
givre_grand 5843.9 71.1 -21425.3 135 1.19
givre_buisson 6010.3 115.5 -22208.5 317 1.18
sapin_neige_petit 5689.5 83.9 -21685.8 180 1.15
sapin_neige_grand 5971.0 93.8 -21920.0 52 1.02
sapin_neige_petit 5513.8 83.5 -22063.3 191 0.92
sapin_neige_grand 6029.4 91.3 -21929.0 137 1.18
sapin_neige_petit 5577.6 79.7 -21770.0 355 0.9
sapin_neige_petit 5864.8 115.6 -22341.2 287 1.14
sapin_neige_grand 5658.2 98.2 -22295.0 327 1.17
givre_grand 5487.5 80.0 -22213.0 50 1.2
givre_tordu 5500.2 81.1 -22160.5 45 1.17
givre_grand 5406.7 62.7 -21727.8 70 1.16
givre_buisson 5738.2 103.9 -22133.8 215 1.15
sapin_neige_petit 6090.8 92.2 -21972.6 220 0.93
sapin_neige_petit 5768.9 94.0 -21830.8 183 0.98
sapin_neige_petit 5589.0 79.4 -21750.4 78 1.14
givre_grand 5623.1 94.0 -22263.3 282 0.91
givre_grand 5992.0 91.8 -21918.3 309 0.94
givre_grand 6301.9 67.5 -21751.8 199 0.86
sapin_neige_grand 5447.1 75.3 -22155.3 164 0.94
givre_tordu 6207.8 68.3 -21709.4 61 0.97
sapin_neige_grand 5412.3 72.4 -22160.0 106 0.96
sapin_neige_petit 6202.6 94.6 -22106.0 288 0.98
sapin_neige_petit 5897.6 70.2 -21420.1 90 0.91
sapin_neige_grand 5502.4 82.3 -22101.1 283 0.89
sapin_neige_petit 5773.1 73.2 -21477.7 297 1.17
sapin_neige_petit 5413.9 61.7 -21696.4 286 0.98
sapin_neige_grand 5397.9 71.8 -22039.2 47 1.15
givre_buisson 6170.2 108.4 -22296.1 54 1.03
givre_buisson 5968.6 67.8 -21512.5 277 0.94
sapin_neige_grand 6362.2 75.5 -21962.7 81 0.92
givre_buisson 6210.0 81.2 -21916.3 180 1.08
sapin_neige_petit 5515.1 72.0 -21724.7 326 1.16
givre_buisson 5948.7 68.3 -21460.0 237 1.07
sapin_neige_petit 5843.5 109.2 -22049.7 322 1.05
givre_buisson 5620.6 93.3 -22028.4 305 0.97
sapin_neige_petit 5656.8 83.2 -21708.1 161 1
sapin_neige_grand 5556.5 79.6 -21826.0 137 1.06
sapin_neige_grand 6278.4 71.8 -21810.6 7 0.91
sapin_neige_petit 5981.0 116.0 -22202.3 98 0.87
sapin_neige_grand 6151.3 111.5 -22330.1 300 1.12
givre_buisson 5937.7 68.7 -21517.5 333 1.1
sapin_neige_grand 5788.9 109.6 -22307.6 229 1.15
givre_tordu 6278.4 95.0 -22205.8 142 1.12
sapin_neige_petit 6222.7 72.4 -21798.2 240 1.13
givre_tordu 6291.3 78.5 -21941.0 0 1.06
sapin_neige_grand 5661.0 97.2 -22142.4 152 0.85
givre_tordu 6169.2 67.9 -21661.9 190 1.13
sapin_neige_petit 5943.8 72.5 -21630.6 56 1.14
sapin_neige_petit 6017.2 66.6 -21486.7 60 1.05
sapin_neige_grand 5609.2 72.4 -21488.5 133 0.85
sapin_neige_petit 5653.3 97.3 -22351.5 27 0.88
givre_grand 5853.9 77.4 -21661.6 80 1.05
givre_grand 6152.2 71.4 -21734.6 249 0.99
sapin_neige_grand 6148.8 95.2 -22052.5 37 1.03
givre_buisson 5546.2 71.2 -21643.4 108 0.91
givre_buisson 5956.2 117.0 -22200.3 357 1.12
sapin_neige_grand 5982.3 79.6 -21761.0 298 1.02
sapin_neige_grand 5861.0 71.3 -21503.4 232 1
sapin_neige_grand 5838.1 112.2 -22350.6 341 1.15
sapin_neige_grand 6217.8 65.5 -21578.8 281 1.04
sapin_neige_grand 6296.8 67.1 -21722.5 73 1.01
givre_buisson 5920.0 77.8 -21701.6 48 0.94
givre_buisson 5489.5 80.5 -22251.5 55 0.98
sapin_neige_petit 5783.6 104.5 -21988.9 120 1.07
givre_buisson 5829.3 71.5 -21430.1 304 1.1
sapin_neige_grand 5463.8 77.4 -22214.3 20 0.92
givre_grand 5590.3 70.0 -21499.2 179 0.89
givre_tordu 6195.8 65.4 -21581.4 205 1.14
sapin_neige_petit 5572.7 87.5 -21988.8 334 1.07
sapin_neige_petit 6008.6 92.3 -21930.3 143 1.19
sapin_neige_petit 5625.9 73.4 -21475.7 60 1.16
sapin_neige_petit 6058.5 94.7 -21977.0 89 0.99
sapin_neige_grand 5602.5 71.8 -21477.2 146 1
givre_tordu 5715.4 102.9 -22327.7 115 0.95
givre_buisson 5334.7 60.4 -21859.3 228 1
sapin_neige_petit 5882.5 71.1 -21536.4 106 0.98
sapin_neige_grand 6193.3 95.0 -22092.8 311 0.9
sapin_neige_grand 5624.5 93.2 -22197.9 252 0.9
sapin_neige_petit 5665.8 97.8 -22184.7 241 0.93
sapin_neige_petit 6074.2 102.4 -22098.5 104 1.19
sapin_neige_petit 6049.3 66.2 -21488.6 49 1.14
sapin_neige_grand 6113.0 93.1 -21997.4 23 1.02
givre_tordu 5687.8 97.3 -21938.7 25 1.12
givre_buisson 5544.9 76.7 -21772.5 279 1.11
sapin_neige_grand 5911.6 70.9 -21560.3 227 1.07
givre_grand 5886.3 71.6 -21551.9 310 0.87
givre_buisson 6099.7 105.8 -22161.9 103 0.92
sapin_neige_petit 6046.0 97.3 -22011.3 336 0.96
sapin_neige_grand 5408.4 72.0 -22196.3 23 0.94
sapin_neige_petit 6325.7 78.7 -21984.0 282 1.02
givre_buisson 6194.3 65.7 -21605.2 199 0.87
givre_tordu 5462.6 65.8 -21706.6 226 0.85
sapin_neige_petit 5608.5 92.0 -22254.5 3 0.86
givre_tordu 5752.8 100.0 -21924.7 302 1.16
givre_buisson 6100.8 71.3 -21696.5 294 0.89
givre_tordu 5916.4 118.5 -22246.3 95 1.13
sapin_neige_grand 5674.9 94.8 -21914.0 318 1.18
sapin_neige_grand 6112.1 106.6 -22186.3 118 1.03
sapin_neige_petit 6089.3 100.6 -22085.6 63 0.93
sapin_neige_petit 6220.4 97.5 -22162.1 1 1.09
sapin_neige_grand 6170.7 93.3 -22055.1 352 1.04
sapin_neige_grand 5769.8 97.5 -21883.8 68 0.98
givre_buisson 6170.2 72.6 -21765.2 120 0.97
givre_tordu 6302.4 86.5 -22094.9 281 1.02
sapin_neige_petit 6067.1 96.3 -22005.0 173 0.9
givre_buisson 5607.6 92.1 -22274.0 319 1.08
sapin_neige_petit 6039.4 71.8 -21679.0 36 1.14
sapin_neige_petit 5637.6 95.4 -22038.0 73 1.19
sapin_neige_petit 5714.1 102.5 -22412.9 96 1.11
sapin_neige_grand 5662.5 98.3 -22309.6 279 0.86
sapin_neige_grand 5978.2 69.3 -21592.3 34 1.16
sapin_neige_petit 6039.8 68.1 -21592.5 80 0.87
sapin_neige_petit 5909.3 113.2 -22134.2 344 0.88
sapin_neige_grand 6017.3 67.7 -21461.0 230 1.11
givre_grand 6217.0 103.6 -22291.4 211 0.87
sapin_neige_grand 6102.0 67.0 -21600.9 234 1.14
givre_buisson 5966.6 115.7 -22189.8 45 0.95
givre_buisson 5714.5 99.8 -22025.6 318 0.98
givre_tordu 6003.4 71.2 -21635.9 14 1.05
givre_buisson 5984.7 102.5 -22033.5 334 0.85
givre_buisson 6210.8 67.6 -21693.1 171 0.91
sapin_neige_grand 5751.8 107.2 -22434.0 126 1.2
sapin_neige_petit 5913.1 69.3 -21448.2 233 0.99
givre_buisson 5700.9 98.7 -21956.1 317 0.86
sapin_neige_petit 5742.0 73.9 -21481.9 352 1.14
givre_buisson 5667.7 82.3 -21678.4 95 0.86
givre_buisson 5872.4 70.1 -21457.2 270 1.1
sapin_neige_petit 5850.3 113.6 -22295.8 13 0.87
givre_buisson 5843.7 71.3 -21478.0 159 1.16
sapin_neige_grand 5971.7 123.4 -22426.6 357 1.2
givre_grand 6321.1 72.5 -21863.1 276 0.91
sapin_neige_petit 5957.0 79.8 -21751.7 263 1.01
givre_grand 5542.4 86.2 -22046.2 6 0.97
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

-- Repères invisibles : services, portes des lieux, points du chapitre 6, sortie d'évasion.
local reperes = neuf("Reperes")
lire(
	[[
service_coffre 5966.05 83.7 -21789.94 220.67
service_marche 5958.91 83.6 -21782.91 220.67
service_passeur 5745.01 76.53 -21570.02 163.52
service_poste 5852.46 102.6 -21948.01 355.03
porte_poste_veilleurs 5843 102.75 -21946.6 0
porte_maison_soins 5822.5 100.7 -21919 90
porte_maison_doyenne 5897.8 98.38 -21923 270
c6_rue_des_apaises 5800 96.38 -21860 0
c6_tente_des_murmurants 5760 103.85 -21990 0
c6_lettre_d_odile 5900 98.75 -21930 0
c6_halte_blanche 5960 87.55 -21840 0
c6_vigile_sur_neige_habitant 5850 99.15 -21912 0
c6_vigile_sur_neige_donneur 5882 95.55 -21880 0
sortie_evasion 6138 77.3 -21248 0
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

-- Rues : neige tassée (matière Glacier). Seule la matière des cases de surface change ; l'ancienne est gardée.
if ORDRE_RUES and not ville:FindFirstChild("Sol") then
	local dossier = enfant(ville, "Sol", "Folder")
	-- Numéro de la matière Glacier (neige tassée), lu sur un cube écrit tout en bas puis remis comme avant.
	local coin = Vector3.new(5850, -480, -21900)
	local cube = Region3.new(coin, coin + Vector3.one * VOXEL)
	local avant = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX)
	Terrain:WriteVoxels(cube, VOXEL, { { { Enum.Material.Glacier } } }, { { { 1 } } })
	local tassee = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX).SolidMaterialIndex[1][1][1]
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
10.0 6071 -22351 6010 -22284 5921 -22306 5900 -22402
10.0 6169 -22283 6010 -22112 5918 -22062 5789 -22134 5764 -22397
10.0 6333 -22118 6242 -22007 6119 -21914 5842 -21755 5722 -21729 5638 -21803 5561 -21958 5540 -22342
10.0 6407 -21985 6270 -21859 5770 -21533 5694 -21516 5606 -21615 5461 -21914 5435 -22042 5433 -22298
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
							if s[a][y][b] > 0.004 and m[a][y][b] ~= tassee then
								table.insert(
									anciennes,
									string.format("%d,%d,%d,%d;", a, y, b, m[a][y][b])
								)
								m[a][y][b] = tassee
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
	string.format("Vigile-sur-Neige posée : %d modèles neufs, %d s", faits, os.clock() - depart)
for nom in absents do
	rapport ..= " ; arbre absent de la bibliothèque : " .. nom
end
return rapport
