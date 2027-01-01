-- Écrit par tools/carte/feuillancre_ville.py : ne pas retoucher à la main. Aucun terrain modifié (sol=garder).
-- En Edit, après la Fabrique (bib = "ModelesFeuillancre"). Relançable et réversible.
--   local M = require(flc_pose.poser)  -- ce fichier en ModuleScript, ses ouvrages_N à côté (flc_ville.rbxm)
--   M.poser({ debut = 1, secondes = 100 })  -- relancer avec le « debut » rendu tant qu'il répond « à suivre »
--   M.retirer()                        -- enlève la ville et remet les arbres déplacés
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local M = {}
local BIB, NOM = "ModelesFeuillancre", "Feuillancre"

local function lignes(t)
	local r = {}
	for ligne in string.gmatch(t, "[^\n]+") do
		table.insert(r, string.split(ligne, " "))
	end
	return r
end
local function enfant(parent, nom)
	local d = parent:FindFirstChild(nom)
	if not d then
		d = Instance.new("Folder")
		d.Name, d.Parent = nom, parent
	end
	return d
end

local POSES = [[
arbre_pilier_a 24708.3 -8332.2 0 y=12.0 sol=garder cle=flc_1
arbre_pilier_c 24769.6 -8291.7 45 y=12.0 sol=garder cle=flc_2
arbre_pilier_a 24784.2 -8219.7 90 y=12.1 sol=garder cle=flc_3
arbre_pilier_c 24743.7 -8158.4 135 y=12.1 sol=garder cle=flc_4
arbre_pilier_a 24671.7 -8143.8 180 y=12.3 sol=garder cle=flc_5
arbre_pilier_a 24595.8 -8256.3 270 y=12.2 sol=garder cle=flc_6
arbre_pilier_c 24636.3 -8317.6 315 y=12.1 sol=garder cle=flc_7
arbre_pilier_b 25046.3 -8066.0 40 y=11.7 sol=garder cle=flc_8
arbre_pilier_b 24900.0 -8125.9 80 y=12.0 sol=garder cle=flc_9
arbre_pilier_b 24472.7 -8353.4 120 y=12.6 sol=garder cle=flc_10
arbre_pilier_b 24336.5 -8408.9 160 y=13.0 sol=garder cle=flc_11
arbre_pilier_b 24211.9 -8464.6 200 y=14.9 sol=garder cle=flc_12
arbre_pilier_a 25006.7 -8187.7 240 y=11.6 sol=garder cle=flc_13
arbre_pilier_c 24957.7 -7970.8 280 y=12.1 sol=garder cle=flc_14
arbre_pilier_b 24892.3 -7862.7 320 y=12.3 sol=garder cle=flc_15
arbre_pilier_a 24874.2 -8255.3 0 y=11.7 sol=garder cle=flc_16
arbre_pilier_c 24846.6 -8382.4 40 y=11.6 sol=garder cle=flc_17
arbre_pilier_b 24834.4 -8004.5 80 y=12.4 sol=garder cle=flc_18
arbre_pilier_a 24769.7 -7891.7 120 y=12.7 sol=garder cle=flc_19
arbre_pilier_c 24698.1 -7785.2 160 y=12.8 sol=garder cle=flc_20
arbre_pilier_b 24724.9 -8426.8 200 y=11.5 sol=garder cle=flc_21
arbre_pilier_a 24778.7 -8547.5 240 y=12.1 sol=garder cle=flc_22
arbre_pilier_c 24820.4 -8666.6 280 y=14.0 sol=garder cle=flc_23
arbre_pilier_b 24625.0 -8059.4 320 y=12.6 sol=garder cle=flc_24
arbre_pilier_a 24619.6 -7923.8 0 y=13.0 sol=garder cle=flc_25
arbre_pilier_c 24646.1 -7790.1 40 y=13.0 sol=garder cle=flc_26
arbre_pilier_b 24473.8 -8483.4 80 y=11.7 sol=garder cle=flc_27
arbre_pilier_a 24482.2 -8613.2 120 y=11.9 sol=garder cle=flc_28
arbre_pilier_c 24527.5 -8733.5 160 y=12.0 sol=garder cle=flc_29
arbre_pilier_b 24425.7 -8223.6 200 y=13.0 sol=garder cle=flc_30
arbre_pilier_a 24373.1 -8102.4 240 y=14.9 sol=garder cle=flc_31
arbre_pilier_c 24325.2 -7985.9 280 y=15.5 sol=garder cle=flc_32
arbre_pilier_b 24323.8 -8536.3 320 y=12.8 sol=garder cle=flc_33
arbre_pilier_a 24325.4 -8660.7 0 y=12.3 sol=garder cle=flc_34
arbre_pilier_c 24238.5 -8320.6 40 y=15.5 sol=garder cle=flc_35
arbre_pilier_b 24171.3 -8213.4 80 y=15.9 sol=garder cle=flc_36
arbre_pilier_a 24082.9 -8449.2 120 y=16.5 sol=garder cle=flc_37
auberge_feuillancre 24563.0 -8219.0 92 y=52.0 sol=garder cle=flc_38
halle_aux_encres 24804.9 -8292.9 301 y=52.0 sol=garder cle=flc_39
atelier_ombeline 24506.0 -8284.1 206 y=57.0 sol=garder cle=flc_40
maison_des_baumes 24675.0 -8059.4 270 y=45.2 sol=garder cle=flc_41
guet_de_la_tige 25076.3 -8106.0 323 y=38.0 sol=garder cle=flc_42
maison_etreinte 24038.9 -8449.2 90 y=55.3 sol=garder cle=flc_43
tribune_floraison 24727.0 -8173.9 210 y=52.0 sol=garder cle=flc_44
feuillancre_maison_soie 25008.7 -8224.3 354 y=33.8 sol=garder cle=flc_45
feuillancre_maison_etages 25044.5 -8190.9 275 y=33.8 sol=garder cle=flc_46
feuillancre_maison_ruche 24993.7 -8153.0 156 y=33.8 sol=garder cle=flc_47
feuillancre_appentis 24974.2 -8182.7 107 y=33.8 sol=garder cle=flc_48
feuillancre_maison_teinturier 24998.8 -7981.0 290 y=36.0 sol=garder cle=flc_49
feuillancre_maison_nid 24982.1 -7938.0 218 y=36.0 sol=garder cle=flc_50
feuillancre_maison_champignon 24922.8 -7943.7 135 y=36.0 sol=garder cle=flc_51
feuillancre_maison_cordier 24885.8 -7907.1 7 y=27.0 sol=garder cle=flc_52
feuillancre_maison_nid 24933.5 -7881.3 301 y=27.0 sol=garder cle=flc_53
feuillancre_maison_teinturier 24934.5 -7834.3 232 y=27.0 sol=garder cle=flc_54
feuillancre_maison_bambou 24889.5 -7819.1 165 y=27.0 sol=garder cle=flc_55
feuillancre_maison_feuille 24854.7 -7839.1 123 y=27.0 sol=garder cle=flc_56
feuillancre_maison_goutte 24887.5 -8297.7 343 y=37.8 sol=garder cle=flc_57
feuillancre_maison_nid 24917.2 -8261.6 272 y=37.8 sol=garder cle=flc_58
feuillancre_maison_ruche 24898.4 -8218.4 212 y=37.8 sol=garder cle=flc_59
feuillancre_maison_nid 24846.2 -8221.3 140 y=37.8 sol=garder cle=flc_60
feuillancre_maison_nid 24858.7 -8419.5 339 y=37.2 sol=garder cle=flc_61
feuillancre_maison_goutte 24884.7 -8385.0 285 y=37.2 sol=garder cle=flc_62
feuillancre_maison_cosse 24831.7 -8346.1 153 y=37.2 sol=garder cle=flc_63
feuillancre_maison_ruche 24805.8 -8381.9 94 y=37.2 sol=garder cle=flc_64
feuillancre_appentis_cordes 24825.8 -8036.9 12 y=42.5 sol=garder cle=flc_65
feuillancre_maison_champignon 24865.6 -8025.5 306 y=42.5 sol=garder cle=flc_66
feuillancre_maison_nid 24865.5 -7980.0 233 y=42.5 sol=garder cle=flc_67
feuillancre_maison_goutte 24800.3 -7989.8 117 y=42.5 sol=garder cle=flc_68
feuillancre_maison_cordier 24765.9 -7932.0 355 y=38.4 sol=garder cle=flc_69
feuillancre_maison_goutte 24805.3 -7910.9 299 y=38.4 sol=garder cle=flc_70
feuillancre_maison_cordier 24803.0 -7864.5 236 y=38.4 sol=garder cle=flc_71
feuillancre_maison_goutte 24761.9 -7852.0 170 y=38.4 sol=garder cle=flc_72
feuillancre_maison_feuille 24728.0 -7880.7 103 y=38.4 sol=garder cle=flc_73
feuillancre_maison_nid 24697.9 -7831.4 349 y=29.5 sol=garder cle=flc_74
feuillancre_maison_ruche 24735.7 -7811.1 310 y=29.5 sol=garder cle=flc_75
feuillancre_maison_teinturier 24746.9 -7765.2 251 y=29.5 sol=garder cle=flc_76
feuillancre_maison_cordier 24706.0 -7739.4 185 y=29.5 sol=garder cle=flc_77
feuillancre_maison_serre 24714.5 -8467.4 16 y=48.5 sol=garder cle=flc_78
feuillancre_maison_etages 24759.6 -8445.3 302 y=48.5 sol=garder cle=flc_79
feuillancre_maison_serre 24755.7 -8400.9 224 y=48.5 sol=garder cle=flc_80
feuillancre_maison_feuille 24690.0 -8402.0 118 y=48.5 sol=garder cle=flc_81
feuillancre_maison_serre 24767.5 -8592.4 1 y=40.6 sol=garder cle=flc_82
feuillancre_maison_goutte 24805.8 -8581.0 319 y=40.6 sol=garder cle=flc_83
feuillancre_maison_bambou 24827.1 -8546.5 279 y=40.6 sol=garder cle=flc_84
feuillancre_appentis_paniers 24784.9 -8504.8 183 y=40.6 sol=garder cle=flc_85
feuillancre_maison_nid 24742.7 -8521.1 130 y=40.6 sol=garder cle=flc_86
feuillancre_maison_etages 24808.6 -8704.9 11 y=40.7 sol=garder cle=flc_87
feuillancre_maison_serre 24864.0 -8665.8 274 y=40.7 sol=garder cle=flc_88
feuillancre_maison_bambou 24834.1 -8627.2 193 y=40.7 sol=garder cle=flc_89
feuillancre_maison_ruche 24777.8 -8671.6 97 y=40.7 sol=garder cle=flc_90
feuillancre_maison_feuille 24610.4 -8101.2 26 y=45.2 sol=garder cle=flc_91
feuillancre_maison_goutte 24652.8 -8092.3 322 y=45.2 sol=garder cle=flc_92
feuillancre_maison_serre 24650.6 -8024.9 215 y=45.2 sol=garder cle=flc_93
feuillancre_maison_goutte 24607.4 -8019.8 162 y=45.2 sol=garder cle=flc_94
feuillancre_maison_etages 24581.9 -8052.8 92 y=45.2 sol=garder cle=flc_95
feuillancre_maison_goutte 24648.3 -7949.4 313 y=45.8 sol=garder cle=flc_96
feuillancre_appentis 24652.9 -7908.4 253 y=45.8 sol=garder cle=flc_97
feuillancre_maison_feuille 24598.5 -7892.7 139 y=45.8 sol=garder cle=flc_98
feuillancre_maison_etages 24580.5 -7927.0 93 y=45.8 sol=garder cle=flc_99
feuillancre_maison_champignon 24655.5 -7829.9 342 y=40.6 sol=garder cle=flc_100
feuillancre_maison_goutte 24670.6 -7752.4 208 y=40.6 sol=garder cle=flc_101
feuillancre_maison_soie 24627.2 -7754.9 151 y=40.6 sol=garder cle=flc_102
feuillancre_maison_feuille 24598.7 -7789.1 106 y=40.6 sol=garder cle=flc_103
feuillancre_maison_nid 24500.4 -8511.4 322 y=55.6 sol=garder cle=flc_104
feuillancre_maison_feuille 24504.3 -8461.2 237 y=55.6 sol=garder cle=flc_105
feuillancre_maison_nid 24448.2 -8454.0 142 y=55.6 sol=garder cle=flc_106
feuillancre_appentis_cordes 24442.2 -8488.0 79 y=55.6 sol=garder cle=flc_107
feuillancre_maison_nid 24469.2 -8655.3 11 y=48.6 sol=garder cle=flc_108
feuillancre_maison_champignon 24511.2 -8642.5 318 y=48.6 sol=garder cle=flc_109
feuillancre_maison_nid 24519.3 -8587.5 240 y=48.6 sol=garder cle=flc_110
feuillancre_maison_double 24453.8 -8584.5 134 y=48.6 sol=garder cle=flc_111
feuillancre_maison_nid 24506.5 -8778.7 15 y=41.6 sol=garder cle=flc_112
feuillancre_maison_cordier 24556.5 -8764.3 321 y=41.6 sol=garder cle=flc_113
feuillancre_maison_nid 24579.8 -8726.9 274 y=41.6 sol=garder cle=flc_114
feuillancre_maison_feuille 24552.2 -8689.0 206 y=41.6 sol=garder cle=flc_115
feuillancre_maison_teinturier 24487.6 -8712.0 122 y=41.6 sol=garder cle=flc_116
feuillancre_appentis_paniers 24481.0 -8746.2 85 y=41.6 sol=garder cle=flc_117
feuillancre_maison_champignon 24455.2 -8253.6 310 y=51.7 sol=garder cle=flc_118
feuillancre_maison_etages 24465.5 -8213.5 258 y=51.7 sol=garder cle=flc_119
feuillancre_maison_goutte 24432.0 -8184.5 194 y=51.7 sol=garder cle=flc_120
feuillancre_maison_etages 24393.2 -8199.6 127 y=51.7 sol=garder cle=flc_121
feuillancre_maison_cosse 24365.7 -8147.3 7 y=46.3 sol=garder cle=flc_122
feuillancre_maison_double 24416.3 -8117.8 287 y=46.3 sol=garder cle=flc_123
feuillancre_maison_nid 24386.3 -8059.6 195 y=46.3 sol=garder cle=flc_124
feuillancre_maison_double 24327.0 -8087.9 110 y=46.3 sol=garder cle=flc_125
feuillancre_appentis 24317.1 -8019.9 7 y=47.0 sol=garder cle=flc_126
feuillancre_maison_ruche 24352.6 -8013.1 325 y=47.0 sol=garder cle=flc_127
feuillancre_maison_etages 24368.8 -7978.2 271 y=47.0 sol=garder cle=flc_128
feuillancre_maison_soie 24335.7 -7949.1 192 y=47.0 sol=garder cle=flc_129
feuillancre_maison_etages 24297.0 -7960.0 138 y=47.0 sol=garder cle=flc_130
feuillancre_maison_ruche 24280.8 -7993.9 80 y=47.0 sol=garder cle=flc_131
feuillancre_maison_goutte 24347.8 -8571.2 322 y=54.5 sol=garder cle=flc_132
feuillancre_maison_bambou 24368.6 -8530.6 265 y=54.5 sol=garder cle=flc_133
feuillancre_maison_nid 24301.4 -8496.8 152 y=54.5 sol=garder cle=flc_134
feuillancre_maison_soie 24281.4 -8535.7 87 y=54.5 sol=garder cle=flc_135
feuillancre_maison_nid 24321.1 -8700.2 2 y=54.6 sol=garder cle=flc_136
feuillancre_maison_soie 24359.7 -8679.6 300 y=54.6 sol=garder cle=flc_137
feuillancre_maison_bambou 24351.0 -8631.0 214 y=54.6 sol=garder cle=flc_138
feuillancre_maison_nid 24303.3 -8626.8 149 y=54.6 sol=garder cle=flc_139
feuillancre_maison_champignon 24283.8 -8663.9 89 y=54.6 sol=garder cle=flc_140
feuillancre_maison_goutte 24239.2 -8358.0 1 y=58.7 sol=garder cle=flc_141
feuillancre_appentis_cordes 24274.7 -8333.6 286 y=58.7 sol=garder cle=flc_142
feuillancre_maison_goutte 24260.7 -8291.9 217 y=58.7 sol=garder cle=flc_143
feuillancre_maison_ruche 24205.5 -8300.3 128 y=58.7 sol=garder cle=flc_144
feuillancre_appentis_paniers 24174.9 -8253.7 348 y=49.9 sol=garder cle=flc_145
feuillancre_maison_nid 24210.5 -8227.6 302 y=49.9 sol=garder cle=flc_146
feuillancre_maison_goutte 24202.0 -8181.3 216 y=49.9 sol=garder cle=flc_147
feuillancre_maison_bambou 24158.6 -8176.1 163 y=49.9 sol=garder cle=flc_148
feuillancre_maison_goutte 24131.9 -8201.9 119 y=49.9 sol=garder cle=flc_149
feuillancre_maison_goutte 24075.5 -8489.0 7 y=55.3 sol=garder cle=flc_150
feuillancre_maison_champignon 24117.6 -8471.9 305 y=55.3 sol=garder cle=flc_151
feuillancre_maison_goutte 24118.7 -8429.9 235 y=55.3 sol=garder cle=flc_152
feuillancre_maison_ruche 24081.0 -8408.9 182 y=55.3 sol=garder cle=flc_153
feuillancre_maison_ruche 25092.0 -8078.9 292 y=38.0 sol=garder cle=flc_154
feuillancre_maison_feuille 25082.9 -8034.5 223 y=38.0 sol=garder cle=flc_155
feuillancre_maison_soie 25041.6 -8023.1 170 y=38.0 sol=garder cle=flc_156
feuillancre_maison_champignon 24907.2 -8168.7 349 y=45.0 sol=garder cle=flc_157
feuillancre_maison_teinturier 24941.4 -8145.0 297 y=45.0 sol=garder cle=flc_158
feuillancre_maison_nid 24933.7 -8090.7 218 y=45.0 sol=garder cle=flc_159
feuillancre_maison_ruche 24894.7 -8082.8 170 y=45.0 sol=garder cle=flc_160
feuillancre_maison_teinturier 24858.0 -8107.2 117 y=45.0 sol=garder cle=flc_161
feuillancre_appentis 24452.3 -8389.7 30 y=57.0 sol=garder cle=flc_162
feuillancre_maison_feuille 24495.2 -8390.8 323 y=57.0 sol=garder cle=flc_163
feuillancre_maison_champignon 24518.6 -8358.6 281 y=57.0 sol=garder cle=flc_164
feuillancre_maison_cordier 24434.7 -8332.8 127 y=57.0 sol=garder cle=flc_165
feuillancre_maison_double 24360.2 -8445.4 325 y=60.0 sol=garder cle=flc_166
feuillancre_maison_feuille 24361.1 -8368.1 204 y=60.0 sol=garder cle=flc_167
feuillancre_maison_nid 24290.6 -8401.2 106 y=60.0 sol=garder cle=flc_168
feuillancre_maison_cosse 24200.3 -8511.9 4 y=62.0 sol=garder cle=flc_169
feuillancre_maison_cordier 24242.5 -8494.3 317 y=62.0 sol=garder cle=flc_170
feuillancre_maison_ruche 24244.0 -8428.8 218 y=62.0 sol=garder cle=flc_171
feuillancre_maison_cordier 24195.3 -8424.2 157 y=62.0 sol=garder cle=flc_172
feuillancre_appentis_cordes 24173.1 -8475.4 86 y=62.0 sol=garder cle=flc_173
feuillancre_maison_serre 24602.1 -8320.3 47 y=52.0 sol=garder cle=flc_174
feuillancre_maison_soie 24634.0 -8348.4 34 y=52.0 sol=garder cle=flc_175
feuillancre_maison_serre 24675.9 -8366.3 7 y=52.0 sol=garder cle=flc_176
feuillancre_maison_goutte 24726.8 -8353.8 331 y=52.0 sol=garder cle=flc_177
feuillancre_maison_feuille 24757.6 -8335.0 317 y=52.0 sol=garder cle=flc_178
feuillancre_maison_ruche 24811.6 -8244.3 275 y=52.0 sol=garder cle=flc_179
feuillancre_maison_goutte 24809.2 -8204.4 253 y=52.0 sol=garder cle=flc_180
feuillancre_appentis_paniers 24791.0 -8162.5 237 y=52.0 sol=garder cle=flc_181
feuillancre_maison_teinturier 24760.9 -8135.8 210 y=52.0 sol=garder cle=flc_182
feuillancre_maison_soie 24720.3 -8124.2 188 y=52.0 sol=garder cle=flc_183
feuillancre_maison_serre 24622.3 -8134.0 148 y=52.0 sol=garder cle=flc_184
feuillancre_maison_teinturier 24588.1 -8168.4 119 y=52.0 sol=garder cle=flc_185
fleur_mere 24690.0 -8238.0 0 y=12.2 sol=garder cle=flc_186
ecurie_des_racines 24892.0 -7759.5 123 y=13.1 sol=garder cle=flc_187
forge_du_sol 24763.1 -8023.4 112 y=12.6 sol=garder cle=flc_188
feuillancre_maison_racine 24778.0 -8104.6 287 y=12.7 sol=garder cle=flc_189
feuillancre_maison_cosse 24798.6 -8064.6 301 y=12.7 sol=garder cle=flc_190
feuillancre_appentis 24857.2 -7927.8 280 y=13.2 sol=garder cle=flc_191
feuillancre_maison_cordier 24924.1 -7798.5 319 y=12.8 sol=garder cle=flc_192
feuillancre_maison_racine 24950.9 -7766.6 290 y=12.8 sol=garder cle=flc_193
feuillancre_maison_cosse 24973.1 -7732.7 292 y=12.8 sol=garder cle=flc_194
feuillancre_maison_racine 24998.7 -7686.0 292 y=12.9 sol=garder cle=flc_195
feuillancre_maison_cosse 25010.6 -7643.1 293 y=13.0 sol=garder cle=flc_196
feuillancre_maison_bambou 25025.6 -7611.8 306 y=13.6 sol=garder cle=flc_197
feuillancre_appentis_cordes 25057.1 -7585.3 311 y=14.3 sol=garder cle=flc_198
feuillancre_maison_cosse 25088.3 -7556.1 313 y=15.3 sol=garder cle=flc_199
feuillancre_maison_racine 25118.9 -7526.0 326 y=16.0 sol=garder cle=flc_200
feuillancre_maison_bambou 25149.7 -7497.5 309 y=17.6 sol=garder cle=flc_201
feuillancre_maison_cordier 24735.4 -8086.3 132 y=12.8 sol=garder cle=flc_202
feuillancre_maison_teinturier 24925.5 -7718.5 119 y=12.9 sol=garder cle=flc_203
feuillancre_appentis_paniers 24943.6 -7693.4 108 y=12.9 sol=garder cle=flc_204
feuillancre_maison_double 24955.1 -7659.3 96 y=12.8 sol=garder cle=flc_205
feuillancre_maison_racine 24967.8 -7611.3 130 y=13.6 sol=garder cle=flc_206
feuillancre_maison_cosse 25002.0 -7568.0 140 y=14.4 sol=garder cle=flc_207
feuillancre_maison_teinturier 25039.0 -7538.1 135 y=15.2 sol=garder cle=flc_208
feuillancre_maison_bambou 25069.2 -7505.9 131 y=16.1 sol=garder cle=flc_209
feuillancre_maison_cordier 25101.6 -7474.7 148 y=18.1 sol=garder cle=flc_210
feuillancre_appentis 25022.5 -8000.3 318 y=12.3 sol=garder cle=flc_211
feuillancre_maison_nid 25041.2 -7985.0 282 y=12.2 sol=garder cle=flc_212
feuillancre_maison_racine 25035.1 -7951.8 234 y=12.1 sol=garder cle=flc_213
feuillancre_maison_racine 24916.6 -8011.7 143 y=12.4 sol=garder cle=flc_214
feuillancre_appentis_cordes 24898.2 -8033.7 144 y=12.2 sol=garder cle=flc_215
feuillancre_appentis_paniers 24951.2 -8036.1 318 y=12.3 sol=garder cle=flc_216
feuillancre_maison_bambou 24919.5 -8057.3 321 y=12.3 sol=garder cle=flc_217
feuillancre_maison_bambou 24721.1 -7994.5 0 y=12.6 sol=garder cle=flc_218
feuillancre_appentis 24747.2 -7988.5 318 y=12.5 sol=garder cle=flc_219
feuillancre_maison_teinturier 24683.6 -7939.8 114 y=13.6 sol=garder cle=flc_220
feuillancre_maison_nid 24768.9 -7961.6 210 y=12.7 sol=garder cle=flc_221
feuillancre_maison_double 24541.5 -8254.1 0 y=12.9 sol=garder cle=flc_222
feuillancre_appentis_cordes 24571.8 -8199.6 240 y=12.8 sol=garder cle=flc_223
feuillancre_maison_bambou 24525.2 -8180.6 156 y=13.3 sol=garder cle=flc_224
feuillancre_maison_nid 24500.4 -8198.8 114 y=13.4 sol=garder cle=flc_225
feuillancre_appentis_paniers 24510.2 -8223.8 78 y=13.1 sol=garder cle=flc_226
feuillancre_maison_racine 24626.7 -8254.0 5 y=12.5 sol=garder cle=flc_227
feuillancre_maison_bambou 24611.6 -8210.9 198 y=12.7 sol=garder cle=flc_228
feuillancre_appentis 24635.6 -8222.6 198 y=12.4 sol=garder cle=flc_229
feuillancre_appentis_cordes 24846.2 -8313.2 252 y=12.3 sol=garder cle=flc_230
feuillancre_maison_nid 24837.0 -8290.9 216 y=12.3 sol=garder cle=flc_231
feuillancre_appentis_paniers 24787.0 -8305.2 126 y=12.1 sol=garder cle=flc_232
feuillancre_maison_racine 24786.8 -8353.0 42 y=12.1 sol=garder cle=flc_233
feuillancre_maison_double 24785.4 -8249.8 203 y=12.4 sol=garder cle=flc_234
feuillancre_maison_bambou 24743.5 -8279.1 18 y=12.4 sol=garder cle=flc_235
feuillancre_maison_cordier 24636.5 -8029.5 0 y=12.8 sol=garder cle=flc_236
feuillancre_maison_nid 24669.9 -8020.6 312 y=12.5 sol=garder cle=flc_237
feuillancre_maison_bambou 24632.3 -7950.7 174 y=13.4 sol=garder cle=flc_238
feuillancre_maison_nid 24603.1 -7960.4 132 y=13.5 sol=garder cle=flc_239
feuillancre_appentis 24604.7 -7987.2 96 y=13.1 sol=garder cle=flc_240
feuillancre_maison_nid 24600.1 -8017.0 54 y=13.3 sol=garder cle=flc_241
feuillancre_maison_teinturier 24608.5 -8521.9 0 y=12.4 sol=garder cle=flc_242
feuillancre_maison_nid 24641.6 -8459.8 234 y=12.4 sol=garder cle=flc_243
feuillancre_maison_bambou 24612.9 -8442.1 186 y=12.4 sol=garder cle=flc_244
feuillancre_maison_nid 24582.0 -8447.5 144 y=12.3 sol=garder cle=flc_245
feuillancre_appentis_cordes 24578.0 -8474.0 108 y=12.4 sol=garder cle=flc_246
feuillancre_maison_racine 24566.5 -8502.6 66 y=12.4 sol=garder cle=flc_247
feuillancre_maison_double 24643.4 -8882.9 0 y=16.5 sol=garder cle=flc_248
feuillancre_maison_racine 24669.5 -8813.9 222 y=15.0 sol=garder cle=flc_249
feuillancre_maison_bambou 24638.4 -8792.9 180 y=13.6 sol=garder cle=flc_250
feuillancre_maison_nid 24610.5 -8861.9 60 y=14.0 sol=garder cle=flc_251
feuillancre_maison_cosse 24412.9 -8436.0 0 y=13.1 sol=garder cle=flc_252
feuillancre_maison_racine 24450.1 -8425.0 306 y=12.6 sol=garder cle=flc_253
feuillancre_maison_nid 24445.8 -8376.0 240 y=12.8 sol=garder cle=flc_254
feuillancre_maison_racine 24422.4 -8353.0 192 y=13.4 sol=garder cle=flc_255
feuillancre_appentis_paniers 24396.9 -8370.3 150 y=13.3 sol=garder cle=flc_256
feuillancre_maison_nid 24375.4 -8381.3 114 y=13.6 sol=garder cle=flc_257
feuillancre_maison_teinturier 24375.4 -8414.7 66 y=13.1 sol=garder cle=flc_258
feuillancre_maison_cordier 24488.8 -8407.1 357 y=12.6 sol=garder cle=flc_259
feuillancre_maison_racine 24525.1 -8407.8 0 y=12.7 sol=garder cle=flc_260
feuillancre_maison_cosse 24564.7 -8400.2 334 y=12.7 sol=garder cle=flc_261
feuillancre_maison_racine 24590.6 -8353.8 277 y=12.5 sol=garder cle=flc_262
arbre_pilier_a_consoles 24708.3 -8332.2 0 y=52.0 sol=garder cle=flc_c1
arbre_pilier_c_consoles 24769.6 -8291.7 45 y=52.0 sol=garder cle=flc_c2
arbre_pilier_a_consoles 24784.2 -8219.7 90 y=52.0 sol=garder cle=flc_c3
arbre_pilier_c_consoles 24743.7 -8158.4 135 y=52.0 sol=garder cle=flc_c4
arbre_pilier_a_consoles 24671.7 -8143.8 180 y=52.0 sol=garder cle=flc_c5
arbre_pilier_a_consoles 24595.8 -8256.3 270 y=52.0 sol=garder cle=flc_c6
arbre_pilier_c_consoles 24636.3 -8317.6 315 y=52.0 sol=garder cle=flc_c7
arbre_pilier_b_consoles 25046.3 -8066.0 40 y=38.0 sol=garder cle=flc_c8
arbre_pilier_b_consoles 24900.0 -8125.9 80 y=45.0 sol=garder cle=flc_c9
arbre_pilier_b_consoles 24472.7 -8353.4 120 y=57.0 sol=garder cle=flc_c10
arbre_pilier_b_consoles 24336.5 -8408.9 160 y=60.0 sol=garder cle=flc_c11
arbre_pilier_b_consoles 24211.9 -8464.6 200 y=62.0 sol=garder cle=flc_c12
arbre_pilier_a_consoles 25006.7 -8187.7 240 y=33.8 sol=garder cle=flc_c13
arbre_pilier_c_consoles 24957.7 -7970.8 280 y=36.0 sol=garder cle=flc_c14
arbre_pilier_b_consoles 24892.3 -7862.7 320 y=27.0 sol=garder cle=flc_c15
arbre_pilier_a_consoles 24874.2 -8255.3 0 y=37.8 sol=garder cle=flc_c16
arbre_pilier_c_consoles 24846.6 -8382.4 40 y=37.2 sol=garder cle=flc_c17
arbre_pilier_b_consoles 24834.4 -8004.5 80 y=42.5 sol=garder cle=flc_c18
arbre_pilier_a_consoles 24769.7 -7891.7 120 y=38.4 sol=garder cle=flc_c19
arbre_pilier_c_consoles 24698.1 -7785.2 160 y=29.5 sol=garder cle=flc_c20
arbre_pilier_b_consoles 24724.9 -8426.8 200 y=48.5 sol=garder cle=flc_c21
arbre_pilier_a_consoles 24778.7 -8547.5 240 y=40.6 sol=garder cle=flc_c22
arbre_pilier_c_consoles 24820.4 -8666.6 280 y=40.7 sol=garder cle=flc_c23
arbre_pilier_b_consoles 24625.0 -8059.4 320 y=45.2 sol=garder cle=flc_c24
arbre_pilier_a_consoles 24619.6 -7923.8 0 y=45.8 sol=garder cle=flc_c25
arbre_pilier_c_consoles 24646.1 -7790.1 40 y=40.6 sol=garder cle=flc_c26
arbre_pilier_b_consoles 24473.8 -8483.4 80 y=55.6 sol=garder cle=flc_c27
arbre_pilier_a_consoles 24482.2 -8613.2 120 y=48.6 sol=garder cle=flc_c28
arbre_pilier_c_consoles 24527.5 -8733.5 160 y=41.6 sol=garder cle=flc_c29
arbre_pilier_b_consoles 24425.7 -8223.6 200 y=51.7 sol=garder cle=flc_c30
arbre_pilier_a_consoles 24373.1 -8102.4 240 y=46.3 sol=garder cle=flc_c31
arbre_pilier_c_consoles 24325.2 -7985.9 280 y=47.0 sol=garder cle=flc_c32
arbre_pilier_b_consoles 24323.8 -8536.3 320 y=54.5 sol=garder cle=flc_c33
arbre_pilier_a_consoles 24325.4 -8660.7 0 y=54.6 sol=garder cle=flc_c34
arbre_pilier_c_consoles 24238.5 -8320.6 40 y=58.7 sol=garder cle=flc_c35
arbre_pilier_b_consoles 24171.3 -8213.4 80 y=49.9 sol=garder cle=flc_c36
arbre_pilier_a_consoles 24082.9 -8449.2 120 y=55.3 sol=garder cle=flc_c37
]]
local MODULES = [[
feuillancre_passerelle_18 25003.97 34.97 -8087.28 -124.15 -4.54 1.000 0.771
feuillancre_passerelle_18 24985.44 36.68 -8098.08 -115.51 -4.54 1.000 0.603
feuillancre_passerelle_18 24964.85 38.44 -8106.28 -109.06 -4.54 1.000 0.814
feuillancre_passerelle_18 24943.1 40.23 -8112.12 -100.12 -4.53 1.000 0.627
feuillancre_passerelle_18 24857.64 42.43 -8151.02 -124.7 -5.12 1.000 1.005
feuillancre_passerelle_18 24839.27 44.43 -8163.52 -123.17 -5.13 1.000 0.415
feuillancre_passerelle_18 24819.45 46.42 -8173.42 -114.08 -5.13 1.000 1.004
feuillancre_passerelle_18 24804.08 47.93 -8180.19 -110.32 -5.12 1.000 0.075
feuillancre_passerelle_18 24581.6 48.78 -8295.8 -117.9 -2.79 1.000 1.009
feuillancre_passerelle_18 24553.47 50.33 -8310.69 -117.9 -2.79 1.000 1.009
feuillancre_passerelle_18 24525.33 51.89 -8325.59 -117.9 -2.79 1.000 1.009
feuillancre_passerelle_18 24508.18 52.83 -8334.67 -117.9 -2.79 1.000 0.230
feuillancre_passerelle_18 24434.78 53.29 -8372.98 -128.28 -2.24 1.000 0.472
feuillancre_passerelle_18 24418.63 54.03 -8382.48 -115.67 -2.24 1.000 0.732
feuillancre_passerelle_18 24400.57 54.8 -8390.34 -110.55 -2.24 1.000 0.526
feuillancre_passerelle_18 24381.75 55.56 -8395.04 -99.46 -2.24 1.000 0.718
feuillancre_passerelle_18 24299.15 56.23 -8430.12 -129.83 -1.72 1.000 0.496
feuillancre_passerelle_18 24285.07 56.75 -8439.71 -119.78 -1.72 1.000 0.598
feuillancre_passerelle_18 24266.96 57.34 -8447.32 -106.66 -1.72 1.000 0.664
feuillancre_passerelle_18 24251.24 57.83 -8451.11 -98.13 -1.72 1.000 0.374
feuillancre_passerelle_18 25029.11 33.26 -8106.22 -151.53 3.35 0.556 0.814
feuillancre_passerelle_18 25019.96 32.03 -8125.1 -158.4 3.35 0.556 0.526
feuillancre_passerelle_18 25014.91 30.7 -8146.97 -172.11 3.35 0.556 0.913
feuillancre_passerelle_18 25012.87 29.83 -8161.69 -173.99 3.35 0.556 0.042
feuillancre_passerelle_18 25014.1 33.67 -8037.17 -55.36 1.65 0.556 0.725
feuillancre_passerelle_18 24998.32 33.08 -8024.11 -44.07 1.65 0.556 0.587
feuillancre_passerelle_18 24986.54 32.55 -8009.95 -35.39 1.65 0.556 0.592
feuillancre_passerelle_18 24978.9 32.14 -7998.15 -27.9 1.65 0.556 0.313
feuillancre_passerelle_18 24941.58 30.8 -7937.87 -17.97 8.39 0.556 0.545
feuillancre_passerelle_18 24935.34 28.25 -7921.8 -24.79 8.4 0.556 0.571
feuillancre_passerelle_18 24923.23 24.99 -7903.57 -40.11 8.39 0.556 0.848
feuillancre_passerelle_18 24888.25 40.26 -8165.84 -157.07 7.37 0.556 0.387
feuillancre_passerelle_18 24883.36 38.4 -8179.35 -162.58 7.37 0.556 0.544
feuillancre_passerelle_18 24879.45 36.13 -8196.4 -171.75 7.37 0.556 0.587
feuillancre_passerelle_18 24878.21 34.39 -8209.76 177.95 7.36 0.556 0.286
feuillancre_passerelle_18 24868.84 33.7 -8299.91 -179.17 0.52 0.556 0.697
feuillancre_passerelle_18 24867.17 33.52 -8319.36 -169.88 0.52 0.556 0.552
feuillancre_passerelle_18 24860.54 33.32 -8340.47 -157.87 0.52 0.556 0.863
feuillancre_passerelle_18 24871.48 40.74 -8083.47 -35.86 2.24 0.556 0.441
feuillancre_passerelle_18 24863.13 40.14 -8070.69 -30.81 2.24 0.556 0.540
feuillancre_passerelle_18 24854.98 39.44 -8054.9 -24.05 2.24 0.556 0.599
feuillancre_passerelle_18 24848.9 38.79 -8039.35 -17.82 2.23 0.556 0.472
feuillancre_passerelle_18 24819.75 38.05 -7972.2 -18.43 3.78 0.556 0.446
feuillancre_passerelle_18 24813.82 36.98 -7957.09 -23.81 3.78 0.556 0.597
feuillancre_passerelle_18 24804.97 35.74 -7940.64 -32.94 3.78 0.556 0.602
feuillancre_passerelle_18 24796.33 34.77 -7928.63 -41.01 3.77 0.556 0.351
feuillancre_passerelle_18 24740.59 33.14 -7857.16 -44.65 10.83 0.556 0.456
feuillancre_passerelle_18 24730.83 30.29 -7845.98 -37.35 10.83 0.556 0.515
feuillancre_passerelle_18 24722.32 27.18 -7832.18 -25.2 10.81 0.556 0.547
feuillancre_passerelle_18 24707.59 47.61 -8355.91 -176.23 3.98 0.556 0.371
feuillancre_passerelle_18 24708.27 46.58 -8370.62 172.99 3.98 0.556 0.581
feuillancre_passerelle_18 24713.64 45.23 -8389.06 155.22 3.97 0.556 0.662
feuillancre_passerelle_18 24744.54 43.42 -8461.52 145.12 7.5 0.556 0.546
feuillancre_passerelle_18 24752.94 41.39 -8474.39 149.34 7.5 0.556 0.448
feuillancre_passerelle_18 24759.88 39.27 -8488.87 158.76 7.5 0.556 0.592
feuillancre_passerelle_18 24764.39 37.35 -8502.74 168.31 7.49 0.556 0.355
feuillancre_passerelle_18 24790.21 36.61 -8597.49 169.45 -0.12 0.556 0.225
feuillancre_passerelle_18 24793.37 36.63 -8608.77 162.29 -0.12 0.556 0.533
feuillancre_passerelle_18 24801.53 36.67 -8626.88 151.05 -0.12 0.556 0.739
feuillancre_passerelle_18 24807.95 36.7 -8638.32 147.99 -0.12 0.556 0.106
feuillancre_passerelle_18 24646.37 46.78 -8129.51 -36.37 10 0.556 0.475
feuillancre_passerelle_18 24638.56 43.8 -8114.7 -20.14 9.98 0.556 0.624
feuillancre_passerelle_18 24634.92 41.68 -8103.31 -2.73 9.98 0.556 0.164
feuillancre_passerelle_18 24628.06 41.26 -8011.28 8.55 -0.5 0.556 0.411
feuillancre_passerelle_18 24628.8 41.4 -7995.07 -1.16 -0.5 0.556 0.631
feuillancre_passerelle_18 24627.55 41.56 -7976.6 -6.99 -0.5 0.556 0.552
feuillancre_passerelle_18 24624.12 41.72 -7958.88 -14.53 -0.5 0.556 0.604
feuillancre_passerelle_18 24623.5 41.07 -7884 -0.95 3.99 0.556 0.678
feuillancre_passerelle_18 24625.13 39.63 -7863.43 10.64 3.98 0.556 0.647
feuillancre_passerelle_18 24629.5 38.31 -7845.02 16.62 3.98 0.556 0.565
feuillancre_passerelle_18 24634.93 37.15 -7829.36 22.17 3.98 0.556 0.500
feuillancre_passerelle_18 24468.41 52.83 -8401.11 -169 1.22 0.556 0.503
feuillancre_passerelle_18 24466.53 52.47 -8417.84 -177.62 1.22 0.556 0.577
feuillancre_passerelle_18 24468.06 52.05 -8437.79 170.01 1.22 0.556 0.706
feuillancre_passerelle_18 24471.23 51.71 -8453.47 165.26 1.22 0.556 0.320
feuillancre_passerelle_18 24479.9 50.43 -8519.36 165.31 5.41 0.556 0.803
feuillancre_passerelle_18 24484.02 48.28 -8541.53 175.1 5.41 0.556 0.643
feuillancre_passerelle_18 24484.19 46.29 -8562.48 -176.14 5.41 0.556 0.702
feuillancre_passerelle_18 24482.98 44.94 -8576.77 -171.47 5.4 0.556 0.224
feuillancre_passerelle_18 24494.23 43.38 -8660.96 166.76 6.7 0.556 0.683
feuillancre_passerelle_18 24500.25 41.1 -8679.29 155.23 6.69 0.556 0.563
feuillancre_passerelle_18 24509.64 38.85 -8695.96 146.31 6.68 0.556 0.670
feuillancre_passerelle_18 24454.94 52.22 -8314.58 -31.15 3.87 0.556 0.747
feuillancre_passerelle_18 24445.22 50.82 -8296.46 -24.13 3.87 0.556 0.569
feuillancre_passerelle_18 24439.1 49.56 -8278.87 -14.42 3.87 0.556 0.627
feuillancre_passerelle_18 24435.38 48.3 -8260.68 -8.13 3.87 0.556 0.562
feuillancre_passerelle_18 24411.6 46.99 -8179.79 -13.8 5.58 0.556 0.478
feuillancre_passerelle_18 24407.25 45.49 -8165.05 -19.17 5.58 0.556 0.513
feuillancre_passerelle_18 24399.35 43.7 -8148.66 -31.23 5.58 0.556 0.661
feuillancre_passerelle_18 24392.84 42.51 -8138.3 -38.66 5.58 0.556 0.133
feuillancre_passerelle_18 24353.9 42.44 -8065.19 -34.04 -0.68 0.556 0.768
feuillancre_passerelle_18 24343.3 42.7 -8046.61 -24.19 -0.68 0.556 0.599
feuillancre_passerelle_18 24337.36 42.91 -8030.48 -15.52 -0.68 0.556 0.504
feuillancre_passerelle_18 24328.64 55.43 -8450.12 -161.57 4.96 0.556 0.436
feuillancre_passerelle_18 24324.77 54.09 -8465.09 -168.79 4.96 0.556 0.561
feuillancre_passerelle_18 24323.14 52.42 -8484.11 179.22 4.95 0.556 0.668
feuillancre_passerelle_18 24324.09 51.02 -8500.28 171.47 4.95 0.556 0.375
feuillancre_passerelle_18 24327.69 50.51 -8575.72 167.39 -0.09 0.556 0.592
feuillancre_passerelle_18 24330.81 50.54 -8592.86 172.3 -0.09 0.556 0.523
feuillancre_passerelle_18 24330.71 50.57 -8611.43 -173.52 -0.09 0.556 0.671
feuillancre_passerelle_18 24328.69 50.59 -8625.24 -165.96 -0.09 0.556 0.227
feuillancre_passerelle_18 24301.38 55.76 -8382.25 -59.36 1.12 0.556 0.798
feuillancre_passerelle_18 24283.51 55.33 -8370.07 -50.68 1.12 0.556 0.582
feuillancre_passerelle_18 24269.25 54.93 -8355.19 -38.27 1.12 0.556 0.739
feuillancre_passerelle_18 24222.59 53.16 -8287.36 -20.19 7.89 0.556 0.731
feuillancre_passerelle_18 24212.54 50 -8267.04 -33.07 7.89 0.556 0.734
feuillancre_passerelle_18 24201.14 47.24 -8250.78 -38.02 7.9 0.556 0.545
feuillancre_passerelle_18 24195.65 46 -8243.75 -47.12 7.89 0.556 0.043
feuillancre_passerelle_18 24169.69 56.81 -8455.83 -69.47 6.37 0.556 0.699
feuillancre_passerelle_18 24150.49 54.57 -8450.52 -81.19 6.38 0.556 0.585
feuillancre_passerelle_18 24131.54 52.44 -8449.65 -93.59 6.37 0.556 0.640
feuillancre_passerelle_6 24850.78 24.92 -7879.03 -126.69 -11.72 1.000 0.577
feuillancre_passerelle_6 24838.98 27.82 -7886.36 -115.31 -11.73 1.000 0.338
feuillancre_passerelle_6 24829.75 29.84 -7889.26 -101.19 -11.73 1.000 0.309
feuillancre_passerelle_6 24819.23 32.04 -7889.8 -88.33 -11.73 1.000 0.393
feuillancre_passerelle_6 24810.42 33.88 -7888.99 -79.7 -11.7 1.000 0.199
feuillancre_passerelle_6 24677.88 27.61 -7832.99 -168.13 -9.84 1.000 0.763
feuillancre_passerelle_6 24669.2 32.14 -7857.44 -154.76 -9.84 1.000 0.919
feuillancre_passerelle_6 24656.2 36.45 -7878.42 -140.28 -9.84 1.000 0.684
feuillancre_passerelle_6 24641.93 40.07 -7893.62 -133.67 -9.83 1.000 0.666
feuillancre_passerelle_6 24614.43 36.87 -7829.54 -143.81 -0.95 1.000 1.009
feuillancre_passerelle_6 24595.61 37.4 -7855.27 -143.81 -0.95 1.000 1.009
feuillancre_passerelle_6 24576.77 37.93 -7880.98 -143.72 -0.95 1.000 1.009
feuillancre_passerelle_6 24557.31 38.46 -7906.16 -140.91 -0.95 1.000 1.006
feuillancre_passerelle_6 24537.26 38.99 -7930.83 -140.91 -0.95 1.000 1.006
feuillancre_passerelle_6 24519.56 39.45 -7952.27 -139.84 -0.95 1.000 0.757
feuillancre_passerelle_6 24500.99 39.91 -7972.89 -136.64 -0.95 1.000 1.003
feuillancre_passerelle_6 24479.23 40.44 -7995.93 -136.64 -0.95 1.000 1.003
feuillancre_passerelle_6 24456.99 40.96 -8018.51 -134.24 -0.95 1.000 1.004
feuillancre_passerelle_6 24434.18 41.49 -8040.56 -133.8 -0.95 1.000 1.004
feuillancre_passerelle_6 24411.28 42.02 -8062.52 -133.8 -0.95 1.000 1.004
feuillancre_passerelle_6 24399.47 42.29 -8073.84 -133.8 -0.95 1.000 0.043
feuillancre_passerelle_6 24330.95 42.67 -8129.95 -129.29 -1.33 1.000 1.010
feuillancre_passerelle_6 24310 43.3 -8146.83 -128.24 -1.33 1.000 0.696
feuillancre_passerelle_6 24288 43.92 -8161.81 -121.5 -1.33 1.000 0.995
feuillancre_passerelle_6 24260.33 44.64 -8176.45 -114.29 -1.33 1.000 0.990
feuillancre_passerelle_6 24238.75 45.19 -8185.73 -111.3 -1.33 1.000 0.504
feuillancre_passerelle_6 24220.66 45.64 -8192.25 -108.82 -1.33 1.000 0.724
feuillancre_passerelle_6 24834.53 33.7 -8427.93 -171.8 -1.88 1.000 0.964
feuillancre_passerelle_6 24827.7 34.66 -8456.42 -160.95 -1.87 1.000 0.901
feuillancre_passerelle_6 24816.4 35.59 -8482.27 -151.89 -1.88 1.000 0.894
feuillancre_passerelle_6 24804.73 36.33 -8501.45 -143.43 -1.87 1.000 0.539
feuillancre_passerelle_6 24730.27 37.14 -8561.05 -109.65 -1.93 1.000 1.004
feuillancre_passerelle_6 24700.41 38.21 -8571.71 -109.65 -1.93 1.000 1.004
feuillancre_passerelle_6 24676.41 39.06 -8579.69 -106.32 -1.93 1.000 0.603
feuillancre_passerelle_6 24651.92 39.92 -8586.42 -104.8 -1.93 1.000 1.010
feuillancre_passerelle_6 24629.23 40.71 -8592.16 -102.96 -1.93 1.000 0.479
feuillancre_passerelle_6 24606.24 41.49 -8596.4 -99.29 -1.93 1.000 1.008
feuillancre_passerelle_6 24578.24 42.45 -8600.77 -98.33 -1.93 1.000 0.789
feuillancre_passerelle_6 24550.2 43.4 -8604.01 -95.27 -1.93 1.000 1.002
feuillancre_passerelle_6 24524.59 44.27 -8606.38 -95.27 -1.93 1.000 0.631
feuillancre_passerelle_6 24442.63 45.3 -8630.49 -124.04 -3.41 1.000 0.739
feuillancre_passerelle_6 24420.91 46.79 -8642.62 -115.09 -3.41 1.000 0.848
feuillancre_passerelle_6 24394.81 48.43 -8650.66 -99.88 -3.41 1.000 0.902
feuillancre_passerelle_6 24369.62 49.94 -8653.36 -91.55 -3.41 1.000 0.714
feuillancre_passerelle_6 24975.46 30.41 -8210.28 -134.21 -2.71 1.000 0.816
feuillancre_passerelle_6 24958.58 31.45 -8224.33 -123.75 -2.71 1.000 0.589
feuillancre_passerelle_6 24936.89 32.59 -8234.4 -109.63 -2.71 1.000 0.943
feuillancre_passerelle_6 24917.56 33.55 -8240.28 -99.78 -2.7 1.000 0.350
feuillancre_passerelle_6 24157.48 46.37 -8262.12 -168.49 -1.72 1.000 0.997
feuillancre_passerelle_6 24152.43 47.1 -8285.72 -166.91 -1.72 1.000 0.537
feuillancre_passerelle_6 24145.9 47.83 -8309.18 -163.18 -1.72 1.000 1.011
feuillancre_passerelle_6 24138.82 48.53 -8331.49 -160.76 -1.72 1.000 0.477
feuillancre_passerelle_6 24130.46 49.22 -8353.11 -157.96 -1.72 1.000 0.998
feuillancre_passerelle_6 24122.26 49.86 -8372.64 -155.15 -1.72 1.000 0.351
feuillancre_passerelle_6 24112.09 50.5 -8391.33 -150.26 -1.72 1.000 1.005
feuillancre_passerelle_6 24101.51 51.14 -8409.86 -150.26 -1.72 1.000 0.354
]]
-- Les ouvrages dépassent la taille d'un script de Studio : ils sont dans les modules voisins.
local OUVRAGES = { "ouvrages_1", "ouvrages_2", "ouvrages_3" }
local REPERES = [[
coffre 24808 53 -8291 58.5
marche 24796 53 -8304 -141.28
passeur 24907 12.49 -7791 -153.88
poste 25073 38 -8088 -10.39
Encrière_Ombeline 24495 57 -8309 0
aubergiste 24589 52 -8220 0
marchande_dencres 24783 52 -8280 0
guérisseuse 24652 45.2 -8059 0
guetteur 25064 38 -8090 0
palefrenier 24914 12.7 -7774 0
forgeron_du_sol 24785 12.65 -8032 0
recit_c7_02 24494 57 -8311 0
]]
-- Emprises (x0 z0 x1 z1) où un arbre posé à la main gênerait.
local EMPRISES = [[
24535 -8389 24845 -8102
25006 -8133 25113 -8000
24831 -8190 24968 -8062
24407 -8419 24540 -8304
24267 -8476 24393 -8340
24157 -8534 24271 -8399
24957 -8246 25066 -8132
24901 -8008 25025 -7917
24828 -7928 24962 -7796
24814 -8319 24938 -8190
24784 -8445 24905 -8320
24774 -8054 24887 -7959
24704 -7953 24830 -7832
24657 -7853 24773 -7719
24664 -8492 24785 -8373
24715 -8614 24850 -8484
24756 -8727 24886 -8604
24561 -8127 24699 -7998
24559 -7977 24676 -7865
24574 -7851 24691 -7729
24425 -8533 24532 -8433
24422 -8677 24541 -8553
24460 -8800 24601 -8662
24368 -8275 24488 -8163
24300 -8170 24442 -8036
24260 -8036 24389 -7926
24260 -8592 24390 -8475
24262 -8722 24386 -8605
24184 -8378 24296 -8272
24112 -8274 24237 -8152
24014 -8509 24139 -8387
24636.72 -8400.46 24775.61 -8263.53
24680.34 -8381.25 24862.76 -8198.83
24715.94 -8287.01 24852.87 -8148.12
24654.15 -8251.56 24836.57 -8069.14
24604.39 -8212.47 24743.28 -8075.54
24527.13 -8327.88 24664.06 -8188.99
24543.43 -8406.86 24725.85 -8224.44
24948.94 -8162.75 25146.45 -7965.8
24821.49 -8208.03 24982.87 -8042.92
24379.35 -8450.61 24569.93 -8258.35
24246.62 -8500.27 24427.97 -8321.67
24120.5 -8556 24301.85 -8377.4
24914.67 -8282.92 25100.51 -8096.38
24880.97 -8046.41 25029.48 -7893.89
24792.09 -7959.5 24989.6 -7762.55
24802.62 -8323.56 24941.51 -8186.63
24757.37 -8471.3 24939.43 -8289.86
24755.89 -8086.63 24917.27 -7921.52
24678.03 -7983.23 24863.86 -7796.68
24615.09 -7869.88 24782.46 -7705.46
24633.5 -8518.2 24814.85 -8339.6
24686.67 -8642.72 24872.51 -8456.18
24743.67 -8742.21 24892.18 -8589.69
24524.79 -8156.2 24722.3 -7959.25
24548.02 -7992.06 24686.91 -7855.13
24556.87 -7879 24738.93 -7697.56
24395.29 -8565.53 24556.67 -8400.42
24390.53 -8704.73 24576.36 -8518.18
24444.49 -8818.18 24611.86 -8653.76
24334.3 -8315 24515.65 -8136.4
24281.07 -8197.62 24466.91 -8011.08
24248.47 -8061.51 24396.98 -7908.99
24223.59 -8633.1 24421.1 -8436.15
24253.82 -8728.96 24392.71 -8592.03
24149.27 -8409.5 24331.33 -8228.06
24092.79 -8295.53 24254.17 -8130.42
23991.23 -8540.73 24177.06 -8354.18
24668.22 -8259.67 24711.86 -8216.06
24856.38 -7797.96 24926.68 -7720.81
24736.06 -8051.94 24788.99 -7994.39
24757.63 -8125.84 24799.46 -8083.73
24776.6 -8087.48 24820.72 -8041.79
24845.41 -7940.66 24868.78 -7914.97
24901.26 -7820.44 24946.6 -7776.21
24930.04 -7788.34 24972.83 -7745.29
24952.34 -7754.81 24993.99 -7710.64
24977.54 -7708.04 25020.92 -7664.43
24989.68 -7665.32 25031.65 -7620.93
25004.96 -7633.62 25047.09 -7590.6
25042.81 -7599.59 25071.26 -7570.85
25065.37 -7579.24 25111.33 -7533.05
25096.18 -7549.45 25142.23 -7503.52
25128.85 -7519.4 25171.38 -7476.27
24713.39 -8109.07 24757.79 -8063.83
24903.88 -7740.96 24947.22 -7696.1
24931.07 -7706.99 24956.3 -7679.94
24938.3 -7685.32 24972.22 -7634.07
24944.09 -7634.22 24990.65 -7587.61
24978.84 -7590.78 25025.07 -7545.11
25016.23 -7560.96 25061.86 -7515.33
25047.43 -7527.12 25090.17 -7483.98
25078.91 -7495.94 25124.57 -7453.85
25008.06 -8014.49 25036.76 -7986
25022.74 -8003.67 25059.76 -7966.45
25012.48 -7974.62 25058.67 -7928.34
24893.08 -8034.38 24939.46 -7988.08
24883.9 -8047.82 24912.59 -8019.77
24936.82 -8050.23 24965.5 -8021.77
24898.27 -8078.98 24941.4 -8036.45
24704 -8010.12 24738.2 -7979.94
24732.76 -8002.69 24761.46 -7974.2
24662.65 -7961.82 24704.66 -7917.83
24748.03 -7982.47 24789.91 -7940.67
24517.36 -8268.68 24566.39 -8239.12
24558.03 -8213.84 24585.38 -8185.43
24504.19 -8199.89 24545.78 -8160.34
24480.07 -8219.09 24520.65 -8178.38
24498.38 -8236.84 24522.24 -8210.79
24607.93 -8273.08 24645.33 -8236.07
24591.62 -8229.25 24631.91 -8191.54
24622.06 -8235.32 24649.14 -8210.09
24833.48 -8326.77 24858.72 -8299.65
24815.73 -8312.19 24858.41 -8269.57
24773.06 -8319.61 24801.06 -8290.97
24763.05 -8376.75 24809.75 -8330.08
24757.57 -8272.09 24812.38 -8227.59
24723.19 -8298.46 24763.48 -8260.75
24616.94 -8043.2 24656.04 -8015.32
24648.39 -8042.21 24691.44 -7999.14
24613.96 -7966.67 24650.53 -7933.68
24581.56 -7981.86 24624.61 -7938.79
24593.65 -7999.61 24615.95 -7974.75
24578.71 -8038.34 24621.33 -7995.66
24590.52 -8537.88 24626.48 -8505.8
24620.37 -8481.14 24662.99 -8438.46
24594.67 -8458.07 24631.24 -8425.08
24560.66 -8468.73 24603.34 -8426.11
24565.47 -8487.61 24590.71 -8460.49
24544 -8524.88 24587.93 -8480.75
24619.26 -8897.48 24668.29 -8867.92
24646.55 -8836.82 24693.25 -8790.15
24621.3 -8807.46 24655.5 -8777.28
24589.53 -8882.84 24631.32 -8840.95
24394.58 -8452.1 24431.22 -8420.04
24427.46 -8448.5 24473.65 -8402.21
24424.98 -8396.95 24466.77 -8355.06
24402.38 -8372.44 24442.7 -8332.44
24382.74 -8384.06 24411.1 -8356.75
24355.07 -8401.59 24395.65 -8360.88
24354.45 -8436.67 24396.46 -8392.68
24468.67 -8421.65 24508.87 -8392.07
24507.57 -8425.67 24542.59 -8391.08
24542.25 -8421.69 24587.22 -8378.83
24572.21 -8373.03 24610.13 -8334.75
]]

