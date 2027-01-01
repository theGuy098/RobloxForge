-- Écrit par tools/carte/croquevase_ville.py : ne pas retoucher à la main. Aucun terrain modifié (sol=garder).
-- En Edit, après la Fabrique (bib = "ModelesCroquevase"). Relançable : remplace Workspace.Carte.Croquevase.
local function lire(t, f)
	for ligne in string.gmatch(t, "[^\n]+") do
		f(string.split(ligne, " "))
	end
end
local Carte = workspace:FindFirstChild("Carte")
local vieux = Carte and Carte:FindFirstChild("Croquevase")
if vieux then
	vieux:Destroy()
end
local rapport = require(game.ServerStorage._Outils_carte.Poseur:Clone())({
	dossier = "Croquevase",
	bib = "ModelesCroquevase",
	poses = [[
souche_noyee 17436.0 16634.0 90 y=25.0 sol=garder cle=lot_1
auberge_croquevase 17582.9 16411.2 9 y=23.5 sol=garder cle=lot_2
halle_aux_remedes 17606.9 16762.9 168 y=19.9 sol=garder cle=lot_3
officine_ysme 17870.0 16600.0 266 y=18.2 sol=garder cle=lot_4
tour_aux_roseaux 17833.2 16454.8 53 y=18.3 sol=garder cle=lot_5
forge_croquevase 17351.3 16443.9 18 y=28.6 sol=garder cle=lot_6
embarcadere_passeur 17686.9 16441.1 32 y=20.2 sol=garder cle=lot_7
poste_de_la_levee 17257.5 16506.5 60 y=29.2 sol=garder cle=lot_8
maison_des_draps 17823.2 16414.9 267 y=19.0 sol=garder cle=lot_9
maison_sans_pont 18143.5 16596.1 270 y=26.8 sol=garder cle=lot_10
croquevase_maison_champignon 17660.4 16329.7 222 y=21.6 sol=garder cle=lot_11
croquevase_maison_penchee 17682.4 16306.3 224 y=21.4 sol=garder cle=lot_12
croquevase_maison_vannier 17704.8 16281.5 222 y=21.3 sol=garder cle=lot_13
croquevase_maison_champignon 17730.7 16264.5 203 y=20.8 sol=garder cle=lot_14
croquevase_maison_barque 17761.8 16288.1 110 y=20.3 sol=garder cle=lot_15
croquevase_maison_penchee 17769.9 16320.7 101 y=19.4 sol=garder cle=lot_16
croquevase_maison_noyee 17737.4 16321.9 1 y=20.2 sol=garder cle=lot_17
croquevase_maison_anguilles 17735.4 16762.0 183 y=17.6 sol=garder cle=lot_18
croquevase_sechoir 17770.3 16745.7 207 y=17.6 sol=garder cle=lot_19
croquevase_maison_champignon 17778.3 16769.0 103 y=17.5 sol=garder cle=lot_20
croquevase_maison_double 17749.0 16797.1 37 y=17.6 sol=garder cle=lot_21
cabane_marais_pilotis 17717.0 16813.5 33 y=17.7 sol=garder cle=lot_22
croquevase_maison_penchee 17706.7 16781.8 287 y=17.7 sol=garder cle=lot_23
croquevase_maison_equerre 17834.2 16285.7 292 y=20.2 sol=garder cle=lot_24
croquevase_maison_pilotis 17815.9 16249.5 291 y=20.7 sol=garder cle=lot_25
croquevase_maison_champignon 17839.0 16226.4 179 y=21.1 sol=garder cle=lot_26
croquevase_maison_alambic 17868.3 16232.6 170 y=21.2 sol=garder cle=lot_27
croquevase_maison_pilotis 17904.7 16233.6 176 y=21.7 sol=garder cle=lot_28
croquevase_maison_noyee 17886.7 16266.6 50 y=21.3 sol=garder cle=lot_29
croquevase_sechoir 17863.9 16559.8 164 y=18.1 sol=garder cle=lot_30
croquevase_maison_champignon 17905.3 16584.6 154 y=18.3 sol=garder cle=lot_31
croquevase_maison_tourbier 17917.3 16618.3 109 y=18.2 sol=garder cle=lot_32
croquevase_maison_barque 17886.6 16638.0 8 y=17.9 sol=garder cle=lot_33
croquevase_hangar_barque 17642.6 16398.5 190 y=21.2 sol=garder cle=lot_34
croquevase_maison_anguilles 17669.6 16395.9 189 y=20.6 sol=garder cle=lot_35
croquevase_maison_galerie 17708.0 16395.5 182 y=19.9 sol=garder cle=lot_36
croquevase_maison_alambic 17743.4 16389.9 183 y=19.3 sol=garder cle=lot_37
croquevase_hangar_barque 17749.7 16420.2 80 y=18.9 sol=garder cle=lot_38
croquevase_maison_vannier 17660.8 16478.3 47 y=20.0 sol=garder cle=lot_39
croquevase_maison_souche 17823.4 16373.5 267 y=19.3 sol=garder cle=lot_40
cabane_marais_pilotis 17851.0 16370.4 166 y=19.7 sol=garder cle=lot_41
croquevase_maison_penchee 17873.4 16393.0 129 y=19.5 sol=garder cle=lot_42
croquevase_maison_anguilles 17835.0 16841.7 144 y=17.5 sol=garder cle=lot_43
croquevase_sechoir 17844.7 16876.3 80 y=17.5 sol=garder cle=lot_44
croquevase_maison_double 17831.8 16912.1 82 y=17.5 sol=garder cle=lot_45
croquevase_maison_anguilles 17826.4 16953.4 77 y=17.5 sol=garder cle=lot_46
croquevase_maison_champignon 17797.9 16935.2 315 y=17.5 sol=garder cle=lot_47
croquevase_maison_equerre 17774.8 16906.0 316 y=17.5 sol=garder cle=lot_48
croquevase_sechoir 17747.1 16886.7 306 y=17.5 sol=garder cle=lot_49
croquevase_maison_tourbier 17767.0 16865.2 208 y=17.5 sol=garder cle=lot_50
croquevase_maison_vannier 17795.3 16844.5 212 y=17.5 sol=garder cle=lot_51
croquevase_maison_barque 17949.4 16856.3 131 y=17.5 sol=garder cle=lot_52
croquevase_hangar_barque 17959.6 16888.6 97 y=17.5 sol=garder cle=lot_53
croquevase_maison_haute 17966.1 16914.7 101 y=17.5 sol=garder cle=lot_54
croquevase_maison_barque 17935.3 16963.2 30 y=17.5 sol=garder cle=lot_56
croquevase_maison_champignon 17897.0 16972.0 344 y=17.5 sol=garder cle=lot_57
croquevase_hangar_barque 17896.0 16944.6 265 y=17.5 sol=garder cle=lot_58
croquevase_maison_galerie 17901.6 16914.3 257 y=17.5 sol=garder cle=lot_59
croquevase_maison_equerre 17911.0 16874.7 262 y=17.5 sol=garder cle=lot_60
croquevase_maison_haute 17928.6 16516.1 341 y=19.1 sol=garder cle=lot_61
croquevase_maison_souche 17899.7 16502.2 339 y=18.5 sol=garder cle=lot_62
croquevase_maison_alambic 17908.5 16469.6 237 y=19.5 sol=garder cle=lot_63
croquevase_maison_vannier 17929.2 16441.1 231 y=19.9 sol=garder cle=lot_64
croquevase_maison_champignon 17944.8 16472.5 108 y=19.9 sol=garder cle=lot_65
croquevase_maison_haute 17906.6 16697.0 99 y=17.5 sol=garder cle=lot_66
croquevase_maison_pilotis 17907.2 16725.8 92 y=17.5 sol=garder cle=lot_67
croquevase_maison_galerie 17904.1 16764.4 88 y=17.5 sol=garder cle=lot_68
croquevase_maison_haute 17882.2 16793.6 332 y=17.5 sol=garder cle=lot_69
croquevase_maison_equerre 17856.6 16771.3 321 y=17.5 sol=garder cle=lot_70
croquevase_maison_anguilles 17838.7 16731.6 284 y=17.5 sol=garder cle=lot_71
croquevase_maison_noyee 17864.9 16706.4 191 y=17.9 sol=garder cle=lot_72
croquevase_maison_souche 17979.0 16783.5 303 y=17.7 sol=garder cle=lot_73
croquevase_maison_double 17973.8 16742.6 267 y=18.2 sol=garder cle=lot_74
croquevase_maison_tourbier 17974.4 16697.7 268 y=18.4 sol=garder cle=lot_75
croquevase_maison_souche 18004.7 16684.5 173 y=18.8 sol=garder cle=lot_76
croquevase_maison_pilotis 18016.2 16718.9 78 y=18.7 sol=garder cle=lot_77
croquevase_maison_anguilles 18011.6 16755.2 78 y=18.2 sol=garder cle=lot_78
croquevase_maison_equerre 18009.0 16612.9 346 y=20.0 sol=garder cle=lot_79
croquevase_maison_noyee 17980.1 16580.0 290 y=19.4 sol=garder cle=lot_80
croquevase_maison_tourbier 17994.9 16543.3 231 y=21.0 sol=garder cle=lot_81
croquevase_maison_penchee 18029.1 16533.6 180 y=22.2 sol=garder cle=lot_82
croquevase_maison_haute 18056.4 16537.6 178 y=23.5 sol=garder cle=lot_83
croquevase_maison_galerie 18045.2 16569.8 75 y=22.3 sol=garder cle=lot_84
croquevase_maison_pilotis 17939.1 16366.8 325 y=20.9 sol=garder cle=lot_85
croquevase_maison_souche 17918.1 16341.6 308 y=20.8 sol=garder cle=lot_86
croquevase_maison_vannier 17933.7 16313.3 235 y=22.1 sol=garder cle=lot_87
croquevase_maison_barque 17962.0 16299.9 145 y=22.7 sol=garder cle=lot_88
croquevase_maison_haute 17988.2 16321.0 146 y=23.6 sol=garder cle=lot_89
croquevase_maison_champignon 17982.1 16353.4 32 y=23.2 sol=garder cle=lot_90
croquevase_maison_anguilles 18034.9 16845.2 182 y=17.5 sol=garder cle=lot_91
croquevase_sechoir 18067.3 16846.5 157 y=17.5 sol=garder cle=lot_92
croquevase_maison_champignon 18059.9 16870.0 50 y=17.5 sol=garder cle=lot_93
croquevase_maison_alambic 18043.6 16893.0 50 y=17.5 sol=garder cle=lot_94
croquevase_maison_barque 18003.8 16441.6 287 y=22.2 sol=garder cle=lot_95
croquevase_maison_souche 18021.0 16408.8 208 y=23.6 sol=garder cle=lot_96
croquevase_sechoir 18044.3 16427.5 107 y=23.8 sol=garder cle=lot_97
croquevase_maison_tourbier 18045.2 16459.3 100 y=24.0 sol=garder cle=lot_98
croquevase_maison_tourbier 18077.9 16759.8 256 y=19.0 sol=garder cle=lot_99
croquevase_sechoir 18076.1 16728.6 265 y=19.4 sol=garder cle=lot_100
croquevase_maison_souche 18091.2 16704.4 242 y=21.2 sol=garder cle=lot_101
cabane_marais_pilotis 18117.2 16711.4 168 y=22.2 sol=garder cle=lot_102
croquevase_hangar_barque 18142.6 16717.3 156 y=23.1 sol=garder cle=lot_103
croquevase_maison_pilotis 18136.0 16750.3 81 y=21.5 sol=garder cle=lot_104
croquevase_maison_barque 18119.3 16788.9 53 y=19.3 sol=garder cle=lot_105
croquevase_hangar_barque 18099.6 16383.2 122 y=27.5 sol=garder cle=lot_106
croquevase_maison_vannier 18116.7 16411.2 124 y=28.6 sol=garder cle=lot_107
croquevase_maison_tourbier 18129.9 16442.8 113 y=28.4 sol=garder cle=lot_108
croquevase_sechoir 18146.8 16469.2 105 y=28.3 sol=garder cle=lot_109
croquevase_sechoir 17693.0 16251.5 40 y=21.9 sol=garder cle=lot_110
croquevase_maison_alambic 17728.8 16224.1 22 y=21.5 sol=garder cle=lot_111
croquevase_maison_barque 17708.4 16851.8 168 y=17.5 sol=garder cle=lot_112
croquevase_maison_double 17786.2 16204.9 42 y=21.5 sol=garder cle=lot_113
croquevase_maison_equerre 17851.8 16187.4 351 y=22.0 sol=garder cle=lot_114
croquevase_maison_double 17896.3 16198.6 353 y=22.0 sol=garder cle=lot_115
croquevase_maison_equerre 17842.3 16996.3 198 y=17.5 sol=garder cle=lot_116
croquevase_hangar_barque 17785.3 16974.1 135 y=17.5 sol=garder cle=lot_117
croquevase_maison_haute 17762.9 16948.0 131 y=17.5 sol=garder cle=lot_118
croquevase_maison_galerie 17738.4 16926.7 129 y=17.5 sol=garder cle=lot_119
croquevase_maison_penchee 17715.0 16892.0 111 y=17.5 sol=garder cle=lot_120
croquevase_maison_double 18005.7 16955.0 245 y=17.5 sol=garder cle=lot_121
croquevase_maison_penchee 17965.3 16987.6 213 y=17.5 sol=garder cle=lot_122
croquevase_maison_anguilles 17930.6 17005.7 200 y=17.5 sol=garder cle=lot_123
croquevase_maison_haute 17882.1 17005.7 161 y=17.5 sol=garder cle=lot_124
croquevase_maison_double 18111.2 16855.1 275 y=17.8 sol=garder cle=lot_125
croquevase_maison_noyee 18083.7 16903.6 237 y=17.5 sol=garder cle=lot_126
croquevase_maison_equerre 18056.4 16940.0 212 y=17.5 sol=garder cle=lot_127
croquevase_maison_double 18173.8 16694.1 307 y=25.2 sol=garder cle=lot_128
croquevase_maison_penchee 18170.9 16752.7 253 y=23.0 sol=garder cle=lot_129
croquevase_maison_vannier 18163.1 16787.1 248 y=20.9 sol=garder cle=lot_130
croquevase_maison_anguilles 18141.2 16818.8 230 y=19.5 sol=garder cle=lot_131
croquevase_maison_galerie 18116.7 16337.4 316 y=29.7 sol=garder cle=lot_132
croquevase_maison_equerre 18143.7 16382.0 298 y=30.3 sol=garder cle=lot_133
croquevase_maison_galerie 18167.4 16426.2 297 y=30.8 sol=garder cle=lot_134
croquevase_hangar_barque 18178.4 16464.8 280 y=31.1 sol=garder cle=lot_135
croquevase_maison_souche 17310.3 16456.2 17 y=29.2 sol=garder cle=lot_136
cabane_marais_pilotis 17383.1 16433.6 17 y=28.2 sol=garder cle=lot_137
croquevase_maison_barque 17427.6 16438.4 353 y=27.8 sol=garder cle=lot_138
croquevase_hangar_barque 17341.7 16500.8 196 y=28.8 sol=garder cle=lot_139
croquevase_maison_noyee 17386.7 16484.3 200 y=28.3 sol=garder cle=lot_140
croquevase_sechoir 17206.3 16493.1 121 y=28.6 sol=garder cle=lot_141
croquevase_maison_penchee 17187.9 16458.7 105 y=28.7 sol=garder cle=lot_142
croquevase_maison_alambic 17173.9 16423.2 110 y=27.8 sol=garder cle=lot_143
croquevase_maison_tourbier 17168.1 16388.6 108 y=27.9 sol=garder cle=lot_144
croquevase_maison_noyee 17147.6 16355.6 130 y=28.5 sol=garder cle=lot_145
croquevase_maison_tourbier 17240.5 16468.7 294 y=29.9 sol=garder cle=lot_146
croquevase_maison_equerre 17231.0 16429.9 293 y=30.1 sol=garder cle=lot_147
croquevase_maison_souche 17218.9 16391.5 282 y=29.7 sol=garder cle=lot_148
croquevase_maison_penchee 17203.9 16351.6 309 y=29.1 sol=garder cle=lot_149
croquevase_hangar_barque 17187.4 16325.9 309 y=28.5 sol=garder cle=lot_150
croquevase_maison_champignon 17164.1 16295.8 284 y=28.2 sol=garder cle=lot_151
croquevase_maison_penchee 17153.9 16268.6 280 y=28.2 sol=garder cle=lot_152
croquevase_maison_alambic 17157.2 16233.8 268 y=28.4 sol=garder cle=lot_153
croquevase_hangar_barque 17152.0 16203.1 277 y=28.1 sol=garder cle=lot_154
croquevase_maison_penchee 17155.0 16167.2 259 y=27.3 sol=garder cle=lot_155
croquevase_maison_souche 17177.9 16688.4 212 y=31.4 sol=garder cle=lot_156
cabane_marais_pilotis 17125.6 16715.9 218 y=35.1 sol=garder cle=lot_157
croquevase_maison_galerie 17076.2 16742.9 210 y=41.2 sol=garder cle=lot_158
croquevase_maison_souche 17039.6 16765.4 207 y=44.4 sol=garder cle=lot_159
cabane_marais_pilotis 17013.4 16780.2 221 y=46.8 sol=garder cle=lot_160
croquevase_maison_equerre 16972.9 16810.0 213 y=52.0 sol=garder cle=lot_161
croquevase_maison_alambic 16924.5 16825.1 195 y=56.9 sol=garder cle=lot_162
croquevase_maison_anguilles 16856.7 16835.8 212 y=63.2 sol=garder cle=lot_163
croquevase_maison_galerie 17145.8 16648.0 25 y=31.2 sol=garder cle=lot_164
croquevase_maison_alambic 17104.7 16665.5 35 y=34.3 sol=garder cle=lot_165
croquevase_maison_anguilles 17076.0 16688.9 27 y=37.6 sol=garder cle=lot_166
croquevase_maison_tourbier 17039.7 16708.7 24 y=42.0 sol=garder cle=lot_167
croquevase_hangar_barque 17004.0 16724.6 29 y=45.0 sol=garder cle=lot_168
croquevase_maison_galerie 16967.8 16747.7 31 y=50.0 sol=garder cle=lot_169
croquevase_maison_souche 16940.1 16769.0 25 y=52.7 sol=garder cle=lot_170
croquevase_maison_barque 16899.0 16778.5 9 y=56.7 sol=garder cle=lot_171
croquevase_maison_galerie 16847.1 16790.8 14 y=61.9 sol=garder cle=lot_172
croquevase_maison_barque 17213.0 16729.6 111 y=28.8 sol=garder cle=lot_173
croquevase_maison_anguilles 17228.0 16780.6 119 y=30.3 sol=garder cle=lot_174
croquevase_maison_noyee 17251.8 16815.9 137 y=30.9 sol=garder cle=lot_175
croquevase_maison_barque 17284.3 16847.1 132 y=28.6 sol=garder cle=lot_176
croquevase_maison_haute 17301.0 16878.1 116 y=30.5 sol=garder cle=lot_177
croquevase_sechoir 17211.6 16264.9 23 y=28.6 sol=garder cle=lot_178
croquevase_maison_pilotis 17239.1 16243.5 27 y=28.5 sol=garder cle=lot_179
croquevase_maison_champignon 17275.6 16220.1 28 y=28.8 sol=garder cle=lot_180
croquevase_maison_penchee 17304.4 16210.5 24 y=28.9 sol=garder cle=lot_181
croquevase_maison_pilotis 17332.3 16192.4 24 y=29.2 sol=garder cle=lot_182
croquevase_maison_champignon 17380.7 16162.0 51 y=28.6 sol=garder cle=lot_183
croquevase_sechoir 17411.0 16140.1 36 y=28.2 sol=garder cle=lot_184
croquevase_maison_anguilles 17234.1 16290.0 204 y=28.9 sol=garder cle=lot_185
cabane_marais_pilotis 17263.8 16278.8 204 y=29.1 sol=garder cle=lot_186
croquevase_hangar_barque 17289.5 16262.4 204 y=28.8 sol=garder cle=lot_187
croquevase_sechoir 17334.5 16238.4 216 y=28.9 sol=garder cle=lot_188
croquevase_maison_anguilles 17373.8 16222.3 218 y=28.3 sol=garder cle=lot_189
croquevase_maison_penchee 17405.0 16188.7 228 y=28.1 sol=garder cle=lot_190
croquevase_maison_vannier 17430.7 16210.3 324 y=28.2 sol=garder cle=lot_191
croquevase_maison_vannier 17508.6 16291.1 285 y=26.9 sol=garder cle=lot_192
croquevase_maison_noyee 17400.5 16244.6 140 y=28.1 sol=garder cle=lot_193
croquevase_maison_penchee 17488.6 16252.5 33 y=27.8 sol=garder cle=lot_194
croquevase_maison_alambic 17511.9 16224.3 39 y=27.5 sol=garder cle=lot_195
croquevase_maison_champignon 17533.2 16199.8 46 y=27.2 sol=garder cle=lot_196
croquevase_maison_equerre 17594.0 16166.7 356 y=26.1 sol=garder cle=lot_197
croquevase_maison_tourbier 17550.8 16248.2 230 y=26.7 sol=garder cle=lot_198
croquevase_maison_vannier 17574.8 16214.0 229 y=26.3 sol=garder cle=lot_199
croquevase_maison_alambic 17608.4 16226.0 151 y=25.3 sol=garder cle=lot_200
croquevase_maison_vannier 17265.0 16314.3 336 y=29.4 sol=garder cle=lot_201
croquevase_maison_champignon 17296.9 16332.1 320 y=29.4 sol=garder cle=lot_202
croquevase_maison_equerre 17321.1 16392.4 248 y=29.2 sol=garder cle=lot_203
croquevase_sechoir 17305.4 16427.6 271 y=29.3 sol=garder cle=lot_204
croquevase_maison_barque 17243.6 16347.4 144 y=29.5 sol=garder cle=lot_205
croquevase_maison_alambic 17272.2 16372.9 147 y=29.9 sol=garder cle=lot_206
croquevase_maison_vannier 17272.6 16412.0 84 y=29.9 sol=garder cle=lot_207
croquevase_maison_barque 17270.9 16455.0 99 y=29.6 sol=garder cle=lot_208
croquevase_maison_barque 17232.8 16204.3 92 y=28.7 sol=garder cle=lot_209
croquevase_maison_vannier 17226.3 16166.2 113 y=28.5 sol=garder cle=lot_210
croquevase_maison_souche 17193.1 16163.6 178 y=28.2 sol=garder cle=lot_211
croquevase_maison_noyee 17272.2 16184.6 265 y=29.0 sol=garder cle=lot_212
croquevase_maison_pilotis 17243.1 16120.8 338 y=29.1 sol=garder cle=lot_213
croquevase_hangar_barque 17204.9 16116.6 359 y=28.1 sol=garder cle=lot_214
croquevase_maison_pilotis 17328.7 16343.1 0 y=28.9 sol=garder cle=lot_215
croquevase_maison_vannier 17360.0 16337.9 4 y=28.4 sol=garder cle=lot_216
croquevase_maison_champignon 17394.4 16278.2 73 y=27.9 sol=garder cle=lot_217
croquevase_maison_noyee 17361.3 16381.6 189 y=28.4 sol=garder cle=lot_218
croquevase_hangar_barque 17405.3 16364.4 222 y=27.7 sol=garder cle=lot_219
croquevase_maison_haute 17327.2 16161.9 128 y=29.2 sol=garder cle=lot_220
croquevase_sechoir 17286.3 16153.6 198 y=29.2 sol=garder cle=lot_221
croquevase_maison_double 17356.3 16129.8 310 y=29.0 sol=garder cle=lot_222
croquevase_maison_equerre 17293.0 16106.9 22 y=29.6 sol=garder cle=lot_223
croquevase_sechoir 17544.3 16178.3 136 y=26.9 sol=garder cle=lot_224
croquevase_maison_tourbier 17512.8 16151.9 134 y=27.7 sol=garder cle=lot_225
croquevase_maison_double 17552.6 16135.9 309 y=27.0 sol=garder cle=lot_226
croquevase_maison_haute 17570.8 16266.3 320 y=25.3 sol=garder cle=lot_227
croquevase_maison_double 17607.1 16285.3 337 y=24.2 sol=garder cle=lot_228
croquevase_sechoir 17540.6 16293.0 142 y=25.9 sol=garder cle=lot_229
croquevase_maison_equerre 17582.7 16325.0 162 y=24.2 sol=garder cle=lot_230
croquevase_maison_souche 17355.4 16256.5 314 y=28.5 sol=garder cle=lot_231
croquevase_maison_barque 17323.6 16282.6 131 y=29.0 sol=garder cle=lot_232
croquevase_maison_pilotis 17483.1 16196.3 293 y=27.8 sol=garder cle=lot_233
croquevase_maison_noyee 17458.8 16154.5 308 y=27.9 sol=garder cle=lot_234
croquevase_sechoir 17119.2 16745.4 303 y=36.7 sol=garder cle=lot_235
croquevase_maison_champignon 17142.6 16772.4 296 y=36.3 sol=garder cle=lot_236
croquevase_maison_double 17170.0 16838.8 277 y=37.4 sol=garder cle=lot_237
croquevase_sechoir 17172.5 16877.5 316 y=38.3 sol=garder cle=lot_238
croquevase_hangar_barque 17197.9 16880.3 4 y=37.0 sol=garder cle=lot_239
croquevase_maison_souche 17242.2 16876.5 356 y=34.3 sol=garder cle=lot_240
croquevase_sechoir 17272.5 16896.5 333 y=33.2 sol=garder cle=lot_241
croquevase_maison_vannier 17093.3 16769.6 121 y=40.7 sol=garder cle=lot_242
croquevase_maison_penchee 17107.2 16806.6 118 y=41.0 sol=garder cle=lot_243
croquevase_maison_souche 17118.5 16835.5 114 y=41.0 sol=garder cle=lot_244
croquevase_maison_equerre 17127.5 16878.2 99 y=43.7 sol=garder cle=lot_245
croquevase_maison_champignon 17169.2 16920.2 174 y=41.9 sol=garder cle=lot_246
croquevase_maison_haute 17022.8 16810.6 285 y=47.9 sol=garder cle=lot_247
croquevase_maison_double 17042.6 16851.8 298 y=48.5 sol=garder cle=lot_248
croquevase_sechoir 17061.3 16886.0 328 y=48.0 sol=garder cle=lot_249
croquevase_maison_barque 16992.3 16844.9 109 y=51.9 sol=garder cle=lot_250
croquevase_maison_galerie 17015.6 16896.0 137 y=52.8 sol=garder cle=lot_251
croquevase_sechoir 16892.0 16826.0 291 y=59.0 sol=garder cle=lot_252
croquevase_maison_champignon 16922.0 16857.6 306 y=58.0 sol=garder cle=lot_253
croquevase_maison_double 16949.4 16893.7 313 y=57.8 sol=garder cle=lot_254
croquevase_maison_pilotis 16871.7 16864.8 127 y=63.5 sol=garder cle=lot_255
croquevase_maison_tourbier 16898.6 16901.9 127 y=62.8 sol=garder cle=lot_256
croquevase_maison_tourbier 17183.5 16727.4 289 y=32.0 sol=garder cle=lot_257
croquevase_maison_haute 17190.4 16776.4 270 y=33.7 sol=garder cle=lot_258
croquevase_maison_vannier 17207.4 16809.1 307 y=33.6 sol=garder cle=lot_259
cabane_marais_pilotis 17232.7 16845.1 298 y=33.6 sol=garder cle=lot_260
croquevase_maison_champignon 17050.2 16804.5 94 y=45.9 sol=garder cle=lot_261
	]],
})
local ville = workspace.Carte.Croquevase
local function dossier(nom)
	local d = Instance.new("Folder")
	d.Name, d.Parent = nom, ville
	return d
