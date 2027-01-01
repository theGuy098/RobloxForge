-- Écrit par tools/carte/selvent_ville.py : ne pas retoucher à la main. La forme du terrain ne change jamais
-- (sol=garder) ; seules les rues changent de matière, et VIDER les remet comme avant.
-- En Edit, après la Fabrique (bib = "ModelesSelvent"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : mettre VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Selvent n'est effacé.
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
	local ville = carte and carte:FindFirstChild("Selvent")
	if ville then
		depeindre(ville)
		ville:Destroy()
	end
	return "Selvent retirée"
end

local POSES = [[
mat_des_rubans -15016.0 11802.0 0 y=28.37 sol=garder cle=lot_1
yourte_du_serment -14980.0 11923.0 188 y=27.35 sol=garder cle=lot_2
forge_de_la_khane -14629.6 11477.2 227 y=78.15 sol=garder cle=lot_3
auberge_des_essieux -15103.8 11703.8 135 y=26.58 sol=garder cle=lot_4
marche_sous_la_voile -14878.7 11837.0 323 y=34.93 sol=garder cle=lot_5
haras_bairek -15276.2 11990.5 129 y=25.61 sol=garder cle=lot_6
yourte_blanche -14870.8 11941.7 122 y=30.30 sol=garder cle=lot_7
tour_de_guet_pliante -15013.1 11327.0 158 y=47.95 sol=garder cle=lot_8
puits_a_sec -15215.4 11770.6 97 y=24.52 sol=garder cle=lot_9
tente_des_contes -15130.5 11918.1 141 y=23.58 sol=garder cle=lot_10
chariot_cousu -15319.3 11569.1 247 y=26.62 sol=garder cle=lot_11
selvent_yourte_chef -15269.4 11671.3 68 y=24.98 sol=garder cle=lot_12
selvent_yourte_aieule -15218.5 11729.8 180 y=25.00 sol=garder cle=lot_13
selvent_yourte_guerrier -15258.2 11711.9 113 y=24.75 sol=garder cle=lot_14
selvent_yourte_famille -15230.6 11655.9 21 y=25.02 sol=garder cle=lot_15
selvent_yourte_chef -14920.3 11558.1 343 y=46.47 sol=garder cle=lot_16
selvent_tente_noire -14976.7 11597.1 74 y=38.90 sol=garder cle=lot_17
selvent_tente_perches -14898.4 11592.6 307 y=44.80 sol=garder cle=lot_18
selvent_yourte_chef -14699.2 11713.8 300 y=55.40 sol=garder cle=lot_19
selvent_yourte_auvent -14727.9 11782.2 197 y=48.38 sol=garder cle=lot_20
selvent_sellier -14765.2 11704.1 19 y=50.40 sol=garder cle=lot_21
selvent_yourte_chef -14826.7 12100.4 212 y=30.52 sol=garder cle=lot_22
selvent_feutrier -14870.1 12091.2 157 y=29.25 sol=garder cle=lot_23
selvent_chariot_yourte -14822.7 12025.5 316 y=30.35 sol=garder cle=lot_24
selvent_yourte_chef -15095.8 12160.9 167 y=28.10 sol=garder cle=lot_25
selvent_tente_perches -15057.4 12139.1 217 y=27.52 sol=garder cle=lot_26
selvent_yourte_famille -15125.9 12130.8 130 y=27.10 sol=garder cle=lot_27
selvent_sechoir_viande -15119.9 12090.5 59 y=25.68 sol=garder cle=lot_28
selvent_yourte_chef -15271.6 11751.1 284 y=24.80 sol=garder cle=lot_29
selvent_tente_longue -15306.7 11794.6 201 y=24.80 sol=garder cle=lot_30
selvent_chariot_maison -15340.2 11721.4 26 y=24.48 sol=garder cle=lot_31
selvent_yourte_chef -15302.4 11396.6 36 y=29.35 sol=garder cle=lot_32
selvent_tente_noire -15308.2 11464.0 124 y=28.73 sol=garder cle=lot_33
selvent_yourte_auvent -15255.6 11393.9 350 y=29.91 sol=garder cle=lot_34
yourte_nomade_b -15227.1 11425.9 288 y=30.30 sol=garder cle=lot_35
selvent_yourte_chef -14939.8 11389.5 339 y=54.15 sol=garder cle=lot_36
selvent_yourte_double -15001.6 11420.7 59 y=47.00 sol=garder cle=lot_37
selvent_yourte_famille -14913.4 11421.9 304 y=53.70 sol=garder cle=lot_38
selvent_yourte_chef -14584.2 11584.1 310 y=74.32 sol=garder cle=lot_39
selvent_yourte_aieule -14595.1 11648.7 225 y=67.70 sol=garder cle=lot_40
selvent_tente_noire -14658.4 11592.8 49 y=67.28 sol=garder cle=lot_41
selvent_yourte_chef -14484.8 11836.0 270 y=59.63 sol=garder cle=lot_42
tente_toile_b -14512.6 11867.0 214 y=54.41 sol=garder cle=lot_43
selvent_tente_perches -14552.2 11873.8 156 y=52.00 sol=garder cle=lot_44
selvent_tente_longue -14537.5 11795.6 5 y=60.63 sol=garder cle=lot_45
selvent_yourte_chef -14563.8 12089.5 234 y=38.73 sol=garder cle=lot_46
selvent_yourte_famille -14603.8 12103.0 189 y=37.31 sol=garder cle=lot_47
selvent_tente_perches -14640.7 12084.7 131 y=36.55 sol=garder cle=lot_48
selvent_yourte_famille -14588.2 12015.9 338 y=40.30 sol=garder cle=lot_49
selvent_yourte_chef -14752.2 12257.2 208 y=32.85 sol=garder cle=lot_50
selvent_yourte_guerrier -14796.0 12252.3 153 y=31.98 sol=garder cle=lot_51
selvent_sechoir_viande -14820.2 12215.7 109 y=31.58 sol=garder cle=lot_52
selvent_yourte_guerrier -14742.6 12179.7 318 y=32.52 sol=garder cle=lot_53
selvent_yourte_chef -14994.2 12326.5 183 y=31.30 sol=garder cle=lot_54
yourte_nomade_b -14960.8 12305.5 224 y=31.33 sol=garder cle=lot_55
selvent_yourte_auvent -15033.7 12302.6 139 y=29.75 sol=garder cle=lot_56
selvent_yourte_chef -15244.4 12267.1 154 y=28.15 sol=garder cle=lot_57
selvent_chariot_maison -15197.3 12248.7 214 y=27.93 sol=garder cle=lot_58
selvent_yourte_aieule -15263.0 12231.5 109 y=28.45 sol=garder cle=lot_59
selvent_tente_perches -15253.1 12190.6 47 y=27.44 sol=garder cle=lot_60
selvent_enclos_clan -15079.9 11946.8 162 y=24.51 sol=garder cle=lot_61
selvent_chariot_yourte -15165.3 11889.7 142 y=23.36 sol=garder cle=lot_62
selvent_yourte_aieule -15192.3 11847.1 132 y=23.25 sol=garder cle=lot_63
selvent_chariot_maison -15209.9 11806.2 120 y=23.98 sol=garder cle=lot_64
selvent_chariot_maison -15194.6 11656.5 61 y=25.23 sol=garder cle=lot_65
selvent_yourte_famille -15141.3 11597.9 14 y=28.55 sol=garder cle=lot_66
selvent_enclos_clan -15087.4 11582.5 2 y=30.68 sol=garder cle=lot_67
selvent_enclos_clan -14889.1 11629.6 352 y=44.82 sol=garder cle=lot_68
selvent_chariot_maison -14805.9 11674.2 323 y=48.62 sol=garder cle=lot_69
selvent_feutrier -14729.8 11822.2 272 y=45.02 sol=garder cle=lot_70
selvent_chariot_yourte -14730.0 11873.1 260 y=41.24 sol=garder cle=lot_71
selvent_yourte_guerrier -14745.0 11919.9 255 y=37.57 sol=garder cle=lot_72
selvent_yourte_famille -14764.0 11962.1 248 y=35.10 sol=garder cle=lot_73
selvent_chariot_maison -14898.5 12070.8 216 y=28.37 sol=garder cle=lot_74
selvent_yourte_auvent -14935.7 12092.2 185 y=28.27 sol=garder cle=lot_75
selvent_tente_noire -14981.0 12104.4 198 y=28.00 sol=garder cle=lot_76
selvent_chariot_yourte -15036.1 12108.4 176 y=26.98 sol=garder cle=lot_77
selvent_chariot_maison -15144.4 12075.0 164 y=25.30 sol=garder cle=lot_78
selvent_yourte_aieule -15178.6 12062.5 147 y=24.90 sol=garder cle=lot_79
selvent_sellier -15214.3 12039.2 152 y=24.80 sol=garder cle=lot_80
selvent_yourte_auvent -15310.1 11941.8 124 y=25.70 sol=garder cle=lot_81
selvent_yourte_famille -15328.6 11903.9 118 y=25.70 sol=garder cle=lot_82
selvent_sechoir_viande -15343.3 11873.4 107 y=26.37 sol=garder cle=lot_83
yourte_nomade_b -15367.1 11835.3 123 y=27.80 sol=garder cle=lot_84
selvent_chariot_yourte -15383.9 11794.1 112 y=27.55 sol=garder cle=lot_85
selvent_yourte_famille -15393.8 11746.1 113 y=26.58 sol=garder cle=lot_86
selvent_yourte_aieule -15394.5 11710.3 105 y=26.18 sol=garder cle=lot_87
selvent_enclos_clan -15404.6 11664.9 98 y=26.62 sol=garder cle=lot_88
selvent_feutrier -15389.2 11609.5 83 y=26.50 sol=garder cle=lot_89
selvent_chariot_yourte -15374.5 11568.1 59 y=26.80 sol=garder cle=lot_90
selvent_chariot_maison -15347.4 11523.9 51 y=27.27 sol=garder cle=lot_91
selvent_tente_noire -15192.9 11415.7 7 y=31.68 sol=garder cle=lot_92
selvent_yourte_auvent -15137.2 11402.8 355 y=35.84 sol=garder cle=lot_93
selvent_yourte_famille -15087.8 11408.5 347 y=38.38 sol=garder cle=lot_94
selvent_yourte_aieule -14926.8 11462.0 334 y=49.56 sol=garder cle=lot_95
selvent_enclos_clan -14885.2 11471.6 329 y=55.15 sol=garder cle=lot_96
selvent_yourte_guerrier -14846.6 11489.3 338 y=56.52 sol=garder cle=lot_97
selvent_yourte_famille -14807.6 11504.8 346 y=59.25 sol=garder cle=lot_98
yourte_nomade_b -14779.7 11524.4 338 y=60.40 sol=garder cle=lot_99
selvent_chariot_maison -14688.7 11578.8 321 y=64.60 sol=garder cle=lot_100
selvent_yourte_auvent -14584.2 11680.7 285 y=66.91 sol=garder cle=lot_101
selvent_yourte_famille -14563.7 11720.7 303 y=64.22 sol=garder cle=lot_102
selvent_chariot_maison -14561.2 11767.4 285 y=60.45 sol=garder cle=lot_103
selvent_yourte_guerrier -14549.9 11901.8 244 y=49.63 sol=garder cle=lot_104
selvent_yourte_aieule -14560.5 11937.8 260 y=46.15 sol=garder cle=lot_105
selvent_chariot_maison -14573.0 11976.0 253 y=43.80 sol=garder cle=lot_106
selvent_feutrier -14659.0 12110.1 231 y=35.60 sol=garder cle=lot_107
selvent_enclos_clan -14699.0 12157.7 210 y=34.10 sol=garder cle=lot_108
selvent_sellier -14846.4 12236.4 199 y=31.20 sol=garder cle=lot_109
yourte_nomade_b -14885.4 12247.9 182 y=31.05 sol=garder cle=lot_110
selvent_yourte_famille -14923.5 12258.6 199 y=30.80 sol=garder cle=lot_111
selvent_sechoir_viande -15034.6 12260.0 163 y=29.30 sol=garder cle=lot_112
selvent_chariot_yourte -15075.2 12264.1 182 y=29.00 sol=garder cle=lot_113
selvent_yourte_guerrier -15117.0 12256.5 155 y=28.50 sol=garder cle=lot_114
selvent_yourte_famille -15158.4 12239.9 162 y=28.10 sol=garder cle=lot_115
selvent_chariot_maison -15276.3 12167.9 157 y=28.23 sol=garder cle=lot_116
selvent_chariot_yourte -15315.1 12145.9 148 y=29.25 sol=garder cle=lot_117
selvent_enclos_clan -15352.9 12111.8 142 y=31.04 sol=garder cle=lot_118
selvent_yourte_auvent -15385.2 12070.5 136 y=32.02 sol=garder cle=lot_119
selvent_chariot_maison -15401.0 12025.3 125 y=31.80 sol=garder cle=lot_120
selvent_tente_noire -15424.9 11985.8 107 y=31.95 sol=garder cle=lot_121
selvent_yourte_auvent -15443.2 11941.5 118 y=32.20 sol=garder cle=lot_122
yourte_nomade_b -15450.6 11899.4 116 y=32.25 sol=garder cle=lot_123
selvent_yourte_famille -15465.1 11859.0 116 y=32.26 sol=garder cle=lot_124
selvent_sellier -15479.9 11818.3 124 y=32.13 sol=garder cle=lot_125
selvent_yourte_guerrier -15498.2 11775.6 106 y=31.87 sol=garder cle=lot_126
selvent_feutrier -15511.7 11739.9 116 y=32.10 sol=garder cle=lot_127
selvent_yourte_aieule -15517.5 11707.8 119 y=32.00 sol=garder cle=lot_128
selvent_yourte_guerrier -15539.5 11680.6 118 y=32.18 sol=garder cle=lot_129
selvent_tente_noire -15558.1 11636.5 125 y=32.30 sol=garder cle=lot_130
selvent_chariot_maison -15557.0 11577.0 79 y=31.83 sol=garder cle=lot_131
selvent_tente_noire -15557.8 11530.3 88 y=30.70 sol=garder cle=lot_132
selvent_yourte_aieule -15542.0 11483.7 71 y=28.58 sol=garder cle=lot_133
selvent_chariot_yourte -15529.1 11445.4 75 y=26.90 sol=garder cle=lot_134
selvent_yourte_famille -15498.8 11396.4 44 y=27.20 sol=garder cle=lot_135
selvent_yourte_aieule -15470.4 11367.5 45 y=27.85 sol=garder cle=lot_136
selvent_chariot_maison -15435.4 11336.2 37 y=28.30 sol=garder cle=lot_137
selvent_enclos_clan -15402.6 11298.6 29 y=29.02 sol=garder cle=lot_138
selvent_yourte_famille -15352.7 11275.4 11 y=29.30 sol=garder cle=lot_139
selvent_enclos_clan -15305.7 11257.2 21 y=31.11 sol=garder cle=lot_140
selvent_sechoir_viande -15254.1 11248.2 353 y=32.79 sol=garder cle=lot_141
selvent_chariot_yourte -15212.9 11241.6 16 y=35.98 sol=garder cle=lot_142
yourte_nomade_b -15166.0 11238.0 1 y=37.95 sol=garder cle=lot_143
selvent_chariot_maison -15127.5 11250.8 354 y=40.74 sol=garder cle=lot_144
selvent_sellier -15075.2 11249.0 333 y=47.02 sol=garder cle=lot_145
selvent_yourte_guerrier -15007.8 11269.0 330 y=51.46 sol=garder cle=lot_146
selvent_yourte_famille -14971.2 11286.6 348 y=54.10 sol=garder cle=lot_147
selvent_tente_noire -14933.6 11302.8 325 y=58.41 sol=garder cle=lot_148
selvent_yourte_auvent -14891.6 11315.5 349 y=62.70 sol=garder cle=lot_149
selvent_feutrier -14849.4 11338.4 350 y=64.76 sol=garder cle=lot_150
selvent_chariot_maison -14808.7 11360.8 329 y=67.45 sol=garder cle=lot_151
selvent_yourte_aieule -14768.7 11369.3 350 y=70.97 sol=garder cle=lot_152
selvent_yourte_guerrier -14735.2 11380.8 337 y=73.32 sol=garder cle=lot_153
selvent_chariot_yourte -14693.0 11398.7 328 y=76.15 sol=garder cle=lot_154
selvent_sechoir_viande -14662.6 11424.8 338 y=77.10 sol=garder cle=lot_155
selvent_chariot_maison -15059.0 11892.9 358 y=24.62 sol=garder cle=lot_156
selvent_sechoir_viande -15098.3 11877.7 327 y=23.80 sol=garder cle=lot_157
yourte_nomade_b -15119.1 11856.0 316 y=23.35 sol=garder cle=lot_158
selvent_enclos_clan -15136.9 11821.1 296 y=23.40 sol=garder cle=lot_159
selvent_yourte_famille -15154.7 11783.7 298 y=23.50 sol=garder cle=lot_160
yourte_nomade_b -15168.9 11757.8 273 y=23.85 sol=garder cle=lot_161
selvent_chariot_yourte -15158.0 11728.4 261 y=24.60 sol=garder cle=lot_162
selvent_tente_noire -15146.1 11677.4 226 y=25.69 sol=garder cle=lot_163
selvent_yourte_aieule -15089.2 11643.0 203 y=28.33 sol=garder cle=lot_164
selvent_chariot_maison -15058.4 11635.1 176 y=29.60 sol=garder cle=lot_165
selvent_yourte_famille -14979.9 11661.1 164 y=34.85 sol=garder cle=lot_166
selvent_chariot_maison -14939.4 11669.9 161 y=37.35 sol=garder cle=lot_167
selvent_yourte_famille -14855.1 11710.8 152 y=42.20 sol=garder cle=lot_168
selvent_yourte_auvent -14828.4 11733.7 136 y=43.27 sol=garder cle=lot_169
selvent_enclos_clan -14802.4 11768.1 128 y=42.70 sol=garder cle=lot_170
selvent_yourte_famille -14784.2 11805.4 105 y=41.68 sol=garder cle=lot_171
selvent_yourte_aieule -14782.7 11834.0 92 y=39.90 sol=garder cle=lot_172
selvent_sellier -14786.2 11866.4 82 y=37.85 sol=garder cle=lot_173
selvent_feutrier -14801.8 11904.7 79 y=35.00 sol=garder cle=lot_174
selvent_sechoir_viande -14813.0 11940.6 71 y=31.95 sol=garder cle=lot_175
yourte_nomade_b -14842.4 11964.5 36 y=30.82 sol=garder cle=lot_176
selvent_yourte_famille -14863.9 11985.8 51 y=29.90 sol=garder cle=lot_177
selvent_yourte_aieule -14890.0 12006.1 23 y=28.76 sol=garder cle=lot_178
selvent_sellier -14920.1 12019.2 17 y=28.25 sol=garder cle=lot_179
selvent_yourte_famille -14958.1 12036.5 29 y=27.65 sol=garder cle=lot_180
selvent_enclos_clan -15002.7 12043.8 3 y=27.00 sol=garder cle=lot_181
selvent_chariot_maison -15040.8 12055.2 3 y=26.30 sol=garder cle=lot_182
selvent_yourte_auvent -15077.7 12041.3 358 y=25.50 sol=garder cle=lot_183
selvent_chariot_yourte -15119.4 12030.6 335 y=25.10 sol=garder cle=lot_184
selvent_feutrier -15152.8 12009.9 327 y=24.43 sol=garder cle=lot_185
selvent_yourte_famille -15182.7 11992.8 309 y=24.60 sol=garder cle=lot_186
selvent_yourte_auvent -15203.8 11964.0 315 y=24.40 sol=garder cle=lot_187
selvent_yourte_guerrier -15230.2 11940.1 309 y=24.04 sol=garder cle=lot_188
selvent_tente_noire -15260.3 11908.2 319 y=23.48 sol=garder cle=lot_189
selvent_chariot_maison -15287.6 11871.5 312 y=23.65 sol=garder cle=lot_190
selvent_yourte_aieule -15310.0 11826.3 302 y=24.70 sol=garder cle=lot_191
selvent_yourte_auvent -15336.3 11684.7 271 y=25.37 sol=garder cle=lot_192
selvent_yourte_famille -15339.4 11650.0 251 y=25.62 sol=garder cle=lot_193
selvent_yourte_guerrier -15327.3 11614.8 256 y=25.95 sol=garder cle=lot_194
selvent_yourte_famille -15269.5 11516.3 221 y=28.50 sol=garder cle=lot_195
selvent_chariot_maison -15244.2 11493.4 218 y=28.93 sol=garder cle=lot_196
selvent_yourte_auvent -15206.4 11487.3 206 y=29.23 sol=garder cle=lot_197
selvent_feutrier -15170.6 11469.1 190 y=30.90 sol=garder cle=lot_198
selvent_chariot_yourte -15129.0 11465.6 175 y=34.23 sol=garder cle=lot_199
selvent_tente_noire -15082.2 11469.3 169 y=38.35 sol=garder cle=lot_200
selvent_sechoir_viande -15017.2 11481.2 170 y=40.76 sol=garder cle=lot_201
selvent_yourte_famille -14990.2 11496.5 166 y=42.60 sol=garder cle=lot_202
selvent_chariot_yourte -14953.2 11514.7 170 y=45.47 sol=garder cle=lot_203
selvent_chariot_maison -14912.8 11523.0 156 y=47.91 sol=garder cle=lot_204
selvent_sellier -14874.5 11541.5 170 y=50.88 sol=garder cle=lot_205
selvent_yourte_auvent -14831.9 11562.8 149 y=53.43 sol=garder cle=lot_206
selvent_yourte_aieule -14796.2 11570.6 156 y=55.90 sol=garder cle=lot_207
selvent_yourte_guerrier -14732.6 11610.9 141 y=58.95 sol=garder cle=lot_208
selvent_yourte_auvent -14703.5 11637.6 132 y=60.70 sol=garder cle=lot_209
selvent_yourte_famille -14674.8 11663.1 138 y=61.18 sol=garder cle=lot_210
selvent_chariot_maison -14646.0 11686.2 139 y=61.27 sol=garder cle=lot_211
selvent_enclos_clan -14633.2 11730.7 119 y=59.60 sol=garder cle=lot_212
selvent_yourte_aieule -14615.5 11764.3 95 y=57.11 sol=garder cle=lot_213
selvent_yourte_guerrier -14608.1 11802.8 108 y=55.05 sol=garder cle=lot_214
selvent_enclos_clan -14607.8 11842.4 97 y=51.91 sol=garder cle=lot_215
selvent_yourte_famille -14603.0 11885.3 83 y=48.30 sol=garder cle=lot_216
yourte_nomade_b -14610.6 11918.5 69 y=45.15 sol=garder cle=lot_217
selvent_feutrier -14621.6 11949.2 78 y=42.93 sol=garder cle=lot_218
selvent_yourte_auvent -14645.5 11987.0 78 y=39.85 sol=garder cle=lot_219
selvent_enclos_clan -14666.6 12028.7 58 y=38.05 sol=garder cle=lot_220
selvent_sechoir_viande -14683.2 12059.0 55 y=36.15 sol=garder cle=lot_221
selvent_chariot_maison -14734.1 12108.4 48 y=33.10 sol=garder cle=lot_222
selvent_yourte_aieule -14767.0 12131.5 33 y=31.69 sol=garder cle=lot_223
selvent_chariot_yourte -14802.2 12147.1 24 y=30.43 sol=garder cle=lot_224
selvent_enclos_clan -14846.3 12169.3 19 y=30.40 sol=garder cle=lot_225
selvent_tente_noire -14893.0 12191.6 8 y=30.40 sol=garder cle=lot_226
selvent_chariot_yourte -14936.3 12198.6 2 y=29.80 sol=garder cle=lot_227
selvent_yourte_guerrier -14973.6 12207.5 15 y=29.73 sol=garder cle=lot_228
selvent_enclos_clan -15021.8 12205.6 351 y=29.40 sol=garder cle=lot_229
selvent_chariot_maison -15066.0 12208.5 353 y=28.52 sol=garder cle=lot_230
selvent_tente_noire -15103.8 12202.2 348 y=28.40 sol=garder cle=lot_231
selvent_yourte_aieule -15138.7 12186.2 348 y=28.15 sol=garder cle=lot_232
selvent_yourte_guerrier -15169.6 12173.4 344 y=27.70 sol=garder cle=lot_233
selvent_yourte_auvent -15205.9 12150.9 320 y=27.00 sol=garder cle=lot_234
selvent_yourte_famille -15236.2 12128.6 331 y=26.15 sol=garder cle=lot_235
selvent_yourte_guerrier -15261.8 12107.8 314 y=26.87 sol=garder cle=lot_236
selvent_feutrier -15291.6 12087.5 328 y=27.33 sol=garder cle=lot_237
selvent_yourte_aieule -15314.8 12065.4 302 y=27.85 sol=garder cle=lot_238
selvent_tente_noire -15337.5 12033.9 294 y=29.03 sol=garder cle=lot_239
selvent_chariot_yourte -15358.7 11993.6 300 y=30.70 sol=garder cle=lot_240
selvent_yourte_aieule -15374.6 11964.6 277 y=30.85 sol=garder cle=lot_241
selvent_chariot_maison -15386.3 11927.1 299 y=30.74 sol=garder cle=lot_242
selvent_sellier -15394.5 11888.0 279 y=30.71 sol=garder cle=lot_243
selvent_yourte_guerrier -15405.8 11841.7 292 y=30.43 sol=garder cle=lot_244
selvent_feutrier -15424.5 11809.1 290 y=30.55 sol=garder cle=lot_245
selvent_yourte_auvent -15434.3 11771.5 294 y=30.98 sol=garder cle=lot_246
selvent_tente_noire -15457.9 11727.1 283 y=30.83 sol=garder cle=lot_247
selvent_sellier -15470.9 11679.3 296 y=30.02 sol=garder cle=lot_248
selvent_chariot_yourte -15491.8 11637.9 293 y=30.93 sol=garder cle=lot_249
yourte_nomade_b -15513.1 11610.1 286 y=31.11 sol=garder cle=lot_250
selvent_yourte_famille -15507.9 11579.7 266 y=30.18 sol=garder cle=lot_251
selvent_yourte_auvent -15492.6 11537.9 251 y=27.85 sol=garder cle=lot_252
selvent_enclos_clan -15481.5 11497.9 253 y=26.80 sol=garder cle=lot_253
selvent_sechoir_viande -15471.3 11456.3 238 y=27.30 sol=garder cle=lot_254
yourte_nomade_b -15451.1 11428.9 222 y=27.60 sol=garder cle=lot_255
selvent_tente_noire -15426.3 11395.6 241 y=28.20 sol=garder cle=lot_256
selvent_yourte_famille -15392.3 11371.9 220 y=28.51 sol=garder cle=lot_257
selvent_yourte_aieule -15359.8 11346.6 223 y=29.10 sol=garder cle=lot_258
selvent_chariot_maison -15333.0 11321.1 198 y=29.40 sol=garder cle=lot_259
selvent_sellier -15288.5 11313.9 207 y=29.95 sol=garder cle=lot_260
selvent_yourte_famille -15253.2 11301.8 191 y=31.45 sol=garder cle=lot_261
selvent_yourte_auvent -15210.4 11302.5 196 y=33.90 sol=garder cle=lot_262
selvent_yourte_guerrier -15172.1 11298.2 166 y=35.88 sol=garder cle=lot_263
selvent_chariot_yourte -15131.7 11304.9 167 y=39.00 sol=garder cle=lot_264
yourte_nomade_b -15093.4 11307.0 174 y=42.35 sol=garder cle=lot_265
selvent_yourte_aieule -15066.3 11314.6 171 y=44.82 sol=garder cle=lot_266
selvent_chariot_maison -14975.3 11337.4 168 y=52.06 sol=garder cle=lot_267
yourte_nomade_b -14945.5 11352.1 168 y=54.47 sol=garder cle=lot_268
selvent_sechoir_viande -14914.7 11364.5 153 y=56.45 sol=garder cle=lot_269
selvent_yourte_guerrier -14879.2 11385.7 170 y=58.75 sol=garder cle=lot_270
selvent_sellier -14835.0 11404.9 164 y=63.15 sol=garder cle=lot_271
selvent_enclos_clan -14788.1 11425.1 168 y=66.97 sol=garder cle=lot_272
selvent_chariot_maison -14742.6 11436.9 163 y=69.30 sol=garder cle=lot_273
selvent_tente_noire -14708.0 11458.7 149 y=72.67 sol=garder cle=lot_274
selvent_tente_perches -15028.6 11696.6 97 y=29.68 sol=garder cle=lot_275
selvent_sechoir_viande -15025.9 11665.1 103 y=31.00 sol=garder cle=lot_276
selvent_tente_perches -15052.3 11593.2 98 y=32.68 sol=garder cle=lot_277
selvent_chariot_maison -15051.7 11539.1 84 y=35.40 sol=garder cle=lot_278
selvent_tente_perches -15059.3 11501.8 107 y=37.26 sol=garder cle=lot_279
selvent_tente_perches -15074.0 11381.9 87 y=40.13 sol=garder cle=lot_280
selvent_sechoir_viande -15063.5 11345.9 86 y=42.91 sol=garder cle=lot_281
selvent_tente_perches -15072.5 11217.7 112 y=47.13 sol=garder cle=lot_282
selvent_chariot_maison -15081.9 11170.0 102 y=47.06 sol=garder cle=lot_283
selvent_sechoir_viande -15002.0 11578.0 273 y=36.25 sol=garder cle=lot_284
selvent_chariot_yourte -15013.9 11370.4 269 y=46.55 sol=garder cle=lot_285
selvent_chariot_maison -15013.8 11235.1 279 y=51.85 sol=garder cle=lot_286
selvent_chariot_yourte -15019.7 11184.8 282 y=53.40 sol=garder cle=lot_287
selvent_sechoir_viande -15036.1 11154.3 264 y=51.00 sol=garder cle=lot_288
selvent_tente_perches -15024.6 11126.4 253 y=53.23 sol=garder cle=lot_289
yourte_nomade_b -15169.5 11632.5 164 y=26.77 sol=garder cle=lot_290
selvent_yourte_aieule -15195.1 11624.1 148 y=26.27 sol=garder cle=lot_291
selvent_yourte_double -15242.1 11600.1 138 y=27.08 sol=garder cle=lot_292
selvent_yourte_aieule -15278.8 11568.9 139 y=27.30 sol=garder cle=lot_293
selvent_yourte_double -15381.2 11505.0 148 y=27.30 sol=garder cle=lot_294
selvent_sellier -15436.4 11481.4 171 y=27.30 sol=garder cle=lot_295
yourte_nomade_b -15048.7 11676.3 320 y=28.77 sol=garder cle=lot_296
selvent_sellier -15174.1 11578.8 338 y=28.37 sol=garder cle=lot_297
selvent_tente_noire -15214.2 11560.2 330 y=27.95 sol=garder cle=lot_298
yourte_nomade_b -15245.6 11531.5 322 y=28.27 sol=garder cle=lot_299
selvent_sechoir_viande -15328.2 11487.0 343 y=27.80 sol=garder cle=lot_300
selvent_yourte_aieule -15352.5 11462.8 319 y=27.81 sol=garder cle=lot_301
selvent_yourte_auvent -15396.3 11438.6 324 y=28.15 sol=garder cle=lot_302
selvent_chariot_maison -14764.8 11995.3 319 y=33.50 sol=garder cle=lot_303
selvent_yourte_double -14731.9 12031.7 298 y=34.35 sol=garder cle=lot_304
yourte_nomade_b -14709.9 12068.7 301 y=34.72 sol=garder cle=lot_305
selvent_yourte_aieule -14643.5 12136.5 330 y=35.70 sol=garder cle=lot_306
selvent_yourte_double -14601.7 12161.0 327 y=36.30 sol=garder cle=lot_307
selvent_tente_noire -14549.3 12206.4 297 y=36.05 sol=garder cle=lot_308
selvent_chariot_yourte -14927.2 11875.1 154 y=29.33 sol=garder cle=lot_309
selvent_yourte_auvent -14893.6 11906.8 132 y=29.79 sol=garder cle=lot_310
selvent_yourte_aieule -14786.2 12037.5 116 y=31.85 sol=garder cle=lot_311
selvent_tente_noire -14758.6 12081.7 139 y=32.76 sol=garder cle=lot_312
selvent_tente_noire -14656.8 12183.6 140 y=34.60 sol=garder cle=lot_313
selvent_yourte_auvent -14614.0 12213.3 149 y=34.75 sol=garder cle=lot_314
selvent_yourte_aieule -14588.0 12234.2 122 y=34.75 sol=garder cle=lot_315
selvent_yourte_auvent -15219.7 11865.6 204 y=23.30 sol=garder cle=lot_316
selvent_yourte_aieule -15474.6 11910.7 205 y=32.16 sol=garder cle=lot_317
selvent_sechoir_viande -15233.1 11818.9 6 y=23.75 sol=garder cle=lot_318
selvent_sellier -15277.0 11818.8 17 y=24.30 sol=garder cle=lot_319
selvent_sechoir_viande -15495.4 11871.6 26 y=32.13 sol=garder cle=lot_320
foyer_marmite -15219.4 11691.7 0 y=24.79 sol=garder cle=feu_1
brise_vent_gauche -15240.7 11731.3 151.74 y=24.70 sol=garder cle=brise_1_gauche
foyer_marmite -14936.4 11609.6 0 y=39.05 sol=garder cle=feu_2
brise_vent_gauche -14965.4 11614.0 81.74 y=36.42 sol=garder cle=brise_2_gauche
brise_vent_droit -14942.1 11580.9 28.26 y=40.05 sol=garder cle=brise_2_droit
foyer_marmite -14746.0 11740.6 0 y=47.45 sol=garder cle=feu_3
brise_vent_milieu -14770.4 11731.7 70 y=45.85 sol=garder cle=brise_3_milieu
foyer_marmite -14855.3 12054.5 0 y=28.98 sol=garder cle=feu_4
brise_vent_milieu -14881.3 12054.5 90 y=28.23 sol=garder cle=brise_4_milieu
foyer_marmite -15083.8 12108.3 0 y=26.05 sol=garder cle=feu_5
brise_vent_gauche -15105.0 12128.5 116.74 y=26.67 sol=garder cle=brise_5_gauche
foyer_marmite -15325.9 11756.2 0 y=24.45 sol=garder cle=feu_6
brise_vent_milieu -15351.9 11756.2 90 y=24.35 sol=garder cle=brise_6_milieu
brise_vent_gauche -15347.1 11776.5 116.74 y=24.40 sol=garder cle=brise_6_gauche
foyer_marmite -15270.9 11440.4 0 y=28.27 sol=garder cle=feu_7
brise_vent_milieu -15295.3 11449.3 110 y=28.40 sol=garder cle=brise_7_milieu
brise_vent_gauche -15283.9 11466.7 136.74 y=28.15 sol=garder cle=brise_7_gauche
brise_vent_droit -15297.7 11428.6 83.26 y=28.80 sol=garder cle=brise_7_droit
foyer_marmite -14959.0 11439.9 0 y=45.75 sol=garder cle=feu_8
brise_vent_milieu -14983.4 11431.0 70 y=44.25 sol=garder cle=brise_8_milieu
brise_vent_gauche -14985.8 11451.7 96.74 y=42.75 sol=garder cle=brise_8_gauche
brise_vent_droit -14972.0 11413.6 43.26 y=46.70 sol=garder cle=brise_8_droit
foyer_marmite -14625.4 11619.0 0 y=65.98 sol=garder cle=feu_9
brise_vent_milieu -14649.8 11627.9 110 y=63.25 sol=garder cle=brise_9_milieu
brise_vent_gauche -14638.4 11645.3 136.74 y=63.15 sol=garder cle=brise_9_gauche
foyer_marmite -14538.8 11835.9 0 y=54.46 sol=garder cle=feu_10
brise_vent_milieu -14563.2 11827.0 70 y=53.89 sol=garder cle=brise_10_milieu
brise_vent_gauche -14565.6 11847.7 96.74 y=52.00 sol=garder cle=brise_10_gauche
foyer_marmite -14607.6 12057.9 0 y=37.75 sol=garder cle=feu_11
brise_vent_milieu -14632.0 12049.0 70 y=37.12 sol=garder cle=brise_11_milieu
brise_vent_droit -14620.6 12031.6 43.26 y=37.80 sol=garder cle=brise_11_droit
foyer_marmite -14777.9 12209.7 0 y=31.30 sol=garder cle=feu_12
brise_vent_milieu -14802.3 12200.8 70 y=30.98 sol=garder cle=brise_12_milieu
brise_vent_gauche -14804.7 12221.5 96.74 y=31.62 sol=garder cle=brise_12_gauche
foyer_marmite -14997.3 12272.5 0 y=29.24 sol=garder cle=feu_13
brise_vent_milieu -15021.7 12281.4 110 y=29.10 sol=garder cle=brise_13_milieu
brise_vent_gauche -15010.3 12298.8 136.74 y=29.23 sol=garder cle=brise_13_gauche
foyer_marmite -15220.5 12218.7 0 y=27.14 sol=garder cle=feu_14
brise_vent_droit -15233.5 12192.4 43.26 y=26.89 sol=garder cle=brise_14_droit
lanterne_bois -15071.3 11905.8 0 y=23.88 sol=garder cle=lampe_1
lanterne_bois -15157.3 11866.0 0 y=23.10 sol=garder cle=lampe_2
lanterne_bois -15180.0 11772.3 0 y=23.38 sol=garder cle=lampe_3
lanterne_bois -15191.3 11678.4 0 y=24.85 sol=garder cle=lampe_4
lanterne_bois -15108.7 11630.7 0 y=27.49 sol=garder cle=lampe_5
lanterne_bois -15011.3 11607.1 0 y=32.71 sol=garder cle=lampe_6
lanterne_bois -14932.0 11658.1 0 y=37.25 sol=garder cle=lampe_7
lanterne_bois -14835.0 11673.2 0 y=43.65 sol=garder cle=lampe_8
lanterne_bois -14788.9 11752.0 0 y=43.15 sol=garder cle=lampe_9
lanterne_bois -14745.3 11841.3 0 y=40.34 sol=garder cle=lampe_10
lanterne_bois -14791.7 11926.1 0 y=33.20 sol=garder cle=lampe_11
lanterne_bois -14839.9 12015.2 0 y=29.29 sol=garder cle=lampe_12
lanterne_bois -14927.4 12045.1 0 y=27.88 sol=garder cle=lampe_13
lanterne_bois -15013.1 12089.2 0 y=26.52 sol=garder cle=lampe_14
lanterne_bois -15103.7 12056.3 0 y=25.08 sol=garder cle=lampe_15
lanterne_bois -15197.7 12029.0 0 y=24.40 sol=garder cle=lampe_16
lanterne_bois -15249.8 11945.1 0 y=23.38 sol=garder cle=lampe_17
lanterne_bois -15322.8 11880.2 0 y=24.24 sol=garder cle=lampe_18
lanterne_bois -15342.8 11788.2 0 y=24.67 sol=garder cle=lampe_19
lanterne_bois -15380.5 11698.4 0 y=24.55 sol=garder cle=lampe_20
lanterne_bois -15348.0 11608.4 0 y=25.65 sol=garder cle=lampe_21
lanterne_bois -15322.8 11515.1 0 y=27.26 sol=garder cle=lampe_22
lanterne_bois -15235.7 11472.7 0 y=28.60 sol=garder cle=lampe_23
lanterne_bois -15149.2 11427.9 0 y=32.12 sol=garder cle=lampe_24
lanterne_bois -15056.9 11456.6 0 y=38.56 sol=garder cle=lampe_25
lanterne_bois -14960.0 11465.4 0 y=44.21 sol=garder cle=lampe_26
lanterne_bois -14879.9 11521.6 0 y=49.30 sol=garder cle=lampe_27
lanterne_bois -14771.4 11542.9 0 y=58.23 sol=garder cle=lampe_28
lanterne_bois -14712.2 11602.3 0 y=59.55 sol=garder cle=lampe_29
lanterne_bois -14628.8 11652.0 0 y=63.49 sol=garder cle=lampe_30
lanterne_bois -14600.7 11743.5 0 y=57.90 sol=garder cle=lampe_31
lanterne_bois -14560.8 11834.0 0 y=53.45 sol=garder cle=lampe_32
lanterne_bois -14597.5 11929.3 0 y=43.88 sol=garder cle=lampe_33
lanterne_bois -14610.6 12020.4 0 y=38.47 sol=garder cle=lampe_34
lanterne_bois -14686.3 12082.3 0 y=34.70 sol=garder cle=lampe_35
lanterne_bois -14744.0 12158.6 0 y=31.92 sol=garder cle=lampe_36
lanterne_bois -14834.6 12188.6 0 y=30.27 sol=garder cle=lampe_37
lanterne_bois -14920.7 12238.6 0 y=29.90 sol=garder cle=lampe_38
lanterne_bois -15017.7 12227.7 0 y=29.05 sol=garder cle=lampe_39
lanterne_bois -15113.9 12235.8 0 y=28.05 sol=garder cle=lampe_40
lanterne_bois -15193.9 12180.4 0 y=26.90 sol=garder cle=lampe_41
lanterne_bois -15284.3 12144.9 0 y=27.05 sol=garder cle=lampe_42
lanterne_bois -15336.3 12062.8 0 y=28.06 sol=garder cle=lampe_43
lanterne_bois -15403.5 11992.9 0 y=31.29 sol=garder cle=lampe_44
lanterne_bois -15411.2 11895.8 0 y=30.91 sol=garder cle=lampe_45
lanterne_bois -15464.0 11813.5 0 y=31.60 sol=garder cle=lampe_46
lanterne_bois -15477.5 11716.5 0 y=30.20 sol=garder cle=lampe_47
lanterne_bois -15538.5 11636.8 0 y=31.58 sol=garder cle=lampe_48
lanterne_bois -15518.6 11546.2 0 y=28.05 sol=garder cle=lampe_49
lanterne_bois -15507.8 11455.1 0 y=26.44 sol=garder cle=lampe_50
lanterne_bois -15443.4 11392.8 0 y=27.77 sol=garder cle=lampe_51
lanterne_bois -15377.3 11309.2 0 y=28.83 sol=garder cle=lampe_52
lanterne_bois -15280.6 11291.4 0 y=29.74 sol=garder cle=lampe_53
lanterne_bois -15191.7 11256.7 0 y=35.03 sol=garder cle=lampe_54
lanterne_bois -15097.8 11287.0 0 y=40.58 sol=garder cle=lampe_55
lanterne_bois -15001.0 11291.5 0 y=49.14 sol=garder cle=lampe_56
lanterne_bois -14921.6 11347.8 0 y=55.10 sol=garder cle=lampe_57
lanterne_bois -14825.6 11365.0 0 y=63.15 sol=garder cle=lampe_58
lanterne_bois -14746.2 11421.5 0 y=68.20 sol=garder cle=lampe_59
lanterne_bois -14988.1 11717.6 0 y=29.45 sol=garder cle=lampe_60
lanterne_bois -15033.9 11592.8 0 y=33.25 sol=garder cle=lampe_61
lanterne_bois -15033.9 11462.1 0 y=38.20 sol=garder cle=lampe_62
lanterne_bois -15052.6 11334.1 0 y=43.58 sol=garder cle=lampe_63
lanterne_bois -15034.4 11203.3 0 y=47.97 sol=garder cle=lampe_64
lanterne_bois -15056.7 11078.7 0 y=48.88 sol=garder cle=lampe_65
lanterne_bois -15003.2 10958.9 0 y=50.62 sol=garder cle=lampe_66
lanterne_bois -15011.0 11718.2 0 y=29.30 sol=garder cle=lampe_70
lanterne_bois -15121.8 11650.5 0 y=26.90 sol=garder cle=lampe_71
lanterne_bois -15219.7 11578.3 0 y=26.95 sol=garder cle=lampe_72
lanterne_bois -15334.8 11510.7 0 y=27.17 sol=garder cle=lampe_73
lanterne_bois -15443.6 11443.0 0 y=27.16 sol=garder cle=lampe_74
lanterne_bois -15569.7 11405.7 0 y=27.40 sol=garder cle=lampe_75
lanterne_bois -15676.7 11331.5 0 y=28.80 sol=garder cle=lampe_76
lanterne_bois -14969.1 11813.8 0 y=28.25 sol=garder cle=lampe_77
lanterne_bois -14861.6 11890.9 0 y=29.83 sol=garder cle=lampe_78
lanterne_bois -14792.7 12002.1 0 y=31.33 sol=garder cle=lampe_79
lanterne_bois -14706.9 12097.0 0 y=33.13 sol=garder cle=lampe_80
lanterne_bois -14614.6 12189.0 0 y=34.47 sol=garder cle=lampe_81
lanterne_bois -14525.0 12278.2 0 y=34.72 sol=garder cle=lampe_82
lanterne_bois -14442.7 12379.2 0 y=34.25 sol=garder cle=lampe_83
lanterne_bois -14338.8 12458.1 0 y=33.42 sol=garder cle=lampe_84
lanterne_bois -14255.8 12553.6 0 y=32.20 sol=garder cle=lampe_85
mat_des_rubans_pied -15016.0 11802.0 0 y=28.37 sol=garder cle=mat_des_rubans_pied
mat_des_rubans_rubans_bas -15016.0 11802.0 0 y=28.37 sol=garder cle=mat_des_rubans_rubans_bas
mat_des_rubans_rubans_haut -15016.0 11802.0 0 y=28.37 sol=garder cle=mat_des_rubans_rubans_haut
cale_de_yourte -14652.9 11484.8 272 y=72.25 sol=garder cle=lot_3_cale1
cale_de_yourte -14642.9 11494.1 317 y=72.25 sol=garder cle=lot_3_cale2
cale_de_yourte -14632.9 11503.4 2 y=72.25 sol=garder cle=lot_3_cale3
cale_de_yourte -15098.6 11738.2 0 y=21.68 sol=garder cle=lot_4_cale1
cale_de_yourte -14922.9 11830.6 278 y=30.03 sol=garder cle=lot_5_cale1
cale_de_yourte -14907.3 11842.4 296.4 y=30.03 sol=garder cle=lot_5_cale2
cale_de_yourte -14916.3 11821.9 259.6 y=30.03 sol=garder cle=lot_5_cale3
cale_de_yourte -14876.0 11865.9 349.6 y=30.03 sol=garder cle=lot_5_cale4
cale_de_yourte -15024.2 11327.5 293 y=44.03 sol=garder cle=lot_8_cale1
cale_de_yourte -15021.4 11320.6 248 y=44.03 sol=garder cle=lot_8_cale2
cale_de_yourte -15015.8 11330.9 338 y=44.03 sol=garder cle=lot_8_cale3
cale_de_yourte -15018.6 11313.8 203 y=44.03 sol=garder cle=lot_8_cale4
cale_de_yourte -14941.0 11569.4 298 y=40.57 sol=garder cle=lot_16_cale1
cale_de_yourte -14933.1 11571.8 316.4 y=40.57 sol=garder cle=lot_16_cale2
cale_de_yourte -14938.5 11561.5 279.6 y=40.57 sol=garder cle=lot_16_cale3
cale_de_yourte -14917.4 11576.6 9.6 y=40.57 sol=garder cle=lot_16_cale4
cale_de_yourte -14990.4 11611.2 299 y=33.00 sol=garder cle=lot_17_cale1
cale_de_yourte -14988.0 11602.8 280.6 y=33.00 sol=garder cle=lot_17_cale2
cale_de_yourte -14981.4 11613.7 344 y=33.00 sol=garder cle=lot_17_cale3
cale_de_yourte -14910.4 11589.8 262 y=40.65 sol=garder cle=lot_18_cale1
cale_de_yourte -14899.0 11604.9 352 y=40.65 sol=garder cle=lot_18_cale2
cale_de_yourte -14705.6 11736.5 345 y=49.50 sol=garder cle=lot_19_cale1
cale_de_yourte -14709.7 11729.4 326.6 y=49.50 sol=garder cle=lot_19_cale2
cale_de_yourte -14717.9 11715.1 273.4 y=49.50 sol=garder cle=lot_19_cale3
cale_de_yourte -14722.0 11708.0 255 y=49.50 sol=garder cle=lot_19_cale4
cale_de_yourte -14736.6 11800.3 332 y=42.48 sol=garder cle=lot_20_cale1
cale_de_yourte -14738.7 11793.5 313.6 y=42.48 sol=garder cle=lot_20_cale2
cale_de_yourte -14740.8 11786.6 287 y=42.48 sol=garder cle=lot_20_cale3
cale_de_yourte -14776.2 11717.9 334 y=46.25 sol=garder cle=lot_21_cale1
cale_de_yourte -14779.2 11709.3 289 y=46.25 sol=garder cle=lot_21_cale2
cale_de_yourte -14769.2 11715.4 352.4 y=46.25 sol=garder cle=lot_21_cale3
cale_de_yourte -14782.1 11700.7 244 y=46.25 sol=garder cle=lot_21_cale4
cale_de_yourte -15233.2 11436.1 333 y=27.20 sol=garder cle=lot_35_cale1
cale_de_yourte -14961.2 11399.4 294 y=48.25 sol=garder cle=lot_36_cale1
cale_de_yourte -14953.5 11402.3 312.4 y=48.25 sol=garder cle=lot_36_cale2
cale_de_yourte -14958.2 11391.6 275.6 y=48.25 sol=garder cle=lot_36_cale3
cale_de_yourte -14955.2 11383.8 249 y=48.25 sol=garder cle=lot_36_cale4
cale_de_yourte -15016.1 11437.5 302.4 y=41.10 sol=garder cle=lot_37_cale1
cale_de_yourte -15007.7 11442.5 355.6 y=41.10 sol=garder cle=lot_37_cale2
cale_de_yourte -15014.8 11425.6 265.6 y=41.10 sol=garder cle=lot_37_cale3
cale_de_yourte -14997.8 11435.8 32.4 y=41.10 sol=garder cle=lot_37_cale4
cale_de_yourte -14919.8 11432.7 330.6 y=47.80 sol=garder cle=lot_38_cale1
cale_de_yourte -14591.8 11601.2 336.6 y=68.42 sol=garder cle=lot_39_cale1
cale_de_yourte -14586.6 11607.5 355 y=68.42 sol=garder cle=lot_39_cale2
cale_de_yourte -14602.4 11588.6 283.4 y=68.42 sol=garder cle=lot_39_cale3
cale_de_yourte -14607.7 11582.3 265 y=68.42 sol=garder cle=lot_39_cale4
cale_de_yourte -14673.2 11602.8 292.4 y=61.38 sol=garder cle=lot_41_cale1
cale_de_yourte -14666.2 11608.9 345.6 y=61.38 sol=garder cle=lot_41_cale2
cale_de_yourte -14501.7 11852.4 315 y=53.73 sol=garder cle=lot_42_cale1
cale_de_yourte -14493.3 11852.4 333.4 y=53.73 sol=garder cle=lot_42_cale2
cale_de_yourte -14501.7 11844.2 296.6 y=53.73 sol=garder cle=lot_42_cale3
cale_de_yourte -14485.0 11852.4 0 y=53.73 sol=garder cle=lot_42_cale4
cale_de_yourte -14515.1 11879.8 349 y=51.31 sol=garder cle=lot_43_cale1
cale_de_yourte -14520.2 11872.1 304 y=51.31 sol=garder cle=lot_43_cale2
cale_de_yourte -14525.3 11864.5 259 y=51.31 sol=garder cle=lot_43_cale3
cale_de_yourte -14507.5 11874.6 34 y=51.31 sol=garder cle=lot_43_cale4
cale_de_yourte -14564.1 11877.2 291 y=47.85 sol=garder cle=lot_44_cale1
cale_de_yourte -14555.4 11881.0 336 y=47.85 sol=garder cle=lot_44_cale2
cale_de_yourte -14546.7 11884.9 21 y=47.85 sol=garder cle=lot_44_cale3
cale_de_yourte -14555.2 11805.5 320 y=54.73 sol=garder cle=lot_45_cale1
cale_de_yourte -14546.0 11804.7 338.4 y=54.73 sol=garder cle=lot_45_cale2
cale_de_yourte -14555.9 11797.2 275 y=54.73 sol=garder cle=lot_45_cale3
cale_de_yourte -14972.7 12304.5 269 y=28.23 sol=garder cle=lot_55_cale1
cale_de_yourte -15105.9 11595.7 317 y=26.53 sol=garder cle=lot_67_cale1
cale_de_yourte -14909.6 11639.4 307 y=40.67 sol=garder cle=lot_68_cale1
cale_de_yourte -14907.7 11625.9 262 y=40.67 sol=garder cle=lot_68_cale2
cale_de_yourte -14900.2 11640.7 325.4 y=40.67 sol=garder cle=lot_68_cale3
cale_de_yourte -14905.8 11612.4 217 y=40.67 sol=garder cle=lot_68_cale4
cale_de_yourte -14818.1 11672.8 278 y=45.12 sol=garder cle=lot_69_cale1
cale_de_yourte -14804.7 11682.9 349.6 y=45.12 sol=garder cle=lot_69_cale2
cale_de_yourte -14812.4 11665.1 206.4 y=45.12 sol=garder cle=lot_69_cale3
cale_de_yourte -14739.1 11834.0 317 y=39.12 sol=garder cle=lot_70_cale1
cale_de_yourte -14744.5 11885.0 305 y=37.74 sol=garder cle=lot_71_cale1
cale_de_yourte -14732.5 11887.1 350 y=37.74 sol=garder cle=lot_71_cale2
cale_de_yourte -14740.9 11864.6 233.4 y=37.74 sol=garder cle=lot_71_cale3
cale_de_yourte -14720.5 11889.2 35 y=37.74 sol=garder cle=lot_71_cale4
cale_de_yourte -15355.3 11837.0 78 y=24.70 sol=garder cle=lot_84_cale1
cale_de_yourte -15363.9 11823.8 168 y=24.70 sol=garder cle=lot_84_cale2
cale_de_yourte -15375.3 11782.7 138.6 y=24.05 sol=garder cle=lot_85_cale1
cale_de_yourte -15383.5 11778.6 175.4 y=24.05 sol=garder cle=lot_85_cale2
cale_de_yourte -15370.1 11795.5 85.4 y=24.05 sol=garder cle=lot_85_cale3
cale_de_yourte -15373.2 11804.2 48.6 y=24.05 sol=garder cle=lot_85_cale4
cale_de_yourte -14907.8 11472.6 284 y=51.00 sol=garder cle=lot_96_cale1
cale_de_yourte -14899.7 11477.5 302.4 y=51.00 sol=garder cle=lot_96_cale2
cale_de_yourte -14900.8 11460.9 239 y=51.00 sol=garder cle=lot_96_cale3
cale_de_yourte -14883.5 11487.2 355.6 y=51.00 sol=garder cle=lot_96_cale4
cale_de_yourte -14820.7 11513.2 301 y=53.35 sol=garder cle=lot_98_cale1
cale_de_yourte -14790.3 11529.8 293 y=57.30 sol=garder cle=lot_99_cale1
cale_de_yourte -14787.0 11521.5 248 y=57.30 sol=garder cle=lot_99_cale2
cale_de_yourte -14775.8 11535.7 23 y=57.30 sol=garder cle=lot_99_cale3
cale_de_yourte -14783.6 11513.1 203 y=57.30 sol=garder cle=lot_99_cale4
cale_de_yourte -14700.9 11576.9 276 y=61.10 sol=garder cle=lot_100_cale1
cale_de_yourte -14687.8 11587.5 347.6 y=61.10 sol=garder cle=lot_100_cale2
cale_de_yourte -14594.0 11697.5 330 y=61.01 sol=garder cle=lot_101_cale1
cale_de_yourte -14587.1 11695.6 348.4 y=61.01 sol=garder cle=lot_101_cale2
cale_de_yourte -14564.2 11780.4 330 y=56.95 sol=garder cle=lot_103_cale1
cale_de_yourte -14554.9 11778.0 41.6 y=56.95 sol=garder cle=lot_103_cale2
cale_de_yourte -14568.5 11764.2 258.4 y=56.95 sol=garder cle=lot_103_cale3
cale_de_yourte -14582.4 11985.5 298 y=40.30 sol=garder cle=lot_106_cale1
cale_de_yourte -14573.3 11988.3 9.6 y=40.30 sol=garder cle=lot_106_cale2
cale_de_yourte -15264.1 12166.3 112 y=24.73 sol=garder cle=lot_116_cale1
cale_de_yourte -15297.3 12142.6 103 y=25.75 sol=garder cle=lot_117_cale1
cale_de_yourte -15330.3 12113.6 97 y=26.89 sol=garder cle=lot_118_cale1
cale_de_yourte -15337.7 12107.8 115.4 y=26.89 sol=garder cle=lot_118_cale2
cale_de_yourte -15338.7 12124.3 52 y=26.89 sol=garder cle=lot_118_cale3
cale_de_yourte -15548.6 11566.6 124 y=28.33 sol=garder cle=lot_131_cale1
cale_de_yourte -15222.4 11257.1 331 y=32.48 sol=garder cle=lot_142_cale1
cale_de_yourte -15225.8 11245.3 286 y=32.48 sol=garder cle=lot_142_cale2
cale_de_yourte -15229.1 11233.6 241 y=32.48 sol=garder cle=lot_142_cale3
cale_de_yourte -15173.7 11247.1 316 y=34.85 sol=garder cle=lot_143_cale1
cale_de_yourte -15173.9 11238.1 271 y=34.85 sol=garder cle=lot_143_cale2
cale_de_yourte -15158.0 11246.8 46 y=34.85 sol=garder cle=lot_143_cale3
cale_de_yourte -15174.0 11229.2 226 y=34.85 sol=garder cle=lot_143_cale4
cale_de_yourte -15138.7 11255.9 309 y=37.24 sol=garder cle=lot_144_cale1
cale_de_yourte -15137.7 11246.4 237.4 y=37.24 sol=garder cle=lot_144_cale2
cale_de_yourte -15122.0 11257.6 20.6 y=37.24 sol=garder cle=lot_144_cale3
cale_de_yourte -15092.8 11250.6 288 y=42.87 sol=garder cle=lot_145_cale1
cale_de_yourte -15086.1 11254.0 306.4 y=42.87 sol=garder cle=lot_145_cale2
cale_de_yourte -15088.6 11242.5 243 y=42.87 sol=garder cle=lot_145_cale3
cale_de_yourte -15084.5 11234.5 198 y=42.87 sol=garder cle=lot_145_cale4
cale_de_yourte -15021.2 11272.5 285 y=45.56 sol=garder cle=lot_146_cale1
cale_de_yourte -14984.0 11295.5 303 y=48.20 sol=garder cle=lot_147_cale1
cale_de_yourte -14953.2 11300.6 280 y=52.51 sol=garder cle=lot_148_cale1
cale_de_yourte -14946.1 11305.5 298.4 y=52.51 sol=garder cle=lot_148_cale2
cale_de_yourte -14907.6 11326.5 304 y=56.80 sol=garder cle=lot_149_cale1
cale_de_yourte -14906.3 11319.5 285.6 y=56.80 sol=garder cle=lot_149_cale2
cale_de_yourte -14904.9 11312.5 259 y=56.80 sol=garder cle=lot_149_cale3
cale_de_yourte -14894.2 11329.1 349 y=56.80 sol=garder cle=lot_149_cale4
cale_de_yourte -14863.2 11345.8 305 y=58.86 sol=garder cle=lot_150_cale1
cale_de_yourte -14821.0 11360.7 284 y=63.95 sol=garder cle=lot_151_cale1
cale_de_yourte -14816.1 11352.5 212.4 y=63.95 sol=garder cle=lot_151_cale2
cale_de_yourte -14806.6 11369.3 355.6 y=63.95 sol=garder cle=lot_151_cale3
cale_de_yourte -14710.8 11402.0 283 y=72.65 sol=garder cle=lot_154_cale1
cale_de_yourte -14704.4 11391.6 238 y=72.65 sol=garder cle=lot_154_cale2
cale_de_yourte -14693.3 11413.0 354.6 y=72.65 sol=garder cle=lot_154_cale3
cale_de_yourte -14684.2 11411.5 31.4 y=72.65 sol=garder cle=lot_154_cale4
cale_de_yourte -14670.6 11425.7 293 y=72.95 sol=garder cle=lot_155_cale1
cale_de_yourte -15070.7 11640.8 311 y=26.10 sol=garder cle=lot_165_cale1
cale_de_yourte -14988.0 11669.9 317.4 y=28.95 sol=garder cle=lot_166_cale1
cale_de_yourte -14991.6 11663.1 280.6 y=28.95 sol=garder cle=lot_166_cale2
cale_de_yourte -14952.7 11672.2 296 y=33.85 sol=garder cle=lot_167_cale1
cale_de_yourte -14942.1 11675.9 341 y=33.85 sol=garder cle=lot_167_cale2
cale_de_yourte -14931.5 11679.5 26 y=33.85 sol=garder cle=lot_167_cale3
cale_de_yourte -14949.6 11663.2 224.4 y=33.85 sol=garder cle=lot_167_cale4
cale_de_yourte -14869.5 11715.2 287 y=36.30 sol=garder cle=lot_168_cale1
cale_de_yourte -14848.5 11734.8 271 y=37.37 sol=garder cle=lot_169_cale1
cale_de_yourte -14838.7 11744.3 316 y=37.37 sol=garder cle=lot_169_cale2
cale_de_yourte -14802.3 11792.0 353 y=38.55 sol=garder cle=lot_170_cale1
cale_de_yourte -14808.1 11784.6 334.6 y=38.55 sol=garder cle=lot_170_cale2
cale_de_yourte -14814.0 11777.1 308 y=38.55 sol=garder cle=lot_170_cale3
cale_de_yourte -14819.8 11769.7 281.4 y=38.55 sol=garder cle=lot_170_cale4
cale_de_yourte -14796.9 11880.0 307 y=33.70 sol=garder cle=lot_173_cale1
cale_de_yourte -14795.9 11872.6 288.6 y=33.70 sol=garder cle=lot_173_cale2
cale_de_yourte -14787.9 11881.2 352 y=33.70 sol=garder cle=lot_173_cale3
cale_de_yourte -14794.8 11865.2 262 y=33.70 sol=garder cle=lot_173_cale4
cale_de_yourte -14854.0 11961.9 261 y=27.72 sol=garder cle=lot_176_cale1
cale_de_yourte -14847.7 11957.2 216 y=27.72 sol=garder cle=lot_176_cale2
cale_de_yourte -14848.8 11969.1 306 y=27.72 sol=garder cle=lot_176_cale3
cale_de_yourte -14843.5 11976.4 351 y=27.72 sol=garder cle=lot_176_cale4
cale_de_yourte -15144.3 11476.5 310 y=30.73 sol=garder cle=lot_199_cale1
cale_de_yourte -15130.5 11477.7 355 y=30.73 sol=garder cle=lot_199_cale2
cale_de_yourte -15143.2 11464.3 265 y=30.73 sol=garder cle=lot_199_cale3
cale_de_yourte -15142.1 11452.2 220 y=30.73 sol=garder cle=lot_199_cale4
cale_de_yourte -15100.9 11475.1 304 y=32.45 sol=garder cle=lot_200_cale1
cale_de_yourte -15092.5 11476.8 322.4 y=32.45 sol=garder cle=lot_200_cale2
cale_de_yourte -15099.2 11466.0 259 y=32.45 sol=garder cle=lot_200_cale3
cale_de_yourte -15024.8 11483.7 305 y=36.61 sol=garder cle=lot_201_cale1
cale_de_yourte -15023.5 11476.2 215 y=36.61 sol=garder cle=lot_201_cale2
cale_de_yourte -15003.1 11504.2 301 y=36.70 sol=garder cle=lot_202_cale1
cale_de_yourte -14969.3 11524.2 305 y=41.97 sol=garder cle=lot_203_cale1
cale_de_yourte -14967.2 11512.2 260 y=41.97 sol=garder cle=lot_203_cale2
cale_de_yourte -14955.7 11526.6 350 y=41.97 sol=garder cle=lot_203_cale3
cale_de_yourte -14965.1 11500.2 215 y=41.97 sol=garder cle=lot_203_cale4
cale_de_yourte -14926.3 11524.2 291 y=44.41 sol=garder cle=lot_204_cale1
cale_de_yourte -14916.0 11528.7 336 y=44.41 sol=garder cle=lot_204_cale2
cale_de_yourte -14922.4 11515.4 219.4 y=44.41 sol=garder cle=lot_204_cale3
cale_de_yourte -14905.7 11533.3 21 y=44.41 sol=garder cle=lot_204_cale4
cale_de_yourte -14890.7 11547.5 305 y=46.73 sol=garder cle=lot_205_cale1
cale_de_yourte -14883.4 11548.8 323.4 y=46.73 sol=garder cle=lot_205_cale2
cale_de_yourte -14889.1 11538.6 260 y=46.73 sol=garder cle=lot_205_cale3
cale_de_yourte -14876.0 11550.1 350 y=46.73 sol=garder cle=lot_205_cale4
cale_de_yourte -14851.2 11568.4 284 y=47.53 sol=garder cle=lot_206_cale1
cale_de_yourte -14839.5 11575.5 329 y=47.53 sol=garder cle=lot_206_cale2
cale_de_yourte -14847.5 11562.3 265.6 y=47.53 sol=garder cle=lot_206_cale3
cale_de_yourte -14807.6 11575.0 291 y=50.00 sol=garder cle=lot_207_cale1
cale_de_yourte -14705.3 11657.6 357 y=54.80 sol=garder cle=lot_209_cale1
cale_de_yourte -14714.5 11647.5 312 y=54.80 sol=garder cle=lot_209_cale2
cale_de_yourte -14723.6 11637.3 267 y=54.80 sol=garder cle=lot_209_cale3
cale_de_yourte -14689.9 11663.9 273 y=55.28 sol=garder cle=lot_210_cale1
cale_de_yourte -14659.2 11683.4 274 y=57.77 sol=garder cle=lot_211_cale1
cale_de_yourte -14642.3 11698.1 4 y=57.77 sol=garder cle=lot_211_cale2
cale_de_yourte -14650.7 11690.7 319 y=57.77 sol=garder cle=lot_211_cale3
cale_de_yourte -14636.9 11754.3 344 y=55.45 sol=garder cle=lot_212_cale1
cale_de_yourte -14641.5 11746.1 325.6 y=55.45 sol=garder cle=lot_212_cale2
cale_de_yourte -14646.0 11737.8 299 y=55.45 sol=garder cle=lot_212_cale3
cale_de_yourte -14650.6 11729.5 272.4 y=55.45 sol=garder cle=lot_212_cale4
cale_de_yourte -14614.4 11815.2 333 y=49.15 sol=garder cle=lot_214_cale1
cale_de_yourte -14620.1 11862.9 322 y=47.76 sol=garder cle=lot_215_cale1
cale_de_yourte -14606.6 11861.3 7 y=47.76 sol=garder cle=lot_215_cale2
cale_de_yourte -14621.2 11853.6 303.6 y=47.76 sol=garder cle=lot_215_cale3
cale_de_yourte -14622.4 11844.2 277 y=47.76 sol=garder cle=lot_215_cale4
cale_de_yourte -14621.8 11922.6 294 y=42.05 sol=garder cle=lot_217_cale1
cale_de_yourte -14613.4 11925.8 339 y=42.05 sol=garder cle=lot_217_cale2
cale_de_yourte -14605.0 11929.1 24 y=42.05 sol=garder cle=lot_217_cale3
cale_de_yourte -14619.0 11915.3 249 y=42.05 sol=garder cle=lot_217_cale4
cale_de_yourte -14689.1 12037.0 283 y=33.90 sol=garder cle=lot_220_cale1
cale_de_yourte -15341.1 11999.9 75 y=27.20 sol=garder cle=lot_240_cale1
cale_de_yourte -15348.0 11987.9 120 y=27.20 sol=garder cle=lot_240_cale2
cale_de_yourte -15354.9 11975.9 165 y=27.20 sol=garder cle=lot_240_cale3
cale_de_yourte -15351.6 12006.0 30 y=27.20 sol=garder cle=lot_240_cale4
cale_de_yourte -15374.9 11934.3 74 y=27.24 sol=garder cle=lot_242_cale1
cale_de_yourte -15380.3 11924.5 119 y=27.24 sol=garder cle=lot_242_cale2
cale_de_yourte -15463.1 11675.5 116 y=25.87 sol=garder cle=lot_248_cale1
cale_de_yourte -15475.1 11646.3 68 y=27.43 sol=garder cle=lot_249_cale1
cale_de_yourte -15480.5 11633.5 113 y=27.43 sol=garder cle=lot_249_cale2
cale_de_yourte -15485.9 11620.8 158 y=27.43 sol=garder cle=lot_249_cale3
cale_de_yourte -15486.3 11651.0 23 y=27.43 sol=garder cle=lot_249_cale4
cale_de_yourte -15506.6 11600.1 151 y=28.01 sol=garder cle=lot_250_cale1
cale_de_yourte -15504.5 11607.6 106 y=28.01 sol=garder cle=lot_250_cale2
cale_de_yourte -15502.3 11615.2 61 y=28.01 sol=garder cle=lot_250_cale3
cale_de_yourte -15148.3 11313.5 302 y=35.50 sol=garder cle=lot_264_cale1
cale_de_yourte -15145.6 11301.6 257 y=35.50 sol=garder cle=lot_264_cale2
cale_de_yourte -15142.8 11289.8 212 y=35.50 sol=garder cle=lot_264_cale3
cale_de_yourte -15134.8 11316.6 347 y=35.50 sol=garder cle=lot_264_cale4
cale_de_yourte -15102.2 11315.1 309 y=39.25 sol=garder cle=lot_265_cale1
cale_de_yourte -15101.2 11306.2 264 y=39.25 sol=garder cle=lot_265_cale2
cale_de_yourte -15100.3 11297.3 219 y=39.25 sol=garder cle=lot_265_cale3
cale_de_yourte -15094.3 11315.9 354 y=39.25 sol=garder cle=lot_265_cale4
cale_de_yourte -14988.2 11341.3 303 y=48.56 sol=garder cle=lot_267_cale1
cale_de_yourte -14986.2 11332.0 231.4 y=48.56 sol=garder cle=lot_267_cale2
cale_de_yourte -14977.2 11343.7 348 y=48.56 sol=garder cle=lot_267_cale3
cale_de_yourte -14966.3 11346.0 33 y=48.56 sol=garder cle=lot_267_cale4
cale_de_yourte -14955.1 11359.2 303 y=51.37 sol=garder cle=lot_268_cale1
cale_de_yourte -14953.2 11350.5 258 y=51.37 sol=garder cle=lot_268_cale2
cale_de_yourte -14947.4 11360.9 348 y=51.37 sol=garder cle=lot_268_cale3
cale_de_yourte -14951.3 11341.7 213 y=51.37 sol=garder cle=lot_268_cale4
cale_de_yourte -14922.7 11364.7 288 y=52.30 sol=garder cle=lot_269_cale1
cale_de_yourte -14851.7 11409.2 299 y=59.00 sol=garder cle=lot_271_cale1
cale_de_yourte -14849.2 11400.5 254 y=59.00 sol=garder cle=lot_271_cale2
cale_de_yourte -14844.6 11411.2 317.4 y=59.00 sol=garder cle=lot_271_cale3
cale_de_yourte -14846.7 11391.7 209 y=59.00 sol=garder cle=lot_271_cale4
cale_de_yourte -14809.6 11435.5 303 y=62.82 sol=garder cle=lot_272_cale1
cale_de_yourte -14800.4 11437.5 321.4 y=62.82 sol=garder cle=lot_272_cale2
cale_de_yourte -14806.8 11422.2 258 y=62.82 sol=garder cle=lot_272_cale3
cale_de_yourte -14791.2 11439.5 348 y=62.82 sol=garder cle=lot_272_cale4
cale_de_yourte -14755.8 11439.7 298 y=65.80 sol=garder cle=lot_273_cale1
cale_de_yourte -14745.1 11443.0 343 y=65.80 sol=garder cle=lot_273_cale2
cale_de_yourte -14753.0 11430.5 226.4 y=65.80 sol=garder cle=lot_273_cale3
cale_de_yourte -14734.3 11446.3 28 y=65.80 sol=garder cle=lot_273_cale4
cale_de_yourte -14727.6 11457.8 284 y=66.77 sol=garder cle=lot_274_cale1
cale_de_yourte -14720.2 11462.2 302.4 y=66.77 sol=garder cle=lot_274_cale2
cale_de_yourte -14722.8 11449.8 239 y=66.77 sol=garder cle=lot_274_cale3
cale_de_yourte -14712.8 11466.7 329 y=66.77 sol=garder cle=lot_274_cale4
cale_de_yourte -15028.0 11672.9 328 y=26.85 sol=garder cle=lot_276_cale1
cale_de_yourte -15058.8 11603.7 323 y=28.53 sol=garder cle=lot_277_cale1
cale_de_yourte -15060.1 11594.3 278 y=28.53 sol=garder cle=lot_277_cale2
cale_de_yourte -15051.0 11602.6 8 y=28.53 sol=garder cle=lot_277_cale3
cale_de_yourte -15061.4 11584.9 233 y=28.53 sol=garder cle=lot_277_cale4
cale_de_yourte -15059.3 11549.0 309 y=31.90 sol=garder cle=lot_278_cale1
cale_de_yourte -15058.1 11537.8 264 y=31.90 sol=garder cle=lot_278_cale2
cale_de_yourte -15049.8 11550.0 20.6 y=31.90 sol=garder cle=lot_278_cale3
cale_de_yourte -15057.0 11526.7 219 y=31.90 sol=garder cle=lot_278_cale4
cale_de_yourte -15064.1 11513.2 332 y=33.11 sol=garder cle=lot_279_cale1
cale_de_yourte -15066.8 11504.1 287 y=33.11 sol=garder cle=lot_279_cale2
cale_de_yourte -15056.5 11510.9 17 y=33.11 sol=garder cle=lot_279_cale3
cale_de_yourte -15069.6 11495.0 242 y=33.11 sol=garder cle=lot_279_cale4
cale_de_yourte -15082.4 11391.0 312 y=35.98 sol=garder cle=lot_280_cale1
cale_de_yourte -15081.9 11381.5 267 y=35.98 sol=garder cle=lot_280_cale2
cale_de_yourte -15081.4 11372.0 222 y=35.98 sol=garder cle=lot_280_cale3
cale_de_yourte -15067.8 11352.7 311 y=38.76 sol=garder cle=lot_281_cale1
cale_de_yourte -15067.3 11345.6 266 y=38.76 sol=garder cle=lot_281_cale2
cale_de_yourte -15083.4 11211.9 247 y=42.98 sol=garder cle=lot_282_cale1
cale_de_yourte -15079.8 11220.7 292 y=42.98 sol=garder cle=lot_282_cale2
cale_de_yourte -15076.1 11208.9 202 y=42.98 sol=garder cle=lot_282_cale3
cale_de_yourte -15076.3 11229.5 337 y=42.98 sol=garder cle=lot_282_cale4
cale_de_yourte -15087.2 11176.3 308.6 y=43.56 sol=garder cle=lot_283_cale1
cale_de_yourte -15089.6 11165.3 255.4 y=43.56 sol=garder cle=lot_283_cale2
cale_de_yourte -15084.5 11158.5 192 y=43.56 sol=garder cle=lot_283_cale3
cale_de_yourte -15079.8 11180.4 12 y=43.56 sol=garder cle=lot_283_cale4
cale_de_yourte -15005.4 11585.3 318 y=32.10 sol=garder cle=lot_284_cale1
cale_de_yourte -15026.4 11384.4 314 y=43.05 sol=garder cle=lot_285_cale1
cale_de_yourte -15026.0 11363.7 242.4 y=43.05 sol=garder cle=lot_285_cale2
cale_de_yourte -15014.2 11384.7 359 y=43.05 sol=garder cle=lot_285_cale3
cale_de_yourte -15019.8 11356.9 205.6 y=43.05 sol=garder cle=lot_285_cale4
cale_de_yourte -15018.1 11247.8 324 y=48.35 sol=garder cle=lot_286_cale1
cale_de_yourte -15020.7 11231.1 252.4 y=48.35 sol=garder cle=lot_286_cale2
cale_de_yourte -15028.7 11201.3 327 y=49.90 sol=garder cle=lot_287_cale1
cale_de_yourte -15034.5 11174.2 237 y=49.90 sol=garder cle=lot_287_cale2
cale_de_yourte -15016.8 11198.8 12 y=49.90 sol=garder cle=lot_287_cale3
cale_de_yourte -15022.5 11171.7 192 y=49.90 sol=garder cle=lot_287_cale4
cale_de_yourte -15040.6 11161.0 309 y=46.85 sol=garder cle=lot_288_cale1
cale_de_yourte -15039.1 11146.8 219 y=46.85 sol=garder cle=lot_288_cale2
cale_de_yourte -15034.9 11133.2 298 y=49.08 sol=garder cle=lot_289_cale1
cale_de_yourte -15030.8 11119.6 226.4 y=49.08 sol=garder cle=lot_289_cale2
cale_de_yourte -15027.4 11135.5 343 y=49.08 sol=garder cle=lot_289_cale3
cale_de_yourte -15179.5 11639.0 299 y=23.67 sol=garder cle=lot_290_cale1
cale_de_yourte -15172.0 11641.1 344 y=23.67 sol=garder cle=lot_290_cale2
cale_de_yourte -15177.1 11630.3 254 y=23.67 sol=garder cle=lot_290_cale3
cale_de_yourte -15164.4 11643.3 29 y=23.67 sol=garder cle=lot_290_cale4
cale_de_yourte -15060.5 11678.1 275 y=25.67 sol=garder cle=lot_296_cale1
cale_de_yourte -15048.4 11688.2 5 y=25.67 sol=garder cle=lot_296_cale2
cale_de_yourte -15054.7 11671.2 230 y=25.67 sol=garder cle=lot_296_cale3
cale_de_yourte -14776.9 11993.0 274 y=30.00 sol=garder cle=lot_303_cale1
cale_de_yourte -14764.2 12004.1 345.6 y=30.00 sol=garder cle=lot_303_cale2
cale_de_yourte -14713.5 12080.1 346 y=31.62 sol=garder cle=lot_305_cale1
cale_de_yourte -14721.6 12066.6 256 y=31.62 sol=garder cle=lot_305_cale2
cale_de_yourte -14945.3 11879.8 289 y=25.83 sol=garder cle=lot_309_cale1
cale_de_yourte -14940.0 11868.8 244 y=25.83 sol=garder cle=lot_309_cale2
cale_de_yourte -14932.9 11885.8 334 y=25.83 sol=garder cle=lot_309_cale3
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Terrain }
assert(
	Workspace:Raycast(Vector3.new(-15000, 2500, 11750), Vector3.yAxis * -5000, sonde),
	"pas de terrain à Selvent : l'écrire d'abord (docs/reprise/branchement/selvent_pose.md)"
)

local ville = enfant(enfant(Workspace, "Carte", "Folder"), "Selvent", "Folder")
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
		poser({ dossier = "Selvent", bib = "ModelesSelvent", poses = table.concat(paquet, "\n") })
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

-- Couleur de clan sur la pièce « Bande » (bâtiment et intérieur).
lire(
	[[
lot_9 110 63 92
lot_12 110 63 92
lot_13 110 63 92
lot_14 110 63 92
lot_15 110 63 92
lot_16 201 139 74
lot_17 201 139 74
lot_18 201 139 74
lot_19 217 164 59
lot_20 217 164 59
lot_21 217 164 59
lot_22 165 67 47
lot_23 165 67 47
lot_24 165 67 47
lot_25 53 80 122
lot_26 53 80 122
lot_27 53 80 122
lot_28 53 80 122
lot_29 165 67 47
lot_30 165 67 47
lot_31 165 67 47
lot_32 217 164 59
lot_33 217 164 59
lot_34 217 164 59
lot_35 217 164 59
lot_36 111 122 58
lot_37 111 122 58
lot_38 111 122 58
lot_39 53 80 122
lot_40 53 80 122
lot_41 53 80 122
lot_42 201 139 74
lot_43 201 139 74
lot_44 201 139 74
lot_45 201 139 74
lot_46 111 122 58
lot_47 111 122 58
lot_48 111 122 58
lot_49 111 122 58
lot_50 76 140 138
lot_51 76 140 138
lot_52 76 140 138
lot_53 76 140 138
lot_54 110 63 92
lot_55 110 63 92
lot_56 110 63 92
lot_57 201 139 74
lot_58 201 139 74
lot_59 201 139 74
lot_60 201 139 74
lot_65 110 63 92
lot_68 201 139 74
lot_69 217 164 59
lot_70 217 164 59
lot_74 165 67 47
lot_75 165 67 47
lot_76 53 80 122
lot_77 53 80 122
lot_78 53 80 122
lot_79 53 80 122
lot_84 165 67 47
lot_85 165 67 47
lot_86 165 67 47
lot_87 165 67 47
lot_92 217 164 59
lot_95 111 122 58
lot_96 111 122 58
lot_100 53 80 122
lot_101 53 80 122
lot_103 201 139 74
lot_104 201 139 74
lot_105 201 139 74
lot_106 111 122 58
lot_107 111 122 58
lot_108 76 140 138
lot_109 76 140 138
lot_111 110 63 92
lot_112 110 63 92
lot_113 110 63 92
lot_115 201 139 74
lot_116 201 139 74
lot_161 110 63 92
lot_162 110 63 92
lot_163 110 63 92
lot_166 201 139 74
lot_167 201 139 74
lot_169 217 164 59
lot_170 217 164 59
lot_171 217 164 59
lot_172 217 164 59
lot_176 165 67 47
lot_177 165 67 47
lot_178 165 67 47
lot_179 165 67 47
lot_180 165 67 47
lot_181 53 80 122
lot_182 53 80 122
lot_183 53 80 122
lot_184 53 80 122
lot_191 165 67 47
lot_192 165 67 47
lot_193 165 67 47
lot_195 217 164 59
lot_196 217 164 59
lot_197 217 164 59
lot_198 217 164 59
lot_201 111 122 58
lot_202 111 122 58
lot_203 111 122 58
lot_204 201 139 74
lot_205 201 139 74
lot_208 53 80 122
lot_209 53 80 122
lot_210 53 80 122
lot_211 53 80 122
lot_213 201 139 74
lot_214 201 139 74
lot_215 201 139 74
lot_216 201 139 74
lot_217 201 139 74
lot_218 111 122 58
lot_219 111 122 58
lot_220 111 122 58
lot_221 111 122 58
lot_223 76 140 138
lot_224 76 140 138
lot_225 76 140 138
lot_227 110 63 92
lot_228 110 63 92
lot_229 110 63 92
lot_230 110 63 92
lot_231 53 80 122
lot_232 201 139 74
lot_233 201 139 74
lot_234 201 139 74
lot_235 201 139 74
lot_246 165 67 47
lot_267 111 122 58
lot_268 111 122 58
lot_269 111 122 58
lot_270 111 122 58
lot_276 201 139 74
lot_284 201 139 74
lot_285 111 122 58
lot_290 110 63 92
lot_291 110 63 92
lot_292 110 63 92
lot_299 217 164 59
lot_300 217 164 59
lot_301 217 164 59
lot_303 165 67 47
lot_305 111 122 58
lot_306 111 122 58
lot_307 111 122 58
lot_311 165 67 47
lot_312 165 67 47
lot_319 165 67 47
brise_1_gauche 110 63 92
brise_2_gauche 201 139 74
brise_2_droit 201 139 74
brise_3_milieu 217 164 59
brise_4_milieu 165 67 47
brise_5_gauche 53 80 122
brise_6_milieu 165 67 47
brise_6_gauche 165 67 47
brise_7_milieu 217 164 59
brise_7_gauche 217 164 59
brise_7_droit 217 164 59
brise_8_milieu 111 122 58
brise_8_gauche 111 122 58
brise_8_droit 111 122 58
brise_9_milieu 53 80 122
brise_9_gauche 53 80 122
brise_10_milieu 201 139 74
brise_10_gauche 201 139 74
brise_11_milieu 111 122 58
brise_11_droit 111 122 58
brise_12_milieu 76 140 138
brise_12_gauche 76 140 138
brise_13_milieu 110 63 92
brise_13_gauche 110 63 92
brise_14_droit 201 139 74
]],
	function(v)
		local m = ville:FindFirstChild(v[1])
		if not m then
			return
		end
		local teinte = Color3.fromRGB(tonumber(v[2]), tonumber(v[3]), tonumber(v[4]))
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Name == "Bande" then
				p.Color = teinte
			end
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

-- Marches de bois devant les portes, échelle de la tour.
local ouvrages = neuf("Ouvrages")
lire(
	[[
Marche -15015.92 26.27 11822.47 6 2.2 1.3 0
Marche -15015.92 25.76 11823.67 6 1.22 1.3 0
Marche -14984.89 25.83 11888.22 6 1.64 1.3 -172
Marche -14984.89 25.83 11888.22 6 1.64 1.3 -172
Marche -14648.04 75.25 11482.15 6 4.4 1.3 -133
Marche -14648.92 74.75 11481.33 6 3.41 1.3 -133
Marche -14649.8 74.25 11480.52 6 2.4 1.3 -133
Marche -14650.68 73.75 11479.7 6 1.4 1.3 -133
Marche -14894.1 31.41 11857.44 6 5.03 1.3 -37
Marche -14894.82 30.89 11858.4 6 4.08 1.3 -37
Marche -14895.55 30.36 11859.36 6 3.13 1.3 -37
Marche -14896.27 29.86 11860.31 6 2.13 1.3 -37
Marche -14896.99 29.37 11861.27 6 1.12 1.3 -37
Marche -15256.94 24.16 11974.91 6 0.91 1.3 129
Marche -14925.92 43.18 11576.49 6 5.17 1.3 -17
Marche -14926.27 42.63 11577.64 6 4.27 1.3 -17
Marche -14926.62 42.11 11578.78 6 3.32 1.3 -17
Marche -14926.97 41.6 11579.93 6 2.34 1.3 -17
Marche -14927.33 41.06 11581.08 6 1.42 1.3 -17
Marche -14966.61 37.27 11599.99 6 1.85 1.3 74
Marche -14906.87 42.72 11598.98 6 2.75 1.3 -53
Marche -14907.82 42.16 11599.7 6 1.88 1.3 -53
Marche -14908.78 41.59 11600.42 6 1.02 1.3 -53
Marche -14715.85 52.46 11723.41 6 4.48 1.3 -60
Marche -14716.89 51.93 11724.01 6 3.55 1.3 -60
Marche -14717.93 51.35 11724.61 6 2.69 1.3 -60
Marche -14718.97 50.77 11725.22 6 1.85 1.3 -60
Marche -14720.01 50.24 11725.82 6 0.92 1.3 -60
Marche -14729.62 46.64 11776.57 6 2.08 1.3 -163
Marche -14729.97 46.19 11775.42 6 0.98 1.3 -163
Marche -14760.8 48.31 11716.87 6 2.18 1.3 19
Marche -14760.41 47.76 11718.01 6 1.27 1.3 19
Marche -14836.89 29.39 12084.09 6 0.87 1.3 -148
Marche -15239.53 28.86 11429.94 6 0.88 1.3 -72
Marche -14946.69 50.99 11407.45 6 4.92 1.3 -21
Marche -14947.12 50.4 11408.57 6 4.1 1.3 -21
Marche -14947.55 49.86 11409.69 6 3.17 1.3 -21
Marche -14947.98 49.33 11410.81 6 2.25 1.3 -21
Marche -14948.41 48.76 11411.93 6 1.38 1.3 -21
Marche -14990.2 44.76 11427.55 6 3.08 1.3 59
Marche -14989.17 44.26 11428.17 6 2.08 1.3 59
Marche -14988.14 43.76 11428.79 6 1.08 1.3 59
Marche -14924.94 51.11 11429.68 6 3.78 1.3 -56
Marche -14925.94 50.56 11430.35 6 2.88 1.3 -56
Marche -14926.93 49.98 11431.03 6 2.04 1.3 -56
Marche -14927.92 49.4 11431.7 6 1.2 1.3 -56
Marche -14598.93 71.22 11596.46 6 4.8 1.3 -50
Marche -14599.85 70.69 11597.23 6 3.87 1.3 -50
Marche -14600.77 70.13 11598 6 2.98 1.3 -50
Marche -14601.69 69.57 11598.77 6 2.11 1.3 -50
Marche -14602.61 69.02 11599.55 6 1.19 1.3 -50
Marche -14603.51 66.25 11640.29 6 1.5 1.3 -135
Marche -14650.48 65.44 11599.69 6 2.28 1.3 49
Marche -14649.57 64.94 11600.48 6 1.27 1.3 49
Marche -14504.03 56.93 11836 6 4.01 1.3 -90
Marche -14505.23 56.4 11836 6 3.05 1.3 -90
Marche -14506.43 55.86 11836 6 2.13 1.3 -90
Marche -14507.63 55.35 11836 6 1.15 1.3 -90
Marche -14536.51 57.89 11806.96 6 4.07 1.3 5
Marche -14536.4 57.32 11808.15 6 3.21 1.3 5
Marche -14536.3 56.79 11809.35 6 2.28 1.3 5
Marche -14536.19 56.26 11810.54 6 1.33 1.3 5
Marche -14579.36 37.61 12078.2 6 0.84 1.3 -126
Marche -14593.41 38.84 12028.81 6 1.52 1.3 -22
Marche -14751.35 31.42 12189.41 6 0.8 1.3 -42
Marche -14995.21 29.91 12307.3 6 1.37 1.3 -177
Marche -15235.97 26.98 12249.82 6 0.95 1.3 154
Marche -15251.75 27.24 12227.63 6 1.02 1.3 109
Marche -15137.93 27.15 11611.41 6 1.4 1.3 14
Marche -15086.82 28.97 11599.1 6 1.42 1.3 2
Marche -14891.41 41.86 11646.05 6 3.92 1.3 -8
Marche -14891.58 41.33 11647.24 6 2.97 1.3 -8
Marche -14891.75 40.81 11648.43 6 2.02 1.3 -8
Marche -14891.91 40.28 11649.62 6 1.07 1.3 -8
Marche -14811.64 46.37 11682.8 6 2.49 1.3 -37
Marche -14812.36 45.83 11683.76 6 1.57 1.3 -37
Marche -14743.62 42.6 11822.27 6 2.85 1.3 -88
Marche -14744.82 42.07 11822.31 6 1.9 1.3 -88
Marche -14746.02 41.55 11822.36 6 0.94 1.3 -88
Marche -14746.16 38.95 11870.68 6 2.59 1.3 -100
Marche -14747.34 38.41 11870.48 6 1.66 1.3 -100
Marche -14757.62 35.97 11916.52 6 1.79 1.3 -105
Marche -14758.78 35.44 11916.21 6 0.87 1.3 -105
Marche -14776.91 33.24 11956.89 6 2.32 1.3 -112
Marche -14778.02 32.71 11956.44 6 1.38 1.3 -112
Marche -15305.22 24.34 11938.51 6 1.33 1.3 124
Marche -15316.31 24.26 11897.36 6 1.48 1.3 118
Marche -15356.14 26.16 11828.18 6 1.28 1.3 123
Marche -15368.91 25.56 11787.59 6 1.97 1.3 112
Marche -15367.8 25.04 11787.14 6 1.03 1.3 112
Marche -15380.99 25.04 11740.66 6 1.68 1.3 113
Marche -15383.01 24.74 11707.22 6 1.48 1.3 105
Marche -15191.62 30.53 11426.12 6 0.9 1.3 7
Marche -15137.71 34.08 11408.67 6 2.11 1.3 -5
Marche -15137.82 33.57 11409.86 6 1.14 1.3 -5
Marche -15090.93 36.93 11422.06 6 1.51 1.3 -13
Marche -14932.02 47.45 11472.7 6 2.81 1.3 -26
Marche -14932.54 46.88 11473.77 6 1.95 1.3 -26
Marche -14933.07 46.37 11474.85 6 0.98 1.3 -26
Marche -14893.76 51.69 11485.84 6 4.93 1.3 -31
Marche -14894.37 51.09 11486.87 6 4.12 1.3 -31
Marche -14894.99 50.56 11487.9 6 3.18 1.3 -31
Marche -14895.61 49.97 11488.93 6 2.35 1.3 -31
Marche -14896.23 49.4 11489.95 6 1.5 1.3 -31
Marche -14851.5 54.25 11501.42 6 3.15 1.3 -22
Marche -14851.95 53.71 11502.53 6 2.22 1.3 -22
Marche -14852.4 53.14 11503.64 6 1.35 1.3 -22
Marche -14810.97 56.77 11518.31 6 3.55 1.3 -14
Marche -14811.26 56.19 11519.47 6 2.72 1.3 -14
Marche -14811.55 55.65 11520.64 6 1.8 1.3 -14
Marche -14811.84 55.11 11521.8 6 0.88 1.3 -14
Marche -14784.6 57.75 11536.52 6 3.3 1.3 -22
Marche -14785.05 57.18 11537.63 6 2.45 1.3 -22
Marche -14785.5 56.65 11538.74 6 1.5 1.3 -22
Marche -14694.74 62.55 11587.2 6 2.1 1.3 -39
Marche -14695.49 62.03 11588.13 6 1.13 1.3 -39
Marche -14589.89 64.88 11682.22 6 2.67 1.3 -75
Marche -14591.05 64.34 11682.54 6 1.74 1.3 -75
Marche -14575.37 61.97 11728.28 6 3.1 1.3 -57
Marche -14576.38 61.43 11728.93 6 2.19 1.3 -57
Marche -14577.39 60.85 11729.59 6 1.35 1.3 -57
Marche -14571.02 58.4 11770.64 6 2.11 1.3 -75
Marche -14572.18 57.83 11770.96 6 1.25 1.3 -75
Marche -14561.65 48.08 11896.07 6 1.71 1.3 -116
Marche -14572.22 44.6 11935.73 6 1.7 1.3 -100
Marche -14583.05 42.1 11973.55 6 1.4 1.3 -107
Marche -15272.81 26.78 12158.16 6 0.9 1.3 157
Marche -15306.81 27.75 12131.82 6 1 1.3 148
Marche -15342.67 29.18 12098.71 6 1.71 1.3 142
Marche -15546.75 30.36 11578.39 6 0.93 1.3 79
Marche -15547.31 29.16 11530.67 6 1.69 1.3 88
Marche -15530.75 27.18 11487.57 6 1.4 1.3 71
Marche -15299.75 29.66 11272.71 6 0.91 1.3 21
Marche -15207.99 34.19 11257.18 6 1.58 1.3 16
Marche -15165.77 36.41 11251.07 6 1.09 1.3 1
Marche -15127.99 38.68 11261.13 6 2.12 1.3 -6
Marche -15128.12 38.13 11262.32 6 1.21 1.3 -6
Marche -15081.33 44.41 11261.04 6 3.22 1.3 -27
Marche -15081.88 43.9 11262.11 6 2.24 1.3 -27
Marche -15082.42 43.32 11263.18 6 1.4 1.3 -27
Marche -15014.33 49.08 11280.32 6 3.37 1.3 -30
Marche -15014.93 48.56 11281.36 6 2.4 1.3 -30
Marche -15015.53 47.94 11282.4 6 1.63 1.3 -30
Marche -14974.09 51.83 11300.22 6 3.14 1.3 -12
Marche -14974.34 51.32 11301.39 6 2.16 1.3 -12
Marche -14974.59 50.81 11302.56 6 1.18 1.3 -12
Marche -14939.62 56.06 11311.4 6 3.31 1.3 -35
Marche -14940.31 55.48 11312.38 6 2.46 1.3 -35
Marche -14941 54.97 11313.37 6 1.49 1.3 -35
Marche -14892.72 60.32 11321.28 6 3.36 1.3 -11
Marche -14892.95 59.8 11322.46 6 2.4 1.3 -11
Marche -14893.18 59.23 11323.64 6 1.54 1.3 -11
Marche -14852.2 62.12 11351.93 6 3.29 1.3 -10
Marche -14852.41 61.58 11353.11 6 2.36 1.3 -10
Marche -14852.62 61.04 11354.3 6 1.43 1.3 -10
Marche -14813.51 65.04 11369.96 6 2.81 1.3 -31
Marche -14814.13 64.47 11370.98 6 1.95 1.3 -31
Marche -14814.75 63.95 11372.01 6 1 1.3 -31
Marche -14770.77 69 11381.02 6 2.55 1.3 -10
Marche -14770.97 68.47 11382.2 6 1.59 1.3 -10
Marche -14740.31 71.17 11392.83 6 2.91 1.3 -23
Marche -14740.78 70.64 11393.94 6 1.95 1.3 -23
Marche -14741.24 70.09 11395.04 6 1.07 1.3 -23
Marche -14701.29 73.68 11412.78 6 2.94 1.3 -32
Marche -14701.93 73.13 11413.8 6 2.04 1.3 -32
Marche -14702.57 72.58 11414.81 6 1.15 1.3 -32
Marche -14665.56 75.41 11432.12 6 1.38 1.3 -22
Marche -14976.06 33.65 11647.72 6 1 1.3 164
Marche -14824.31 41.83 11729.46 6 1.47 1.3 136
Marche -15128 32.74 11449.29 6 0.98 1.3 175
Marche -15080.2 36.75 11458.99 6 1.8 1.3 169
Marche -14950.78 43.75 11498.54 6 1.44 1.3 170
Marche -14872.15 49.37 11528.2 6 1.02 1.3 170
Marche -14828.87 51.85 11557.75 6 1.76 1.3 149
Marche -14791.36 54.68 11559.73 6 1.05 1.3 156
Marche -14699.12 59.25 11633.66 6 1.5 1.3 132
Marche -14595.67 53.75 11798.76 6 1.2 1.3 108
Marche -14591.31 50.22 11840.38 6 1.38 1.3 97
Marche -14589.18 46.97 11887 6 1.25 1.3 83
Marche -14639.74 38.62 11988.22 6 1.06 1.3 78
Marche -15498.17 26.71 11535.98 6 0.88 1.3 -109
Marche -15255.86 30.34 11288.14 6 0.83 1.3 -169
Marche -15212.02 32.65 11296.84 6 1.1 1.3 -164
Marche -15128.44 37.51 11288.89 6 0.99 1.3 167
Marche -15064.44 43.44 11302.85 6 1.37 1.3 171
Marche -14973.73 50.46 11327.18 6 1.2 1.3 168
Marche -14831.28 61.2 11391.91 6 1.9 1.3 164
Marche -14784.65 65.39 11408.85 6 1.15 1.3 168
Marche -14702.59 71.21 11449.7 6 1.52 1.3 149
Marche -15009.89 34.35 11578.41 6 1.8 1.3 -87
Marche -15011.09 33.81 11578.48 6 0.88 1.3 -87
Marche -15030.24 43.7 11370.54 6 3.7 1.3 -91
Marche -15031.44 43.13 11370.52 6 2.85 1.3 -91
Marche -15032.64 42.59 11370.5 6 1.92 1.3 -91
Marche -15033.84 42.05 11370.48 6 1 1.3 -91
Marche -15023.91 49.09 11237.3 6 3.52 1.3 -81
Marche -15025.09 48.46 11237.49 6 2.77 1.3 -81
Marche -15026.28 47.9 11237.68 6 1.9 1.3 -81
Marche -15027.46 47.42 11237.86 6 0.86 1.3 -81
Marche -15035.59 50.26 11188.61 6 4.27 1.3 -78
Marche -15036.76 49.61 11188.86 6 3.57 1.3 -78
Marche -15037.94 48.99 11189.11 6 2.82 1.3 -78
Marche -15039.11 48.47 11189.36 6 1.85 1.3 -78
Marche -15040.28 47.97 11189.61 6 0.86 1.3 -78
Marche -15043.95 48.98 11153.47 6 2.05 1.3 -96
Marche -15045.15 48.38 11153.35 6 1.25 1.3 -96
Marche -15034.74 50.79 11123.3 6 3.48 1.3 -107
Marche -15035.88 50.15 11122.95 6 2.76 1.3 -107
Marche -15037.03 49.52 11122.6 6 2.03 1.3 -107
Marche -15038.18 48.97 11122.25 6 1.13 1.3 -107
Marche -15057.1 27.18 11686.31 6 1.18 1.3 -40
Marche -15179.16 26.84 11591.33 6 1.05 1.3 -22
Marche -14771.13 31.82 12003.48 6 1.35 1.3 -41
Marche -14743.64 32.94 12037.94 6 1.41 1.3 -62
Marche -14721.1 33.17 12075.43 6 1.09 1.3 -59
Marche -14649.45 34.35 12146.81 6 1.3 1.3 -30
Marche -14608.94 34.88 12172.15 6 1.45 1.3 -33
Marche -14558.66 34.95 12211.17 6 0.8 1.3 -63
Marche -14889.22 28.69 11902.86 6 0.79 1.3 132
Echelle -15011.11 73.45 11322.09 2 40 2 158
]],
	function(v)
		local n = {}
		for i = 2, 8 do
			n[i] = tonumber(v[i])
		end
		local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		local bois = Color3.fromRGB(104, 78, 52)
		if v[1] == "Echelle" then
			local t = Instance.new("TrussPart")
			t.Name, t.Anchored, t.Size, t.CFrame =
				"Echelle", true, Vector3.new(n[5], n[6], n[7]), cadre
			t.Color, t.Parent = bois, ouvrages
		else
			piece(
				ouvrages,
				v[1],
				Vector3.new(n[5], n[6], n[7]),
				cadre,
				bois,
				Enum.Material.WoodPlanks
			)
		end
	end
)

-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = ServerStorage.ModelesSelvent, neuf("Arbres")
local absents = {}
lire(
	[[
Arbre_saule_tetard_02 -15434.4 32.2 12069.6 145 0.86
Arbre_saule_tetard_02 -15484.4 30.0 12623.6 230 1.07
Arbre_saule_tetard_02 -15483.7 31.8 12722.6 315 0.9
Arbre_saule_tetard_02 -15507.2 31.6 12556.7 275 0.94
Arbre_saule_tetard_02 -15483.6 31.5 12803.5 210 0.98
Arbre_saule_tetard_02 -15451.5 31.5 11988.5 175 0.98
Arbre_saule_tetard_02 -15515.1 31.3 12430.4 20 1.16
Arbre_saule_tetard_02 -15409.4 27.9 12314.0 125 0.93
Arbre_saule_tetard_02 -15420.9 30.7 12200.8 5 0.87
Arbre_saule_tetard_02 -15423.2 31.4 12140.6 90 0.97
acacia_parasol_a -14213.5 31.6 12541.1 205 1.06
acacia_parasol_a -14454.4 89.6 11055.5 235 1.1
acacia_parasol_a -15683.1 28.8 12872.5 55 1.03
acacia_parasol_a -14584.6 84.2 11357.8 315 1.17
acacia_parasol_a -14528.9 33.2 12677.3 105 0.95
acacia_parasol_a -14431.9 74.5 11657.0 25 1.16
acacia_parasol_a -14936.2 56.2 10966.7 180 1.19
acacia_parasol_a -14100.4 72.8 11653.1 300 0.94
acacia_parasol_a -15087.5 30.8 12513.1 135 1.1
acacia_parasol_a -14189.6 37.7 12200.6 120 1.1
acacia_parasol_a -14002.2 31.9 12885.2 35 1.12
acacia_parasol_a -14676.3 33.1 12717.8 115 0.93
acacia_parasol_a -15765.9 33.2 12687.2 35 1.04
acacia_parasol_a -15421.7 28.3 11179.2 60 0.93
acacia_parasol_a -15329.7 30.4 12313.5 55 0.91
acacia_parasol_a -15025.1 31.0 12834.7 250 1.12
acacia_parasol_a -14660.3 33.4 12295.0 320 1.05
acacia_parasol_a -14018.6 86.5 11434.8 140 0.86
acacia_parasol_a -15662.8 36.2 11015.7 255 1.14
acacia_parasol_a -14102.9 40.9 12100.1 35 0.93
acacia_parasol_a -15032.2 31.6 12662.6 230 1.03
acacia_parasol_a -14475.2 83.6 11493.7 335 1.16
acacia_parasol_a -14583.4 33.9 12456.8 60 1.14
acacia_parasol_a -15601.7 32.7 12021.5 150 1.06
acacia_parasol_a -14336.4 91.8 11260.8 325 0.93
acacia_parasol_a -15403.7 32.7 11044.4 85 0.94
acacia_parasol_a -14372.3 35.5 12307.1 345 1.03
acacia_parasol_a -14482.7 38.6 12095.6 245 1.03
acacia_parasol_a -15584.7 27.9 11245.6 275 1.12
acacia_parasol_a -15262.5 34.5 11085.0 235 0.87
acacia_parasol_a -14026.4 37.7 12193.4 35 1.06
acacia_parasol_a -15545.0 31.0 12819.9 200 1.09
acacia_parasol_a -15736.9 34.9 12498.1 145 0.88
acacia_parasol_a -14085.1 54.6 11873.9 120 1.02
acacia_parasol_a -15144.4 30.9 12896.9 195 0.98
acacia_parasol_a -14194.9 31.9 12860.1 220 1.07
acacia_parasol_a -14036.7 32.9 12485.4 160 0.91
acacia_parasol_a -14040.5 91.7 11067.7 265 0.86
acacia_parasol_a -15651.0 31.6 12399.7 130 1.18
acacia_parasol_a -14899.2 34.0 12620.0 260 1
acacia_parasol_a -15714.2 31.3 11428.6 265 1.02
acacia_parasol_a -15231.4 29.2 12471.1 290 1.08
acacia_parasol_a -15744.9 32.3 12027.3 335 0.88
acacia_parasol_a -15759.4 36.2 12249.1 245 0.96
acacia_parasol_a -15167.6 39.0 10903.5 25 1.07
acacia_parasol_a -14737.3 72.9 10930.6 235 0.96
acacia_parasol_a -14851.4 32.6 12749.2 45 1.06
acacia_parasol_a -15757.4 28.6 11243.2 190 1.03
acacia_parasol_a -14434.6 33.0 12525.0 115 0.91
acacia_parasol_a -15703.7 44.2 10902.9 325 1.14
acacia_parasol_a -15380.8 27.9 12488.7 325 1.19
acacia_parasol_a -14211.5 60.5 11800.2 50 1.1
acacia_parasol_a -14634.7 83.1 11046.9 295 1.05
acacia_parasol_a -14726.3 32.4 12833.5 145 1.12
acacia_parasol_a -15136.7 40.5 11107.0 135 1.15
acacia_parasol_a -14480.9 91.9 11289.7 15 1.08
acacia_parasol_a -15547.6 30.0 12663.0 45 1.1
acacia_parasol_a -15593.3 31.7 11616.0 305 0.91
acacia_parasol_a -15551.4 31.0 12482.5 55 0.87
acacia_parasol_a -15482.0 37.6 10906.5 230 1.16
acacia_parasol_a -15614.4 31.9 12215.0 300 0.96
acacia_parasol_a -14617.8 86.3 11238.2 145 1
acacia_parasol_a -15789.9 39.0 11005.6 90 1.06
acacia_parasol_a -14530.4 34.4 12316.9 240 0.96
acacia_parasol_a -14839.4 68.9 11067.5 315 0.99
acacia_parasol_a -14064.2 90.9 11309.3 105 0.97
acacia_parasol_a -15442.9 30.2 12889.6 310 0.87
acacia_parasol_a -15303.1 36.6 10933.7 305 1.01
acacia_parasol_a -14313.1 69.4 11733.0 60 0.99
acacia_parasol_a -14264.7 33.1 12411.4 335 1.13
acacia_parasol_a -14337.3 31.1 12766.7 50 0.93
acacia_parasol_a -15581.4 26.2 11416.6 335 1.04
acacia_parasol_a -14942.1 33.1 12495.9 220 1.16
acacia_parasol_a -15748.1 30.9 11750.7 115 1.14
acacia_parasol_a -14376.0 48.4 11975.8 60 0.97
acacia_parasol_a -15658.1 30.8 11143.3 30 1.15
acacia_parasol_a -14358.9 87.0 10939.7 145 0.96
acacia_parasol_a -14226.2 92.0 11209.7 190 0.86
acacia_parasol_a -15272.4 31.4 11228.5 325 0.94
acacia_parasol_a -14797.7 32.7 12364.6 65 1.18
acacia_parasol_a -15799.2 31.8 12820.2 330 1.19
acacia_parasol_a -14001.4 34.1 12352.4 25 0.95
acacia_parasol_a -14377.6 31.2 12891.7 125 1.06
acacia_parasol_a -15442.1 27.9 11311.8 355 1.12
acacia_parasol_a -14011.9 91.7 10936.3 135 1.06
acacia_parasol_a -15073.2 45.9 10987.1 220 1.06
acacia_parasol_a -15780.6 38.0 12373.5 325 0.87
acacia_parasol_a -14532.5 90.4 11149.8 175 0.99
acacia_parasol_d -14107.7 91.9 11177.2 220 1.05
acacia_parasol_d -14216.5 91.7 11081.4 310 1
acacia_parasol_d -14186.4 88.4 11384.7 265 1.06
acacia_parasol_d -14413.4 59.2 11833.5 310 0.85
acacia_parasol_d -15696.2 31.2 11896.3 330 0.87
acacia_parasol_d -14819.3 34.3 12487.2 225 1.02
acacia_parasol_d -15324.5 29.8 12730.9 220 0.93
acacia_parasol_d -14733.0 78.8 11179.4 85 0.96
acacia_parasol_d -14537.9 83.0 10945.7 280 0.99
acacia_parasol_d -14921.7 59.9 11169.8 5 1.18
acacia_parasol_d -14119.3 35.2 12311.5 315 0.89
acacia_parasol_d -14324.1 85.1 11502.0 330 1.06
acacia_parasol_d -14501.8 31.0 12881.9 10 0.89
acacia_parasol_d -14197.0 78.5 11574.9 65 1.18
acacia_parasol_d -15160.8 30.0 12636.2 75 0.95
acacia_parasol_d -14231.8 43.2 12066.2 300 0.88
acacia_parasol_d -14690.3 34.6 12544.2 350 1.05
acacia_parasol_d -14304.2 31.5 12638.1 355 1.04
acacia_parasol_d -15525.6 32.5 11050.9 135 1.02
acacia_parasol_d -14229.3 51.0 11932.9 220 1.14
acacia_parasol_d -14149.9 91.5 10964.7 225 1.11
acacia_parasol_d -15527.7 30.2 12345.2 150 0.93
acacia_parasol_d -15659.2 29.0 12612.2 20 0.95
acacia_parasol_d -15250.1 32.0 12826.9 80 1.02
acacia_parasol_d -14353.7 91.6 11124.5 320 0.96
acacia_parasol_d -14344.0 38.5 12156.6 315 0.9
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

-- Repères invisibles : services, habitants, points du chapitre 4.
local reperes = neuf("Reperes")
lire(
	[[
coffre -14892.75 29.59 11867.06 -137.5
marche -14899.66 29.35 11874.32 -137.5
passeur -15251.68 23.75 11955.09 129.18
poste -14998.14 48.5 11308.45 -0.18
porte_maitre -14653.67 73.78 11476.9 227
porte_auberge -15083.67 27.15 11683.67 135
porte_halle -14899.46 29.56 11864.55 323
porte_ecurie -15251.58 24.12 11970.56 129
porte_hospice -14848.39 30.5 11927.69 122
porte_garde -15006.14 47.83 11306.98 158
porte_porte_fermee -15336.62 26.27 11563.24 247
Khane_Ouldane -14649.3 75.47 11458.8 0
Dresseur_Baïrek -15251.3 24.1 11970.4 0
Conteuse_Soliya -15115.4 23.12 11899.4 0
aubergiste -15081.9 27.3 11681.9 0
marchande_de_selles -14894 29.67 11868.6 0
guérisseur -14847.9 30.52 11927.4 0
sonneur_de_corne -15001.6 48.1 11308.5 0
enfants_aux_seaux -15197.5 23.8 11768.4 0
arrivée_du_passeur -15254.7 23.73 11955.1 0
c4_chariot_1 -15010 50.8 10950 0
c4_chariot_2 -15009 47.97 11300 0
c4_chariot_3 -15090 29.65 11560 0
c4_chariot_4 -15170 24.25 11720 0
c4_puits_de_selvent -15217 24.07 11779 0
c4_voile_du_feu_1 -14619 76.22 11470 0
c4_voile_du_feu_2 -14624 75.7 11474 0
c4_voile_du_feu_3 -14629 75.1 11485 0
c4_enclume_du_vent -14632 75.35 11470 0
c4_colline_du_vent -14655 74.32 11470 0
c4_traces_1 -15420 32.25 12080 0
c4_traces_2 -15390 31.8 12190 0
c4_traces_3 -15365 31.96 12320 0
c4_herbe_haute -15340 32 12440 0
c4_monture_sauvage -15325 31.77 12458 0
c4_ronde_de_selvent -15010 26.17 11815 0
c4_banc_des_invites -14975 28.59 11800 0
c4_tambour_du_clan -15005 25.15 11862 0
c4_tapis_du_serment -14987 25.5 11872 0
c4_selvent_khane -14649 75.47 11459 0
c4_selvent_dresseur -15251 24.1 11970 0
c4_selvent_enfant -15197 23.77 11768 0
c4_selvent_envoye -15120 23.3 11800 0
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

-- Rues et Rond du Serment : terre battue. Seule la matière des cases de surface change ; l'ancienne est gardée.
if ORDRE_RUES and not ville:FindFirstChild("Sol") then
	local dossier = enfant(ville, "Sol", "Folder")
	-- Numéro de la matière Ground, lu sur un cube écrit tout en bas puis remis comme avant.
	local coin = Vector3.new(-15000, -480, 11750)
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
18 -15037 11922 -15056 11921 -15076 11916 -15095 11907 -15112 11896 -15129 11881 -15144 11865 -15159 11845 -15173 11823 -15185 11797 -15193 11768 -15195 11737 -15190 11705 -15178 11674 -15158 11648 -15132 11629 -15103 11616 -15072 11612 -15041 11613 -15013 11619 -14986 11627 -14878 11663 -14847 11678 -14817 11700 -14790 11729 -14769 11764 -14758 11805 -14756 11847 -14764 11889 -14781 11929 -14804 11965 -14832 11996 -14865 12023 -14900 12045 -14938 12062 -14979 12074 -15021 12079 -15063 12077 -15105 12068 -15145 12051 -15182 12027 -15216 11999 -15248 11967 -15277 11931 -15305 11891 -15331 11846 -15353 11794 -15367 11736 -15371 11674 -15361 11611 -15336 11552 -15296 11501 -15244 11464 -15185 11443 -15124 11436 -15065 11443 -15010 11458 -14821 11533 -14770 11555 -14717 11584 -14667 11624 -14623 11676 -14591 11738 -14574 11808 -14574 11880 -14590 11951 -14621 12017 -14663 12074 -14713 12124 -14768 12165 -14828 12197 -14891 12221 -14957 12235 -15023 12239 -15090 12231 -15154 12212 -15214 12183 -15268 12145 -15317 12100 -15363 12050 -15391 11996 -15411 11935 -15431 11868 -15461 11791 -15491 11706 -15541 11614 -15526 11521 -15488 11433 -15429 11359 -15352 11305 -15265 11274 -15174 11266 -15087 11277 -15008 11301 -14734 11414 -14662 11447
18 -15031 11887 -15037 11922
20 -14998 11770 -15002 11672 -15022 11605 -15026 11577 -15027 11521 -15045 11468 -15050 11441 -15034 11259 -15038 11232 -15055 11178 -15058 11151 -15045 11082 -15040 11026 -15032 10999 -14996 10908 -14955 10835 -14935 10753 -14921 10729 -14864 10667 -14821 10613 -14811 10597
12 -14998 11770 -14999 11742 -15007 11730 -15067 11694 -15136 11625 -15160 11610 -15224 11583 -15276 11536 -15299 11520 -15399 11469 -15464 11442 -15525 11409 -15606 11388 -15630 11374 -15687 11334 -15742 11308
10 -14998 11770 -14943 11833 -14887 11875 -14867 11895 -14830 11954 -14781 12004 -14744 12064 -14718 12096 -14658 12154 -14598 12191 -14577 12209 -14561 12232 -14541 12269 -14524 12291 -14444 12369 -14390 12414 -14342 12465 -14275 12515 -14257 12537 -14230 12586 -14213 12608 -14142 12676 -14087 12719 -14070 12741 -14050 12779
12 -15174 11820 -15201 11830 -15221 11835 -15340 11848 -15368 11853 -15530 11900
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
	local rx, rz, rr = table.unpack(string.split("-15016 11800 95", " "))
	rx, rz, rr = tonumber(rx), tonumber(rz), tonumber(rr)
	toucher(rx - rr - 6, rx + rr + 6, rz - rr - 6, rz + rr + 6)

	for _, bloc in blocs do
		local cases, mini, maxi = {}, math.huge, -math.huge
		for a = 1, BLOC do
			cases[a] = {}
			for b = 1, BLOC do
				local x, z = bloc[1] + (a - 0.5) * VOXEL, bloc[2] + (b - 0.5) * VOXEL
				local grain = math.noise(x * 0.07, z * 0.07, 3.1) * 3 -- bord irrégulier
				local peint = (x - rx) ^ 2 + (z - rz) ^ 2 < (rr + grain) ^ 2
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
	string.format("Selvent posée : %d modèles neufs, %d s", faits, os.clock() - depart)
for nom in absents do
	rapport ..= " ; arbre absent de la bibliothèque : " .. nom
end
return rapport