local STYLES = {
	Lame = { { 146, 108, 70 }, Enum.Material.WoodPlanks },
	Rampe = { { 120, 88, 58 }, Enum.Material.WoodPlanks },
	Marche = { { 120, 88, 58 }, Enum.Material.WoodPlanks },
	Tronc = { { 106, 78, 52 }, Enum.Material.Wood },
	Pieu = { { 86, 64, 44 }, Enum.Material.Wood },
	Socle = { { 128, 138, 112 }, Enum.Material.Cobblestone },
	Garde = { { 112, 82, 54 }, Enum.Material.Wood },
	Main = { { 134, 100, 62 }, Enum.Material.Wood },
	Potelet = { { 100, 72, 48 }, Enum.Material.Wood },
	Lampe = { { 255, 182, 70 }, Enum.Material.Neon },
	Margelle = { { 128, 138, 112 }, Enum.Material.Cobblestone },
	Eau = { { 70, 150, 170 }, Enum.Material.Glass },
	Sentier = { { 118, 92, 62 }, Enum.Material.Ground },
}

local function piece(parent, nom, taille, cadre, couleur, matiere)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame = nom, true, taille, cadre
	p.Color, p.Material = couleur, matiere
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function cadreDe(x, y, z, lacet, pente)
	return CFrame.new(x, y, z)
		* CFrame.Angles(0, math.rad(lacet), 0)
		* CFrame.Angles(math.rad(pente), 0, 0)