end
local function piece(parent, nom, taille, cadre, couleur, matiere)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame = nom, true, taille, cadre
	p.Color, p.Material = couleur, matiere
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- Pontons, ponts, escaliers de porte, appuis, lampes et bols.
local STYLES = {
	Tablier = { Color3.fromRGB(92, 76, 56), Enum.Material.WoodPlanks },
	Marche = { Color3.fromRGB(104, 86, 62), Enum.Material.WoodPlanks },
	Pieu = { Color3.fromRGB(62, 52, 40), Enum.Material.Wood },
	Socle = { Color3.fromRGB(89, 90, 75), Enum.Material.Cobblestone },
	Lampe = { Color3.fromRGB(255, 160, 190), Enum.Material.Neon },
	Bol = { Color3.fromRGB(150, 112, 80), Enum.Material.Wood },
}
local ouvrages = dossier("Ouvrages")
lire([[
Tablier 17634.2 21.7 16325.85 7.6 0.8 13 134.63 -0.97
Tablier 17642.6 21.8 16317.56 7.6 0.8 13 134.63 -0
Tablier 17651 21.78 16309.27 7.6 0.8 13 134.63 0.21
Tablier 17659.4 21.63 16300.98 7.6 0.8 13.01 134.63 1.18
Tablier 17667.8 21.48 16292.69 7.6 0.8 13 134.63 0.36
Tablier 17676.2 21.42 16284.4 7.6 0.8 13 134.63 0.18
Tablier 17684.6 21.36 16276.11 7.6 0.8 13 134.63 0.36
Tablier 17693 21.19 16267.82 7.6 0.8 13.01 134.63 1.33
Tablier 17701.4 20.82 16259.53 7.6 0.8 13.01 134.63 2.18
Tablier 17707.2 20.57 16254.33 7.6 0.8 5.03 123.3 0.75
Tablier 17714.2 20.57 16251.12 7.6 0.8 12.83 111.8 -0.25
Tablier 17725 20.66 16246.8 7.6 0.8 12.83 111.8 -0.62
Tablier 17735.8 20.77 16242.48 7.6 0.8 12.83 111.8 -0.43
Tablier 17746.6 20.68 16238.16 7.6 0.8 12.83 111.8 1.29
Tablier 17755 20.42 16237 7.6 0.8 7.53 71.57 2.26
Tablier 17760.5 20.21 16240.5 7.6 0.8 8.27 45 1.47
Tablier 17764.95 20.16 16248.58 7.6 0.8 13.03 19.29 -0.39
Tablier 17768.86 20.11 16259.74 7.6 0.8 13.03 19.29 0.88
Tablier 17772.77 19.91 16270.91 7.6 0.8 13.03 19.29 1.06
Tablier 17776.67 19.75 16282.07 7.6 0.8 13.03 19.29 0.48
Tablier 17780.58 19.54 16293.23 7.6 0.8 13.03 19.29 1.57
Tablier 17784.49 19.29 16304.4 7.6 0.8 13.03 19.29 0.85
Tablier 17788.4 19.2 16315.56 7.6 0.8 13.03 19.29 -0
Tablier 17790.67 19.2 16322.07 7.6 0.8 3.17 19.29 -0
Tablier 17789.5 19.17 16327 7.6 0.8 9.74 -20.56 0.42
Tablier 17785.5 19.12 16333.5 7.6 0.8 8.27 -45 0.3
Tablier 17780.5 19.1 16337 7.6 0.8 6.59 -68.2 -0
Tablier 17772.08 19.01 16338.51 7.6 0.8 13.08 -85.1 0.84
Tablier 17760.25 18.89 16339.52 7.6 0.8 13.07 -85.1 0.36
Tablier 17748.42 18.96 16340.54 7.6 0.8 13.08 -85.1 -1.09
Tablier 17736.59 19.23 16341.55 7.6 0.8 13.08 -85.1 -1.45
Tablier 17724.76 19.6 16342.56 7.6 0.8 13.08 -85.1 -2.2
Tablier 17712.93 19.93 16343.58 7.6 0.8 13.08 -85.1 -1
Tablier 17701.1 20.08 16344.59 7.6 0.8 13.07 -85.1 -0.39
Tablier 17689.27 20.25 16345.61 7.6 0.8 13.08 -85.1 -1.24
Tablier 17677.44 20.5 16346.62 7.6 0.8 13.08 -85.1 -1.21
Tablier 17665.61 20.61 16347.63 7.6 0.8 13.07 -85.1 0.12
Tablier 17653.77 20.57 16348.65 7.6 0.8 13.07 -85.1 0.3
Tablier 17642.93 20.62 16349.58 7.6 0.8 11.1 -85.1 -0.94
Tablier 17634.5 20.88 16349 7.6 0.8 8.49 -105.95 -2.85
Tablier 17629 21.16 16345.5 7.6 0.8 7.61 -141.34 -1.68
Tablier 17627 21.37 16340 7.6 0.8 7.21 180 -2.39
Tablier 17628.5 21.55 16333.5 7.6 0.8 8.82 156.8 -0.75
Tablier 17712.7 17.51 16740.3 7.6 0.8 12.62 86.99 -0.88
Tablier 17724.1 17.55 16740.9 7.6 0.8 12.62 86.99 0.5
Tablier 17735.5 17.4 16741.5 7.6 0.8 12.62 86.99 1
Tablier 17743.1 17.26 16741.9 7.6 0.8 5.01 86.99 1.13
Tablier 17750.33 17.21 16739.83 7.6 0.8 12.71 112.11 0.12
Tablier 17761 17.25 16735.5 7.6 0.8 12.71 112.11 -0.5
Tablier 17771.67 17.41 16731.17 7.6 0.8 12.72 112.11 -1.09
Tablier 17782 17.5 16729.5 7.6 0.8 11.25 84.29 0.25
Tablier 17789.17 17.4 16733.33 7.6 0.8 9.15 33.02 1.13
Tablier 17792.5 17.21 16742.1 7.6 0.8 12.31 12.13 1.13
Tablier 17794.67 17.1 16753.24 7.6 0.8 12.8 9.93 -0
Tablier 17796.67 17.1 16764.67 7.6 0.8 12.8 9.93 -0
Tablier 17798.33 17.1 16774.19 7.6 0.8 8.93 9.93 -0
Tablier 17798.5 17.1 16781.5 7.6 0.8 8.27 -8.13 -0
Tablier 17795.17 17.1 16787.53 7.6 0.8 8.8 -48.15 -0
Tablier 17787.36 17.1 16793.27 7.6 0.8 13.04 -57.23 -0
Tablier 17777.41 17.1 16799.68 7.6 0.8 13.04 -57.23 -0
Tablier 17767.45 17.1 16806.09 7.6 0.8 13.04 -57.23 -0
Tablier 17757.5 17.1 16812.5 7.6 0.8 13.04 -57.23 -0
Tablier 17747.55 17.1 16818.91 7.6 0.8 13.04 -57.23 -0
Tablier 17737.59 17.1 16825.32 7.6 0.8 13.04 -57.23 -0
Tablier 17727.64 17.1 16831.73 7.6 0.8 13.04 -57.23 -0
Tablier 17721 17.1 16835.63 7.6 0.8 4.81 -67.15 -0
Tablier 17717.67 17.1 16836.67 7.6 0.8 4.6 -78.69 -0
Tablier 17713.5 17.1 16836.5 7.6 0.8 6.3 -101.31 -0
Tablier 17708.5 17.1 16833.5 7.6 0.8 8.27 -135 -0
Tablier 17703.62 17.1 16825.5 7.6 0.8 13.18 -156.64 -0
Tablier 17698.88 17.19 16814.5 7.6 0.8 13.18 -156.64 -0.84
Tablier 17694.12 17.41 16803.5 7.6 0.8 13.18 -156.64 -1.31
Tablier 17689.38 17.57 16792.5 7.6 0.8 13.18 -156.64 -0.24
Tablier 17685.95 17.55 16781.15 7.6 0.8 13.09 -169.82 0.45
Tablier 17683.85 17.5 16769.45 7.6 0.8 13.09 -169.82 0.03
Tablier 17681.75 17.51 16757.75 7.6 0.8 13.09 -169.82 -0.12
Tablier 17680.47 17.54 16749.2 7.6 0.8 6.62 -175.24 -0.26
Tablier 17680.62 17.57 16744.25 7.6 0.8 5.76 170.54 -0.63
Tablier 17683 17.6 16739.5 7.6 0.8 7.6 141.34 -0
Tablier 17688.5 17.54 16736 7.6 0.8 8.48 105.95 0.89
Tablier 17697.62 17.42 16736.88 7.6 0.8 13.06 71.57 0.69
Tablier 17705.12 17.38 16739.38 7.6 0.8 5.15 71.57 -1.18
Tablier 17823.5 19.36 16315.5 7.6 0.8 9.8 -125.54 0.83
Tablier 17817.95 19.3 16307.48 7.6 0.8 12.98 -159.68 -0
Tablier 17813.86 19.35 16296.43 7.6 0.8 12.98 -159.68 -0.49
Tablier 17809.77 19.55 16285.39 7.6 0.8 12.98 -159.68 -1.46
Tablier 17805.68 19.77 16274.34 7.6 0.8 12.98 -159.68 -0.67
Tablier 17801.59 19.82 16263.3 7.6 0.8 12.98 -159.68 0.18
Tablier 17797.5 19.81 16252.25 7.6 0.8 12.98 -159.68 -0.09
Tablier 17793.41 19.94 16241.2 7.6 0.8 12.98 -159.68 -1.19
Tablier 17790.68 20.11 16233.84 7.6 0.8 5.13 -159.68 -1.28
Tablier 17791 20.29 16227.5 7.6 0.8 10.42 167.47 -1.71
Tablier 17795 20.56 16220.5 7.6 0.8 9.02 129.81 -2.02
Tablier 17803.53 20.8 16215.95 7.6 0.8 12.99 110.38 -0.97
Tablier 17814.58 20.97 16211.84 7.6 0.8 12.99 110.38 -0.73
Tablier 17825.63 21.01 16207.74 7.6 0.8 12.99 110.38 0.36
Tablier 17832.08 20.96 16205.34 7.6 0.8 3.17 110.38 0.91
Tablier 17838.81 20.86 16205.89 7.6 0.8 12.95 81.25 0.82
Tablier 17850.43 20.75 16207.68 7.6 0.8 12.95 81.25 0.24
Tablier 17862.04 20.84 16209.47 7.6 0.8 12.96 81.25 -1.1
Tablier 17873.66 21 16211.26 7.6 0.8 12.95 81.25 -0.49
Tablier 17885.28 21.09 16213.04 7.6 0.8 12.95 81.25 -0.37
Tablier 17896.89 21.26 16214.83 7.6 0.8 12.96 81.25 -1.34
Tablier 17908.51 21.45 16216.62 7.6 0.8 12.95 81.25 -0.49
Tablier 17919.16 21.58 16218.26 7.6 0.8 11 81.25 -0.95
Tablier 17925.5 21.67 16220.5 7.6 0.8 5.44 45 -0.17
Tablier 17928.08 21.59 16225.42 7.6 0.8 8.37 17.59 1.35
Tablier 17929.58 21.45 16233.42 7.6 0.8 10.41 5.19 0.66
Tablier 17929 21.37 16241 7.6 0.8 7.52 -18.43 0.45
Tablier 17924.31 21.28 16248.62 7.6 0.8 13.03 -38.57 0.73
Tablier 17916.94 21.25 16257.88 7.6 0.8 13.03 -38.57 -0.48
Tablier 17909.56 21.22 16267.12 7.6 0.8 13.03 -38.57 0.73
Tablier 17902.19 20.97 16276.38 7.6 0.8 13.04 -38.57 1.69
Tablier 17894.81 20.7 16285.62 7.6 0.8 13.03 -38.57 0.97
Tablier 17887.44 20.39 16294.88 7.6 0.8 13.04 -38.57 2.06
Tablier 17880.06 20.01 16304.12 7.6 0.8 13.03 -38.57 1.63
Tablier 17872.69 19.72 16313.38 7.6 0.8 13.03 -38.57 1.15
Tablier 17866.5 19.56 16319.5 7.6 0.8 7.03 -59.04 0.74
Tablier 17858.16 19.47 16320.53 7.6 0.8 12.92 -94.64 0.49
Tablier 17846.47 19.45 16319.58 7.6 0.8 12.92 -94.64 -0.27
Tablier 17834.79 19.48 16318.63 7.6 0.8 12.92 -94.64 0.03
Tablier 17827.97 19.45 16318.08 7.6 0.8 3.15 -94.64 1.47
Tablier 17850.5 17.84 16548 7.6 0.8 10.63 147.99 -0.23
Tablier 17856 17.88 16543 7.6 0.8 7.52 108.43 -0.34
Tablier 17864.62 17.85 16544 7.6 0.8 13.14 70.43 0.48
Tablier 17875.69 17.8 16548.25 7.6 0.8 12.97 67.52 -0
Tablier 17886.56 17.88 16552.75 7.6 0.8 12.97 67.52 -0.79
Tablier 17897.44 17.98 16557.25 7.6 0.8 12.97 67.52 -0.18
Tablier 17908.31 17.98 16561.75 7.6 0.8 12.97 67.52 0.24
Tablier 17919.04 17.97 16566.5 7.6 0.8 12.91 64.71 -0.18
Tablier 17925.17 17.99 16569.5 7.6 0.8 3.14 59.04 -0.37
Tablier 17927.64 18.05 16575.73 7.6 0.8 13.11 15.95 -0.48
Tablier 17930.91 18.02 16587.18 7.6 0.8 13.11 15.95 0.75
Tablier 17934.18 17.98 16598.64 7.6 0.8 13.11 15.95 -0.39
Tablier 17937.45 18.07 16610.09 7.6 0.8 13.11 15.95 -0.42
Tablier 17940.73 17.94 16621.55 7.6 0.8 13.12 15.95 1.62
Tablier 17943.18 17.7 16630.14 7.6 0.8 7.16 15.95 1.44
Tablier 17943 17.54 16636.5 7.6 0.8 8.48 -15.95 1.38
Tablier 17939 17.37 16643 7.6 0.8 9.69 -45 1.01
Tablier 17932.01 17.29 16647.14 7.6 0.8 9.5 -74.05 0.17
Tablier 17922.09 17.29 16649.12 7.6 0.8 13.18 -81.96 -0.12
Tablier 17910.23 17.37 16650.79 7.6 0.8 13.18 -81.96 -0.72
Tablier 17898.37 17.53 16652.47 7.6 0.8 13.18 -81.96 -0.72
Tablier 17886.51 17.56 16654.14 7.6 0.8 13.18 -81.96 0.36
Tablier 17874.65 17.61 16655.81 7.6 0.8 13.18 -81.96 -0.84
Tablier 17862.79 17.71 16657.49 7.6 0.8 13.18 -81.96 -0.12
Tablier 17850.93 17.82 16659.16 7.6 0.8 13.18 -81.96 -0.96
Tablier 17841.83 17.99 16658.5 7.6 0.8 8.21 -115.35 -1.07
Tablier 17837.33 18.06 16656 7.6 0.8 4.53 -126.87 -0.11
Tablier 17835 18.04 16653 7.6 0.8 5.67 -153.43 0.48
Tablier 17834.84 17.84 16645.06 7.6 0.8 13.2 171.95 1.73
Tablier 17836.52 17.64 16633.18 7.6 0.8 13.2 171.95 0.18
Tablier 17838.2 17.64 16621.3 7.6 0.8 13.2 171.95 -0.15
Tablier 17839.88 17.72 16609.42 7.6 0.8 13.2 171.95 -0.6
Tablier 17841.56 17.79 16597.54 7.6 0.8 13.2 171.95 -0.09
Tablier 17843.24 17.75 16585.66 7.6 0.8 13.2 171.95 0.48
Tablier 17844.92 17.73 16573.78 7.6 0.8 13.2 171.95 -0.24
Tablier 17846.6 17.77 16561.9 7.6 0.8 13.2 171.95 -0.24
Tablier 17847.72 17.81 16553.98 7.6 0.8 5.2 171.95 -0.36
Tablier 17623.83 21.25 16388.83 7.6 0.8 7.75 165.26 0.44
Tablier 17625.33 21.21 16384.33 7.6 0.8 4.18 153.43 0.48
Tablier 17630 21.05 16381.5 7.6 0.8 9.75 110.56 2.01
Tablier 17639.95 20.7 16379.48 7.6 0.8 13.16 95.03 1.92
Tablier 17651.86 20.4 16378.43 7.6 0.8 13.15 95.03 0.96
Tablier 17663.76 20.15 16377.38 7.6 0.8 13.15 95.03 1.44
Tablier 17675.67 19.92 16376.33 7.6 0.8 13.15 95.03 0.72
Tablier 17687.57 19.81 16375.29 7.6 0.8 13.15 95.03 0.36
Tablier 17699.48 19.69 16374.24 7.6 0.8 13.15 95.03 0.84
Tablier 17711.38 19.53 16373.19 7.6 0.8 13.15 95.03 0.63
Tablier 17723.29 19.25 16372.14 7.6 0.8 13.16 95.03 2.13
Tablier 17735.19 18.95 16371.1 7.6 0.8 13.15 95.03 0.69
Tablier 17747.1 18.89 16370.05 7.6 0.8 13.15 95.03 -0.09
Tablier 17756.77 18.86 16369.39 7.6 0.8 8.66 92.1 0.58
Tablier 17762.75 18.81 16369.62 7.6 0.8 5.76 80.54 0.31
Tablier 17768 18.85 16373.5 7.6 0.8 10.42 40.6 -0.62
Tablier 17771.46 18.84 16379.98 7.6 0.8 7.23 8.78 1.19
Tablier 17771.68 18.58 16388.84 7.6 0.8 12.98 -2.34 1.86
Tablier 17771.2 18.4 16400.6 7.6 0.8 12.97 -2.34 -0.03
Tablier 17770.72 18.4 16412.36 7.6 0.8 12.97 -2.34 -0
Tablier 17770.24 18.5 16424.12 7.6 0.8 12.97 -2.34 -0.97
Tablier 17768 18.6 16433.5 7.6 0.8 9.26 -29.74 -0
Tablier 17763 18.62 16438.5 7.6 0.8 7.91 -63.43 -0.43
Tablier 17754.19 18.7 16440.56 7.6 0.8 12.88 -84.47 -0.49
Tablier 17742.56 18.71 16441.69 7.6 0.8 12.88 -84.47 0.37
Tablier 17732.88 18.62 16442.62 7.6 0.8 8.99 -84.47 0.74
Tablier 17724.05 18.41 16446.15 7.6 0.8 12.94 -57.53 1.59
Tablier 17714.15 18.27 16452.45 7.6 0.8 12.93 -57.53 -0.18
Tablier 17704.25 18.43 16458.75 7.6 0.8 12.94 -57.53 -1.4
Tablier 17697.65 18.62 16462.95 7.6 0.8 5.11 -57.53 -1.46
Tablier 17692.25 18.7 16468.5 7.6 0.8 12.92 -39.81 -0.24
Tablier 17684.75 18.79 16477.5 7.6 0.8 12.92 -39.81 -0.61
Tablier 17677.25 18.92 16486.5 7.6 0.8 12.92 -39.81 -0.73
Tablier 17669.75 19 16495.5 7.6 0.8 12.92 -39.81 -0
Tablier 17662.83 19.08 16503.5 7.6 0.8 10.64 -42.14 -0.99
Tablier 17658.33 19.19 16508 7.6 0.8 4.53 -53.13 -0.97
Tablier 17654 19.3 16509.5 7.6 0.8 7.28 -80.54 -1.47
Tablier 17648.5 19.42 16509.5 7.6 0.8 6.3 -101.31 -1.12
Tablier 17644 19.49 16507 7.6 0.8 6.86 -135 -0.25
Tablier 17641.02 19.61 16499.16 7.6 0.8 13.06 -170.46 -1.03
Tablier 17639.05 19.86 16487.47 7.6 0.8 13.06 -170.46 -1.39
Tablier 17637.09 20.12 16475.78 7.6 0.8 13.06 -170.46 -1.21
Tablier 17635.12 20.32 16464.09 7.6 0.8 13.05 -170.46 -0.72
Tablier 17633.16 20.42 16452.4 7.6 0.8 13.05 -170.46 -0.24
Tablier 17631.19 20.51 16440.71 7.6 0.8 13.05 -170.46 -0.6
Tablier 17629.22 20.66 16429.02 7.6 0.8 13.06 -170.46 -0.85
Tablier 17627.26 20.86 16417.33 7.6 0.8 13.06 -170.46 -1.09
Tablier 17625.29 21.1 16405.64 7.6 0.8 13.06 -170.46 -1.21
Tablier 17623.66 21.25 16395.9 7.6 0.8 9.1 -170.46 -0.36
Tablier 17809.29 18.18 16453.86 7.6 0.8 11.56 -114.44 -0.35
Tablier 17803.79 18.22 16451.36 7.6 0.8 2.93 -114.44 -0.21
Tablier 17801 18.25 16447.5 7.6 0.8 9.26 -150.26 -0.4
Tablier 17799.28 18.36 16438.07 7.6 0.8 13.07 177.31 -0.84
Tablier 17799.84 18.4 16426.21 7.6 0.8 13.07 177.31 0.48
Tablier 17800.4 18.44 16414.35 7.6 0.8 13.08 177.31 -0.9
Tablier 17800.95 18.51 16402.49 7.6 0.8 13.07 177.31 0.3
Tablier 17801.51 18.45 16390.63 7.6 0.8 13.07 177.31 0.24
Tablier 17802.07 18.56 16378.77 7.6 0.8 13.08 177.31 -1.33
Tablier 17802.63 18.75 16366.91 7.6 0.8 13.07 177.31 -0.48
Tablier 17802.95 18.82 16359.99 7.6 0.8 3.18 177.31 -1.45
Tablier 17806.86 18.92 16354.71 7.6 0.8 12.73 138.01 -0.75
Tablier 17813.02 19.01 16348.71 7.6 0.8 6.95 126.59 -0.19
Tablier 17816.17 19.05 16346.5 7.6 0.8 3.14 120.96 -1.66
Tablier 17822.75 19.08 16346.75 7.6 0.8 12.8 82.57 -0
Tablier 17834.25 19.17 16348.25 7.6 0.8 12.8 82.57 -0.93
Tablier 17845.75 19.28 16349.75 7.6 0.8 12.8 82.57 -0.19
Tablier 17857.25 19.41 16351.25 7.6 0.8 12.8 82.57 -1.05
Tablier 17866.75 19.56 16356.31 7.6 0.8 12.63 41.01 -0.44
Tablier 17874 19.55 16365.25 7.6 0.8 12.8 37.12 0.49
Tablier 17881 19.49 16374.5 7.6 0.8 12.8 37.12 0.06
Tablier 17888 19.47 16383.75 7.6 0.8 12.8 37.12 0.19
Tablier 17893.25 19.42 16390.69 7.6 0.8 7 37.12 0.49
Tablier 17896 19.35 16396 7.6 0.8 7.53 18.43 0.91
Tablier 17896.5 19.27 16401.5 7.6 0.8 6.3 -11.31 0.56
Tablier 17892.33 19.05 16408.73 7.6 0.8 13.18 -37.76 1.91
Tablier 17885 18.72 16418.2 7.6 0.8 13.18 -37.76 1.23
Tablier 17877.67 18.47 16427.67 7.6 0.8 13.18 -37.76 1.17
Tablier 17870.33 18.14 16437.13 7.6 0.8 13.18 -37.76 2.03
Tablier 17863 17.86 16446.6 7.6 0.8 13.18 -37.76 0.6
Tablier 17855.67 17.78 16456.07 7.6 0.8 13.17 -37.76 0.18
Tablier 17848.33 17.79 16465.53 7.6 0.8 13.17 -37.76 -0.3
Tablier 17842.83 17.87 16472.63 7.6 0.8 7.19 -37.76 -0.9
Tablier 17838 17.96 16476 7.6 0.8 7.53 -71.57 -0.74
Tablier 17832.5 18.02 16476.5 7.6 0.8 6.3 -101.31 -0.56
Tablier 17826.31 18.07 16471.38 7.6 0.8 13.02 -141.34 -0.24
Tablier 17818.92 18.1 16462.15 7.6 0.8 13.02 -141.34 -0
Tablier 17814.62 18.12 16456.77 7.6 0.8 3.17 -141.34 -1.45
Tablier 17828.95 17.1 16816.3 7.6 0.8 13.1 56.31 -0
Pieu 17827.17 15.69 16818.96 0.9 2.42 0.9 56.31 0
Pieu 17830.73 15.65 16813.64 0.9 2.5 0.9 56.31 0
Tablier 17838.85 17.1 16822.9 7.6 0.8 13.1 56.31 -0
Pieu 17837.07 15.6 16825.56 0.9 2.6 0.9 56.31 0
Pieu 17840.63 15.62 16820.24 0.9 2.56 0.9 56.31 0
Tablier 17848.75 17.1 16829.5 7.6 0.8 13.1 56.31 -0
Pieu 17846.97 15.55 16832.16 0.9 2.7 0.9 56.31 0
Pieu 17850.53 15.59 16826.84 0.9 2.63 0.9 56.31 0
Tablier 17855.85 17.1 16834.57 7.6 0.8 6.77 50.59 -0
Pieu 17853.82 15.55 16837.04 0.9 2.7 0.9 50.59 0
Pieu 17857.88 15.6 16832.09 0.9 2.6 0.9 50.59 0
Tablier 17859.33 17.1 16838.5 7.6 0.8 6.29 31.61 -0
Pieu 17856.61 15.59 16840.18 0.9 2.63 0.9 31.61 0
Pieu 17862.06 15.6 16836.82 0.9 2.6 0.9 31.61 0
Tablier 17861.33 17.1 16842.33 7.6 0.8 4.79 21.8 -0
Pieu 17858.36 15.57 16843.52 0.9 2.65 0.9 21.8 0
Pieu 17864.3 15.58 16841.14 0.9 2.64 0.9 21.8 0
Tablier 17861.14 17.1 16849.9 7.6 0.8 13.13 -8.26 -0
Pieu 17857.98 15.51 16849.45 0.9 2.77 0.9 -8.26 0
Pieu 17864.31 15.5 16850.36 0.9 2.8 0.9 -8.26 0
Tablier 17859.43 17.1 16861.71 7.6 0.8 13.13 -8.26 -0
Pieu 17856.26 15.39 16861.25 0.9 3.02 0.9 -8.26 0
Pieu 17862.6 15.3 16862.17 0.9 3.2 0.9 -8.26 0
Tablier 17857.71 17.1 16873.52 7.6 0.8 13.13 -8.26 -0
Pieu 17854.55 15.42 16873.06 0.9 2.95 0.9 -8.26 0
Pieu 17860.88 15.36 16873.98 0.9 3.08 0.9 -8.26 0
Tablier 17856 17.1 16885.33 7.6 0.8 13.13 -8.26 -0
Pieu 17852.83 15.41 16884.87 0.9 2.97 0.9 -8.26 0
Pieu 17859.17 15.34 16885.79 0.9 3.13 0.9 -8.26 0
Tablier 17854.29 17.1 16897.14 7.6 0.8 13.13 -8.26 -0
Pieu 17851.12 15.32 16896.68 0.9 3.16 0.9 -8.26 0
Pieu 17857.45 15.35 16897.6 0.9 3.1 0.9 -8.26 0
Tablier 17852.57 17.1 16908.95 7.6 0.8 13.13 -8.26 -0
Pieu 17849.4 15.25 16908.49 0.9 3.3 0.9 -8.26 0
Pieu 17855.74 15.27 16909.41 0.9 3.25 0.9 -8.26 0
Tablier 17850.86 17.1 16920.76 7.6 0.8 13.13 -8.26 -0
Pieu 17847.69 15.27 16920.3 0.9 3.25 0.9 -8.26 0
Pieu 17854.02 15.25 16921.22 0.9 3.3 0.9 -8.26 0
Tablier 17849.14 17.1 16932.57 7.6 0.8 13.13 -8.26 -0
Pieu 17845.98 15.32 16932.11 0.9 3.15 0.9 -8.26 0
Pieu 17852.31 15.36 16933.03 0.9 3.08 0.9 -8.26 0
Tablier 17847.43 17.1 16944.38 7.6 0.8 13.13 -8.26 -0
Pieu 17844.26 15.36 16943.92 0.9 3.08 0.9 -8.26 0
Pieu 17850.6 15.44 16944.84 0.9 2.92 0.9 -8.26 0
Tablier 17845.71 17.1 16956.19 7.6 0.8 13.13 -8.26 -0
Pieu 17842.55 15.36 16955.73 0.9 3.08 0.9 -8.26 0
Pieu 17848.88 15.44 16956.65 0.9 2.92 0.9 -8.26 0
Tablier 17844.43 17.1 16965.05 7.6 0.8 7.17 -8.26 -0
Pieu 17841.26 15.35 16964.59 0.9 3.11 0.9 -8.26 0
Pieu 17847.6 15.4 16965.51 0.9 3 0.9 -8.26 0
Tablier 17842 17.1 16971 7.6 0.8 8.41 -33.69 -0
Pieu 17839.34 15.39 16969.22 0.9 3.02 0.9 -33.69 0
Pieu 17844.66 15.48 16972.78 0.9 2.85 0.9 -33.69 0
Tablier 17837 17.1 16975.5 7.6 0.8 7.91 -63.43 -0
Pieu 17835.57 15.44 16972.64 0.9 2.92 0.9 -63.43 0
Pieu 17838.43 15.5 16978.36 0.9 2.8 0.9 -63.43 0
Tablier 17828.5 17.1 16975.75 7.6 0.8 12.48 -102.8 -0
Pieu 17829.21 15.4 16972.63 0.9 3.01 0.9 -102.8 0
Pieu 17827.79 15.45 16978.87 0.9 2.9 0.9 -102.8 0
Tablier 17817.5 17.1 16973.25 7.6 0.8 12.48 -102.8 -0
Pieu 17818.21 15.45 16970.13 0.9 2.9 0.9 -102.8 0
Pieu 17816.79 15.53 16976.37 0.9 2.74 0.9 -102.8 0
Tablier 17808.5 17.1 16970.5 7.6 0.8 8.82 -113.2 -0
Pieu 17809.76 15.45 16967.56 0.9 2.9 0.9 -113.2 0
Pieu 17807.24 15.49 16973.44 0.9 2.83 0.9 -113.2 0
Tablier 17800.9 17.1 16964.67 7.6 0.8 13.12 -136.57 -0
Pieu 17803.23 15.44 16962.47 0.9 2.92 0.9 -136.57 0
Pieu 17798.58 15.49 16966.87 0.9 2.82 0.9 -136.57 0
Tablier 17792.71 17.1 16956.02 7.6 0.8 13.12 -136.57 -0
Pieu 17795.04 15.4 16953.82 0.9 3 0.9 -136.57 0
Pieu 17790.39 15.45 16958.22 0.9 2.9 0.9 -136.57 0
Tablier 17784.52 17.1 16947.37 7.6 0.8 13.12 -136.57 -0
Pieu 17786.84 15.28 16945.17 0.9 3.23 0.9 -136.57 0
Pieu 17782.2 15.4 16949.57 0.9 3 0.9 -136.57 0
Tablier 17776.33 17.1 16938.71 7.6 0.8 13.12 -136.57 -0
Pieu 17778.65 15.28 16936.51 0.9 3.24 0.9 -136.57 0
Pieu 17774 15.34 16940.91 0.9 3.13 0.9 -136.57 0
Tablier 17768.13 17.1 16930.06 7.6 0.8 13.12 -136.57 -0
Pieu 17770.46 15.4 16927.86 0.9 3 0.9 -136.57 0
Pieu 17765.81 15.42 16932.26 0.9 2.95 0.9 -136.57 0
Tablier 17759.94 17.1 16921.4 7.6 0.8 13.12 -136.57 -0
Pieu 17762.27 15.64 16919.2 0.9 2.52 0.9 -136.57 0
Pieu 17757.62 15.67 16923.6 0.9 2.45 0.9 -136.57 0
Tablier 17751.75 17.1 16912.75 7.6 0.8 13.12 -136.57 -0
Pieu 17754.07 15.8 16910.55 0.9 2.2 0.9 -136.57 0
Pieu 17749.43 15.81 16914.95 0.9 2.18 0.9 -136.57 0
Tablier 17743.56 17.1 16904.1 7.6 0.8 13.12 -136.57 -0
Pieu 17745.88 15.85 16901.9 0.9 2.1 0.9 -136.57 0
Pieu 17741.23 15.86 16906.3 0.9 2.08 0.9 -136.57 0
Tablier 17736.73 17.1 16896.88 7.6 0.8 9.14 -136.57 -0
Pieu 17739.05 15.89 16894.68 0.9 2.02 0.9 -136.57 0
Pieu 17734.41 15.96 16899.08 0.9 1.88 0.9 -136.57 0
Tablier 17732 17.1 16888.75 7.6 0.8 12.44 -159.15 -0
Pieu 17734.99 15.9 16887.61 0.9 2 0.9 -159.15 0
Pieu 17729.01 15.96 16889.89 0.9 1.88 0.9 -159.15 0
Tablier 17728 17.1 16878.25 7.6 0.8 12.44 -159.15 -0
Tablier 17726.5 17.1 16870.5 7.6 0.8 6.3 168.69 -0
Tablier 17729.33 17.1 16865.96 7.6 0.8 7.4 131.19 -0
Tablier 17736.67 17.1 16860.67 7.6 0.8 13.13 123.02 -0
Tablier 17746.67 17.1 16854.17 7.6 0.8 13.13 123.02 -0
Tablier 17756.67 17.1 16847.67 7.6 0.8 13.13 123.02 -0
Pieu 17758.41 15.95 16850.35 0.9 1.9 0.9 123.02 0
Pieu 17754.92 15.96 16844.98 0.9 1.88 0.9 123.02 0
Tablier 17766.67 17.1 16841.17 7.6 0.8 13.13 123.02 -0
Pieu 17768.41 15.95 16843.85 0.9 1.9 0.9 123.02 0
Pieu 17764.92 15.99 16838.48 0.9 1.82 0.9 123.02 0
Tablier 17776.67 17.1 16834.67 7.6 0.8 13.13 123.02 -0
Pieu 17778.41 15.95 16837.35 0.9 1.9 0.9 123.02 0
Pieu 17774.92 15.97 16831.98 0.9 1.86 0.9 123.02 0
Tablier 17786.67 17.1 16828.17 7.6 0.8 13.13 123.02 -0
Pieu 17788.41 15.97 16830.85 0.9 1.85 0.9 123.02 0
Pieu 17784.92 15.99 16825.48 0.9 1.82 0.9 123.02 0
Tablier 17796.67 17.1 16821.67 7.6 0.8 13.13 123.02 -0
Pieu 17798.41 15.97 16824.35 0.9 1.85 0.9 123.02 0
Pieu 17794.92 15.95 16818.98 0.9 1.9 0.9 123.02 0
Tablier 17805.83 17.1 16815.71 7.6 0.8 11.14 123.02 -0
Pieu 17807.58 15.82 16818.39 0.9 2.15 0.9 123.02 0
Pieu 17804.09 15.82 16813.03 0.9 2.15 0.9 123.02 0
Tablier 17813.5 17.1 16812 7.6 0.8 8.48 105.95 -0
Pieu 17814.38 15.71 16815.08 0.9 2.38 0.9 105.95 0
Pieu 17812.62 15.72 16808.92 0.9 2.37 0.9 105.95 0
Tablier 17820.5 17.1 16812 7.6 0.8 8.48 74.05 -0
Pieu 17819.62 15.7 16815.08 0.9 2.4 0.9 74.05 0
Pieu 17821.38 15.7 16808.92 0.9 2.4 0.9 74.05 0
Tablier 17949.5 17.1 16830.75 7.6 0.8 12.74 72.35 -0
Pieu 17948.53 15.65 16833.8 0.9 2.5 0.9 72.35 0
Pieu 17950.47 15.7 16827.7 0.9 2.4 0.9 72.35 0
Tablier 17960.5 17.1 16834.25 7.6 0.8 12.74 72.35 -0
Pieu 17959.53 15.74 16837.3 0.9 2.33 0.9 72.35 0
Pieu 17961.47 15.82 16831.2 0.9 2.15 0.9 72.35 0
Tablier 17968.5 17.1 16839 7.6 0.8 9.01 39.81 -0
Pieu 17966.04 15.8 16841.05 0.9 2.2 0.9 39.81 0
Pieu 17970.96 15.86 16836.95 0.9 2.08 0.9 39.81 0
Tablier 17972.1 17.1 16847.88 7.6 0.8 13.17 10.55 -0
Pieu 17968.95 15.74 16848.47 0.9 2.33 0.9 10.55 0
Pieu 17975.24 15.77 16847.3 0.9 2.25 0.9 10.55 0
Tablier 17974.29 17.1 16859.65 7.6 0.8 13.17 10.55 -0
Pieu 17971.14 15.48 16860.24 0.9 2.84 0.9 10.55 0
Pieu 17977.43 15.5 16859.07 0.9 2.81 0.9 10.55 0
Tablier 17976.48 17.1 16871.42 7.6 0.8 13.17 10.55 -0
Pieu 17973.33 15.45 16872.01 0.9 2.9 0.9 10.55 0
Pieu 17979.63 15.41 16870.84 0.9 2.99 0.9 10.55 0
Tablier 17978.67 17.1 16883.19 7.6 0.8 13.17 10.55 -0
Pieu 17975.53 15.46 16883.78 0.9 2.88 0.9 10.55 0
Pieu 17981.82 15.44 16882.61 0.9 2.92 0.9 10.55 0
Tablier 17980.87 17.1 16894.96 7.6 0.8 13.17 10.55 -0
Pieu 17977.72 15.32 16895.55 0.9 3.15 0.9 10.55 0
Pieu 17984.01 15.35 16894.38 0.9 3.1 0.9 10.55 0
Tablier 17983.06 17.1 16906.73 7.6 0.8 13.17 10.55 -0
Pieu 17979.91 15.31 16907.32 0.9 3.17 0.9 10.55 0
Pieu 17986.2 15.35 16906.14 0.9 3.1 0.9 10.55 0
Tablier 17985.25 17.1 16918.5 7.6 0.8 13.17 10.55 -0
Pieu 17982.1 15.19 16919.09 0.9 3.42 0.9 10.55 0
Pieu 17988.4 15.27 16917.91 0.9 3.25 0.9 10.55 0
Tablier 17987.44 17.1 16930.27 7.6 0.8 13.17 10.55 -0
Pieu 17984.3 15.15 16930.86 0.9 3.5 0.9 10.55 0
Pieu 17990.59 15.16 16929.68 0.9 3.47 0.9 10.55 0
Tablier 17989.27 17.1 16940.08 7.6 0.8 9.18 10.55 -0
Pieu 17986.12 15.1 16940.66 0.9 3.6 0.9 10.55 0
Pieu 17992.42 15.14 16939.49 0.9 3.52 0.9 10.55 0
Tablier 17989.5 17.1 16947.5 7.6 0.8 8.27 -8.13 -0
Pieu 17986.33 15.04 16947.05 0.9 3.72 0.9 -8.13 0
Pieu 17992.67 15.04 16947.95 0.9 3.71 0.9 -8.13 0
Tablier 17986.5 17.1 16954 7.6 0.8 9.01 -39.81 -0
Pieu 17984.04 14.98 16951.95 0.9 3.85 0.9 -39.81 0
Pieu 17988.96 14.95 16956.05 0.9 3.9 0.9 -39.81 0
Tablier 17978.81 17.1 16959.92 7.6 0.8 13.11 -60.64 -0
Pieu 17977.24 14.96 16957.13 0.9 3.88 0.9 -60.64 0
Pieu 17980.38 14.96 16962.71 0.9 3.88 0.9 -60.64 0
Tablier 17968.43 17.1 16965.76 7.6 0.8 13.11 -60.64 -0
Pieu 17966.86 14.95 16962.97 0.9 3.9 0.9 -60.64 0
Pieu 17970 14.95 16968.55 0.9 3.9 0.9 -60.64 0
Tablier 17958.05 17.1 16971.59 7.6 0.8 13.11 -60.64 -0
Pieu 17956.49 14.94 16968.81 0.9 3.92 0.9 -60.64 0
Pieu 17959.62 14.92 16974.38 0.9 3.95 0.9 -60.64 0
Tablier 17947.68 17.1 16977.43 7.6 0.8 13.11 -60.64 -0
Pieu 17946.11 14.85 16974.64 0.9 4.1 0.9 -60.64 0
Pieu 17949.24 14.87 16980.22 0.9 4.06 0.9 -60.64 0
Tablier 17937.3 17.1 16983.27 7.6 0.8 13.11 -60.64 -0
Pieu 17935.73 14.86 16980.48 0.9 4.08 0.9 -60.64 0
Pieu 17938.87 14.89 16986.06 0.9 4.02 0.9 -60.64 0
Tablier 17926.92 17.1 16989.11 7.6 0.8 13.11 -60.64 -0
Pieu 17925.35 14.9 16986.32 0.9 4 0.9 -60.64 0
Pieu 17928.49 14.95 16991.9 0.9 3.9 0.9 -60.64 0
Tablier 17920.06 17.1 16992.61 7.6 0.8 4.73 -70.59 -0
Pieu 17919 14.94 16989.6 0.9 3.92 0.9 -70.59 0
Pieu 17921.13 14.96 16995.63 0.9 3.89 0.9 -70.59 0
Tablier 17915.2 17.1 16993.6 7.6 0.8 7.65 -82.87 -0
Pieu 17914.8 14.99 16990.42 0.9 3.83 0.9 -82.87 0
Pieu 17915.6 14.99 16996.78 0.9 3.81 0.9 -82.87 0
Tablier 17906.35 17.1 16992.59 7.6 0.8 12.84 -104.04 -0
Pieu 17907.13 15.08 16989.48 0.9 3.64 0.9 -104.04 0
Pieu 17905.58 15.15 16995.69 0.9 3.5 0.9 -104.04 0
Tablier 17895.06 17.1 16989.76 7.6 0.8 12.84 -104.04 -0
Pieu 17895.83 15.15 16986.66 0.9 3.5 0.9 -104.04 0
Pieu 17894.28 15.29 16992.87 0.9 3.22 0.9 -104.04 0
Tablier 17884.71 17.1 16987.18 7.6 0.8 10.9 -104.04 -0
Pieu 17885.48 15.29 16984.07 0.9 3.21 0.9 -104.04 0
Pieu 17883.93 15.32 16990.28 0.9 3.15 0.9 -104.04 0
Tablier 17877 17.1 16984 7.6 0.8 8.41 -123.69 -0
Pieu 17878.78 15.38 16981.34 0.9 3.03 0.9 -123.69 0
Pieu 17875.22 15.44 16986.66 0.9 2.92 0.9 -123.69 0
Tablier 17873.5 17.1 16978.5 7.6 0.8 8.27 -171.87 -0
Pieu 17876.67 15.4 16978.05 0.9 3 0.9 -171.87 0
Pieu 17870.33 15.41 16978.95 0.9 2.97 0.9 -171.87 0
Tablier 17873.83 17.1 16969.09 7.6 0.8 13.13 172 -0
Pieu 17877 15.31 16969.54 0.9 3.17 0.9 172 0
Pieu 17870.66 15.38 16968.65 0.9 3.05 0.9 172 0
Tablier 17875.49 17.1 16957.28 7.6 0.8 13.13 172 -0
Pieu 17878.66 15.2 16957.72 0.9 3.4 0.9 172 0
Pieu 17872.32 15.27 16956.83 0.9 3.25 0.9 172 0
Tablier 17877.15 17.1 16945.46 7.6 0.8 13.13 172 -0
Pieu 17880.32 15.35 16945.91 0.9 3.1 0.9 172 0
Pieu 17873.99 15.36 16945.02 0.9 3.08 0.9 172 0
Tablier 17878.82 17.1 16933.65 7.6 0.8 13.13 172 -0
Pieu 17881.98 15.35 16934.09 0.9 3.1 0.9 172 0
Pieu 17875.65 15.4 16933.2 0.9 3 0.9 172 0
Tablier 17880.48 17.1 16921.83 7.6 0.8 13.13 172 -0
Pieu 17883.65 15.38 16922.28 0.9 3.05 0.9 172 0
Pieu 17877.31 15.4 16921.39 0.9 3 0.9 172 0
Tablier 17882.14 17.1 16910.02 7.6 0.8 13.13 172 -0
Pieu 17885.31 15.3 16910.46 0.9 3.2 0.9 172 0
Pieu 17878.97 15.3 16909.57 0.9 3.2 0.9 172 0
Tablier 17883.8 17.1 16898.2 7.6 0.8 13.13 172 -0
Pieu 17886.97 15.29 16898.65 0.9 3.22 0.9 172 0
Pieu 17880.63 15.3 16897.75 0.9 3.2 0.9 172 0
Tablier 17885.46 17.1 16886.38 7.6 0.8 13.13 172 -0
Pieu 17888.63 15.21 16886.83 0.9 3.38 0.9 172 0
Pieu 17882.29 15.2 16885.94 0.9 3.4 0.9 172 0
Tablier 17887.12 17.1 16874.57 7.6 0.8 13.13 172 -0
Pieu 17890.29 15.24 16875.01 0.9 3.33 0.9 172 0
Pieu 17883.95 15.25 16874.12 0.9 3.3 0.9 172 0
Tablier 17888.78 17.1 16862.75 7.6 0.8 13.13 172 -0
Pieu 17891.95 15.39 16863.2 0.9 3.02 0.9 172 0
Pieu 17885.62 15.4 16862.31 0.9 3 0.9 172 0
Tablier 17890.31 17.1 16851.92 7.6 0.8 11.14 172 -0
Pieu 17893.48 15.52 16852.37 0.9 2.75 0.9 172 0
Pieu 17887.14 15.51 16851.48 0.9 2.78 0.9 172 0
Tablier 17894 17.1 16844 7.6 0.8 9.69 135 -0
Pieu 17896.26 15.63 16846.26 0.9 2.55 0.9 135 0
Pieu 17891.74 15.65 16841.74 0.9 2.5 0.9 135 0
Tablier 17902.45 17.1 16839.23 7.6 0.8 12.67 108 -0
Pieu 17903.44 15.69 16842.27 0.9 2.42 0.9 108 0
Pieu 17901.47 15.7 16836.18 0.9 2.4 0.9 108 0
Tablier 17913.36 17.1 16835.68 7.6 0.8 12.67 108 -0
Pieu 17914.35 15.65 16838.73 0.9 2.5 0.9 108 0
Pieu 17912.37 15.66 16832.64 0.9 2.49 0.9 108 0
Tablier 17924.27 17.1 16832.14 7.6 0.8 12.67 108 -0
Pieu 17925.26 15.61 16835.18 0.9 2.58 0.9 108 0
Pieu 17923.28 15.65 16829.09 0.9 2.5 0.9 108 0
Tablier 17933.36 17.1 16829.18 7.6 0.8 8.85 108 -0
Pieu 17934.35 15.57 16832.23 0.9 2.65 0.9 108 0
Pieu 17932.37 15.63 16826.14 0.9 2.55 0.9 108 0
Tablier 17940.5 17.1 16828.5 7.6 0.8 8.27 81.87 -0
Pieu 17940.05 15.61 16831.67 0.9 2.58 0.9 81.87 0
Pieu 17940.95 15.64 16825.33 0.9 2.52 0.9 81.87 0
Tablier 17935.5 18.33 16536.5 7.6 0.8 8.82 -66.8 1.18
Tablier 17926.51 18.17 16535.86 7.6 0.8 12.98 -111.34 0.73
Tablier 17915.54 18.11 16531.57 7.6 0.8 12.98 -111.34 -0.12
Tablier 17904.57 17.99 16527.29 7.6 0.8 12.98 -111.34 1.34
Tablier 17893.6 17.79 16523 7.6 0.8 12.98 -111.34 0.61
Tablier 17882.63 17.81 16518.71 7.6 0.8 12.98 -111.34 -0.85
Tablier 17872.57 17.95 16514.79 7.6 0.8 11.02 -111.34 -0.58
Tablier 17866 18 16511 7.6 0.8 6.86 -135 -0
Tablier 17863 18 16506 7.6 0.8 7.52 -161.57 -0
Tablier 17863 17.96 16499 7.6 0.8 9.45 165.96 0.61
Tablier 17867.59 17.91 16490.24 7.6 0.8 13.12 143 0.06
Tablier 17874.76 17.9 16480.72 7.6 0.8 13.12 143 -0
Tablier 17881.93 17.95 16471.2 7.6 0.8 13.12 143 -0.48
Tablier 17889.11 18.08 16461.67 7.6 0.8 13.12 143 -0.81
Tablier 17896.28 18.26 16452.15 7.6 0.8 13.12 143 -0.87
Tablier 17903.46 18.48 16442.63 7.6 0.8 13.12 143 -1.2
Tablier 17910.63 18.73 16433.11 7.6 0.8 13.12 143 -1.2
Tablier 17917.28 19.01 16424.67 7.6 0.8 10.77 140.23 -1.95
Tablier 17922.5 19.27 16419.67 7.6 0.8 6.29 121.61 -2.25
Tablier 17926.33 19.45 16417.67 7.6 0.8 4.79 111.8 -2.39
Tablier 17933.25 19.64 16418.5 7.6 0.8 12.12 74.05 -1.18
Tablier 17940.25 19.8 16420.5 7.6 0.8 4.84 74.05 -1.57
Tablier 17944.5 19.87 16424 7.6 0.8 9.01 39.81 -0.37
Tablier 17949.03 19.91 16432.47 7.6 0.8 12.87 20.35 -0.12
Tablier 17953.09 19.92 16443.41 7.6 0.8 12.87 20.35 -0
Tablier 17957.15 19.95 16454.35 7.6 0.8 12.87 20.35 -0.25
Tablier 17961.21 19.87 16465.29 7.6 0.8 12.87 20.35 1.07
Tablier 17965.26 19.7 16476.24 7.6 0.8 12.87 20.35 0.52
Tablier 17968.65 19.72 16485.35 7.6 0.8 8.98 20.35 -1.1
Tablier 17970 19.75 16492 7.6 0.8 7.2 0 0.95
Tablier 17966.42 19.7 16499.62 7.6 0.8 12.88 -37.78 -0
Tablier 17959.27 19.47 16508.85 7.6 0.8 12.89 -37.78 2.27
Tablier 17952.12 19.05 16518.08 7.6 0.8 12.88 -37.78 1.87
Tablier 17944.96 18.69 16527.31 7.6 0.8 12.88 -37.78 1.62
Tablier 17940.19 18.47 16533.46 7.6 0.8 5.09 -37.78 1.75
Tablier 17915.5 17.1 16680.5 7.6 0.8 6.3 78.69 -0
Tablier 17920 17.12 16682.5 7.6 0.8 6.2 53.13 -0.57
Tablier 17924 17.22 16688 7.6 0.8 10.15 26.57 -0.96
Tablier 17926 17.3 16697.94 7.6 0.8 13.08 0 -0
Tablier 17926 17.22 16709.82 7.6 0.8 13.08 0 0.72
Tablier 17926 17.12 16721.71 7.6 0.8 13.08 0 0.24
Tablier 17926 17.1 16733.59 7.6 0.8 13.08 0 -0
Tablier 17926 17.1 16745.47 7.6 0.8 13.08 0 -0
Tablier 17926 17.1 16757.35 7.6 0.8 13.08 0 -0
Tablier 17926 17.1 16769.24 7.6 0.8 13.08 0 -0
Tablier 17926 17.1 16781.12 7.6 0.8 13.08 0 -0
Tablier 17925.75 17.1 16790.78 7.6 0.8 8.66 -3.84 -0
Tablier 17924.25 17.1 16797.5 7.6 0.8 7.7 -22.62 -0
Tablier 17922.5 17.1 16801.25 7.6 0.8 3 -33.69 -0
Pieu 17919.84 15.99 16799.47 0.9 1.82 0.9 -33.69 0
Pieu 17925.16 15.97 16803.03 0.9 1.85 0.9 -33.69 0
Tablier 17916.32 17.1 16803.89 7.6 0.8 13.18 -71.57 -0
Pieu 17915.3 15.96 16800.86 0.9 1.88 0.9 -71.57 0
Pieu 17917.33 15.94 16806.93 0.9 1.92 0.9 -71.57 0
Tablier 17904.95 17.1 16807.68 7.6 0.8 13.18 -71.57 -0
Pieu 17903.94 15.95 16804.65 0.9 1.9 0.9 -71.57 0
Pieu 17905.96 15.94 16810.72 0.9 1.92 0.9 -71.57 0
Tablier 17893.58 17.1 16811.47 7.6 0.8 13.18 -71.57 -0
Pieu 17892.57 15.88 16808.44 0.9 2.05 0.9 -71.57 0
Pieu 17894.59 15.81 16814.51 0.9 2.17 0.9 -71.57 0
Tablier 17885.95 17.1 16813.68 7.6 0.8 5.15 -80.79 -0
Pieu 17885.44 15.79 16810.53 0.9 2.22 0.9 -80.79 0
Pieu 17886.46 15.71 16816.84 0.9 2.38 0.9 -80.79 0
Tablier 17882 17.1 16814 7.6 0.8 5.2 -90 -0
Pieu 17882 15.79 16810.8 0.9 2.22 0.9 -90 0
Pieu 17882 15.71 16817.2 0.9 2.38 0.9 -90 0
Tablier 17875.03 17.1 16810.79 7.6 0.8 13.02 -122.86 -0
Pieu 17876.77 15.82 16808.1 0.9 2.16 0.9 -122.86 0
Pieu 17873.3 15.7 16813.48 0.9 2.39 0.9 -122.86 0
Tablier 17865.1 17.1 16804.38 7.6 0.8 13.02 -122.86 -0
Pieu 17866.84 15.85 16801.69 0.9 2.1 0.9 -122.86 0
Pieu 17863.37 15.79 16807.07 0.9 2.22 0.9 -122.86 0
Tablier 17855.17 17.1 16797.97 7.6 0.8 13.02 -122.86 -0
Pieu 17856.91 15.99 16795.28 0.9 1.82 0.9 -122.86 0
Pieu 17853.44 15.87 16800.65 0.9 2.06 0.9 -122.86 0
Tablier 17845.24 17.1 16791.55 7.6 0.8 13.02 -122.86 -0
Tablier 17836.14 17.1 16785.67 7.6 0.8 11.05 -122.86 -0
Tablier 17830.5 17.1 16780.5 7.6 0.8 7.03 -149.04 -0
Tablier 17827.97 17.1 16772.24 7.6 0.8 12.91 -169.9 -0
Tablier 17825.92 17.1 16760.71 7.6 0.8 12.91 -169.9 -0
Tablier 17823.87 17.1 16749.18 7.6 0.8 12.91 -169.9 -0
Tablier 17821.82 17.1 16737.66 7.6 0.8 12.91 -169.9 -0
Tablier 17819.76 17.1 16726.13 7.6 0.8 12.91 -169.9 -0
Tablier 17817.71 17.15 16714.61 7.6 0.8 12.91 -169.9 -0.49
Tablier 17816.34 17.24 16706.92 7.6 0.8 5.1 -169.9 -1.28
Tablier 17817 17.39 16701 7.6 0.8 9.45 165.96 -1.48
Tablier 17819.5 17.54 16695.5 7.6 0.8 5.44 135 -1.01
Tablier 17826.87 17.65 16693.11 7.6 0.8 13.08 98.65 -0.72
Tablier 17838.62 17.76 16691.32 7.6 0.8 13.08 98.65 -0.36
Tablier 17850.36 17.73 16689.53 7.6 0.8 13.08 98.65 0.66
Tablier 17862.11 17.51 16687.74 7.6 0.8 13.08 98.65 1.51
Tablier 17873.85 17.28 16685.96 7.6 0.8 13.08 98.65 0.72
Tablier 17885.6 17.15 16684.17 7.6 0.8 13.08 98.65 0.48
Tablier 17897.34 17.1 16682.38 7.6 0.8 13.08 98.65 -0
Tablier 17908.11 17.1 16680.74 7.6 0.8 11.1 98.65 -0
Tablier 17972.6 17.1 16807.2 7.6 0.8 12.58 -108.43 -0
Tablier 17963.6 17.1 16804.2 7.6 0.8 8.79 -108.43 -0
Tablier 17957.5 17.1 16799 7.6 0.8 10.63 -147.99 -0
Tablier 17955.05 17.1 16789.09 7.6 0.8 13.01 179.55 -0
Tablier 17955.14 17.1 16777.28 7.6 0.8 13.01 179.55 -0
Tablier 17955.23 17.22 16765.47 7.6 0.8 13.02 179.55 -1.15
Tablier 17955.33 17.4 16753.66 7.6 0.8 13.01 179.55 -0.61
Tablier 17955.42 17.59 16741.84 7.6 0.8 13.02 179.55 -1.21
Tablier 17955.52 17.71 16730.03 7.6 0.8 13.01 179.55 0.06
Tablier 17955.61 17.7 16718.22 7.6 0.8 13.01 179.55 -0
Tablier 17955.7 17.69 16706.41 7.6 0.8 13.01 179.55 0.12
Tablier 17955.8 17.74 16694.59 7.6 0.8 13.01 179.55 -0.61
Tablier 17955.89 17.74 16682.78 7.6 0.8 13.01 179.55 0.55
Tablier 17955.97 17.64 16672.94 7.6 0.8 9.08 179.55 0.64
Tablier 17959.5 17.66 16665 7.6 0.8 11.83 138.81 -0.64
Tablier 17966 17.76 16660 7.6 0.8 7.53 108.43 -0.74
Tablier 17974.82 17.92 16659.97 7.6 0.8 13.01 80.54 -1.21
Tablier 17986.47 18.2 16661.91 7.6 0.8 13.01 80.54 -1.46
Tablier 17998.12 18.43 16663.85 7.6 0.8 13.01 80.54 -0.79
Tablier 18009.76 18.53 16665.79 7.6 0.8 13.01 80.54 -0.18
Tablier 18021.41 18.69 16667.74 7.6 0.8 13.01 80.54 -1.33
Tablier 18031.12 18.98 16669.35 7.6 0.8 9.08 80.54 -2.18
Tablier 18037.5 19.19 16672 7.6 0.8 7.6 51.34 -1.12
Tablier 18041.5 19.29 16678 7.6 0.8 9.74 20.56 -0.5
Tablier 18041.91 19.1 16687.84 7.6 0.8 13.08 -10.59 2.17
Tablier 18039.73 18.8 16699.51 7.6 0.8 13.08 -10.59 0.72
Tablier 18037.55 18.64 16711.18 7.6 0.8 13.08 -10.59 0.78
Tablier 18035.36 18.44 16722.85 7.6 0.8 13.08 -10.59 1.15
Tablier 18033.18 18.2 16734.53 7.6 0.8 13.08 -10.59 1.21
Tablier 18031 17.99 16746.2 7.6 0.8 13.08 -10.59 0.84
Tablier 18028.82 17.81 16757.87 7.6 0.8 13.08 -10.59 0.84
Tablier 18026.64 17.61 16769.55 7.6 0.8 13.08 -10.59 1.09
Tablier 18024.45 17.41 16781.22 7.6 0.8 13.08 -10.59 0.84
Tablier 18023.18 17.33 16788.03 7.6 0.8 3.18 -10.59 -0
Tablier 18019.5 17.21 16792.5 7.6 0.8 11.1 -45 1.3
Tablier 18010.71 17.1 16798.29 7.6 0.8 12.74 -66.57 -0
Tablier 18000.12 17.1 16802.88 7.6 0.8 12.74 -66.57 -0
Tablier 17990.41 17.1 16807.09 7.6 0.8 10.82 -66.57 -0
Tablier 17982 17.1 16809 7.6 0.8 9.2 -90 -0
Tablier 18031.1 18.94 16639.97 7.6 0.8 13.18 -99.95 1.08
Tablier 18019.31 18.87 16637.9 7.6 0.8 13.17 -99.95 -0.39
Tablier 18007.52 18.89 16635.83 7.6 0.8 13.17 -99.95 0.15
Tablier 17995.72 18.74 16633.76 7.6 0.8 13.18 -99.95 1.32
Tablier 17984.91 18.5 16631.86 7.6 0.8 11.18 -99.95 1.15
Tablier 17977.5 18.29 16629.5 7.6 0.8 7.03 -120.96 2.09
Tablier 17973 18.16 16625 7.6 0.8 8.41 -146.31 0.5
Tablier 17969.5 18.16 16616.21 7.6 0.8 13.15 -165.47 -0.36
Tablier 17966.5 18.28 16604.64 7.6 0.8 13.15 -165.47 -0.72
Tablier 17963.5 18.37 16593.07 7.6 0.8 13.15 -165.47 -0.24
Tablier 17960.5 18.4 16581.5 7.6 0.8 13.15 -165.47 -0
Tablier 17958 18.45 16571.86 7.6 0.8 9.17 -165.47 -0.72
Tablier 17957 18.55 16565 7.6 0.8 7.2 180 -0.95
Tablier 17958 18.56 16559.5 7.6 0.8 6.59 158.2 0.8
Tablier 17962.69 18.66 16552.38 7.6 0.8 13.02 141.34 -1.33
Tablier 17970.08 18.99 16543.15 7.6 0.8 13.03 141.34 -1.82
Tablier 17977.46 19.47 16533.92 7.6 0.8 13.04 141.34 -2.81
Tablier 17984.85 19.94 16524.69 7.6 0.8 13.03 141.34 -1.79
Tablier 17991.02 20.21 16517.54 7.6 0.8 8.3 135.66 -1.41
Tablier 17994.75 20.33 16514 7.6 0.8 4.4 128.66 -1.12
Tablier 18001.83 20.51 16513.42 7.6 0.8 12.9 85.91 -1.41
Tablier 18013.5 20.84 16514.25 7.6 0.8 12.9 85.91 -1.84
Tablier 18025.17 21.24 16515.08 7.6 0.8 12.9 85.91 -2.08
Tablier 18036.83 21.78 16515.92 7.6 0.8 12.92 85.91 -3.24
Tablier 18048.5 22.46 16516.75 7.6 0.8 12.92 85.91 -3.36
Tablier 18060.17 23.1 16517.58 7.6 0.8 12.91 85.91 -2.94
Tablier 18068.5 23.47 16519 7.6 0.8 6.59 68.2 -1.6
Tablier 18073 23.55 16523 7.6 0.8 8.41 33.69 -0
Tablier 18075.5 23.47 16529.5 7.6 0.8 8.27 8.13 1.32
Tablier 18074.56 23.16 16538.77 7.6 0.8 13.1 -14.04 2.2
Tablier 18071.67 22.77 16550.31 7.6 0.8 13.1 -14.04 1.6
Tablier 18068.79 22.47 16561.85 7.6 0.8 13.1 -14.04 1.26
Tablier 18065.9 22.26 16573.38 7.6 0.8 13.09 -14.04 0.72
Tablier 18063.02 21.98 16584.92 7.6 0.8 13.1 -14.04 1.99
Tablier 18060.13 21.51 16596.46 7.6 0.8 13.11 -14.04 2.53
Tablier 18057.25 20.87 16608 7.6 0.8 13.12 -14.04 3.61
Tablier 18054.37 20.28 16619.54 7.6 0.8 13.1 -14.04 2.14
Tablier 18051.96 19.91 16629.15 7.6 0.8 9.13 -14.04 2.17
Tablier 18048 19.58 16636 7.6 0.8 9.69 -45 2.36
Tablier 18041 19.23 16640 7.6 0.8 9.45 -75.96 2.47
Tablier 17943.3 20.24 16390.5 7.6 0.8 13 -104.74 2.13
Tablier 17933.13 19.95 16387.67 7.6 0.8 10.52 -106.62 0.92
Tablier 17927.33 19.85 16385.67 7.6 0.8 4.18 -116.57 0.96
Tablier 17923 19.87 16381 7.6 0.8 11.2 -143.13 -0.57
Tablier 17917 20.01 16373 7.6 0.8 11.2 -143.13 -1
Tablier 17911 20.08 16365 7.6 0.8 11.2 -143.13 0.21
Tablier 17905 20.08 16357 7.6 0.8 11.2 -143.13 -0.21
Tablier 17899 20.03 16349 7.6 0.8 11.2 -143.13 0.86
Tablier 17895 19.96 16342 7.6 0.8 7.52 -161.57 -0.23
Tablier 17895 20.01 16334.5 7.6 0.8 10.42 167.47 -0.47
Tablier 17899.77 20.1 16325.37 7.6 0.8 13.14 140.83 -0.48
Tablier 17907.31 20.25 16316.11 7.6 0.8 13.14 140.83 -0.93
Tablier 17914.86 20.65 16306.86 7.6 0.8 13.16 140.83 -2.91
Tablier 17922.4 21.14 16297.6 7.6 0.8 13.15 140.83 -1.8
Tablier 17929.94 21.46 16288.34 7.6 0.8 13.14 140.83 -1.32
Tablier 17937.48 21.65 16279.36 7.6 0.8 12.72 139.15 -0.47
Tablier 17943.12 21.73 16273.5 7.6 0.8 6 128.66 -0.97
Tablier 17947 21.82 16271.5 7.6 0.8 5.32 104.04 -1.39
Tablier 17953 21.94 16272.5 7.6 0.8 9.74 69.44 -0.84
Tablier 17961.67 22.1 16277.6 7.6 0.8 12.99 52.35 -0.97
Tablier 17971 22.37 16284.8 7.6 0.8 12.99 52.35 -1.7
Tablier 17980.33 22.7 16292 7.6 0.8 12.99 52.35 -1.46
Tablier 17989.67 22.96 16299.2 7.6 0.8 12.99 52.35 -1.09
Tablier 17999 23.19 16306.4 7.6 0.8 12.99 52.35 -1.09
Tablier 18008.33 23.49 16313.6 7.6 0.8 12.99 52.35 -1.82
Tablier 18017.67 23.84 16320.8 7.6 0.8 12.99 52.35 -1.58
Tablier 18025.17 24.15 16326.83 7.6 0.8 8.66 49.44 -2.3
Tablier 18029.5 24.37 16331.12 7.6 0.8 6 38.66 -1.79
Tablier 18031.5 24.45 16335.5 7.6 0.8 6.3 11.31 -0
Tablier 18031.5 24.39 16340.5 7.6 0.8 6.3 -11.31 1.4
Tablier 18027.67 24.16 16346.02 7.6 0.8 10.2 -47.75 2.07
Tablier 18019.37 23.75 16352.2 7.6 0.8 12.98 -57.69 2.43
Tablier 18009.41 23.23 16358.49 7.6 0.8 12.99 -57.69 2.67
Tablier 17999.46 22.75 16364.78 7.6 0.8 12.98 -57.69 1.95
Tablier 17989.51 22.3 16371.07 7.6 0.8 12.98 -57.69 2.43
Tablier 17979.56 21.8 16377.37 7.6 0.8 12.98 -57.69 2.43
Tablier 17969.61 21.39 16383.66 7.6 0.8 12.98 -57.69 1.58
Tablier 17961.32 21.01 16388.9 7.6 0.8 9.06 -57.69 3.1
Tablier 17953.5 20.63 16391.5 7.6 0.8 10.26 -83.66 2.13
Tablier 18014.31 17.1 16828.69 7.6 0.8 12.78 113.5 -0
Tablier 18024.92 17.1 16824.08 7.6 0.8 12.78 113.5 -0
Tablier 18032.12 17.1 16821.38 7.6 0.8 5.05 101.53 -0
Tablier 18036 17.1 16821 7.6 0.8 5.2 90 -0
Tablier 18043.46 17.1 16823.25 7.6 0.8 13.02 67.62 -0
Tablier 18054.39 17.1 16827.75 7.6 0.8 13.02 67.62 -0
Tablier 18065.32 17.11 16832.25 7.6 0.8 13.02 67.62 -0.12
Tablier 18076.25 17.21 16836.75 7.6 0.8 13.02 67.62 -0.85
Tablier 18085.36 17.3 16840.5 7.6 0.8 9.08 67.62 -0
Tablier 18091.33 17.29 16844.67 7.6 0.8 8.29 41.19 0.2
Tablier 18094.33 17.24 16848.67 7.6 0.8 4.18 26.57 1.44
Tablier 18094.5 17.2 16854 7.6 0.8 9.26 -7.13 -0
Tablier 18090.59 17.15 16862.78 7.6 0.8 12.94 -35.45 0.49
Tablier 18083.78 17.1 16872.35 7.6 0.8 12.94 -35.45 -0
Tablier 18076.97 17.1 16881.92 7.6 0.8 12.94 -35.45 -0
Tablier 18070.16 17.1 16891.49 7.6 0.8 12.94 -35.45 -0
Pieu 18067.56 15.88 16889.63 0.9 2.05 0.9 -35.45 0
Pieu 18072.77 15.9 16893.34 0.9 2 0.9 -35.45 0
Tablier 18063.35 17.1 16901.05 7.6 0.8 12.94 -35.45 -0
Pieu 18060.74 15.6 16899.2 0.9 2.6 0.9 -35.45 0
Pieu 18065.96 15.64 16902.91 0.9 2.52 0.9 -35.45 0
Tablier 18056.54 17.1 16910.62 7.6 0.8 12.94 -35.45 -0
Pieu 18053.93 15.31 16908.77 0.9 3.17 0.9 -35.45 0
Pieu 18059.15 15.35 16912.48 0.9 3.1 0.9 -35.45 0
Tablier 18052.57 17.1 16916.2 7.6 0.8 3.16 -35.45 -0
Pieu 18049.96 15.3 16914.35 0.9 3.2 0.9 -35.45 0
Pieu 18055.17 15.3 16918.06 0.9 3.2 0.9 -35.45 0
Tablier 18047.07 17.1 16919.79 7.6 0.8 12.52 -60.52 -0
Pieu 18045.5 15.26 16917 0.9 3.28 0.9 -60.52 0
Pieu 18048.65 15.28 16922.57 0.9 3.24 0.9 -60.52 0
Tablier 18037.21 17.1 16925.36 7.6 0.8 12.52 -60.52 -0
Pieu 18035.64 15.17 16922.57 0.9 3.45 0.9 -60.52 0
Pieu 18038.79 15.21 16928.14 0.9 3.38 0.9 -60.52 0
Tablier 18030.64 17.1 16929.07 7.6 0.8 4.97 -60.52 -0
Pieu 18029.07 15.1 16926.29 0.9 3.6 0.9 -60.52 0
Pieu 18032.22 15.2 16931.86 0.9 3.4 0.9 -60.52 0
Tablier 18024.5 17.1 16929.5 7.6 0.8 10.26 -96.34 -0
Pieu 18024.85 15.09 16926.32 0.9 3.63 0.9 -96.34 0
Pieu 18024.15 15.11 16932.68 0.9 3.58 0.9 -96.34 0
Tablier 18017.5 17.1 16925 7.6 0.8 10.63 -147.99 -0
Pieu 18020.21 15.07 16923.3 0.9 3.65 0.9 -147.99 0
Pieu 18014.79 15.1 16926.7 0.9 3.6 0.9 -147.99 0
Tablier 18013.95 17.1 16915.15 7.6 0.8 13.09 -169.82 -0
Pieu 18017.1 15.14 16914.58 0.9 3.52 0.9 -169.82 0
Pieu 18010.8 15.17 16915.72 0.9 3.46 0.9 -169.82 0
Tablier 18011.85 17.1 16903.45 7.6 0.8 13.09 -169.82 -0
Pieu 18015 15.3 16902.88 0.9 3.2 0.9 -169.82 0
Pieu 18008.7 15.3 16904.02 0.9 3.2 0.9 -169.82 0
Tablier 18009.75 17.1 16891.75 7.6 0.8 13.09 -169.82 -0
Pieu 18012.9 15.39 16891.18 0.9 3.02 0.9 -169.82 0
Pieu 18006.6 15.38 16892.32 0.9 3.05 0.9 -169.82 0
Tablier 18007.65 17.1 16880.05 7.6 0.8 13.09 -169.82 -0
Pieu 18010.8 15.41 16879.48 0.9 2.97 0.9 -169.82 0
Pieu 18004.5 15.39 16880.62 0.9 3.02 0.9 -169.82 0
Tablier 18005.55 17.1 16868.35 7.6 0.8 13.09 -169.82 -0
Pieu 18008.7 15.47 16867.78 0.9 2.86 0.9 -169.82 0
Pieu 18002.4 15.41 16868.92 0.9 2.97 0.9 -169.82 0
Tablier 18003.45 17.1 16856.65 7.6 0.8 13.09 -169.82 -0
Pieu 18006.6 15.61 16856.08 0.9 2.59 0.9 -169.82 0
Pieu 18000.3 15.57 16857.22 0.9 2.65 0.9 -169.82 0
Tablier 18001.7 17.1 16846.9 7.6 0.8 9.12 -169.82 -0
Pieu 18004.85 15.8 16846.33 0.9 2.2 0.9 -169.82 0
Pieu 17998.55 15.75 16847.47 0.9 2.31 0.9 -169.82 0
Tablier 18002 17.1 16839.5 7.6 0.8 8.48 164.05 -0
Pieu 18005.08 15.91 16840.38 0.9 1.97 0.9 164.05 0
Pieu 17998.92 15.85 16838.62 0.9 2.1 0.9 164.05 0
Tablier 18006 17.1 16833.5 7.6 0.8 9.01 129.81 -0
Pieu 18008.05 15.97 16835.96 0.9 1.85 0.9 129.81 0
Pieu 18003.95 15.99 16831.04 0.9 1.82 0.9 129.81 0
Tablier 17993.96 20.64 16470.43 7.6 0.8 13.06 -159.93 0.36
Tablier 17989.89 20.5 16459.29 7.6 0.8 13.07 -159.93 0.97
Tablier 17985.82 20.46 16448.14 7.6 0.8 13.06 -159.93 -0.6
Tablier 17981.75 20.61 16437 7.6 0.8 13.06 -159.93 -0.78
Tablier 17978.36 20.64 16427.71 7.6 0.8 9.11 -159.93 0.72
Tablier 17978 20.74 16419 7.6 0.8 11.4 168.69 -1.76
Tablier 17980.5 20.95 16412 7.6 0.8 6.2 143.13 -1.15
Tablier 17987.03 21.2 16406.9 7.6 0.8 13.02 121.61 -1.94
Tablier 17997.1 21.65 16400.71 7.6 0.8 13.03 121.61 -2.42
Tablier 18007.16 22.19 16394.52 7.6 0.8 13.03 121.61 -2.79
Tablier 18017.23 22.84 16388.32 7.6 0.8 13.04 121.61 -3.51
Tablier 18027.29 23.5 16382.13 7.6 0.8 13.03 121.61 -2.91
Tablier 18035.66 24.03 16377.52 7.6 0.8 8.55 114.42 -3.61
Tablier 18043.5 24.46 16378 7.6 0.8 11.06 66.04 -2.25
Tablier 18049.43 24.6 16384.91 7.6 0.8 11.44 16.28 0.56
Tablier 18052.17 24.47 16395.57 7.6 0.8 12.97 12.8 0.73
Tablier 18054.78 24.17 16407.04 7.6 0.8 12.98 12.8 2.25
Tablier 18057.39 23.92 16418.52 7.6 0.8 12.97 12.8 0.18
Tablier 18060 23.91 16430 7.6 0.8 12.97 12.8 -0.06
Tablier 18062.61 23.98 16441.48 7.6 0.8 12.97 12.8 -0.67
Tablier 18065.22 24.19 16452.96 7.6 0.8 12.97 12.8 -1.34
Tablier 18067.83 24.29 16464.43 7.6 0.8 12.97 12.8 0.37
Tablier 18069.47 24.27 16472.89 7.6 0.8 6.67 7.03 -0.52
Tablier 18069.4 24.27 16478.8 7.6 0.8 7.65 -7.13 0.44
Tablier 18066.5 24.08 16484.5 7.6 0.8 8.28 -45 2.73
Tablier 18059.54 23.62 16487.43 7.6 0.8 10.19 -84.55 3.75
Tablier 18049.3 22.94 16487.41 7.6 0.8 12.81 -94.4 3.76
Tablier 18037.74 22.28 16486.52 7.6 0.8 12.8 -94.4 2.78
Tablier 18026.19 21.77 16485.63 7.6 0.8 12.8 -94.4 2.22
Tablier 18014.63 21.38 16484.74 7.6 0.8 12.79 -94.4 1.67
Tablier 18006.09 21.08 16483.81 7.6 0.8 6.81 -99.9 2.68
Tablier 18001.67 20.87 16482.67 7.6 0.8 4.79 -111.8 2.39
Tablier 17998 20.74 16479 7.6 0.8 8.41 -146.31 0.99
Tablier 18054.06 17.91 16779.12 7.6 0.8 13.14 169.75 -0.84
Tablier 18056.19 18 16767.38 7.6 0.8 13.14 169.75 -0
Tablier 18058.31 18.11 16755.62 7.6 0.8 13.14 169.75 -1.08
Tablier 18060.44 18.41 16743.88 7.6 0.8 13.15 169.75 -1.8
Tablier 18062.56 18.65 16732.12 7.6 0.8 13.14 169.75 -0.48
Tablier 18064.69 18.95 16720.38 7.6 0.8 13.15 169.75 -2.4
Tablier 18066.81 19.35 16708.62 7.6 0.8 13.14 169.75 -1.44
Tablier 18068.94 19.69 16696.88 7.6 0.8 13.15 169.75 -1.8
Tablier 18072.5 20.17 16687 7.6 0.8 10.65 147.99 -3.53
Tablier 18077.5 20.55 16682 7.6 0.8 6.59 111.8 -2.06
Tablier 18085.41 20.87 16682.19 7.6 0.8 12.29 77.65 -2.32
Tablier 18096.66 21.25 16684.74 7.6 0.8 13.18 76.76 -1.44
Tablier 18108.31 21.57 16687.49 7.6 0.8 13.18 76.76 -1.67
Tablier 18119.97 22.07 16690.23 7.6 0.8 13.19 76.76 -3.11
Tablier 18131.63 22.62 16692.97 7.6 0.8 13.18 76.76 -2.15
Tablier 18143.29 23.03 16695.71 7.6 0.8 13.18 76.76 -1.7
Tablier 18151.76 23.23 16697.94 7.6 0.8 6.76 72.03 -0.45
Tablier 18157.2 23.35 16700.4 7.6 0.8 7.65 60.26 -1.78
Tablier 18161.5 23.38 16706.5 7.6 0.8 10.69 18.43 0.87
Tablier 18161.67 22.98 16716.83 7.6 0.8 13.18 -12.88 3.08
Tablier 18159 22.38 16728.5 7.6 0.8 13.18 -12.88 2.69
Tablier 18156.33 21.82 16740.17 7.6 0.8 13.18 -12.88 2.63
Tablier 18153.67 21.2 16751.83 7.6 0.8 13.19 -12.88 3.35
Tablier 18151 20.56 16763.5 7.6 0.8 13.18 -12.88 2.75
Tablier 18148.33 19.92 16775.17 7.6 0.8 13.19 -12.88 3.35
Tablier 18143.59 19.33 16785.91 7.6 0.8 13.16 -34.78 2.4
Tablier 18136.77 18.85 16795.73 7.6 0.8 13.16 -34.78 2.16
Tablier 18129.95 18.49 16805.55 7.6 0.8 13.16 -34.78 1.32
Tablier 18124.27 18.24 16813.73 7.6 0.8 9.17 -34.78 1.62
Tablier 18119.5 18.01 16818.5 7.6 0.8 7.04 -59.04 2.33
Tablier 18113.09 17.84 16819.12 7.6 0.8 9.22 -102.61 0.63
Tablier 18103.71 17.9 16816 7.6 0.8 13.02 -112.38 -0.97
Tablier 18092.79 17.92 16811.5 7.6 0.8 13.02 -112.38 0.73
Tablier 18081.86 17.84 16807 7.6 0.8 13.02 -112.38 0.12
Tablier 18070.93 17.81 16802.5 7.6 0.8 13.02 -112.38 0.18
Tablier 18062.73 17.77 16799.12 7.6 0.8 7.11 -112.38 0.36
Tablier 18057 17.7 16795 7.6 0.8 9.69 -135 0.68
Tablier 18053.5 17.74 16788.5 7.6 0.8 8.27 -171.87 -1.42
Tablier 18085 26.52 16342 7.6 0.8 11.98 111.8 -2.92
Tablier 18094 26.95 16342 7.6 0.8 10.15 63.43 -1.92
Tablier 18100.95 27.23 16349.16 7.6 0.8 13.08 29.74 -1.21
Tablier 18106.84 27.44 16359.47 7.6 0.8 13.08 29.74 -0.84
Tablier 18112.74 27.51 16369.79 7.6 0.8 13.08 29.74 0.12
Tablier 18118.63 27.65 16380.11 7.6 0.8 13.09 29.74 -1.45
Tablier 18124.53 27.97 16390.42 7.6 0.8 13.09 29.74 -1.69
Tablier 18130.42 28.27 16400.74 7.6 0.8 13.08 29.74 -1.21
Tablier 18136.32 28.47 16411.05 7.6 0.8 13.08 29.74 -0.66
Tablier 18142.21 28.54 16421.37 7.6 0.8 13.08 29.74 -0.03
Tablier 18148.11 28.56 16431.68 7.6 0.8 13.08 29.74 -0.15
Tablier 18152.53 28.59 16439.42 7.6 0.8 7.14 29.74 -0.24
Tablier 18155.17 28.5 16447.83 7.6 0.8 13.1 11.31 0.96
Tablier 18157.5 28.37 16459.5 7.6 0.8 13.1 11.31 0.33
Tablier 18159.83 28.32 16471.17 7.6 0.8 13.1 11.31 0.15
Tablier 18160.5 28.22 16479.5 7.6 0.8 6.3 -11.31 1.69
Tablier 18158 28 16484 7.6 0.8 6.86 -45 3.04
Tablier 18150.14 27.48 16486.82 7.6 0.8 13.06 -82.06 3.62
Tablier 18138.41 26.8 16488.45 7.6 0.8 13.06 -82.06 2.9
Tablier 18126.68 26.32 16490.09 7.6 0.8 13.05 -82.06 1.78
Tablier 18116.91 25.99 16491.45 7.6 0.8 9.1 -82.06 2.04
Tablier 18110.5 25.73 16491.5 7.6 0.8 6.31 -101.31 2.81
Tablier 18105.5 25.42 16488.5 7.6 0.8 8.28 -135 2.83
Tablier 18101.66 25.27 16480.18 7.6 0.8 13.15 -167.01 -0.24
Tablier 18098.97 25.35 16468.54 7.6 0.8 13.15 -167.01 -0.48
Tablier 18096.28 25.56 16456.9 7.6 0.8 13.15 -167.01 -1.53
Tablier 18093.6 25.87 16445.25 7.6 0.8 13.15 -167.01 -1.47
Tablier 18090.91 25.96 16433.61 7.6 0.8 13.15 -167.01 0.6
Tablier 18088.22 25.82 16421.97 7.6 0.8 13.15 -167.01 0.78
Tablier 18085.54 25.67 16410.33 7.6 0.8 13.15 -167.01 0.6
Tablier 18082.85 25.77 16398.69 7.6 0.8 13.15 -167.01 -1.5
Tablier 18080.16 26.03 16387.04 7.6 0.8 13.15 -167.01 -0.99
Tablier 18077.48 26.17 16375.4 7.6 0.8 13.15 -167.01 -0.33
Tablier 18074.79 26.08 16363.76 7.6 0.8 13.15 -167.01 1.2
Tablier 18073.22 25.92 16356.97 7.6 0.8 3.19 -167.01 1.44
Tablier 18074 25.89 16352 7.6 0.8 9.45 165.96 0.17
Tablier 18077.5 26.06 16346 7.6 0.8 7.61 128.66 -3.35
Tablier 17793.4 19.13 16334.8 6.6 0.8 12.83 49.18 0.28
Tablier 17802.2 19.05 16342.4 6.6 0.8 12.83 49.18 0.49
Tablier 17808.8 19 16348.1 6.6 0.8 7.01 49.18 -0
Tablier 17826.2 17.1 16808 6.6 0.8 13.07 147.38 -0
Pieu 17828.47 15.71 16809.46 0.9 2.39 0.9 147.38 0
Pieu 17823.93 15.7 16806.54 0.9 2.4 0.9 147.38 0
Tablier 17832.6 17.1 16798 6.6 0.8 13.07 147.38 -0
Pieu 17834.87 15.88 16799.46 0.9 2.05 0.9 147.38 0
Pieu 17830.33 15.91 16796.54 0.9 1.97 0.9 147.38 0
Tablier 17837.4 17.1 16790.5 6.6 0.8 7.14 147.38 -0
Tablier 17876.8 19.66 16358.6 6.6 0.8 12.97 125.31 -0.61
Tablier 17886.4 19.79 16351.8 6.6 0.8 12.97 125.31 -0.67
Tablier 17893.6 19.91 16346.7 6.6 0.8 7.08 125.31 -0.85
Tablier 17999.2 17.1 16809.4 6.6 0.8 12.86 22.17 -0
Tablier 18003.6 17.1 16820.2 6.6 0.8 12.86 22.17 -0
Tablier 18006.9 17.1 16828.3 6.6 0.8 7.03 22.17 -0
Tablier 17637.6 20.73 16356.6 6.6 0.8 12.46 6.12 0.25
Tablier 17638.8 20.73 16367.8 6.6 0.8 12.46 6.12 -0.35
Tablier 17639.7 20.76 16376.2 6.6 0.8 6.83 6.12 0.19
Tablier 17900.6 19.2 16407.6 6.6 0.8 12.88 51.95 0.49
Tablier 17909.8 19.12 16414.8 6.6 0.8 12.88 51.95 0.25
Tablier 17916.7 19.11 16420.2 6.6 0.8 7.04 51.95 -0.25
Tablier 17849.8 17.1 16969 6.6 0.8 12.97 80.22 -0
Pieu 17849.34 15.48 16971.66 0.9 2.85 0.9 80.22 0
Pieu 17850.26 15.4 16966.34 0.9 3 0.9 80.22 0
Tablier 17861.4 17.1 16971 6.6 0.8 12.97 80.22 -0
Pieu 17860.94 15.45 16973.66 0.9 2.9 0.9 80.22 0
Pieu 17861.86 15.45 16968.34 0.9 2.9 0.9 80.22 0
Tablier 17870.1 17.1 16972.5 6.6 0.8 7.09 80.22 -0
Pieu 17869.64 15.4 16975.16 0.9 3 0.9 80.22 0
Pieu 17870.56 15.39 16969.84 0.9 3.02 0.9 80.22 0
Tablier 17768.4 20.1 16240 6.6 0.8 12.72 110.32 -0
Tablier 17779.2 20.1 16236 6.6 0.8 12.72 110.32 -0
Tablier 17787.3 20.12 16233 6.6 0.8 6.96 110.32 -0.5
Tablier 17992.6 17.1 16925 6.6 0.8 12.58 100.12 -0
Pieu 17993.07 15.19 16927.66 0.9 3.41 0.9 100.12 0
Pieu 17992.13 15.25 16922.34 0.9 3.3 0.9 100.12 0
Tablier 18003.8 17.1 16923 6.6 0.8 12.58 100.12 -0
Pieu 18004.27 15.23 16925.66 0.9 3.35 0.9 100.12 0
Pieu 18003.33 15.22 16920.34 0.9 3.36 0.9 100.12 0
Tablier 18012.2 17.1 16921.5 6.6 0.8 6.89 100.12 -0
Pieu 18012.67 15.11 16924.16 0.9 3.58 0.9 100.12 0
Pieu 18011.73 15.14 16918.84 0.9 3.51 0.9 100.12 0
Tablier 18034 18.99 16664.2 6.6 0.8 12.97 170.22 0.61
Tablier 18036 19 16652.6 6.6 0.8 12.97 170.22 -0.73
Tablier 18037.5 19.09 16643.9 6.6 0.8 7.09 170.22 -0.24
Tablier 17775.8 18.55 16431.2 6.6 0.8 12.81 88.03 0.49
Tablier 17787.4 18.51 16431.6 6.6 0.8 12.81 88.03 -0.06
Tablier 17796.1 18.49 16431.9 6.6 0.8 7 88.03 0.37
Tablier 17910.8 17.35 16656.8 6.6 0.8 12.91 7.85 0.49
Tablier 17912.4 17.24 16668.4 6.6 0.8 12.91 7.85 0.61
Tablier 17913.6 17.14 16677.1 6.6 0.8 7.06 7.85 0.73
Tablier 17797.8 17.2 16736.8 6.6 0.8 13.05 101.69 0.97
Tablier 17809.4 17.1 16734.4 6.6 0.8 13.05 101.69 -0
Tablier 17818.1 17.1 16732.6 6.6 0.8 7.12 101.69 -0
Tablier 18055.8 25 16383.8 6.6 0.8 13.07 101.69 -3.62
Tablier 18067.4 25.65 16381.4 6.6 0.8 13.06 101.69 -2.66
Tablier 18076.1 26.03 16379.6 6.6 0.8 7.13 101.69 -2.12
Tablier 17797.2 17.1 16794 6.6 0.8 13.07 32.62 -0
Pieu 17794.93 15.99 16795.46 0.9 1.82 0.9 32.62 0
Pieu 17799.47 15.96 16792.54 0.9 1.88 0.9 32.62 0
Tablier 17803.6 17.1 16804 6.6 0.8 13.07 32.62 -0
Pieu 17801.33 15.87 16805.46 0.9 2.06 0.9 32.62 0
Pieu 17805.87 15.85 16802.54 0.9 2.1 0.9 32.62 0
Tablier 17808.4 17.1 16811.5 6.6 0.8 7.14 32.62 -0
Pieu 17806.13 15.8 16812.96 0.9 2.2 0.9 32.62 0
Pieu 17810.67 15.74 16810.04 0.9 2.33 0.9 32.62 0
Tablier 17948.6 17.71 16629.4 6.6 0.8 12.85 105.95 -0.37
Tablier 17959.8 17.82 16626.2 6.6 0.8 12.85 105.95 -0.65
Tablier 17968.2 17.99 16623.8 6.6 0.8 7.03 105.95 -2.21
Tablier 17968.8 17.1 16830.4 6.6 0.8 12.96 162.18 -0
Pieu 17971.37 15.89 16831.23 0.9 2.02 0.9 162.18 0
Pieu 17966.23 15.85 16829.57 0.9 2.1 0.9 162.18 0
Tablier 17972.4 17.1 16819.2 6.6 0.8 12.96 162.18 -0
Tablier 17975.1 17.1 16810.8 6.6 0.8 7.08 162.18 -0
Tablier 18056.4 22.94 16511.2 6.6 0.8 12.83 176.05 -0.37
Tablier 18057.2 23.19 16499.6 6.6 0.8 12.84 176.05 -2.09
Tablier 18057.8 23.47 16490.9 6.6 0.8 7.02 176.05 -1.48
Tablier 17974.4 19.92 16484 6.6 0.8 12.72 110.32 -1.74
Tablier 17985.2 20.28 16480 6.6 0.8 12.72 110.32 -1.74
Tablier 17993.3 20.56 16477 6.6 0.8 6.96 110.32 -2.24
Tablier 17865.2 17.95 16536.6 6.6 0.8 12.86 157.83 -0.46
Tablier 17869.6 18 16525.8 6.6 0.8 12.86 157.83 -0.03
Tablier 17872.9 17.96 16517.7 6.6 0.8 7.03 157.83 0.74
Tablier 17969.2 21.3 16390.8 6.6 0.8 12.74 33.69 -0
Tablier 17975.6 21.22 16400.4 6.6 0.8 12.74 33.69 0.84
Tablier 17980.4 21.07 16407.6 6.6 0.8 6.97 33.69 1.3
Tablier 18047.8 19.4 16686.2 6.6 0.8 13.05 78.31 -1.69
Tablier 18059.4 19.67 16688.6 6.6 0.8 13.05 78.31 -0.97
Tablier 18068.1 19.85 16690.4 6.6 0.8 7.12 78.31 -1.45
Tablier 17601.71 21.09 16473 7.6 0.8 12.81 99.93 2.04
Tablier 17613.14 20.78 16471 7.6 0.8 12.8 99.93 1.05
Tablier 17624.57 20.51 16469 7.6 0.8 12.81 99.93 1.6
Tablier 17633.14 20.3 16467.5 7.6 0.8 7 99.93 0.99
Tablier 17653.82 17.96 16739.06 7.6 0.8 13.04 79.7 0.36
Tablier 17665.47 17.85 16741.18 7.6 0.8 13.04 79.7 0.73
Tablier 17676.15 17.67 16743.12 7.6 0.8 11.07 79.7 1.23
Tablier 17578.46 21.14 16627.38 17.6 0.8 12.62 -75.96 -1.91
Tablier 17567.38 21.54 16630.15 17.6 0.8 12.63 -75.96 -2.1
Tablier 17560.92 21.77 16631.77 17.6 0.8 3.1 -75.96 -1.51
Tablier 17565.57 21.55 16632.64 17.6 0.8 12.43 83.42 2.55
Tablier 17576.71 21.07 16633.93 17.6 0.8 12.43 83.42 2.3
Tablier 17584.14 20.76 16634.79 17.6 0.8 4.94 83.42 2.68
Pieu 17277.3 30.03 16545.4 0.6 4.6 0.6 0 0
Lampe 17277.3 32.83 16545.4 1.2 1.2 1.2 0 0
Pieu 17477.1 27.4 16448.5 0.6 4.6 0.6 0 0
Lampe 17477.1 30.2 16448.5 1.2 1.2 1.2 0 0
Pieu 17262 22.05 16580 0.6 4.6 0.6 0 0
Lampe 17262 24.85 16580 1.2 1.2 1.2 0 0
Pieu 17221.4 27.96 16508.8 0.6 4.6 0.6 0 0
Lampe 17221.4 30.76 16508.8 1.2 1.2 1.2 0 0
Pieu 17209.7 29.63 16428.7 0.6 4.6 0.6 0 0
Lampe 17209.7 32.43 16428.7 1.2 1.2 1.2 0 0
Pieu 17169 29.5 16360.6 0.6 4.6 0.6 0 0
Lampe 17169 32.3 16360.6 1.2 1.2 1.2 0 0
Pieu 17144.5 29.1 16283.7 0.6 4.6 0.6 0 0
Lampe 17144.5 31.9 16283.7 1.2 1.2 1.2 0 0
Pieu 17120.2 28.55 16207.9 0.6 4.6 0.6 0 0
Lampe 17120.2 31.35 16207.9 1.2 1.2 1.2 0 0
Pieu 17140.7 28.3 16127.4 0.6 4.6 0.6 0 0
Lampe 17140.7 31.1 16127.4 1.2 1.2 1.2 0 0
Pieu 17103.3 27.31 16055 0.6 4.6 0.6 0 0
Lampe 17103.3 30.11 16055 1.2 1.2 1.2 0 0
Pieu 17240.2 10.98 16615.8 0.6 4.6 0.6 0 0
Lampe 17240.2 13.78 16615.8 1.2 1.2 1.2 0 0
Pieu 17176.7 28.64 16667 0.6 4.6 0.6 0 0
Lampe 17176.7 31.44 16667 1.2 1.2 1.2 0 0
Pieu 17099.3 36.35 16692.4 0.6 4.6 0.6 0 0
Lampe 17099.3 39.15 16692.4 1.2 1.2 1.2 0 0
Pieu 17038.1 43.9 16745.7 0.6 4.6 0.6 0 0
Lampe 17038.1 46.7 16745.7 1.2 1.2 1.2 0 0
Pieu 16962.4 51.47 16774.6 0.6 4.6 0.6 0 0
Lampe 16962.4 54.27 16774.6 1.2 1.2 1.2 0 0
Pieu 16891.7 58.65 16809.6 0.6 4.6 0.6 0 0
Lampe 16891.7 61.45 16809.6 1.2 1.2 1.2 0 0
Pieu 16812.7 65.98 16822 0.6 4.6 0.6 0 0
Lampe 16812.7 68.78 16822 1.2 1.2 1.2 0 0
Pieu 16748 73.31 16870.7 0.6 4.6 0.6 0 0
Lampe 16748 76.11 16870.7 1.2 1.2 1.2 0 0
Pieu 17663.4 23.2 16304.4 0.6 4.6 0.6 0 0
Lampe 17663.4 26 16304.4 1.2 1.2 1.2 0 0
Pieu 17785.2 20.88 16321.7 0.6 4.6 0.6 0 0
Lampe 17785.2 23.68 16321.7 1.2 1.2 1.2 0 0
Pieu 17698.1 21.9 16350.2 0.6 4.6 0.6 0 0
Lampe 17698.1 24.7 16350.2 1.2 1.2 1.2 0 0
Pieu 17750.7 18.84 16745.4 0.6 4.6 0.6 0 0
Lampe 17750.7 21.64 16745.4 1.2 1.2 1.2 0 0
Pieu 17796 19.3 16793.8 0.6 4.6 0.6 0 0
Lampe 17796 22.1 16793.8 1.2 1.2 1.2 0 0
Pieu 17709.5 18.9 16826.9 0.6 4.6 0.6 0 0
Lampe 17709.5 21.7 16826.9 1.2 1.2 1.2 0 0
Pieu 17692.8 19.7 16731 0.6 4.6 0.6 0 0
Lampe 17692.8 22.5 16731 1.2 1.2 1.2 0 0
Pieu 17812.9 21.38 16279.7 0.6 4.6 0.6 0 0
Lampe 17812.9 24.18 16279.7 1.2 1.2 1.2 0 0
Pieu 17829.4 22.82 16201.6 0.6 4.6 0.6 0 0
Lampe 17829.4 25.62 16201.6 1.2 1.2 1.2 0 0
Pieu 17924.3 23.36 16229.1 0.6 4.6 0.6 0 0
Lampe 17924.3 26.16 16229.1 1.2 1.2 1.2 0 0
Pieu 17876.4 21.53 16316.6 0.6 4.6 0.6 0 0
Lampe 17876.4 24.33 16316.6 1.2 1.2 1.2 0 0
Pieu 17882.1 19.7 16555.8 0.6 4.6 0.6 0 0
Lampe 17882.1 22.5 16555.8 1.2 1.2 1.2 0 0
Pieu 17946.8 19.64 16625.3 0.6 4.6 0.6 0 0
Lampe 17946.8 22.44 16625.3 1.2 1.2 1.2 0 0
Pieu 17853.5 19.6 16653.8 0.6 4.6 0.6 0 0
Lampe 17853.5 22.4 16653.8 1.2 1.2 1.2 0 0
Pieu 17840.8 19.5 16570.3 0.6 4.6 0.6 0 0
Lampe 17840.8 22.3 16570.3 1.2 1.2 1.2 0 0
Pieu 17658.3 22.07 16382.9 0.6 4.6 0.6 0 0
Lampe 17658.3 24.87 16382.9 1.2 1.2 1.2 0 0
Pieu 17763.2 20.72 16364.7 0.6 4.6 0.6 0 0
Lampe 17763.2 23.52 16364.7 1.2 1.2 1.2 0 0
Pieu 17734.7 20.4 16437.6 0.6 4.6 0.6 0 0
Lampe 17734.7 23.2 16437.6 1.2 1.2 1.2 0 0
Pieu 17659.2 21.06 16513.3 0.6 4.6 0.6 0 0
Lampe 17659.2 23.86 16513.3 1.2 1.2 1.2 0 0
Pieu 17632.5 22.53 16417.4 0.6 4.6 0.6 0 0
Lampe 17632.5 25.33 16417.4 1.2 1.2 1.2 0 0
Pieu 17804.8 20.2 16422.4 0.6 4.6 0.6 0 0
Lampe 17804.8 23 16422.4 1.2 1.2 1.2 0 0
Pieu 17840.1 21.15 16344.1 0.6 4.6 0.6 0 0
Lampe 17840.1 23.95 16344.1 1.2 1.2 1.2 0 0
Pieu 17881.3 20.57 16415 0.6 4.6 0.6 0 0
Lampe 17881.3 23.37 16415 1.2 1.2 1.2 0 0
Pieu 17812.5 19.95 16462.8 0.6 4.6 0.6 0 0
Lampe 17812.5 22.75 16462.8 1.2 1.2 1.2 0 0
Pieu 17854.7 17.03 16839.9 0.6 4.6 0.6 0 0
Lampe 17854.7 19.83 16839.9 1.2 1.2 1.2 0 0
Pieu 17853.1 16.76 16940.6 0.6 4.6 0.6 0 0
Lampe 17853.1 19.56 16940.6 1.2 1.2 1.2 0 0
Pieu 17728.9 18.4 16859.3 0.6 4.6 0.6 0 0
Lampe 17728.9 21.2 16859.3 1.2 1.2 1.2 0 0
Pieu 17820.1 17.3 16817.7 0.6 4.6 0.6 0 0
Lampe 17820.1 20.1 16817.7 1.2 1.2 1.2 0 0
Pieu 17968.3 17.14 16853.4 0.6 4.6 0.6 0 0
Lampe 17968.3 19.94 16853.4 1.2 1.2 1.2 0 0
Pieu 17989.6 15.8 16957.9 0.6 4.6 0.6 0 0
Lampe 17989.6 18.6 16957.9 1.2 1.2 1.2 0 0
Pieu 17878.9 16.48 16896.6 0.6 4.6 0.6 0 0
Lampe 17878.9 19.28 16896.6 1.2 1.2 1.2 0 0
Pieu 17940.6 17.12 16833.4 0.6 4.6 0.6 0 0
Lampe 17940.6 19.92 16833.4 1.2 1.2 1.2 0 0
Pieu 17902.4 19.78 16521.2 0.6 4.6 0.6 0 0
Lampe 17902.4 22.58 16521.2 1.2 1.2 1.2 0 0
Pieu 17890 19.85 16452.5 0.6 4.6 0.6 0 0
Lampe 17890 22.65 16452.5 1.2 1.2 1.2 0 0
Pieu 17920.5 18.97 16715.2 0.6 4.6 0.6 0 0
Lampe 17920.5 21.77 16715.2 1.2 1.2 1.2 0 0
Pieu 17906.6 17.75 16812 0.6 4.6 0.6 0 0
Lampe 17906.6 20.55 16812 1.2 1.2 1.2 0 0
Pieu 17831.1 18.6 16761.6 0.6 4.6 0.6 0 0
Lampe 17831.1 21.4 16761.6 1.2 1.2 1.2 0 0
Pieu 17853.8 19.6 16684.2 0.6 4.6 0.6 0 0
Lampe 17853.8 22.4 16684.2 1.2 1.2 1.2 0 0
Pieu 17959.9 18.81 16781.2 0.6 4.6 0.6 0 0
Lampe 17959.9 21.61 16781.2 1.2 1.2 1.2 0 0
Pieu 17950.6 19.38 16676.2 0.6 4.6 0.6 0 0
Lampe 17950.6 22.18 16676.2 1.2 1.2 1.2 0 0
Pieu 18037.1 20.97 16681.8 0.6 4.6 0.6 0 0
Lampe 18037.1 23.77 16681.8 1.2 1.2 1.2 0 0
Pieu 18028.7 19.35 16785.1 0.6 4.6 0.6 0 0
Lampe 18028.7 22.15 16785.1 1.2 1.2 1.2 0 0
Pieu 17996.4 20.57 16628.8 0.6 4.6 0.6 0 0
Lampe 17996.4 23.37 16628.8 1.2 1.2 1.2 0 0
Pieu 17960.5 20.45 16547.1 0.6 4.6 0.6 0 0
Lampe 17960.5 23.25 16547.1 1.2 1.2 1.2 0 0
Pieu 18051.8 24.5 16522.1 0.6 4.6 0.6 0 0
Lampe 18051.8 27.3 16522.1 1.2 1.2 1.2 0 0
Pieu 18063.1 23.22 16603.4 0.6 4.6 0.6 0 0
Lampe 18063.1 26.02 16603.4 1.2 1.2 1.2 0 0
Pieu 17919 22 16367.6 0.6 4.6 0.6 0 0
Lampe 17919 24.8 16367.6 1.2 1.2 1.2 0 0
Pieu 17928.3 23.25 16282.3 0.6 4.6 0.6 0 0
Lampe 17928.3 26.05 16282.3 1.2 1.2 1.2 0 0
Pieu 18012.1 25.57 16323 0.6 4.6 0.6 0 0
Lampe 18012.1 28.37 16323 1.2 1.2 1.2 0 0
Pieu 17972.5 23.25 16388 0.6 4.6 0.6 0 0
Lampe 17972.5 26.05 16388 1.2 1.2 1.2 0 0
Pieu 18046 18.5 16829.3 0.6 4.6 0.6 0 0
Lampe 18046 21.3 16829.3 1.2 1.2 1.2 0 0
Pieu 18014.9 16.7 16890.1 0.6 4.6 0.6 0 0
Lampe 18014.9 19.5 16890.1 1.2 1.2 1.2 0 0
Pieu 17986.6 22.7 16434.6 0.6 4.6 0.6 0 0
Lampe 17986.6 25.5 16434.6 1.2 1.2 1.2 0 0
Pieu 18051.7 27.1 16378.1 0.6 4.6 0.6 0 0
Lampe 18051.7 29.9 16378.1 1.2 1.2 1.2 0 0
Pieu 18063.7 25.82 16479.7 0.6 4.6 0.6 0 0
Lampe 18063.7 28.62 16479.7 1.2 1.2 1.2 0 0
Pieu 18065.8 20.25 16744.4 0.6 4.6 0.6 0 0
Lampe 18065.8 23.05 16744.4 1.2 1.2 1.2 0 0
Pieu 18117.9 24.05 16684.3 0.6 4.6 0.6 0 0
Lampe 18117.9 26.85 16684.3 1.2 1.2 1.2 0 0
Pieu 18083.5 19.56 16813.2 0.6 4.6 0.6 0 0
Lampe 18083.5 22.36 16813.2 1.2 1.2 1.2 0 0
Pieu 18105 29.15 16366 0.6 4.6 0.6 0 0
Lampe 18105 31.95 16366 1.2 1.2 1.2 0 0
Pieu 18162.2 30.47 16455.2 0.6 4.6 0.6 0 0
Lampe 18162.2 33.27 16455.2 1.2 1.2 1.2 0 0
Pieu 18104 27.25 16468.1 0.6 4.6 0.6 0 0
Lampe 18104 30.05 16468.1 1.2 1.2 1.2 0 0
Pieu 18071.1 27.79 16368 0.6 4.6 0.6 0 0
Lampe 18071.1 30.59 16368 1.2 1.2 1.2 0 0
Pieu 17575.5 22.55 16644.1 0.6 4.6 0.6 0 0
Lampe 17575.5 25.35 16644.1 1.2 1.2 1.2 0 0
Bol 17551 22.91 16500 1.6 0.6 1.6 0 0
Bol 17560 22.25 16527.6 1.6 0.6 1.6 0 0
Bol 17568.9 22.03 16555.2 1.6 0.6 1.6 0 0
Bol 17577.5 21.9 16582.9 1.6 0.6 1.6 0 0
Bol 17592.3 19.94 16668.6 1.6 0.6 1.6 0 0
Bol 17596.7 19.45 16697.3 1.6 0.6 1.6 0 0
Bol 17601 18.95 16726 1.6 0.6 1.6 0 0
Marche 17585.76 21.98 16429.27 6 1.04 1.3 9 0
Marche 17610.6 18.41 16745.49 6 0.98 1.3 168 0
Marche 17695.7 18.7 16455.18 6 1 1.3 32 0
Marche 18129.2 25.08 16596.1 6 1.36 1.3 -90 0
Socle 18144.75 25.32 16596.1 22 1.15 19.5 -90 0
Marche 17766.78 16.23 16798.1 6 0.74 1.3 37 0
Socle 17717 17.19 16813.5 15.35 1.22 21.83 33 0
Socle 17851 19.13 16370.4 15.35 1.35 21.83 166 0
Marche 17843.5 15.6 16833.41 6 1.8 1.3 144 0
Marche 17844.2 15.1 16832.44 6 0.8 1.3 144 0
Marche 17850.81 15.49 16877.38 6 2.01 1.3 80 0
Marche 17851.99 14.99 16877.58 6 1.02 1.3 80 0
Marche 17841.27 15.35 16927.37 6 2.3 1.3 82 0
Marche 17842.46 14.85 16927.53 6 1.3 1.3 82 0
Marche 17845.48 15.31 16900.29 6 2.38 1.3 82 0
Marche 17846.67 14.8 16900.46 6 1.4 1.3 82 0
Marche 17837.35 15.34 16957.98 6 2.32 1.3 77 0
Marche 17838.52 14.85 16958.25 6 1.3 1.3 77 0
Marche 17788.92 15.29 16944.18 6 2.43 1.3 -45 0
Marche 17788.07 14.81 16945.03 6 1.38 1.3 -45 0
Marche 17742.08 15.88 16890.34 6 1.25 1.3 -54 0
Marche 17788.99 16.01 16834.41 6 0.99 1.3 -148 0
Marche 17957.63 15.64 16849.15 6 1.73 1.3 131 0
Marche 17969.72 15.05 16887.36 6 1.3 1.3 97 0
Marche 17977.59 15.24 16912.47 6 2.52 1.3 101 0
Marche 17978.76 14.75 16912.24 6 1.5 1.3 101 0
Marche 17940.75 14.9 16972.64 6 3.2 1.3 30 0
Marche 17941.35 14.4 16973.68 6 2.2 1.3 30 0
Marche 17941.95 13.9 16974.72 6 1.2 1.3 30 0
Marche 17893.5 15.16 16984.21 6 2.68 1.3 -16 0
Marche 17893.17 14.69 16985.36 6 1.62 1.3 -16 0
Marche 17885.84 15 16943.71 6 1.4 1.3 -95 0
Marche 17887.28 14.71 16910.99 6 1.04 1.3 -103 0
Marche 17894.86 14.57 16872.43 6 1 1.3 -98 0
Marche 17876.71 15.91 16803.93 6 1.18 1.3 -28 0
Marche 18069.63 16.09 16878.16 6 0.83 1.3 50 0
Marche 18051.43 15.4 16903.74 6 2.2 1.3 50 0
Marche 18052.34 14.89 16904.51 6 1.23 1.3 50 0
Marche 17993.38 20.74 16444.79 6 0.93 1.3 -73 0
Marche 18117.32 20.81 16710.81 6 0.78 1.3 168 0
Socle 18117.2 20.78 16711.4 15.35 3.04 21.83 168 0
Marche 17783.64 20.11 16222.68 6 0.77 1.3 42 0
Marche 17792.51 15.14 16966.89 6 1.12 1.3 135 0
Marche 17771.73 15.4 16940.32 6 2.2 1.3 131 0
Marche 18001.11 15.2 16937.63 6 2.6 1.3 -115 0
Marche 18000.02 14.7 16937.13 6 1.6 1.3 -115 0
Marche 17989.53 15 16962.47 6 3 1.3 -115 0
Marche 17988.44 14.5 16961.96 6 2 1.3 -115 0
Marche 17987.35 14 16961.45 6 1 1.3 -115 0
Marche 17958.38 14.26 16976.95 6 1.92 1.3 -147 0
Marche 17928.48 15 16994.02 6 3 1.3 -160 0
Marche 17885.91 15.35 16994.64 6 2.3 1.3 161 0
Marche 17886.3 14.85 16993.5 6 1.3 1.3 161 0
Marche 18075.9 15.91 16898.53 6 1.18 1.3 -123 0
Marche 18047.76 14.56 16926.18 6 1.02 1.3 -148 0
Marche 18156.31 23.78 16690 6 0.85 1.3 -53 0
Marche 18172.8 23.73 16711.88 6 0.95 1.3 -53 0
Marche 18168.35 28.76 16466.57 6 1.07 1.3 -80 0
Socle 17383.1 27.71 16433.6 15.35 1.18 21.83 17 0
Marche 17211.61 27.12 16489.91 6 0.96 1.3 121 0
Socle 17125.6 33.84 16715.9 15.35 2.73 21.83 -142 0
Marche 17013.01 45.16 16779.75 6 1.27 1.3 -139 0
Socle 17013.4 45.5 16780.2 15.35 2.8 21.83 -139 0
Marche 16924.25 54.59 16811.81 6 2.62 1.3 -165 0
Marche 16923.94 54.1 16810.65 6 1.6 1.3 -165 0
Marche 16852.2 61.26 16824.82 6 1.87 1.3 -148 0
Marche 17152.01 28.46 16661.32 6 0.92 1.3 25 0
Marche 17109.48 32.8 16677.9 6 1.01 1.3 35 0
Marche 17079.53 36.06 16700.23 6 1.07 1.3 27 0
Marche 17223.18 25 16725.69 6 5.6 1.3 111 0
Marche 17224.3 24.41 16725.26 6 4.78 1.3 111 0
Marche 17225.42 23.85 16724.83 6 3.9 1.3 111 0
Marche 17226.54 23.35 16724.4 6 2.9 1.3 111 0
Marche 17227.66 22.89 16723.97 6 1.82 1.3 111 0
Marche 17239.2 26.78 16776.68 6 5.04 1.3 119 0
Marche 17240.25 26.1 16776.1 6 4.4 1.3 119 0
Marche 17241.3 25.39 16775.51 6 3.82 1.3 119 0
Marche 17242.35 24.7 16774.93 6 3.2 1.3 119 0
Marche 17243.4 24.15 16774.35 6 2.3 1.3 119 0
Marche 17244.45 23.6 16773.77 6 1.4 1.3 119 0
Marche 17258.14 28.15 16809.1 6 3.5 1.3 137 0
Marche 17258.96 27.52 16808.22 6 2.75 1.3 137 0
Marche 17259.78 26.76 16807.34 6 2.27 1.3 137 0
Marche 17260.6 25.98 16806.47 6 1.84 1.3 137 0
Marche 17261.42 25.35 16805.59 6 1.1 1.3 137 0
Marche 17292.4 25.99 16839.81 6 3.23 1.3 132 0
Marche 17293.29 25.46 16839 6 2.27 1.3 132 0
Marche 17294.18 24.95 16838.2 6 1.3 1.3 132 0
Marche 17311.52 27.59 16872.97 6 3.83 1.3 116 0
Marche 17312.59 26.9 16872.45 6 3.2 1.3 116 0
Marche 17313.67 26.3 16871.92 6 2.4 1.3 116 0
Marche 17314.75 25.7 16871.39 6 1.6 1.3 116 0
Socle 17263.8 28.55 16278.8 15.35 1.3 21.83 -156 0
Marche 17617.45 23.8 16216.27 6 1 1.3 151 0
Marche 17614.97 22.64 16301.57 6 1.12 1.3 -23 0
Marche 17103.5 38.53 16763.47 6 2.34 1.3 121 0
Marche 17104.53 37.98 16762.85 6 1.45 1.3 121 0
Marche 17118.41 38.19 16800.64 6 1.07 1.3 118 0
Marche 17131.75 38.17 16829.6 6 0.8 1.3 114 0
Marche 17143.6 40.26 16875.65 6 2.02 1.3 99 0
Marche 17144.78 39.69 16875.46 6 1.17 1.3 99 0
Marche 17170.53 39.78 16907.57 6 2.25 1.3 174 0
Marche 17170.65 39.22 16906.38 6 1.35 1.3 174 0
Marche 17002.61 49.89 16841.35 6 2.02 1.3 109 0
Marche 17003.74 49.36 16840.96 6 1.07 1.3 109 0
Marche 17025.63 50.04 16885.25 6 0.97 1.3 137 0
Marche 16875.13 61.27 16854.65 6 2.45 1.3 -143 0
Marche 16874.41 60.8 16853.69 6 1.4 1.3 -143 0
Marche 16909.06 59.74 16894.02 6 1.57 1.3 127 0
Marche 17232.17 32.2 16845.38 6 0.8 1.3 -62 0
Socle 17232.7 32.1 16845.1 15.35 3.2 21.83 -62 0
Marche 17062.87 43.85 16803.61 6 2.11 1.3 94 0
Marche 17064.07 43.32 16803.53 6 1.16 1.3 94 0
]], function(v)
	local s = STYLES[v[1]]
	local n = {}
	for i = 2, 9 do
		n[i] = tonumber(v[i])
	end
	local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		* CFrame.Angles(math.rad(n[9]), 0, 0)
	local p = piece(ouvrages, v[1], Vector3.new(n[5], n[6], n[7]), cadre, s[1], s[2])
	if v[1] == "Lampe" then
		p.CanCollide, p.CastShadow = false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = s[1], 16, 1, p
	end
end)
-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = game.ServerStorage.ModelesCroquevase, dossier("Arbres")
local absents = {}
lire([[
Arbre_saule_tetard_01 17954.0 20.9 16337.0 340 1.14 1.82
Arbre_saule_tetard_01 17853.9 19.7 16265.6 275 1.18 1.89
Arbre_saule_tetard_01 18019.0 19.9 16569.1 300 1.02 1.63
Arbre_saule_tetard_01 17720.1 19.8 16299.2 115 0.95 1.52
Arbre_saule_tetard_01 17850.9 18.1 16412.2 160 1.03 1.65
Arbre_saule_tetard_01 17845.9 26.5 15973.3 270 1.2 1.92
Arbre_saule_tetard_01 17363.2 22.8 17201.6 20 0.93 1.49
Arbre_saule_tetard_01 17758.4 21.8 16107.9 215 1.15 1.84
Arbre_saule_tetard_01 17310.4 28.7 16944.1 95 1.13 1.81
Arbre_saule_tetard_01 17607.0 16.9 17076.9 150 1.05 1.68
Arbre_saule_tetard_01 17719.6 21.9 16154.7 95 1.17 1.87
Arbre_saule_tetard_01 17512.0 26.6 16096.8 160 1.11 1.78
Arbre_saule_tetard_01 16923.3 60.2 16939.4 0 0.98 1.57
Arbre_saule_tetard_01 16978.8 27.5 16335.8 195 1.18 1.89
Arbre_saule_tetard_01 18054.3 13.5 17061.8 270 1.03 1.65
Arbre_saule_tetard_01 16846.8 69.1 17012.1 350 1.04 1.66
Arbre_saule_tetard_01 18267.7 47.9 15988.4 280 1.09 1.74
Arbre_saule_tetard_01 17748.3 13.5 17246.5 205 0.89 1.42
Arbre_saule_tetard_01 18308.3 26.4 16770.0 355 1 1.60
Arbre_saule_tetard_01 18351.5 21.9 16893.4 275 0.93 1.49
Arbre_saule_tetard_01 17052.3 52.2 17033.7 60 1.18 1.89
Arbre_saule_tetard_01 18296.6 45.7 16053.3 235 1.05 1.68
Arbre_saule_tetard_01 16959.8 29.5 16398.9 185 0.89 1.42
Arbre_saule_tetard_01 17522.4 17.5 17072.4 65 1.16 1.86
Arbre_saule_tetard_01 16778.1 54.8 16657.8 180 1.03 1.65
Arbre_saule_tetard_01 16874.0 64.8 17200.1 320 0.96 1.54
Arbre_saule_tetard_01 17960.8 26.0 16066.4 305 1.18 1.89
Arbre_saule_tetard_01 17867.9 25.8 16014.9 325 0.88 1.41
Arbre_saule_tetard_01 17001.9 57.0 17040.9 280 1.04 1.66
Arbre_saule_tetard_01 17528.9 17.8 17188.5 65 0.91 1.46
Arbre_saule_tetard_01 16859.4 18.8 15954.6 165 1.02 1.63
Arbre_saule_tetard_01 17366.1 25.4 17085.6 340 1.14 1.82
Arbre_saule_tetard_01 17458.1 21.1 16996.3 290 0.93 1.49
Arbre_saule_tetard_01 18181.1 13.2 17189.4 240 0.96 1.54
Arbre_saule_tetard_01 18270.7 40.1 16159.0 155 1.18 1.89
Arbre_saule_tetard_01 17898.7 12.1 17225.6 315 1.07 1.71
Arbre_saule_tetard_01 16801.5 24.6 16234.4 185 0.88 1.41
Arbre_saule_tetard_01 18269.7 15.8 17028.0 220 1.08 1.73
Arbre_saule_tetard_01 18251.5 13.3 17117.3 55 1.18 1.89
Arbre_saule_tetard_01 17002.0 52.7 17235.5 155 0.91 1.46
Arbre_saule_tetard_01 17587.1 16.9 17134.8 115 0.94 1.50
Arbre_saule_tetard_01 18308.5 41.7 16190.4 90 0.85 1.36
Arbre_saule_tetard_01 17136.9 43.2 17093.6 50 0.86 1.38
Arbre_saule_tetard_01 17377.0 28.1 16007.8 145 0.99 1.58
Arbre_saule_tetard_01 17780.3 22.9 16046.7 85 1.03 1.65
Arbre_saule_tetard_01 18336.4 48.6 16027.1 305 1.19 1.90
Arbre_saule_tetard_01 17722.3 23.0 16065.9 30 1.12 1.79
Arbre_saule_tetard_01 17918.4 28.6 15956.4 310 0.95 1.52
Arbre_saule_tetard_01 16754.0 71.9 16885.5 205 1.07 1.71
Arbre_saule_tetard_01 17152.1 40.2 17160.9 265 1.16 1.86
Arbre_saule_tetard_01 18356.5 19.3 16950.5 70 0.96 1.54
Arbre_saule_tetard_01 17572.9 14.5 17017.6 300 0.98 1.57
Arbre_saule_tetard_01 16835.5 44.6 16566.8 255 0.96 1.54
Arbre_saule_tetard_01 18372.3 25.7 16839.1 270 0.87 1.39
Arbre_saule_tetard_01 17688.6 23.2 16097.0 245 1.02 1.63
Arbre_saule_tetard_01 17560.1 12.9 16884.6 165 0.9 1.44
Arbre_saule_tetard_01 17228.7 27.2 16013.6 230 1 1.60
Arbre_saule_tetard_01 18042.0 34.7 15981.8 150 1.11 1.78
Arbre_saule_tetard_01 17476.8 16.0 16821.5 255 1.02 1.63
Arbre_saule_tetard_01 17183.1 27.6 16264.1 165 1.14 1.82
Arbre_saule_tetard_01 18081.2 10.6 17236.4 320 0.94 1.50
Arbre_saule_tetard_01 18253.2 13.5 17223.7 290 0.99 1.58
Arbre_saule_tetard_01 18289.4 19.9 16902.4 295 0.87 1.39
Arbre_saule_tetard_01 18170.0 44.7 15958.8 90 1.12 1.79
Arbre_saule_tetard_01 16897.5 64.4 16989.4 305 0.93 1.49
Arbre_saule_tetard_01 18391.6 43.4 16490.7 295 0.97 1.55
Arbre_saule_tetard_01 17707.6 14.4 17196.4 80 0.99 1.58
Arbre_saule_tetard_01 17945.5 27.8 16015.2 255 0.98 1.57
Arbre_saule_tetard_01 16754.5 18.4 16003.3 305 0.99 1.58
Arbre_saule_tetard_01 17155.2 31.2 16700.3 170 1.06 1.70
Arbre_saule_tetard_01 17629.8 22.8 16186.4 80 0.95 1.52
Arbre_saule_tetard_01 17803.9 11.7 17045.6 90 1 1.60
Arbre_saule_tetard_01 17100.4 23.1 16245.8 25 0.9 1.44
Arbre_saule_tetard_01 17421.8 27.9 15995.4 100 1.02 1.63
Arbre_saule_tetard_01 16752.1 44.8 16532.1 95 1.02 1.63
Arbre_saule_tetard_01 18126.1 13.6 17020.1 275 0.96 1.54
Arbre_saule_tetard_01 16880.6 37.9 16504.8 295 1.04 1.66
Arbre_saule_tetard_01 17313.7 27.8 16897.5 60 1.11 1.78
Arbre_saule_tetard_01 17804.6 22.1 16098.4 280 0.92 1.47
Arbre_saule_tetard_01 17324.7 28.7 16095.4 75 0.92 1.47
Arbre_saule_tetard_01 17127.2 42.6 16909.4 150 1.04 1.66
Arbre_saule_tetard_01 17025.5 53.0 17134.4 100 1 1.60
Arbre_saule_tetard_01 17182.5 26.7 16027.1 165 1.19 1.90
Arbre_saule_tetard_01 16843.6 23.6 16208.8 80 1.06 1.70
Arbre_saule_tetard_01 17111.7 31.2 16634.5 335 1.14 1.82
Arbre_saule_tetard_02 16942.4 22.7 16178.6 100 0.96 1.54
Arbre_saule_tetard_02 16811.5 19.2 16046.2 40 1.19 1.90
Arbre_saule_tetard_02 17845.4 22.1 16120.2 60 1.15 1.84
Arbre_saule_tetard_02 18289.2 37.4 16398.3 310 0.91 1.46
Arbre_saule_tetard_02 17653.8 23.2 16129.7 250 0.91 1.46
Arbre_saule_tetard_02 17325.6 28.2 16044.5 220 0.95 1.52
Arbre_saule_tetard_02 18011.4 27.6 16086.3 165 1.13 1.81
Arbre_saule_tetard_02 17397.1 24.7 16940.6 230 0.98 1.57
Arbre_saule_tetard_02 16777.6 39.5 16482.1 115 0.85 1.36
Arbre_saule_tetard_02 17429.2 22.2 17069.6 40 1.16 1.86
Arbre_saule_tetard_02 18343.3 17.8 16992.9 120 1 1.60
Arbre_saule_tetard_02 17229.8 32.3 17208.9 200 1.13 1.81
Arbre_saule_tetard_02 17731.2 12.5 16995.9 170 0.93 1.49
Arbre_saule_tetard_02 17246.1 35.3 17017.7 80 0.96 1.54
Arbre_saule_tetard_02 17434.9 19.7 17162.4 100 1.04 1.66
Arbre_saule_tetard_02 16797.9 73.4 17145.0 295 0.89 1.42
Arbre_saule_tetard_02 18307.5 14.8 17076.9 125 0.87 1.39
Arbre_saule_tetard_02 17946.8 14.6 17082.4 40 0.9 1.44
Arbre_saule_tetard_02 18272.1 23.2 16826.7 140 1 1.60
Arbre_saule_tetard_02 17703.3 15.3 17126.4 165 1.03 1.65
Arbre_saule_tetard_02 17910.4 26.1 16046.4 220 1.06 1.70
Arbre_saule_tetard_02 17231.7 33.2 17133.7 190 0.91 1.46
Arbre_saule_tetard_02 16961.1 60.0 17094.8 315 1.14 1.82
Arbre_saule_tetard_02 17973.1 14.9 17129.0 10 0.91 1.46
Arbre_saule_tetard_02 18337.7 13.3 17194.7 355 0.96 1.54
Arbre_saule_tetard_02 18346.9 43.5 16247.2 260 1.17 1.87
Arbre_saule_tetard_02 18308.8 40.9 16273.6 65 1.04 1.66
Arbre_saule_tetard_02 17178.3 36.0 17220.6 95 1.09 1.74
Arbre_saule_tetard_02 17087.2 21.4 16166.7 225 1.04 1.66
Arbre_saule_tetard_02 16806.7 51.1 16617.8 300 0.98 1.57
Arbre_saule_tetard_02 17305.2 17.0 16808.3 280 0.99 1.58
Arbre_saule_tetard_02 18179.6 15.7 16956.9 275 1.07 1.71
Arbre_saule_tetard_02 18394.7 22.0 16927.4 140 0.86 1.38
Arbre_saule_tetard_02 17194.6 38.5 16982.1 285 0.91 1.46
Arbre_saule_tetard_02 17248.9 27.8 16058.8 50 1.17 1.87
Arbre_saule_tetard_02 17172.4 26.7 16070.0 20 0.99 1.58
Arbre_saule_tetard_02 16797.0 62.9 16788.8 345 0.91 1.46
Arbre_saule_tetard_02 16851.9 26.4 16287.9 85 1.17 1.87
Arbre_saule_tetard_02 18386.2 13.1 17209.4 285 1.13 1.81
Arbre_saule_tetard_02 16773.0 19.5 16085.7 285 0.94 1.50
Arbre_saule_tetard_02 17485.0 27.2 16135.0 155 1.16 1.86
Arbre_saule_tetard_02 16973.7 32.5 16469.6 60 1.02 1.63
Arbre_saule_tetard_02 18351.1 15.4 17089.3 185 0.88 1.41
Arbre_saule_tetard_02 17518.0 26.7 16035.9 300 1.19 1.90
Arbre_saule_tetard_02 18200.6 38.8 16080.9 205 0.95 1.52
Arbre_saule_tetard_02 17275.6 27.7 15961.2 285 1.05 1.68
Arbre_saule_tetard_02 16999.4 39.9 16637.6 145 1.13 1.81
Arbre_saule_tetard_02 18012.8 14.4 17151.0 335 1.19 1.90
Arbre_saule_tetard_02 18201.9 13.5 17139.6 165 1.19 1.90
Arbre_saule_tetard_02 17514.1 17.3 17230.8 285 1.1 1.76
Arbre_saule_tetard_02 16754.0 25.2 16259.4 225 0.89 1.42
Arbre_saule_tetard_02 16856.4 48.3 16621.5 120 0.96 1.54
Arbre_saule_tetard_02 18195.0 35.7 16149.4 75 1.18 1.89
Arbre_saule_tetard_02 18126.9 30.6 16185.2 30 1.03 1.65
Arbre_saule_tetard_02 16764.9 62.7 16744.3 310 1.01 1.62
Arbre_saule_tetard_02 16766.1 75.8 17181.4 210 0.91 1.46
Arbre_saule_tetard_02 16887.0 23.9 16200.8 115 0.88 1.41
Arbre_saule_tetard_02 17119.4 25.9 16313.6 225 1.14 1.82
Arbre_saule_tetard_02 16844.0 70.7 17066.8 50 0.94 1.50
Arbre_saule_tetard_02 17506.1 17.9 17147.2 50 0.96 1.54
Arbre_saule_tetard_02 16824.9 32.5 16401.5 65 1.02 1.63
Arbre_saule_tetard_02 17207.3 37.2 16938.3 130 1 1.60
Arbre_saule_tetard_02 17411.0 23.9 17022.4 170 1.08 1.73
Arbre_saule_tetard_02 18140.2 38.3 16025.4 65 1.18 1.89
Arbre_saule_tetard_02 17171.0 26.9 16119.1 305 0.96 1.54
Arbre_saule_tetard_02 18234.6 43.6 16035.2 285 1.14 1.82
Arbre_saule_tetard_02 18062.3 29.1 16123.1 280 1.18 1.89
Arbre_saule_tetard_02 17113.8 40.9 17242.8 250 0.96 1.54
Arbre_saule_tetard_02 17546.9 23.8 16328.9 50 1.19 1.90
Arbre_saule_tetard_02 17644.3 24.6 16016.9 220 0.96 1.54
Arbre_saule_tetard_02 17585.4 25.1 16132.7 25 0.97 1.55
Arbre_saule_tetard_02 17062.4 23.5 16021.3 80 1.11 1.78
Arbre_saule_tetard_02 17399.4 20.2 17230.5 100 1.15 1.84
Arbre_saule_tetard_02 16930.3 26.4 16300.8 295 1.08 1.73
Arbre_saule_tetard_02 17022.1 32.0 16511.6 15 0.93 1.49
Arbre_saule_tetard_02 18251.3 37.7 16203.1 210 0.93 1.49
Arbre_saule_tetard_02 17261.4 28.1 17246.4 80 1.01 1.62
Arbre_saule_tetard_02 16752.9 78.3 17109.4 30 1.15 1.84
Arbre_saule_tetard_02 17787.2 11.0 17145.2 290 0.9 1.44
Arbre_saule_tetard_02 17998.4 29.3 16025.3 25 0.85 1.36
Arbre_saule_tetard_02 17075.2 44.4 16871.1 300 0.94 1.50
Arbre_saule_tetard_02 16760.6 23.9 16215.0 130 0.98 1.57
Arbre_saule_tetard_02 16866.3 21.5 16148.8 85 1.18 1.89
Arbre_saule_tetard_02 17686.2 15.0 16957.9 185 0.92 1.47
Arbre_saule_tetard_02 17406.1 27.5 15953.0 10 0.97 1.55
Arbre_saule_tetard_02 17546.9 17.2 17111.2 75 1.03 1.65
Arbre_saule_tetard_02 17986.5 13.4 17038.7 355 0.99 1.58
Arbre_saule_tetard_02 18330.6 43.9 16148.5 50 1.11 1.78
Arbre_saule_tetard_02 18396.2 45.3 16439.2 320 1.15 1.84
Arbre_saule_tetard_02 18398.9 54.8 15958.1 95 0.97 1.55
Arbre_saule_tetard_02 18315.4 16.5 17030.0 195 0.94 1.50
Arbre_saule_tetard_03 17935.9 14.1 16910.2 240 1.15 1.84
Arbre_saule_tetard_03 17097.8 47.0 17041.6 135 1.05 1.68
Arbre_saule_tetard_03 17309.1 25.7 17239.4 335 1.05 1.68
Arbre_saule_tetard_03 17730.2 24.8 15956.1 305 1.12 1.79
Arbre_saule_tetard_03 16855.4 64.5 17244.5 60 1.11 1.78
Arbre_saule_tetard_03 16953.4 43.8 16654.1 290 1.09 1.74
Arbre_saule_tetard_03 17141.7 26.3 16008.6 220 0.91 1.46
Arbre_saule_tetard_03 16858.9 34.3 16434.2 300 1.11 1.78
Arbre_saule_tetard_03 18201.7 43.9 15999.7 60 0.94 1.50
Arbre_saule_tetard_03 18003.8 13.8 17086.5 30 1.2 1.92
Arbre_saule_tetard_03 16960.7 24.8 16264.8 310 1.13 1.81
Arbre_saule_tetard_03 17651.6 14.2 17246.5 245 1.12 1.79
Arbre_saule_tetard_03 16755.3 21.7 16158.3 0 0.89 1.42
Arbre_saule_tetard_03 18063.5 33.0 16034.0 90 1.08 1.73
Arbre_saule_tetard_03 17667.6 12.3 17071.7 155 1.1 1.76
Arbre_saule_tetard_03 16876.7 62.4 16913.7 20 0.93 1.49
Arbre_saule_tetard_03 18246.9 13.2 17177.1 145 1.05 1.68
Arbre_saule_tetard_03 17351.6 27.4 16965.3 250 1.15 1.84
Arbre_saule_tetard_03 16891.8 66.1 17107.9 150 1.11 1.78
Arbre_saule_tetard_03 17280.6 28.1 16016.1 290 1.07 1.71
Arbre_saule_tetard_03 16970.0 19.4 16103.2 150 1.11 1.78
Arbre_saule_tetard_03 17614.4 25.7 15950.4 55 0.97 1.55
Arbre_saule_tetard_03 16936.3 20.7 15982.8 15 0.98 1.57
Arbre_saule_tetard_03 17109.3 25.3 16582.2 110 1.03 1.65
Arbre_saule_tetard_03 16798.8 30.0 16363.7 350 1.01 1.62
Arbre_saule_tetard_03 18109.9 13.4 17199.0 125 1.06 1.70
Arbre_saule_tetard_03 17674.7 22.2 16176.3 100 0.97 1.55
Arbre_saule_tetard_03 18378.3 16.7 17040.2 180 1.03 1.65
Arbre_saule_tetard_03 18244.8 36.6 16320.3 60 1.05 1.68
Arbre_saule_tetard_03 17514.6 14.4 16848.6 10 1.18 1.89
Arbre_saule_tetard_03 17038.7 15.4 15981.7 170 0.88 1.41
Arbre_saule_tetard_03 18224.3 35.4 16271.5 245 1.11 1.78
Arbre_saule_tetard_03 16798.5 73.9 17030.0 230 0.96 1.54
Arbre_saule_tetard_03 17343.3 25.2 17145.5 335 1.16 1.86
Arbre_saule_tetard_03 16987.6 43.7 16704.4 250 1.05 1.68
Arbre_saule_tetard_03 17409.5 28.3 16042.8 330 0.98 1.57
Arbre_saule_tetard_03 17418.5 26.9 16399.3 10 0.86 1.38
Arbre_saule_tetard_03 18238.5 17.8 16917.9 45 0.86 1.38
Arbre_saule_tetard_03 17444.4 18.2 17242.9 70 1.08 1.73
Arbre_saule_tetard_03 18326.3 29.7 16726.7 325 1.12 1.79
Arbre_saule_tetard_03 18326.4 25.2 16812.5 265 0.91 1.46
Arbre_saule_tetard_03 16858.4 20.6 16100.0 210 1.17 1.87
Arbre_saule_tetard_03 17055.1 36.0 16655.4 205 0.97 1.55
Arbre_saule_tetard_03 17597.1 26.0 16026.2 120 1.2 1.92
Arbre_saule_tetard_03 18251.6 16.7 16979.6 260 0.9 1.44
Arbre_saule_tetard_03 18317.4 13.6 17120.6 340 1.07 1.71
Arbre_saule_tetard_03 17076.9 27.9 16539.1 10 1.19 1.90
Arbre_saule_tetard_03 17054.7 48.5 17175.3 205 1.02 1.63
Arbre_saule_tetard_03 18357.3 44.1 16388.1 140 0.88 1.41
Arbre_saule_tetard_03 17186.8 17.5 16499.6 200 1.16 1.86
Arbre_saule_tetard_03 18316.7 36.1 16592.3 225 0.93 1.49
Arbre_saule_tetard_03 17353.0 13.5 16839.4 130 0.96 1.54
Arbre_saule_tetard_03 17282.2 30.1 17126.6 115 0.95 1.52
Arbre_saule_tetard_03 16758.3 77.3 17053.4 80 0.93 1.49
Arbre_saule_tetard_03 16965.5 53.5 16874.5 45 0.98 1.57
Arbre_saule_tetard_03 16933.4 24.7 16223.6 105 0.95 1.52
Arbre_saule_tetard_03 16863.1 54.2 16712.6 110 1.2 1.92
Arbre_saule_tetard_03 17067.9 17.8 16125.7 280 0.92 1.47
arbre_tordu_c 17005.0 26.7 16373.9 260 1.18 1.89
arbre_tordu_c 18240.5 14.2 17068.2 40 0.91 1.46
arbre_tordu_c 16802.7 26.9 16290.5 165 1.14 1.82
arbre_tordu_c 18305.1 13.3 17238.7 150 1.04 1.66
arbre_tordu_c 16756.6 75.6 16993.1 175 0.9 1.44
arbre_tordu_c 18351.7 54.5 15951.4 85 0.88 1.41
arbre_tordu_c 18204.2 13.5 17232.3 15 1.1 1.76
arbre_tordu_c 16870.2 51.4 16667.3 25 1.11 1.78
arbre_tordu_c 18382.5 46.3 16203.2 280 0.9 1.44
arbre_tordu_c 17794.7 15.3 17212.2 250 1.08 1.73
arbre_tordu_c 17046.0 24.7 16454.5 140 1.2 1.92
arbre_tordu_c 17326.1 28.0 15974.5 235 0.89 1.42
arbre_tordu_c 17462.8 27.3 16056.6 155 0.99 1.58
arbre_tordu_c 16854.1 19.5 16032.9 235 1.07 1.71
arbre_tordu_c 16785.9 71.3 17242.0 150 0.92 1.47
arbre_tordu_c 16762.2 73.4 16933.8 20 0.94 1.50
arbre_tordu_c 17006.6 53.2 17188.7 65 1 1.60
arbre_tordu_c 17090.3 24.3 15979.4 105 1.07 1.71
arbre_tordu_c 16816.3 21.5 16142.0 330 1.1 1.76
arbre_tordu_c 18128.1 33.9 16106.1 220 0.91 1.46
arbre_tordu_c 17038.4 53.3 17087.0 195 0.89 1.42
arbre_tordu_c 18303.3 39.0 16342.7 325 1.09 1.74
arbre_tordu_c 18356.0 29.4 16760.0 95 1.09 1.74
arbre_tordu_c 17214.8 27.2 15966.2 150 0.91 1.46
arbre_tordu_c 17415.7 27.8 16101.9 120 0.94 1.50
arbre_tordu_c 18208.7 35.0 16215.0 60 1.13 1.81
arbre_tordu_c 18054.4 14.5 17192.7 350 1.11 1.78
arbre_tordu_c 17996.0 32.5 15976.0 150 1.1 1.76
arbre_tordu_c 16834.0 39.2 16502.2 195 1.18 1.89
arbre_tordu_c 16764.0 18.1 15954.7 135 0.91 1.46
arbre_tordu_c 18182.5 14.1 17033.9 285 1.03 1.65
arbre_tordu_c 16978.1 55.0 16926.4 60 0.97 1.55
arbre_tordu_c 17264.7 33.4 16948.3 135 1.09 1.74
arbre_tordu_c 16842.1 69.5 17141.5 35 1.02 1.63
arbre_tordu_c 18399.7 30.3 16775.2 220 1.05 1.68
arbre_tordu_c 17708.5 23.6 16020.6 180 0.95 1.52
arbre_tordu_c 17210.4 37.5 17047.1 290 0.92 1.47
arbre_tordu_c 16829.0 58.2 16741.5 345 0.86 1.38
arbre_tordu_c 18360.5 36.4 16613.3 250 1.01 1.62
arbre_tordu_c 17199.4 27.9 16223.0 145 1.02 1.63
arbre_tordu_c 17454.6 20.1 17111.7 5 0.85 1.36
arbre_tordu_c 17247.1 29.2 16391.3 135 0.93 1.49
arbre_tordu_c 17265.5 32.9 17068.7 10 0.99 1.58
arbre_tordu_c 18332.4 34.3 16656.3 0 1.03 1.65
arbre_tordu_c 16917.0 50.8 16727.3 340 1.17 1.87
arbre_tordu_c 18306.1 17.9 16958.0 220 0.98 1.57
arbre_tordu_c 18152.0 13.8 17241.7 270 0.99 1.58
arbre_tordu_c 18181.5 13.4 17089.2 325 0.96 1.54
arbre_tordu_c 17375.5 17.8 16886.3 35 0.93 1.49
arbre_tordu_c 17014.7 54.1 16983.1 15 1.04 1.66
arbre_tordu_c 17369.7 26.3 17005.6 15 1.07 1.71
arbre_tordu_c 16829.6 68.9 17207.6 100 0.99 1.58
arbre_tordu_c 17184.1 38.8 17084.8 120 0.93 1.49
arbre_tordu_c 17398.2 22.4 17131.1 120 0.88 1.41
arbre_tordu_c 18399.9 16.1 17084.4 195 1.14 1.82
arbre_tordu_c 17654.6 16.8 16892.9 220 0.91 1.46
arbre_tordu_c 18073.7 38.1 15950.9 180 1.09 1.74
arbre_tordu_c 18235.2 19.2 16873.3 230 1.17 1.87
arbre_tordu_c 18225.4 47.7 15958.5 270 1.19 1.90
arbre_tordu_c 17836.8 14.6 17239.5 260 1.12 1.79
arbre_tordu_c 16776.9 34.4 16414.3 55 0.9 1.44
arbre_tordu_c 17464.4 20.5 17041.1 55 0.97 1.55
arbre_tordu_c 17277.4 28.7 16486.0 205 1.12 1.79
arbre_tordu_c 16816.1 36.8 16454.1 85 0.88 1.41
arbre_tordu_c 17638.2 16.4 17117.1 35 1.01 1.62
champi_cloche_geant 16797.4 74.3 17086.9 65 0.85 2.55
champi_cloche_geant 17039.3 35.2 16597.2 150 1.1 3.30
champi_cloche_geant 16754.6 30.0 16353.3 240 1.04 3.12
champi_cloche_geant 16849.8 66.9 16960.4 160 1.05 3.15
champi_cloche_geant 16975.0 57.3 17140.1 100 1.05 3.15
champi_cloche_geant 18345.8 43.2 16327.5 325 0.91 2.73
champi_cloche_geant 17004.4 27.6 16418.6 310 0.94 2.82
champi_cloche_geant 18234.1 39.4 16119.4 125 0.98 2.94
champi_cloche_geant 17138.5 43.5 17009.6 150 0.87 2.61
champi_cloche_geant 17376.9 28.1 16081.2 70 0.97 2.91
champi_cloche_geant 16931.7 27.7 16348.7 240 1.11 3.33
champi_cloche_geant 16913.3 21.6 16077.5 250 0.87 2.61
croquevase_aulne_noye 17808.9 14.8 16884.9 60 0.92 1.84
croquevase_aulne_noye 18110.5 18.9 16741.1 235 1.13 2.26
croquevase_aulne_noye 17873.8 16.5 16747.0 290 1.18 2.36
croquevase_aulne_noye 17100.7 43.3 17196.6 135 1.08 2.16
croquevase_aulne_noye 16878.9 29.1 16358.2 135 0.97 1.94
croquevase_aulne_noye 17519.5 17.2 17006.1 270 1.17 2.34
croquevase_aulne_noye 18117.1 13.2 17129.7 115 1 2.00
croquevase_aulne_noye 17860.9 15.4 17068.9 145 0.96 1.92
croquevase_aulne_noye 17642.8 14.9 17162.0 100 0.95 1.90
croquevase_aulne_noye 18339.2 38.9 16527.5 105 1.04 2.08
croquevase_aulne_noye 17696.6 13.4 17241.6 15 1.16 2.32
croquevase_aulne_noye 16915.0 47.9 16680.9 345 1.14 2.28
croquevase_aulne_noye 16971.9 58.4 17004.7 25 1 2.00
croquevase_aulne_noye 18305.6 22.5 16861.0 270 0.88 1.76
croquevase_aulne_noye 17290.0 28.5 16297.6 15 1 2.00
croquevase_aulne_noye 17646.4 24.7 16064.7 315 0.95 1.90
croquevase_aulne_noye 16920.5 62.9 17150.3 220 0.96 1.92
croquevase_aulne_noye 17846.7 13.5 17193.7 10 1.06 2.12
croquevase_aulne_noye 18139.9 13.8 17068.8 55 0.87 1.74
croquevase_aulne_noye 17119.1 45.2 16952.8 290 0.99 1.98
croquevase_aulne_noye 17608.3 15.3 16911.8 345 1.06 2.12
croquevase_aulne_noye 16905.1 35.0 16464.4 355 1.01 2.02
croquevase_aulne_noye 18385.2 34.8 16688.3 255 1.15 2.30
croquevase_aulne_noye 16957.6 36.7 16525.1 145 0.97 1.94
croquevase_aulne_noye 18380.5 40.7 16546.9 145 1 2.00
croquevase_aulne_noye 18286.2 43.6 16105.2 225 1.02 2.04
croquevase_aulne_noye 17048.3 47.4 17233.6 135 0.97 1.94
croquevase_aulne_noye 17461.4 27.2 15971.6 355 1.1 2.20
croquevase_aulne_noye 16921.8 22.3 16121.7 100 1.14 2.28
croquevase_aulne_noye 16812.1 18.8 15993.2 80 1.12 2.24
croquevase_aulne_noye 17283.1 29.1 17171.5 270 1.04 2.08
croquevase_aulne_noye 18351.8 42.3 16443.6 295 1.11 2.22
croquevase_aulne_noye 18356.5 46.4 16106.7 230 0.91 1.82
croquevase_aulne_noye 17091.0 47.0 17117.0 45 1.16 2.32
croquevase_aulne_noye 18382.8 14.3 17141.4 245 0.86 1.72
croquevase_aulne_noye 17359.1 22.2 17248.4 205 0.95 1.90
croquevase_aulne_noye 17566.1 26.1 15981.9 200 1.07 2.14
croquevase_aulne_noye 17313.8 28.1 17086.1 240 1.13 2.26
croquevase_aulne_noye 16825.5 64.0 16845.0 310 0.87 1.74
croquevase_aulne_noye 18393.4 46.6 16268.1 335 1.08 2.16
croquevase_aulne_noye 17074.6 20.2 16075.9 60 0.95 1.90
croquevase_aulne_noye 16904.4 42.7 16568.4 195 1.18 2.36
croquevase_aulne_noye 17673.7 24.5 15980.8 120 1.09 2.18
croquevase_aulne_noye 17592.0 15.7 17217.8 275 1.12 2.24
croquevase_aulne_noye 17049.8 50.7 16945.2 320 0.96 1.92
croquevase_aulne_noye 17001.0 35.5 16550.7 325 0.97 1.94
croquevase_aulne_noye 18293.2 13.3 17157.5 65 0.94 1.88
croquevase_aulne_noye 17742.6 14.8 17164.2 140 0.88 1.76
croquevase_aulne_noye 17577.7 26.2 16077.2 90 1.11 2.22
croquevase_aulne_noye 18379.6 52.4 15998.8 220 1.03 2.06
croquevase_aulne_noye 17858.8 23.3 16069.2 230 1.05 2.10
croquevase_aulne_noye 16930.3 62.7 17047.9 65 1.17 2.34
croquevase_aulne_noye 16814.6 69.4 16927.3 220 0.95 1.90
croquevase_aulne_noye 16941.2 58.0 17225.9 45 0.89 1.78
croquevase_aulne_noye 16909.5 21.0 16031.3 155 0.98 1.96
croquevase_aulne_noye 16760.1 48.5 16576.7 245 1.14 2.28
croquevase_aulne_noye 18392.6 50.5 16056.9 85 0.99 1.98
croquevase_aulne_noye 18059.9 13.6 17132.3 160 1.04 2.08
croquevase_aulne_noye 17755.2 23.5 16006.9 145 0.9 1.80
croquevase_aulne_noye 18286.8 39.8 16229.3 355 1.07 2.14
croquevase_aulne_noye 18121.7 39.8 15975.4 55 1.05 2.10
croquevase_aulne_noye 17200.5 35.0 17167.2 305 1.06 2.12
croquevase_aulne_noye 16950.5 41.6 16597.8 295 1.18 2.36
croquevase_aulne_noye 17007.2 17.8 16275.3 325 1.14 2.28
croquevase_aulne_noye 17303.5 29.6 17021.3 320 1.02 2.04
croquevase_aulne_noye 17211.6 17.9 16536.2 190 0.93 1.86
croquevase_aulne_noye 17610.4 18.2 16856.7 225 0.93 1.86
croquevase_aulne_noye 16817.4 55.2 16688.1 50 1.08 2.16
croquevase_aulne_noye 16893.7 26.0 16256.9 345 1.18 2.36
croquevase_aulne_noye 17150.6 26.5 15951.0 260 0.89 1.78
croquevase_aulne_noye 17534.1 19.7 16798.7 100 0.9 1.80
croquevase_aulne_noye 18327.4 38.9 16482.1 145 1.09 2.18
croquevase_aulne_noye 17470.0 18.8 17198.2 235 0.9 1.80
croquevase_aulne_noye 17788.7 24.7 15968.0 90 0.93 1.86
croquevase_aulne_noye 16904.5 46.7 16634.0 80 0.96 1.92
croquevase_aulne_noye 18389.6 47.0 16154.8 295 1.08 2.16
croquevase_aulne_noye 17506.3 26.4 15990.0 240 1.14 2.28
croquevase_aulne_noye 17456.4 15.6 16930.3 145 1.14 2.28
croquevase_aulne_noye 16991.9 17.7 16213.0 305 1.09 2.18
croquevase_aulne_noye 17576.9 18.0 16822.9 140 0.89 1.78
croquevase_aulne_noye 16751.2 68.3 16809.3 255 0.9 1.80
croquevase_aulne_noye 17354.5 27.7 16308.3 105 1.11 2.22
croquevase_aulne_noye 18397.1 46.6 16333.3 310 0.98 1.96
croquevase_aulne_noye 16901.1 31.2 16396.9 265 0.93 1.86
croquevase_aulne_noye 17204.6 21.9 16698.6 205 1.16 2.32
croquevase_aulne_noye 16795.8 44.0 16543.3 215 1.01 2.02
croquevase_aulne_noye 17115.3 24.5 16114.3 260 0.87 1.74
croquevase_aulne_noye 17297.4 28.5 16179.8 285 1.17 2.34
croquevase_aulne_noye 18205.5 15.1 16996.1 240 0.85 1.70
croquevase_aulne_noye 16980.3 18.9 16155.3 295 1.05 2.10
croquevase_aulne_noye 16883.5 66.6 17036.7 330 1.16 2.32
croquevase_aulne_noye 17082.5 48.4 16979.5 350 1.08 2.16
croquevase_aulne_noye 18161.2 32.3 16217.9 220 0.88 1.76
croquevase_aulne_noye 16806.4 71.9 16978.1 155 1.03 2.06
croquevase_aulne_noye 18296.7 35.8 16514.5 210 0.92 1.84
croquevase_aulne_noye 17347.1 26.9 17043.4 145 1.12 2.24
]], function(v)
	local source = bib:FindFirstChild(v[1])
	if not source then
		absents[v[1]] = true
		return
	end
	local x, y, z, lacet, ech, rayon =
		tonumber(v[2]), tonumber(v[3]), tonumber(v[4]), tonumber(v[5]), tonumber(v[6]), tonumber(v[7])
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
	local t = piece(m, "Tronc_solide", Vector3.new(8 * ech, 2 * rayon, 2 * rayon),
		CFrame.new(x, y + 4 * ech, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(), Enum.Material.Wood)
	t.Shape, t.Transparency, t.CastShadow = Enum.PartType.Cylinder, 1, false
end)
-- Repères des services et des personnages : points invisibles, à lire par les services.
local reperes = dossier("Reperes")
lire([[
coffre 17614.07 18.4 16726.02 -109.09
marche 17611.45 18.4 16735.7 -109.09
passeur 17702.57 18.85 16461.5 -72.99
poste 17278.25 29 16516.6 -18.41
porte_auberge 17585.32 27.5 16426.51 9
porte_halle 17607.52 19.9 16759.97 168
porte_maitre 17853.54 18.2 16598.85 -94
porte_forge 17352.93 28.6 16458.62 18
porte_ecurie 17688.49 20.2 16443.64 32
porte_garde 17264.96 32.2 16516.58 60
porte_hospice 17807.12 19 16414.06 -93
porte_porte_fermee 18130 27.3 16596.1 -90
Mère_Corvane 17250 20 16590 0
Apothicaire_Ysmé 17280 20.42 16620 0
]], function(v)
	local p = piece(reperes, v[1], Vector3.one,
		CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4])) * CFrame.Angles(0, math.rad(tonumber(v[5])), 0),
		Color3.new(1, 1, 0), Enum.Material.SmoothPlastic)
	p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
end)
for nom in absents do
	rapport ..= " ; arbre absent de la bibliothèque : " .. nom
end
return rapport
