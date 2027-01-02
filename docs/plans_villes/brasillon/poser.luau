-- Écrit par tools/carte/brasillon_ville.py : ne pas retoucher à la main. La forme du terrain ne change jamais
-- (sol=garder) ; seules les rues changent de matière, et VIDER les remet comme avant.
-- En Edit, après la Fabrique (bib = "ModelesBrasillon"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : mettre VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Brasillon n'est effacé.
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
	local ville = carte and carte:FindFirstChild("Brasillon")
	if ville then
		depeindre(ville)
		ville:Destroy()
	end
	return "Brasillon retiré"
end

local POSES = [[
canal_croix 13660.5 8335.6 70.01 y=616.15 sol=garder cle=brs_0
canal_droit 13638.0 8327.4 70.01 y=617.24 sol=garder cle=brs_1
canal_droit 13502.7 8278.2 70.01 y=627.44 sol=garder cle=brs_2
canal_droit 13344.8 8220.8 70.01 y=636.83 sol=garder cle=brs_3
canal_tete 13322.2 8212.5 70.01 y=637.67 sol=garder cle=brs_4
canal_droit 13615.4 8319.2 70.01 y=618.39 sol=garder cle=brs_6
canal_droit 13600.4 8313.8 70.01 y=619.04 sol=garder cle=brs_7
canal_droit 13540.2 8291.9 70.01 y=624.44 sol=garder cle=brs_8
canal_droit 13525.2 8286.4 70.01 y=625.88 sol=garder cle=brs_9
canal_droit 13480.1 8270.0 70.01 y=629.01 sol=garder cle=brs_11
canal_droit 13467.0 8265.2 70.01 y=630.05 sol=garder cle=brs_12
canal_droit 13453.8 8260.4 70.01 y=631.01 sol=garder cle=brs_13
canal_droit 13393.6 8238.5 70.01 y=634.70 sol=garder cle=brs_14
canal_droit 13380.5 8233.8 70.01 y=635.42 sol=garder cle=brs_15
canal_droit 13367.3 8229.0 70.01 y=636.06 sol=garder cle=brs_16
canal_droit 13668.7 8313.1 160.01 y=616.24 sol=garder cle=brs_17
canal_droit 13676.9 8290.5 160.01 y=616.36 sol=garder cle=brs_18
canal_droit 13685.1 8268.0 160.01 y=616.89 sol=garder cle=brs_19
canal_droit 13693.4 8245.4 160.01 y=617.58 sol=garder cle=brs_20
canal_droit 13701.6 8222.9 160.01 y=617.40 sol=garder cle=brs_21
canal_droit 13652.3 8358.2 160.01 y=616.38 sol=garder cle=brs_24
canal_droit 13644.1 8380.8 160.01 y=616.60 sol=garder cle=brs_25
canal_droit 13635.9 8403.3 160.01 y=616.83 sol=garder cle=brs_26
canal_droit 13627.7 8425.9 160.01 y=616.80 sol=garder cle=brs_27
canal_virage 13619.5 8448.4 70.01 y=615.80 sol=garder cle=brs_28
canal_virage 13642.1 8456.6 160.01 y=614.55 sol=garder cle=brs_29
canal_droit 13183.1 8161.9 70.01 y=642.17 sol=garder cle=brs_31
canal_tete 13160.6 8153.8 70.0071 y=643.09 sol=garder cle=brs_32
pont_basalte 13668.7 8313.1 160.01 y=616.10 sol=garder cle=brs_35
pont_basalte 13652.3 8358.2 160.01 y=616.05 sol=garder cle=brs_36
pont_grille 13693.4 8245.4 160.01 y=617.53 sol=garder cle=brs_37
pont_basalte 13532.7 8289.1 70.01 y=625.25 sol=garder cle=brs_38
pont_grille 13613.5 8318.5 70.01 y=618.35 sol=garder cle=brs_39
pont_basalte 13474.5 8267.9 70.01 y=629.35 sol=garder cle=brs_40
pont_grille 13378.6 8233.1 70.01 y=635.50 sol=garder cle=brs_41
muraille_cendre_a 12986.2 8734.8 98.86 y=631.20 sol=garder cle=brs_46
muraille_cendre_c 12971.8 8577.5 91.65 y=637.50 sol=garder cle=brs_47
muraille_cendre_b 12977.2 8419.7 84.43 y=645.50 sol=garder cle=brs_48
muraille_cendre_a 13002.3 8263.9 77.22 y=646.90 sol=garder cle=brs_49
muraille_cendre_b 13046.9 8112.4 70.01 y=643.80 sol=garder cle=brs_50
muraille_cendre_c 13110.1 7967.7 62.79 y=641.00 sol=garder cle=brs_51
muraille_cendre_a 13191.0 7832.1 55.58 y=639.20 sol=garder cle=brs_52
muraille_cendre_b 13228.2 7715.7 48.37 y=641.90 sol=garder cle=brs_53
muraille_cendre_c 13432.4 7576.5 41.15 y=643.40 sol=garder cle=brs_54
brasillon_bains 13681.4 8418.8 160.01 y=616.70 sol=garder cle=brs_30
brasillon_forge_kolven 13243.3 8183.8 70.01 y=643.40 sol=garder cle=brs_33
brasillon_halle_enclumes 13770.9 8441.8 242.01 y=608.40 sol=garder cle=brs_34
brasillon_maison_canal 13570.3 8302.8 70.01 y=623.40 sol=garder cle=brs_5
brasillon_maison_canal 13423.7 8249.5 70.01 y=634.40 sol=garder cle=brs_10
brasillon_maison_haute 13645.6 8275.0 338.22 y=619.10 sol=garder cle=brs_55
brasillon_maison_haute 13553.5 8239.9 342.45 y=625.50 sol=garder cle=brs_56
brasillon_maison_forgeron 13491.6 8213.8 343.66 y=630.60 sol=garder cle=brs_57
brasillon_maison_haute 13418.9 8194.0 338.29 y=634.40 sol=garder cle=brs_58
brasillon_maison_orgue 13375.1 8168.6 334.91 y=637.10 sol=garder cle=brs_59
brasillon_maison_haute 13609.8 8375.6 156.31 y=619.10 sol=garder cle=brs_60
brasillon_maison_haute 13524.2 8345.0 165.63 y=626.00 sol=garder cle=brs_61
brasillon_maison_forgeron 13466.2 8327.4 165.91 y=630.60 sol=garder cle=brs_62
brasillon_maison_haute 13395.9 8294.4 159.46 y=635.80 sol=garder cle=brs_63
brasillon_maison_tablee 13336.6 8280.0 164.21 y=638.40 sol=garder cle=brs_64
brasillon_maison_haute 13621.9 8481.1 58.01 y=616.10 sol=garder cle=brs_65
brasillon_maison_forgeron 13593.8 8539.0 63.86 y=616.40 sol=garder cle=brs_66
brasillon_maison_haute 13575.6 8581.6 59.55 y=616.00 sol=garder cle=brs_67
brasillon_maison_haute 13507.5 8663.6 46.21 y=616.20 sol=garder cle=brs_68
brasillon_maison_forgeron 13469.6 8691.4 41.98 y=616.70 sol=garder cle=brs_69
brasillon_maison_haute 13687.9 8484.5 238.45 y=611.10 sol=garder cle=brs_70
brasillon_maison_forgeron 13640.0 8588.0 236.59 y=610.70 sol=garder cle=brs_71
brasillon_maison_jumelle 13604.6 8632.9 236.08 y=611.50 sol=garder cle=brs_72
brasillon_maison_orgue 13547.2 8706.9 223.86 y=611.10 sol=garder cle=brs_73
brasillon_maison_jumelle 13854.9 8354.7 60.17 y=605.50 sol=garder cle=brs_74
brasillon_maison_haute 13753.5 8519.8 60.93 y=605.00 sol=garder cle=brs_75
brasillon_maison_haute 13701.0 8593.3 50.55 y=605.10 sol=garder cle=brs_76
brasillon_maison_tablee 13667.8 8629.7 52.68 y=606.80 sol=garder cle=brs_77
brasillon_maison_haute 13638.2 8673.6 50.7 y=605.90 sol=garder cle=brs_78
brasillon_maison_haute 13890.5 8397.6 240.3 y=601.30 sol=garder cle=brs_79
brasillon_maison_forgeron 13865.0 8439.9 237.7 y=601.00 sol=garder cle=brs_80
brasillon_maison_haute 13841.1 8480.6 235.2 y=601.60 sol=garder cle=brs_81
brasillon_maison_forgeron 13819.9 8524.1 237.72 y=601.20 sol=garder cle=brs_82
brasillon_maison_forgeron 13750.7 8622.0 233.32 y=600.90 sol=garder cle=brs_83
brasillon_maison_haute 13720.0 8656.6 235.59 y=601.00 sol=garder cle=brs_84
brasillon_maison_jumelle 13508.1 8395.1 74.56 y=625.70 sol=garder cle=brs_85
brasillon_maison_haute 13473.8 8482.6 59.93 y=626.40 sol=garder cle=brs_86
brasillon_maison_tablee 13446.4 8522.5 56.72 y=627.00 sol=garder cle=brs_87
brasillon_maison_haute 13397.6 8595.3 48.92 y=626.40 sol=garder cle=brs_88
brasillon_maison_forgeron 13363.0 8627.8 45.3 y=626.60 sol=garder cle=brs_89
brasillon_maison_haute 13330.5 8663.9 44.51 y=626.20 sol=garder cle=brs_90
brasillon_maison_haute 13633.8 8204.9 249.76 y=621.80 sol=garder cle=brs_91
brasillon_maison_orgue 13614.8 8253.6 241.46 y=621.50 sol=garder cle=brs_92
brasillon_maison_forgeron 13566.5 8409.0 258.42 y=620.60 sol=garder cle=brs_93
brasillon_maison_forgeron 13529.0 8507.2 248.99 y=619.90 sol=garder cle=brs_94
brasillon_maison_haute 13498.6 8547.1 235.78 y=621.30 sol=garder cle=brs_95
brasillon_maison_forgeron 13447.7 8627.1 240.53 y=619.90 sol=garder cle=brs_96
brasillon_maison_haute 13410.8 8665.6 231.02 y=620.60 sol=garder cle=brs_97
brasillon_maison_tablee 13373.2 8701.2 224.4 y=621.40 sol=garder cle=brs_98
brasillon_maison_tablee 13440.2 8031.2 85.39 y=635.10 sol=garder cle=brs_99
brasillon_maison_haute 13441.6 8083.2 87.07 y=634.50 sol=garder cle=brs_100
brasillon_maison_tablee 13382.9 8343.1 71.96 y=636.00 sol=garder cle=brs_101
brasillon_maison_haute 13362.9 8440.5 68.94 y=634.80 sol=garder cle=brs_102
brasillon_maison_haute 13298.4 8538.2 47.39 y=635.20 sol=garder cle=brs_103
brasillon_maison_jumelle 13258.1 8576.5 40.06 y=635.70 sol=garder cle=brs_104
brasillon_maison_haute 13216.8 8608.7 33.2 y=635.50 sol=garder cle=brs_105
brasillon_maison_jumelle 13500.5 8068.8 276.46 y=631.90 sol=garder cle=brs_106
brasillon_maison_haute 13481.5 8168.9 258.88 y=631.50 sol=garder cle=brs_107
brasillon_maison_haute 13439.8 8362.5 255.12 y=631.10 sol=garder cle=brs_108
brasillon_maison_orgue 13416.4 8472.0 246.74 y=631.70 sol=garder cle=brs_109
brasillon_maison_haute 13386.9 8513.7 242.71 y=631.60 sol=garder cle=brs_110
brasillon_maison_orgue 13349.3 8572.4 227.92 y=631.80 sol=garder cle=brs_111
brasillon_maison_tablee 13301.9 8617.7 223.27 y=631.60 sol=garder cle=brs_112
brasillon_maison_orgue 13252.5 8662.1 207.65 y=631.10 sol=garder cle=brs_113
brasillon_maison_haute 13193.2 8250.6 91.81 y=643.70 sol=garder cle=brs_114
brasillon_maison_orgue 13192.9 8306.8 82.01 y=644.10 sol=garder cle=brs_115
brasillon_maison_haute 13176.4 8378.3 64.5 y=644.00 sol=garder cle=brs_116
brasillon_maison_jumelle 13146.3 8425.8 59.11 y=644.30 sol=garder cle=brs_117
brasillon_maison_haute 13112.0 8474.0 44.5 y=644.90 sol=garder cle=brs_118
brasillon_maison_tablee 13201.0 8040.9 286.67 y=641.00 sol=garder cle=brs_119
brasillon_maison_haute 13210.4 8089.5 290.91 y=640.90 sol=garder cle=brs_120
brasillon_maison_haute 13253.5 8279.0 280.02 y=641.60 sol=garder cle=brs_121
brasillon_maison_orgue 13228.8 8403.8 248.74 y=642.10 sol=garder cle=brs_122
brasillon_maison_haute 13198.2 8449.6 232.14 y=641.60 sol=garder cle=brs_123
brasillon_maison_jumelle 13168.9 8490.6 234.29 y=641.80 sol=garder cle=brs_124
brasillon_maison_tablee 13127.8 8540.8 228.69 y=641.60 sol=garder cle=brs_125
brasillon_maison_jumelle 13560.0 8458.1 335.85 y=621.30 sol=garder cle=brs_126
brasillon_maison_haute 13307.1 8357.7 338.87 y=638.40 sol=garder cle=brs_127
brasillon_maison_orgue 13263.9 8339.6 337.06 y=641.50 sol=garder cle=brs_128
brasillon_maison_orgue 13300.8 8421.0 165.64 y=638.40 sol=garder cle=brs_129
brasillon_maison_haute 13581.3 8138.2 340.26 y=626.90 sol=garder cle=brs_130
brasillon_maison_jumelle 13386.0 8095.8 352.72 y=636.00 sol=garder cle=brs_131
brasillon_maison_haute 13331.2 8092.7 357.51 y=636.90 sol=garder cle=brs_132
brasillon_maison_orgue 13281.5 8096.9 10.29 y=638.30 sol=garder cle=brs_133
brasillon_maison_tablee 13562.5 8193.9 168.89 y=627.10 sol=garder cle=brs_134
brasillon_maison_orgue 13536.0 8613.0 324.49 y=617.40 sol=garder cle=brs_135
brasillon_maison_jumelle 13483.3 8584.2 324.8 y=621.10 sol=garder cle=brs_136
brasillon_maison_tablee 13324.7 8478.0 330.2 y=636.60 sol=garder cle=brs_137
wagonnet_plein 13307.0 8166.6 94.01 y=637.48 sol=garder cle=brs_42
wagonnet_vide 13314.8 8159.8 270.01 y=637.13 sol=garder cle=brs_43
wagonnet_plein 13282.2 8240.6 40.01 y=638.13 sol=garder cle=brs_44
wagonnet_vide 13763.4 8368.8 130.01 y=609.06 sol=garder cle=brs_45
lampadaire_fer 13631.6 8362.4 70.0071 y=617.13 sol=garder cle=mob_1
lampadaire_fer 13575.3 8341.9 70.0071 y=619.80 sol=garder cle=mob_2
lampadaire_fer 13518.9 8321.3 70.0071 y=625.02 sol=garder cle=mob_3
lampadaire_fer 13462.5 8300.8 70.0071 y=629.88 sol=garder cle=mob_4
lampadaire_fer 13408.1 8278.3 70.0071 y=633.35 sol=garder cle=mob_5
lampadaire_fer 13349.7 8259.8 70.0071 y=636.20 sol=garder cle=mob_6
lampadaire_fer 13653.6 8298.6 70.0071 y=617.05 sol=garder cle=mob_7
lampadaire_fer 13599.2 8280.1 70.0071 y=620.40 sol=garder cle=mob_8
lampadaire_fer 13540.8 8255.6 70.0071 y=624.67 sol=garder cle=mob_9
lampadaire_fer 13486.4 8237.1 70.0071 y=628.85 sol=garder cle=mob_10
lampadaire_fer 13434.0 8214.5 70.0071 y=632.65 sol=garder cle=mob_11
lampadaire_fer 13373.7 8194.0 70.0071 y=635.55 sol=garder cle=mob_12
lampadaire_fer 14031.0 8239.5 0 y=597.20 sol=garder cle=mob_13
lampadaire_fer 13935.1 8208.2 0 y=601.85 sol=garder cle=mob_14
lampadaire_fer 13821.0 8268.3 0 y=605.05 sol=garder cle=mob_15
lampadaire_fer 13755.6 8317.2 0 y=610.43 sol=garder cle=mob_16
brasero 13711.3 8377.5 0 y=611.66 sol=garder cle=mob_17
brasero 13728.8 8331.7 0 y=611.53 sol=garder cle=mob_18
banc_pierre 13689.7 8369.2 160.007 y=613.20 sol=garder cle=mob_21
banc_pierre 13745.4 8377.2 250.007 y=609.95 sol=garder cle=mob_23
tonneaux_pile 13720.2 8464.5 70.0071 y=607.92 sol=garder cle=mob_24
caisses_pile 13729.7 8488.4 70.0071 y=606.14 sol=garder cle=mob_25
tonneaux_pile 13270.8 8242.8 70.0071 y=638.67 sol=garder cle=mob_26
caisses_pile 13302.0 8140.9 70.0071 y=636.91 sol=garder cle=mob_27
basalte_colonnes_b 13854.5 7897.1 291 y=620.42 sol=garder cle=dec_0
tronc_calcine_b 13869.9 8557.4 294 y=595.90 sol=garder cle=dec_1
souche_brulee 13069.4 8591.7 42 y=638.45 sol=garder cle=dec_2
tronc_calcine_a 13658.4 7894.6 89 y=630.80 sol=garder cle=dec_3
tronc_calcine_b 13575.2 7725.8 193 y=636.55 sol=garder cle=dec_4
arbre_brule 13422.9 7715.3 10 y=639.63 sol=garder cle=dec_5
tronc_calcine_a 12976.5 7975.5 42 y=651.10 sol=garder cle=dec_6
arbre_brule 13555.1 8813.8 260 y=600.88 sol=garder cle=dec_7
arbre_brule 13976.4 8196.7 164 y=602.50 sol=garder cle=dec_8
fumerolle_double 13038.0 7997.3 267 y=645.80 sol=garder cle=dec_9
arbre_brule 14022.8 8135.9 133 y=602.09 sol=garder cle=dec_10
arbre_brule 13418.9 8811.8 235 y=608.85 sol=garder cle=dec_11
arbre_brule 13735.0 8747.8 158 y=594.15 sol=garder cle=dec_12
basalte_colonnes_b 13924.2 8335.9 143 y=599.47 sol=garder cle=dec_13
arbre_brule 13895.4 8056.7 67 y=614.77 sol=garder cle=dec_14
arbre_brule 13245.5 7938.9 165 y=638.27 sol=garder cle=dec_15
arbre_brule 13737.0 7825.3 29 y=630.98 sol=garder cle=dec_16
souche_brulee 13078.7 8724.5 262 y=631.63 sol=garder cle=dec_17
arbre_brule 13689.5 7976.4 274 y=625.75 sol=garder cle=dec_18
arbre_brule 13706.4 8838.4 143 y=590.50 sol=garder cle=dec_19
arbre_brule 12932.3 8037.9 233 y=653.15 sol=garder cle=dec_20
obsidienne_eclats 13065.3 8268.2 255 y=647.28 sol=garder cle=dec_21
arbre_brule 13297.9 8714.0 128 y=621.81 sol=garder cle=dec_22
souche_brulee 13100.1 8411.2 191 y=645.54 sol=garder cle=dec_23
basalte_colonnes_a 13441.5 8844.6 121 y=603.45 sol=garder cle=dec_24
souche_brulee 13998.6 8476.8 95 y=593.25 sol=garder cle=dec_25
tronc_calcine_b 13938.8 8030.1 102 y=611.05 sol=garder cle=dec_26
arbre_brule 13108.5 8339.1 151 y=645.95 sol=garder cle=dec_27
arbre_brule 13908.5 8120.7 98 y=610.45 sol=garder cle=dec_28
arbre_brule 13918.1 8718.7 32 y=584.05 sol=garder cle=dec_29
souche_brulee 13194.0 7937.1 1 y=639.93 sol=garder cle=dec_30
arbre_brule 13311.5 7906.0 335 y=637.27 sol=garder cle=dec_31
arbre_brule 13262.1 8798.5 313 y=617.70 sol=garder cle=dec_32
tronc_calcine_b 13709.9 8025.9 214 y=621.45 sol=garder cle=dec_33
souche_brulee 13697.2 8695.6 245 y=599.85 sol=garder cle=dec_34
tronc_calcine_a 13434.7 7765.1 293 y=636.37 sol=garder cle=dec_35
souche_brulee 13258.8 8765.9 265 y=619.99 sol=garder cle=dec_36
arbre_brule 13252.2 8830.2 213 y=616.75 sol=garder cle=dec_37
arbre_brule 13966.5 8479.2 193 y=595.00 sol=garder cle=dec_38
obsidienne_eclats 13098.9 8368.9 158 y=646.03 sol=garder cle=dec_39
fumerolle_cheminee 13113.0 8638.3 204 y=635.47 sol=garder cle=dec_40
tronc_calcine_a 13093.8 8279.9 79 y=646.69 sol=garder cle=dec_41
arbre_brule 12937.7 8325.7 73 y=652.15 sol=garder cle=dec_42
basalte_colonnes_b 12935.8 8267.3 201 y=651.07 sol=garder cle=dec_43
arbre_brule 13798.6 8683.1 141 y=594.10 sol=garder cle=dec_44
basalte_colonnes_a 14046.4 8513.7 175 y=588.86 sol=garder cle=dec_45
souche_brulee 13850.7 8730.0 109 y=587.93 sol=garder cle=dec_46
tronc_calcine_a 13665.7 8021.7 39 y=620.05 sol=garder cle=dec_47
arbre_brule 13173.1 8697.3 190 y=629.94 sol=garder cle=dec_48
souche_brulee 13185.0 8563.9 294 y=637.15 sol=garder cle=dec_49
arbre_brule 13801.3 7962.6 103 y=621.11 sol=garder cle=dec_50
arbre_brule 13553.5 7823.3 46 y=636.10 sol=garder cle=dec_51
arbre_brule 13599.9 8847.3 9 y=596.43 sol=garder cle=dec_52
arbre_brule 13296.5 7879.5 138 y=637.70 sol=garder cle=dec_53
arbre_brule 13061.6 8556.2 35 y=641.70 sol=garder cle=dec_54
fumerolle_cheminee 13878.4 8131.7 238 y=611.41 sol=garder cle=dec_55
obsidienne_eclats 13937.0 8686.9 250 y=585.03 sol=garder cle=dec_56
tronc_calcine_b 13807.1 8009.5 100 y=618.72 sol=garder cle=dec_57
souche_brulee 13353.9 8884.2 311 y=606.82 sol=garder cle=dec_58
basalte_colonnes_b 13659.9 8717.4 344 y=599.45 sol=garder cle=dec_59
souche_brulee 13586.7 7809.8 84 y=636.35 sol=garder cle=dec_60
tronc_calcine_a 14074.8 8459.1 175 y=591.39 sol=garder cle=dec_61
tronc_calcine_b 13539.8 7852.6 44 y=633.10 sol=garder cle=dec_62
obsidienne_eclats 13793.6 8085.2 43 y=618.40 sol=garder cle=dec_63
tronc_calcine_a 13394.7 8795.2 141 y=612.09 sol=garder cle=dec_64
basalte_bloc 13492.0 8795.7 174 y=604.60 sol=garder cle=dec_65
ossements_brules 13276.3 7743.8 228 y=640.53 sol=garder cle=dec_66
obsidienne_eclats 13497.2 7778.2 78 y=637.31 sol=garder cle=dec_67
tronc_calcine_a 13025.1 7914.1 285 y=649.58 sol=garder cle=dec_68
tronc_calcine_a 13983.1 8654.3 139 y=585.35 sol=garder cle=dec_69
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Terrain }
assert(
	Workspace:Raycast(Vector3.new(13700, 2500, 8350), Vector3.yAxis * -5000, sonde),
	"pas de terrain à Brasillon : l'écrire d'abord (docs/reprise/branchement/brasillon_pose.md)"
)

local ville = enfant(enfant(Workspace, "Carte", "Folder"), "Brasillon", "Folder")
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
			dossier = "Brasillon",
			bib = "ModelesBrasillon",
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
brs_55 Stone 82 72 72
brs_55 Roof 92 76 68
brs_55 Trim 128 74 52
brs_55 Wood 112 74 48
brs_55 Accent 96 104 74
brs_56 Stone 92 78 70
brs_56 Roof 70 62 76
brs_56 Trim 190 112 62
brs_56 Wood 92 58 40
brs_56 Accent 158 40 32
brs_57 Stone 66 59 62
brs_57 Roof 72 74 72
brs_57 Trim 104 138 118
brs_57 Wood 124 92 64
brs_57 Accent 134 62 40
brs_58 Stone 74 70 80
brs_58 Roof 84 66 66
brs_58 Trim 128 74 52
brs_58 Wood 112 74 48
brs_58 Accent 96 104 74
brs_59 Stone 82 72 72
brs_59 Roof 70 62 76
brs_59 Trim 176 92 50
brs_59 Wood 92 58 40
brs_59 Accent 158 40 32
brs_60 Stone 92 78 70
brs_60 Roof 92 76 68
brs_60 Trim 190 112 62
brs_60 Wood 124 92 64
brs_60 Accent 134 62 40
brs_61 Stone 60 58 66
brs_61 Roof 72 74 72
brs_61 Trim 104 138 118
brs_61 Wood 74 52 44
brs_61 Accent 96 104 74
brs_62 Stone 74 70 80
brs_62 Roof 84 66 66
brs_62 Trim 150 80 48
brs_62 Wood 112 74 48
brs_62 Accent 72 82 104
brs_63 Stone 82 72 72
brs_63 Roof 70 62 76
brs_63 Trim 190 112 62
brs_63 Wood 124 92 64
brs_63 Accent 158 40 32
brs_64 Stone 92 78 70
brs_64 Roof 72 74 72
brs_64 Trim 128 74 52
brs_64 Wood 74 52 44
brs_64 Accent 134 62 40
brs_65 Stone 66 59 62
brs_65 Roof 92 76 68
brs_65 Trim 150 80 48
brs_65 Wood 112 74 48
brs_65 Accent 190 118 44
brs_66 Stone 60 58 66
brs_66 Roof 84 66 66
brs_66 Trim 190 112 62
brs_66 Wood 124 92 64
brs_66 Accent 158 40 32
brs_67 Stone 92 78 70
brs_67 Roof 72 74 72
brs_67 Trim 104 138 118
brs_67 Wood 92 58 40
brs_67 Accent 134 62 40
brs_68 Stone 66 59 62
brs_68 Roof 70 62 76
brs_68 Trim 128 74 52
brs_68 Wood 112 74 48
brs_68 Accent 96 104 74
brs_69 Stone 60 58 66
brs_69 Roof 84 66 66
brs_69 Trim 150 80 48
brs_69 Wood 74 52 44
brs_69 Accent 72 82 104
brs_70 Stone 92 78 70
brs_70 Roof 72 74 72
brs_70 Trim 176 92 50
brs_70 Wood 124 92 64
brs_70 Accent 190 118 44
brs_71 Stone 74 70 80
brs_71 Roof 70 62 76
brs_71 Trim 104 138 118
brs_71 Wood 92 58 40
brs_71 Accent 96 104 74
brs_72 Stone 66 59 62
brs_72 Roof 60 64 78
brs_72 Trim 190 112 62
brs_72 Wood 74 52 44
brs_72 Accent 158 40 32
brs_73 Stone 92 78 70
brs_73 Roof 84 66 66
brs_73 Trim 128 74 52
brs_73 Wood 124 92 64
brs_73 Accent 134 62 40
brs_74 Stone 74 70 80
brs_74 Roof 72 74 72
brs_74 Trim 150 80 48
brs_74 Wood 112 74 48
brs_74 Accent 96 104 74
brs_75 Stone 66 59 62
brs_75 Roof 70 62 76
brs_75 Trim 104 138 118
brs_75 Wood 92 58 40
brs_75 Accent 72 82 104
brs_76 Stone 60 58 66
brs_76 Roof 92 76 68
brs_76 Trim 190 112 62
brs_76 Wood 124 92 64
brs_76 Accent 190 118 44
brs_77 Stone 92 78 70
brs_77 Roof 84 66 66
brs_77 Trim 150 80 48
brs_77 Wood 74 52 44
brs_77 Accent 96 104 74
brs_78 Stone 66 59 62
brs_78 Roof 60 64 78
brs_78 Trim 128 74 52
brs_78 Wood 112 74 48
brs_78 Accent 72 82 104
brs_79 Stone 60 58 66
brs_79 Roof 72 74 72
brs_79 Trim 190 112 62
brs_79 Wood 124 92 64
brs_79 Accent 158 40 32
brs_80 Stone 92 78 70
brs_80 Roof 70 62 76
brs_80 Trim 150 80 48
brs_80 Wood 74 52 44
brs_80 Accent 134 62 40
brs_81 Stone 82 72 72
brs_81 Roof 84 66 66
brs_81 Trim 104 138 118
brs_81 Wood 92 58 40
brs_81 Accent 190 118 44
brs_82 Stone 74 70 80
brs_82 Roof 92 76 68
brs_82 Trim 190 112 62
brs_82 Wood 124 92 64
brs_82 Accent 96 104 74
brs_83 Stone 92 78 70
brs_83 Roof 70 62 76
brs_83 Trim 128 74 52
brs_83 Wood 112 74 48
brs_83 Accent 134 62 40
brs_84 Stone 82 72 72
brs_84 Roof 72 74 72
brs_84 Trim 104 138 118
brs_84 Wood 92 58 40
brs_84 Accent 158 40 32
brs_85 Stone 60 58 66
brs_85 Roof 92 76 68
brs_85 Trim 190 112 62
brs_85 Wood 124 92 64
brs_85 Accent 96 104 74
brs_86 Stone 92 78 70
brs_86 Roof 60 64 78
brs_86 Trim 128 74 52
brs_86 Wood 74 52 44
brs_86 Accent 190 118 44
brs_87 Stone 82 72 72
brs_87 Roof 84 66 66
brs_87 Trim 104 138 118
brs_87 Wood 92 58 40
brs_87 Accent 158 40 32
brs_88 Stone 60 58 66
brs_88 Roof 72 74 72
brs_88 Trim 176 92 50
brs_88 Wood 124 92 64
brs_88 Accent 134 62 40
brs_89 Stone 92 78 70
brs_89 Roof 70 62 76
brs_89 Trim 128 74 52
brs_89 Wood 74 52 44
brs_89 Accent 96 104 74
brs_90 Stone 82 72 72
brs_90 Roof 60 64 78
brs_90 Trim 104 138 118
brs_90 Wood 92 58 40
brs_90 Accent 158 40 32
brs_91 Stone 60 58 66
brs_91 Roof 84 66 66
brs_91 Trim 190 112 62
brs_91 Wood 112 74 48
brs_91 Accent 190 118 44
brs_92 Stone 74 70 80
brs_92 Roof 72 74 72
brs_92 Trim 176 92 50
brs_92 Wood 124 92 64
brs_92 Accent 96 104 74
brs_93 Stone 66 59 62
brs_93 Roof 92 76 68
brs_93 Trim 128 74 52
brs_93 Wood 74 52 44
brs_93 Accent 158 40 32
brs_94 Stone 82 72 72
brs_94 Roof 60 64 78
brs_94 Trim 150 80 48
brs_94 Wood 92 58 40
brs_94 Accent 190 118 44
brs_95 Stone 60 58 66
brs_95 Roof 84 66 66
brs_95 Trim 176 92 50
brs_95 Wood 112 74 48
brs_95 Accent 96 104 74
brs_96 Stone 66 59 62
brs_96 Roof 92 76 68
brs_96 Trim 190 112 62
brs_96 Wood 124 92 64
brs_96 Accent 72 82 104
brs_97 Stone 82 72 72
brs_97 Roof 60 64 78
brs_97 Trim 104 138 118
brs_97 Wood 74 52 44
brs_97 Accent 134 62 40
brs_98 Stone 60 58 66
brs_98 Roof 72 74 72
brs_98 Trim 128 74 52
brs_98 Wood 92 58 40
brs_98 Accent 190 118 44
brs_99 Stone 92 78 70
brs_99 Roof 92 76 68
brs_99 Trim 176 92 50
brs_99 Wood 112 74 48
brs_99 Accent 158 40 32
brs_100 Stone 66 59 62
brs_100 Roof 60 64 78
brs_100 Trim 190 112 62
brs_100 Wood 74 52 44
brs_100 Accent 134 62 40
brs_101 Stone 82 72 72
brs_101 Roof 70 62 76
brs_101 Trim 150 80 48
brs_101 Wood 92 58 40
brs_101 Accent 72 82 104
brs_102 Stone 74 70 80
brs_102 Roof 92 76 68
brs_102 Trim 128 74 52
brs_102 Wood 124 92 64
brs_102 Accent 190 118 44
brs_103 Stone 92 78 70
brs_103 Roof 60 64 78
brs_103 Trim 190 112 62
brs_103 Wood 74 52 44
brs_103 Accent 96 104 74
brs_104 Stone 60 58 66
brs_104 Roof 84 66 66
brs_104 Trim 176 92 50
brs_104 Wood 92 58 40
brs_104 Accent 72 82 104
brs_105 Stone 74 70 80
brs_105 Roof 70 62 76
brs_105 Trim 104 138 118
brs_105 Wood 112 74 48
brs_105 Accent 190 118 44
brs_106 Stone 92 78 70
brs_106 Roof 92 76 68
brs_106 Trim 190 112 62
brs_106 Wood 124 92 64
brs_106 Accent 134 62 40
brs_107 Stone 82 72 72
brs_107 Roof 72 74 72
brs_107 Trim 128 74 52
brs_107 Wood 92 58 40
brs_107 Accent 96 104 74
brs_108 Stone 74 70 80
brs_108 Roof 60 64 78
brs_108 Trim 176 92 50
brs_108 Wood 112 74 48
brs_108 Accent 158 40 32
brs_109 Stone 60 58 66
brs_109 Roof 84 66 66
brs_109 Trim 150 80 48
brs_109 Wood 74 52 44
brs_109 Accent 134 62 40
brs_110 Stone 82 72 72
brs_110 Roof 72 74 72
brs_110 Trim 104 138 118
brs_110 Wood 124 92 64
brs_110 Accent 96 104 74
brs_111 Stone 66 59 62
brs_111 Roof 60 64 78
brs_111 Trim 128 74 52
brs_111 Wood 92 58 40
brs_111 Accent 158 40 32
brs_112 Stone 60 58 66
brs_112 Roof 84 66 66
brs_112 Trim 176 92 50
brs_112 Wood 112 74 48
brs_112 Accent 72 82 104
brs_113 Stone 74 70 80
brs_113 Roof 70 62 76
brs_113 Trim 104 138 118
brs_113 Wood 124 92 64
brs_113 Accent 96 104 74
brs_114 Stone 92 78 70
brs_114 Roof 92 76 68
brs_114 Trim 190 112 62
brs_114 Wood 92 58 40
brs_114 Accent 134 62 40
brs_115 Stone 82 72 72
brs_115 Roof 60 64 78
brs_115 Trim 150 80 48
brs_115 Wood 112 74 48
brs_115 Accent 158 40 32
brs_116 Stone 66 59 62
brs_116 Roof 72 74 72
brs_116 Trim 128 74 52
brs_116 Wood 74 52 44
brs_116 Accent 96 104 74
brs_117 Stone 60 58 66
brs_117 Roof 84 66 66
brs_117 Trim 104 138 118
brs_117 Wood 124 92 64
brs_117 Accent 72 82 104
brs_118 Stone 82 72 72
brs_118 Roof 60 64 78
brs_118 Trim 150 80 48
brs_118 Wood 92 58 40
brs_118 Accent 134 62 40
brs_119 Stone 66 59 62
brs_119 Roof 70 62 76
brs_119 Trim 190 112 62
brs_119 Wood 74 52 44
brs_119 Accent 158 40 32
brs_120 Stone 74 70 80
brs_120 Roof 84 66 66
brs_120 Trim 128 74 52
brs_120 Wood 124 92 64
brs_120 Accent 96 104 74
brs_121 Stone 60 58 66
brs_121 Roof 72 74 72
brs_121 Trim 104 138 118
brs_121 Wood 92 58 40
brs_121 Accent 72 82 104
brs_122 Stone 82 72 72
brs_122 Roof 60 64 78
brs_122 Trim 150 80 48
brs_122 Wood 112 74 48
brs_122 Accent 134 62 40
brs_123 Stone 66 59 62
brs_123 Roof 92 76 68
brs_123 Trim 128 74 52
brs_123 Wood 74 52 44
brs_123 Accent 96 104 74
brs_124 Stone 60 58 66
brs_124 Roof 72 74 72
brs_124 Trim 176 92 50
brs_124 Wood 92 58 40
brs_124 Accent 72 82 104
brs_125 Stone 82 72 72
brs_125 Roof 60 64 78
brs_125 Trim 104 138 118
brs_125 Wood 124 92 64
brs_125 Accent 190 118 44
brs_126 Stone 92 78 70
brs_126 Roof 84 66 66
brs_126 Trim 128 74 52
brs_126 Wood 112 74 48
brs_126 Accent 96 104 74
brs_127 Stone 66 59 62
brs_127 Roof 92 76 68
brs_127 Trim 150 80 48
brs_127 Wood 74 52 44
brs_127 Accent 134 62 40
brs_128 Stone 60 58 66
brs_128 Roof 60 64 78
brs_128 Trim 176 92 50
brs_128 Wood 92 58 40
brs_128 Accent 72 82 104
brs_129 Stone 92 78 70
brs_129 Roof 70 62 76
brs_129 Trim 104 138 118
brs_129 Wood 124 92 64
brs_129 Accent 190 118 44
brs_130 Stone 66 59 62
brs_130 Roof 84 66 66
brs_130 Trim 128 74 52
brs_130 Wood 74 52 44
brs_130 Accent 96 104 74
brs_131 Stone 60 58 66
brs_131 Roof 92 76 68
brs_131 Trim 150 80 48
brs_131 Wood 112 74 48
brs_131 Accent 158 40 32
brs_132 Stone 92 78 70
brs_132 Roof 72 74 72
brs_132 Trim 104 138 118
brs_132 Wood 124 92 64
brs_132 Accent 72 82 104
brs_133 Stone 82 72 72
brs_133 Roof 84 66 66
brs_133 Trim 128 74 52
brs_133 Wood 74 52 44
brs_133 Accent 96 104 74
brs_134 Stone 74 70 80
brs_134 Roof 70 62 76
brs_134 Trim 176 92 50
brs_134 Wood 92 58 40
brs_134 Accent 158 40 32
brs_135 Stone 60 58 66
brs_135 Roof 92 76 68
brs_135 Trim 190 112 62
brs_135 Wood 112 74 48
brs_135 Accent 134 62 40
brs_136 Stone 92 78 70
brs_136 Roof 84 66 66
brs_136 Trim 128 74 52
brs_136 Wood 124 92 64
brs_136 Accent 190 118 44
brs_137 Stone 82 72 72
brs_137 Roof 70 62 76
brs_137 Trim 150 80 48
brs_137 Wood 92 58 40
brs_137 Accent 96 104 74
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
brs_1 3.07
brs_2 3.4
brs_3 1.51
brs_6 2.42
brs_7 2.33
brs_8 5.89
brs_9 4.41
brs_11 4.11
brs_12 4.41
brs_13 4.08
brs_14 3.34
brs_15 2.74
brs_16 2.19
brs_17 0.03
brs_18 -0.57
brs_19 -1.98
brs_20 -1.3
brs_21 2.15
brs_24 0.6
brs_25 0.48
brs_26 0.6
brs_27 -0.72
brs_31 1.79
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
	Marche = { Color3.fromRGB(96, 84, 82), Enum.Material.Slate },
	Socle = { Color3.fromRGB(82, 72, 72), Enum.Material.Basalt },
	Tronc = { Color3.fromRGB(98, 82, 68), Enum.Material.Wood },
	Pieu = { Color3.fromRGB(70, 58, 46), Enum.Material.Wood },
	Lampe = { Color3.fromRGB(248, 178, 66), Enum.Material.Neon },
	Lueur = { Color3.fromRGB(255, 140, 60), Enum.Material.SmoothPlastic },
}
local ouvrages = neuf("Ouvrages")
lire(
	[[
Lueur 13631.65 631.63 8362.38 1 1 1 0
Lueur 13575.27 634.3 8341.86 1 1 1 0
Lueur 13518.88 639.52 8321.35 1 1 1 0
Lueur 13462.5 644.38 8300.83 1 1 1 0
Lueur 13408.11 647.85 8278.32 1 1 1 0
Lueur 13349.73 650.7 8259.81 1 1 1 0
Lueur 13653.58 631.55 8298.6 1 1 1 0
Lueur 13599.2 634.9 8280.08 1 1 1 0
Lueur 13540.81 639.17 8255.57 1 1 1 0
Lueur 13486.43 643.35 8237.05 1 1 1 0
Lueur 13434.05 647.15 8214.54 1 1 1 0
Lueur 13373.66 650.05 8194.02 1 1 1 0
Lueur 14031.02 611.7 8239.53 1 1 1 0
Lueur 13935.07 616.35 8208.24 1 1 1 0
Lueur 13820.97 619.55 8268.32 1 1 1 0
Lueur 13755.56 624.93 8317.17 1 1 1 0
Lueur 13711.27 618.06 8377.51 1 1 1 0
Lueur 13728.76 617.93 8331.65 1 1 1 0
Socle 13160.59 642.52 8153.75 7 1.33 22 70.01
Socle 13690.04 617.7 8394.9 14 2 3.4 160.01
Socle 13274.3 644.1 8195.11 62 2 2.8 70.01
Socle 13479.82 630.15 8223.72 5.6 2 2.4 343.66
Socle 13477.58 630.15 8317.06 5.6 2 2.4 165.91
Socle 13601.58 615.95 8552.29 5.6 2 2.4 63.86
Socle 13471.83 616.25 8706.61 5.6 2 2.4 41.98
Socle 13634.05 610.25 8573.88 5.6 2 2.4 236.59
Socle 13858.71 600.55 8425.84 5.6 2 2.4 237.7
Socle 13813.57 600.75 8510.12 5.6 2 2.4 237.72
Socle 13745.48 600.45 8607.58 5.6 2 2.4 233.32
Socle 13366.14 626.15 8642.82 5.6 2 2.4 45.3
Socle 13555.66 620.15 8398.14 5.6 2 2.4 258.42
Socle 13520.05 619.45 8494.69 5.6 2 2.4 248.99
Socle 13440.76 619.45 8613.45 5.6 2 2.4 240.53
Marche 13692.71 613.99 8387.57 6 3.69 1.3 160.01
Marche 13693.12 613.47 8386.44 6 2.74 1.3 160.01
Marche 13693.53 612.97 8385.31 6 1.74 1.3 160.01
Socle 13680.59 612.66 8420.87 73.91 8.27 64.68 160.01
Marche 13273.24 640.38 8220.26 6 4.25 1.3 70.01
Marche 13274.37 639.85 8220.67 6 3.3 1.3 70.01
Marche 13275.49 639.34 8221.08 6 2.33 1.3 70.01
Marche 13276.62 638.81 8221.49 6 1.38 1.3 70.01
Marche 13284.08 640.26 8198.67 6 4.36 1.3 70.01
Marche 13285.2 639.74 8199.08 6 3.39 1.3 70.01
Marche 13286.33 639.22 8199.49 6 2.44 1.3 70.01
Marche 13287.46 638.73 8199.9 6 1.41 1.3 70.01
Marche 13289.65 640.12 8175.16 6 4.75 1.3 70.01
Marche 13290.78 639.61 8175.57 6 3.78 1.3 70.01
Marche 13291.9 639.11 8175.98 6 2.78 1.3 70.01
Marche 13293.03 638.6 8176.39 6 1.8 1.3 70.01
Marche 13294.16 638.09 8176.8 6 0.83 1.3 70.01
Socle 13238.92 640.25 8182.24 101.85 6.5 89.7 70.01
Socle 13770.32 605.49 8442.86 98.24 6.03 54 242.01
Marche 13585.06 620.9 8321.38 6 3.2 1.3 70.01
Marche 13586.19 620.37 8321.79 6 2.27 1.3 70.01
Marche 13587.32 619.84 8322.2 6 1.33 1.3 70.01
Socle 13571.76 621.34 8302.03 45.84 4.31 37.17 70.01
Marche 13438.46 632.61 8268.04 6 1.78 1.3 70.01
Marche 13439.59 632.04 8268.45 6 0.92 1.3 70.01
Socle 13425.16 632.99 8248.69 45.84 3.03 37.17 70.01
Socle 13646.59 617.87 8275.33 29.54 2.65 27.47 338.22
Marche 13549.22 624.13 8253.46 6 0.95 1.3 342.45
Socle 13554.48 623.91 8240.23 29.54 3.38 27.47 342.45
Socle 13491.58 628.86 8213.83 31 3.67 23 343.66
Socle 13419.87 633.39 8194.4 29.54 2.22 27.47 338.29
Socle 13374.48 635.77 8170.73 49.76 2.85 31.46 334.91
Marche 13615.49 617.8 8362.6 6 0.8 1.3 156.31
Socle 13608.83 618.15 8375.19 29.54 2.1 27.47 156.31
Marche 13527.71 624.47 8331.19 6 1.25 1.3 165.63
Socle 13523.19 624.4 8344.69 29.54 3.4 27.47 165.63
Marche 13477.97 628.95 8315.51 6 2.4 1.3 165.91
Marche 13478.26 628.41 8314.35 6 1.48 1.3 165.91
Socle 13466.22 628.91 8327.41 31 3.58 23 165.91
Marche 13400.84 634.12 8281.05 6 1.55 1.3 159.46
Socle 13394.89 634.35 8293.99 29.54 3.1 27.47 159.46
Marche 13341.93 637.05 8261.28 6 2.1 1.3 164.21
Marche 13342.26 636.54 8260.13 6 1.13 1.3 164.21
Socle 13336.72 636.94 8279.7 53.11 3.12 34.38 164.21
Marche 13633.91 614.2 8488.62 6 2 1.3 58.01
Marche 13634.93 613.65 8489.26 6 1.1 1.3 58.01
Socle 13622.42 614.65 8480.22 29.54 3.1 27.47 58.01
Marche 13603.01 614.54 8552.99 6 2.82 1.3 63.86
Marche 13604.09 613.98 8553.52 6 1.94 1.3 63.86
Marche 13605.17 613.43 8554.05 6 1.05 1.3 63.86
Socle 13593.83 614.77 8539.02 31 3.47 23 63.86
Marche 13587.89 614 8588.85 6 2.2 1.3 59.55
Marche 13588.93 613.45 8589.45 6 1.3 1.3 59.55
Socle 13576.17 614.42 8580.76 29.54 3.35 27.47 59.55
Marche 13517.78 614.07 8673.47 6 2.45 1.3 46.21
Marche 13518.65 613.54 8674.3 6 1.52 1.3 46.21
Socle 13508.24 614.59 8662.89 29.54 3.41 27.47 46.21
Marche 13472.9 614.89 8707.8 6 2.72 1.3 41.98
Marche 13473.71 614.31 8708.69 6 1.88 1.3 41.98
Marche 13474.51 613.74 8709.58 6 1.03 1.3 41.98
Socle 13469.59 615.24 8691.41 31 3.13 23 41.98
Socle 13687.35 609.72 8485.39 29.54 2.96 27.47 238.45
Socle 13640.05 609.25 8588.02 31 3.1 23 236.59
Socle 13603.6 609.53 8633.99 54.74 4.15 26.37 236.08
Socle 13545.41 608.93 8705.57 49.76 4.55 31.46 223.86
Marche 13859.18 603.44 8375 6 2.32 1.3 60.17
Marche 13860.22 602.88 8375.6 6 1.45 1.3 60.17
Marche 13874.69 603.33 8348.16 6 2.54 1.3 60.17
Marche 13875.73 602.79 8348.75 6 1.61 1.3 60.17
Socle 13855.84 603.78 8353.51 54.74 3.65 26.37 60.17
Marche 13765.89 603.21 8526.73 6 1.77 1.3 60.93
Marche 13766.94 602.67 8527.31 6 0.85 1.3 60.93
Socle 13753.98 603.67 8518.93 29.54 2.85 27.47 60.93
Marche 13711.99 602.96 8602.3 6 2.49 1.3 50.55
Marche 13712.92 602.41 8603.07 6 1.59 1.3 50.55
Socle 13701.69 603.43 8592.48 29.54 3.54 27.47 50.55
Marche 13683.2 604.38 8641.49 6 4.25 1.3 52.68
Marche 13684.15 603.84 8642.22 6 3.33 1.3 52.68
Marche 13685.11 603.28 8642.95 6 2.44 1.3 52.68
Marche 13686.06 602.73 8643.67 6 1.55 1.3 52.68
Socle 13667.97 604.44 8629.89 53.11 4.93 34.38 52.68
Marche 13649.15 603.24 8682.58 6 3.53 1.3 50.7
Marche 13650.08 602.67 8683.34 6 2.65 1.3 50.7
Marche 13651.01 602.14 8684.1 6 1.72 1.3 50.7
Marche 13651.93 601.59 8684.86 6 0.83 1.3 50.7
Socle 13638.81 603.73 8672.79 29.54 4.55 27.47 50.7
Socle 13890.01 600.57 8398.52 29.54 1.65 27.47 240.3
Socle 13864.99 600.03 8439.86 31 2.15 23 237.7
Socle 13840.5 600.47 8481.46 29.54 2.45 27.47 235.2
Socle 13819.85 600.34 8524.14 31 1.93 23 237.72
Socle 13750.67 600.02 8622.04 31 1.95 23 233.32
Socle 13719.45 600 8657.5 29.54 2.19 27.47 235.59
Marche 13517.32 623.84 8413.69 6 1.91 1.3 74.56
Marche 13518.47 623.3 8414.01 6 1 1.3 74.56
Marche 13525.66 623.66 8383.84 6 2.27 1.3 74.56
Marche 13526.82 623.13 8384.16 6 1.34 1.3 74.56
Socle 13508.74 624.19 8393.71 54.74 3.22 26.37 74.56
Marche 13486.07 624.09 8489.74 6 2.83 1.3 59.93
Marche 13487.11 623.52 8490.34 6 1.95 1.3 59.93
Marche 13488.15 622.98 8490.94 6 1.05 1.3 59.93
Socle 13474.3 624.61 8481.73 29.54 3.78 27.47 59.93
Marche 13462.64 624.68 8533.19 6 4.05 1.3 56.72
Marche 13463.64 624.11 8533.84 6 3.17 1.3 56.72
Marche 13464.64 623.56 8534.5 6 2.28 1.3 56.72
Marche 13465.65 623.01 8535.16 6 1.37 1.3 56.72
Socle 13446.63 624.71 8522.68 53.11 4.77 34.38 56.72
Marche 13408.32 624.48 8604.62 6 2.05 1.3 48.92
Marche 13409.23 623.89 8605.41 6 1.21 1.3 48.92
Socle 13398.3 624.71 8594.51 29.54 3.58 27.47 48.92
Marche 13367.28 624.58 8643.94 6 3.15 1.3 45.3
Marche 13368.13 624.04 8644.78 6 2.23 1.3 45.3
Marche 13368.98 623.44 8645.63 6 1.43 1.3 45.3
Socle 13363.02 625.06 8627.77 31 3.28 23 45.3
Marche 13340.4 624.07 8674.06 6 2.45 1.3 44.51
Marche 13341.25 623.5 8674.91 6 1.6 1.3 44.51
Socle 13331.19 624.45 8663.21 29.54 3.7 27.47 44.51
Socle 13633.41 620.34 8205.87 29.54 3.12 27.47 249.76
Socle 13612.64 620.04 8252.85 49.76 3.13 31.46 241.46
Socle 13566.49 619.62 8409.04 31 2.15 23 258.42
Socle 13528.95 618.95 8507.21 31 2.1 23 248.99
Socle 13498.03 619.7 8547.97 29.54 3.4 27.47 235.78
Socle 13447.72 618.6 8627.15 31 2.8 23 240.53
Socle 13410.13 619.1 8666.38 29.54 3.2 27.47 231.02
Marche 13359.64 620.64 8687.33 6 0.93 1.3 224.4
Socle 13373.03 619.36 8701.01 53.11 4.29 34.38 224.4
Marche 13459.5 633.98 8032.81 6 1.65 1.3 85.39
Socle 13440.42 634.07 8031.27 53.11 2.26 34.38 85.39
Socle 13441.64 633.67 8082.18 29.54 1.85 27.47 87.07
Marche 13401.33 634.21 8349.13 6 2.98 1.3 71.96
Marche 13402.47 633.68 8349.5 6 2.05 1.3 71.96
Marche 13403.61 633.12 8349.87 6 1.15 1.3 71.96
Socle 13383.12 634.44 8343.2 53.11 3.31 34.38 71.96
Marche 13376.13 633.43 8445.57 6 0.95 1.3 68.94
Socle 13363.25 633.82 8439.51 29.54 2.15 27.47 68.94
Marche 13308.84 633.67 8547.86 6 1.25 1.3 47.39
Socle 13299.09 634.17 8537.49 29.54 2.26 27.47 47.39
Marche 13255.15 634.17 8597.07 6 1.25 1.3 40.06
Marche 13278.94 634.03 8577.19 6 1.55 1.3 40.06
Socle 13259.4 634.48 8575.74 54.74 2.65 26.37 40.06
Marche 13224.62 633.85 8620.55 6 1.51 1.3 33.2
Socle 13217.7 634.3 8608.1 29.54 2.6 27.47 33.2
Socle 13500.42 630.06 8070.27 54.74 3.88 26.37 276.46
Socle 13481.25 630.28 8169.9 29.54 2.63 27.47 258.88
Socle 13439.49 629.64 8363.55 29.54 3.12 27.47 255.12
Socle 13414.18 629.94 8471.47 49.76 3.72 31.46 246.74
Socle 13386.39 629.58 8514.66 29.54 4.25 27.47 242.71
Socle 13347.44 629.62 8571.14 49.76 4.55 31.46 227.92
Socle 13301.71 629.51 8617.52 53.11 4.37 34.38 223.27
Socle 13251.17 629.06 8660.28 49.76 4.28 31.46 207.65
Marche 13207.43 642.31 8250.11 6 0.97 1.3 91.81
Socle 13193.21 642.85 8249.53 29.54 1.9 27.47 91.81
Socle 13195.13 643.12 8306.72 49.76 2.15 31.46 82.01
Socle 13176.88 643.25 8377.33 29.54 1.7 27.47 64.5
Socle 13147.24 643.56 8424.6 54.74 1.68 26.37 59.11
Marche 13121.9 643.23 8484.16 6 1.55 1.3 44.5
Socle 13112.69 643.67 8473.31 29.54 2.66 27.47 44.5
Socle 13200.78 639.84 8040.95 53.11 2.52 34.38 286.67
Socle 13210.78 639.81 8090.5 29.54 2.38 27.47 290.91
Socle 13253.68 640.4 8279.97 29.54 2.6 27.47 280.02
Socle 13226.61 640.56 8403.3 49.76 3.28 31.46 248.74
Socle 13197.55 640.52 8450.4 29.54 2.36 27.47 232.14
Socle 13167.83 640.32 8491.72 54.74 3.15 26.37 234.29
Socle 13127.59 639.97 8540.61 53.11 3.46 34.38 228.69
Marche 13540.22 619.86 8464.4 6 1.08 1.3 335.85
Marche 13568.47 619.18 8477.17 6 2.45 1.3 335.85
Marche 13567.98 618.68 8478.27 6 1.45 1.3 335.85
Socle 13561.27 619.22 8458.95 54.74 4.35 26.37 335.85
Socle 13308.03 637.54 8358.09 29.54 1.91 27.47 338.87
Socle 13263.34 639.67 8341.79 49.76 3.85 31.46 337.06
Marche 13312.06 636.9 8405.07 6 1.2 1.3 165.64
Socle 13300.97 636.84 8418.73 49.76 3.31 31.46 165.64
Marche 13576.52 625.39 8151.62 6 1.22 1.3 340.26
Socle 13582.29 625.35 8138.6 29.54 3.31 27.47 340.26
Marche 13399.6 634.63 8111.55 6 0.95 1.3 352.72
Socle 13387.43 635.02 8096.2 54.74 2.16 26.37 352.72
Socle 13332.22 636.24 8092.7 29.54 1.53 27.47 357.51
Socle 13282.19 637.32 8099.02 49.76 2.16 31.46 10.29
Marche 13566.27 625.95 8174.81 6 1.7 1.3 168.89
Socle 13562.58 624.89 8193.6 53.11 4.61 34.38 168.89
Marche 13519.75 615.91 8623.7 6 1.17 1.3 324.49
Socle 13535.01 615.2 8614.96 49.76 4.6 31.46 324.49
Marche 13462.71 619.7 8586.55 6 1 1.3 324.8
Marche 13487.98 618.7 8604.5 6 3 1.3 324.8
Marche 13487.29 618.18 8605.48 6 2.05 1.3 324.8
Marche 13486.6 617.65 8606.46 6 1.1 1.3 324.8
Socle 13484.42 618.96 8585.24 54.74 4.49 26.37 324.8
Marche 13315.02 635.34 8494.79 6 1.93 1.3 330.2
Marche 13314.42 634.82 8495.84 6 0.95 1.3 330.2
Socle 13324.53 634.78 8478.18 53.11 3.84 34.38 330.2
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
coffre 13751.04 607.67 8425.06 -147.3
marche 13744 607.88 8437.04 -147.3
passeur 13764.98 610.7 8271.02 -39.45
poste 13808.31 609 8270.34 -53.47
porte_bains 13690.59 617.7 8393.4 160.01
porte_forge 13275.24 644.4 8195.45 70.01
foyer_de_kolven 13720 612.65 8330 0
brasillon_donneur 13700 613.5 8340 0
habitant_Cendrier_Yuu 13733.66 611.55 8345.22 0
marchand_Cyra 13727.33 610.8 8391.87 0
passeur_Brasc 13770.07 611.1 8286.11 0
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

-- Rues et place : pavés. Seule la matière des cases de surface change ; l'ancienne est gardée.
if ORDRE_RUES and not ville:FindFirstChild("Sol") then
	local dossier = enfant(ville, "Sol", "Folder")
	-- Numéro de la matière Ground, lu sur un cube écrit tout en bas puis remis comme avant.
	local coin = Vector3.new(13700, -480, 8350)
	local cube = Region3.new(coin, coin + Vector3.one * VOXEL)
	local avant = Terrain:ReadVoxelChannels(cube, VOXEL, CANAUX)
	Terrain:WriteVoxels(cube, VOXEL, { { { Enum.Material.Cobblestone } } }, { { { 1 } } })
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
14 13667 8364 13656 8360 13645 8355 13634 8351 13622 8347 13611 8343 13600 8339 13588 8335 13577 8331 13566 8327 13555 8323 13543 8319 13532 8314 13521 8310 13509 8306 13498 8302 13487 8298 13476 8294 13464 8290 13453 8286 13442 8282 13431 8278 13419 8273 13408 8269 13397 8265 13385 8261 13374 8257 13363 8253 13352 8249 13340 8245 13329 8241 13318 8236 13307 8232 13295 8228 13288 8226
14 13684 8319 13672 8314 13661 8310 13650 8306 13639 8302 13627 8298 13616 8294 13605 8290 13594 8286 13582 8282 13571 8278 13560 8273 13548 8269 13537 8265 13526 8261 13515 8257 13503 8253 13492 8249 13481 8245 13470 8241 13458 8237 13447 8232 13436 8228 13424 8224 13413 8220 13402 8216 13391 8212 13379 8208 13368 8204 13357 8200 13345 8195 13334 8191 13323 8187 13312 8183 13304 8180
12 13771 8594 13762 8588 13755 8584 13747 8579 13737 8572 13727 8566 13716 8560 13707 8555 13699 8551 13691 8546 13684 8543 13676 8539 13669 8535 13662 8532 13655 8528 13648 8525 13640 8522 13631 8517 13624 8514 13613 8509 13604 8505 13595 8500 13584 8495 13575 8491 13568 8488 13561 8485 13553 8481 13546 8478 13536 8474 13525 8469 13517 8465 13509 8462 13502 8459 13492 8455 13484 8453 13473 8448 13464 8445 13457 8442 13449 8440 13442 8437 13434 8434 13424 8431 13417 8428 13405 8424 13396 8421 13389 8419 13381 8416 13371 8413 13364 8410 13352 8406 13344 8403 13336 8400 13329 8397 13319 8393 13307 8389 13299 8386 13289 8382 13281 8379 13270 8375 13261 8372 13251 8369 13243 8366 13232 8362 13221 8358 13211 8355 13203 8353 13194 8350 13185 8347 13177 8345 13167 8342
11 13630 8718 13620 8711 13613 8705 13604 8699 13596 8693 13589 8688 13583 8683 13575 8678 13568 8672 13559 8666 13549 8659 13540 8652 13533 8647 13525 8641 13517 8635 13509 8630 13503 8626 13494 8619 13487 8615 13477 8608 13467 8602 13459 8596 13451 8591 13441 8584 13434 8580 13427 8575 13418 8570 13410 8565 13400 8558 13394 8554 13383 8547 13376 8542 13366 8537 13360 8532 13350 8526 13342 8521 13335 8517 13326 8511 13316 8505 13305 8499 13298 8495 13292 8491 13281 8484 13273 8480 13264 8474 13257 8470 13247 8464 13237 8458
11 13695 8189 13683 8186 13671 8184 13660 8182 13648 8180 13640 8178 13632 8177 13620 8174 13609 8171 13601 8170 13589 8167 13580 8164 13570 8162 13562 8160 13554 8158 13547 8156 13539 8154 13531 8152 13521 8149 13513 8147 13505 8145 13496 8143 13487 8140 13477 8138 13469 8136 13461 8134 13453 8132 13442 8130 13430 8128 13422 8126 13414 8125 13406 8123 13398 8122 13386 8121 13377 8120 13369 8119 13359 8119 13351 8119 13339 8119 13327 8120 13316 8121 13308 8121 13299 8123 13289 8124 13279 8125 13271 8127 13263 8128 13255 8129
13 13883 8358 13880 8366 13873 8376 13867 8385 13860 8395 13854 8404 13847 8414 13841 8424 13835 8433 13829 8444 13823 8454 13818 8464 13812 8474 13807 8484 13801 8494 13796 8504 13790 8515 13784 8525 13777 8534 13771 8544 13764 8554 13757 8564 13751 8574 13744 8583 13737 8592 13729 8602 13722 8611 13715 8620 13708 8629 13701 8639 13694 8648 13687 8657 13679 8666 13671 8675 13663 8684 13655 8693 13653 8696
13 13744 8250 13744 8259 13742 8269 13740 8280 13737 8290 13732 8300 13727 8310 13722 8321 13717 8331 13712 8341 13706 8351 13702 8362 13698 8373 13694 8384 13692 8388
13 13668 8455 13664 8465 13659 8476 13653 8486 13648 8497 13643 8507 13637 8518 13632 8528 13627 8539 13621 8549 13616 8560 13611 8570 13605 8581 13600 8591 13594 8601 13587 8610 13580 8620 13573 8629 13566 8638 13559 8648 13551 8656 13543 8665 13535 8673 13527 8682 13519 8690 13511 8698 13503 8707 13494 8715 13486 8723 13479 8730 13477 8731
13 13618 8157 13618 8167 13616 8178 13611 8188 13606 8199 13601 8209 13596 8220 13591 8231 13586 8241 13581 8252 13576 8262 13572 8274 13568 8285 13565 8297 13562 8308 13559 8319 13555 8331 13552 8342 13549 8354 13546 8365 13542 8377 13539 8388 13536 8399 13532 8411 13529 8422 13525 8434 13520 8444 13516 8455 13511 8465 13506 8476 13501 8487 13496 8497 13491 8508 13486 8518 13480 8528 13473 8538 13466 8547 13459 8557 13452 8566 13445 8576 13439 8585 13432 8594 13425 8604 13418 8613 13411 8623 13403 8631 13395 8640 13386 8648 13378 8656 13370 8664 13361 8672 13353 8680 13345 8689 13335 8696 13326 8703 13316 8710
13 13471 8013 13471 8024 13471 8036 13471 8048 13471 8059 13471 8071 13471 8082 13471 8094 13468 8106 13466 8117 13463 8129 13461 8141 13458 8153 13456 8164 13453 8176 13451 8188 13448 8199 13446 8211 13443 8223 13441 8234 13438 8246 13436 8258 13433 8270 13431 8281 13428 8293 13426 8305 13423 8316 13421 8328 13418 8340 13416 8352 13413 8363 13411 8375 13408 8387 13406 8398 13403 8410 13400 8421 13396 8432 13392 8443 13388 8454 13383 8465 13376 8475 13370 8484 13363 8494 13357 8504 13351 8514 13344 8524 13338 8534 13330 8543 13323 8552 13315 8561 13308 8569 13300 8578 13293 8587 13284 8595 13275 8603 13265 8610 13256 8618 13247 8625 13237 8631 13227 8637 13217 8643 13208 8649 13201 8654
13 13167 8036 13170 8047 13173 8058 13176 8069 13180 8080 13184 8091 13188 8102 13192 8113 13196 8124 13200 8135 13203 8142
13 13223 8236 13223 8248 13224 8260 13225 8271 13225 8283 13226 8294 13226 8306 13224 8317 13222 8328 13220 8339 13218 8350 13214 8361 13209 8372 13204 8383 13199 8394 13194 8404 13189 8415 13184 8426 13177 8435 13170 8445 13163 8454 13156 8464 13149 8473 13142 8483 13134 8491 13125 8499 13117 8507 13108 8515 13100 8524 13091 8531 13089 8533
12 14096 8294 14086 8288 14077 8281 14067 8275 14058 8268 14048 8262 14039 8256 14029 8249 14019 8244 14009 8239 13998 8235 13988 8230 13977 8227 13966 8225 13955 8222 13944 8220 13933 8217 13922 8217 13911 8219 13900 8221 13889 8225 13880 8230 13871 8236 13862 8243 13853 8251 13845 8259 13836 8267 13827 8275 13819 8283 13811 8291 13802 8299 13794 8306 13784 8312 13773 8317 13763 8323 13753 8329 13742 8334 13731 8339 13721 8345 13710 8350
12 13713 8349 13722 8344 13725 8342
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
13717 8342 48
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