end

local function degager()
	local monde = Workspace:FindFirstChild("World")
	local bois = monde and monde:FindFirstChild("Vegetation")
	if not bois then
		return 0
	end
	local rects = lignes(EMPRISES)
	local cote = enfant(ServerStorage, "flc_ArbresDeplaces")
	local n = 0
	for _, m in bois:GetDescendants() do
		if m:IsA("Model") and m.Parent then
			local p = m:GetPivot().Position
			for _, r in rects do
				if
					p.X >= tonumber(r[1])
					and p.Z >= tonumber(r[2])
					and p.X <= tonumber(r[3])
					and p.Z <= tonumber(r[4])
				then
					local origine = Instance.new("ObjectValue")
					origine.Name, origine.Value, origine.Parent = "flc_origine", m.Parent, m
					m.Parent = cote
					n += 1
					break
				end
			end
		end
	end
	return n
end

function M.retirer()
	local carte = Workspace:FindFirstChild("Carte")
	local ville = carte and carte:FindFirstChild(NOM)
	if ville and ville:GetAttribute("flc") then
		ville:Destroy()
	end
	local cote = ServerStorage:FindFirstChild("flc_ArbresDeplaces")
	local n = 0
	if cote then
		for _, m in cote:GetChildren() do
			local origine = m:FindFirstChild("flc_origine")
			if origine and origine.Value then
				m.Parent = origine.Value
				origine:Destroy()
				n += 1
			end
		end
	end
	return `ville retirée, {n} arbres remis`
end

-- Étire une passerelle le long de son axe (kz) et en largeur (kx) : chaque pièce garde sa place relative.
local function etirer(m, kx, kz)
	local pivot = m:GetPivot()
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(q.CFrame)
			local taille = {}
			for i, axe in { rel.XVector, rel.YVector, rel.ZVector } do
				local t = ({ q.Size.X, q.Size.Y, q.Size.Z })[i]
				taille[i] = t * (math.abs(axe.X) * kx + math.abs(axe.Y) + math.abs(axe.Z) * kz)
			end
			local p = rel.Position
			q.Size = Vector3.new(taille[1], taille[2], taille[3])
			q.CFrame = pivot * (CFrame.new(p.X * kx, p.Y, p.Z * kz) * rel.Rotation)
		end
	end
end

function M.poser(reglages)
	reglages = reglages or {}
	local debut, fin = reglages.debut or 1, os.clock() + (reglages.secondes or 100)
	local bib = ServerStorage[BIB]
	local carte = enfant(Workspace, "Carte")
	local vieux = carte:FindFirstChild(NOM)
	if vieux and debut == 1 then
		if vieux:GetAttribute("flc") then
			vieux:Destroy()
		else -- pas posé par ce script : rangé, jamais détruit
			vieux.Parent = enfant(ServerStorage, "Anciens_batiments")
		end
	end
	local ville = enfant(carte, NOM)
	ville:SetAttribute("flc", true)
	local poses = string.split(string.gsub(POSES, "\n$", ""), "\n")
	local poseur = require(ServerStorage._Outils_carte.Poseur:Clone())
	local i = debut
	while i <= #poses do
		local bout = {}
		for k = i, math.min(i + 7, #poses) do
			table.insert(bout, poses[k])
		end
		poseur({ dossier = NOM, bib = BIB, poses = table.concat(bout, "\n") })
		i += #bout
		if os.clock() > fin and i <= #poses then
			return `à suivre : debut = {i} ({i - 1} poses sur {#poses})`
		end
	end

	-- Passerelles (modèles étirés), puis planchers, rampes, garde-corps, lampes, sentiers.
	for _, nom in { "Passerelles", "Ouvrages", "Reperes" } do
		if ville:FindFirstChild(nom) then
			ville[nom]:Destroy()
		end
	end
	local passerelles, ouvrages = enfant(ville, "Passerelles"), enfant(ville, "Ouvrages")
	for _, v in lignes(MODULES) do
		local n = {}
		for k = 2, 8 do
			n[k] = tonumber(v[k])
		end
		local m = bib[v[1]]:Clone()
		for _, nom in { "Points", "Portes" } do
			if m:FindFirstChild(nom) then
				m[nom]:Destroy()
			end
		end
		m.WorldPivot = CFrame.identity
		etirer(m, n[7], n[8])
		m:PivotTo(cadreDe(n[2], n[3], n[4], n[5], n[6]))
		m.Parent = passerelles
	end
	local pieces = {}
	for _, nom in OUVRAGES do
		for _, v in lignes(require(script.Parent[nom])) do
			table.insert(pieces, v)
		end
	end
	for k, v in pieces do
		local s, n = STYLES[v[1]], {}
		for j = 2, 9 do
			n[j] = tonumber(v[j])
		end
		local p = piece(
			ouvrages,
			v[1],
			Vector3.new(n[5], n[6], n[7]),
			cadreDe(n[2], n[3], n[4], n[8], n[9]),
			Color3.fromRGB(s[1][1], s[1][2], s[1][3]),
			s[2]
		)
		if v[1] == "Garde" then -- le mur arrête, la lisse et les potelets se voient
			p.Transparency, p.CastShadow = 1, false
		elseif v[1] == "Tronc" then
			p.Shape, p.CanCollide = Enum.PartType.Cylinder, false
			p.Size = Vector3.new(n[7], n[6], n[5])
			p.CFrame *= CFrame.Angles(0, math.rad(90), 0)
		elseif v[1] == "Sentier" or v[1] == "Main" or v[1] == "Eau" then
			p.CanCollide, p.CastShadow = false, false
		elseif v[1] == "Lampe" then
			p.CanCollide, p.CastShadow = false, false
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = p.Color, 22, 1, p
		end
		if k % 400 == 0 then
			task.wait()
		end
	end
	local reperes = enfant(ville, "Reperes")
	for _, v in lignes(REPERES) do
		local p = piece(
			reperes,
			v[1],
			Vector3.one,
			cadreDe(tonumber(v[2]), tonumber(v[3]), tonumber(v[4]), tonumber(v[5]), 0),
			Color3.new(1, 1, 0),
			Enum.Material.SmoothPlastic
		)
		p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
	end
	return `fini : {#poses} poses ; {degager()} arbres posés à la main mis de côté`
end

return M
