-- Écrit par tools/carte/cruxmont_ville.py : ne pas retoucher à la main. Aucun terrain modifié (sol=garder).
-- En Edit, après la Fabrique (bib = "ModelesCruxmont"). Relançable : remplace seulement ce qu'il a posé lui-même.
-- Pour tout retirer : détruire Workspace.Carte.Cruxmont (attribut crx = true). Rien d'autre n'est touché.
local function lire(t, f)
	for ligne in string.gmatch(t, "[^\n]+") do
		f(string.split(ligne, " "))
	end
end
local Carte = workspace:FindFirstChild("Carte")
local vieux = Carte and Carte:FindFirstChild("Cruxmont")
if vieux then
	if vieux:GetAttribute("crx") then
		vieux:Destroy()
	else -- un dossier du même nom posé par quelqu'un d'autre : mis de côté, jamais effacé
		local cote = game.ServerStorage:FindFirstChild("crx_anciens") or Instance.new("Folder")
		cote.Name, cote.Parent = "crx_anciens", game.ServerStorage
		vieux.Parent = cote
	end
end
-- Le dossier est marqué avant la pose : un essai interrompu se relance sans rien mettre de côté.
Carte = Carte or Instance.new("Folder")
Carte.Name, Carte.Parent = "Carte", workspace
local neuf = Instance.new("Folder")
neuf.Name = "Cruxmont"
neuf:SetAttribute("crx", true)
neuf.Parent = Carte
local Poseur = game.ServerStorage._Outils_carte.Poseur
local rapport = ""
for _, poses in { [[
cruxmont_bouche_mine 16294.0 -4800.0 90 y=437.7 sol=garder cle=crx_1
cruxmont_fonderie_oda 16600.0 -4941.0 0 y=412.8 sol=garder cle=crx_2
brasillon_halle_enclumes 16762.0 -4749.0 230 y=402.7 sol=garder cle=crx_3
brasillon_maison_tablee 16846.0 -4757.0 245 y=395.6 sol=garder cle=crx_4
brasillon_bains 16932.0 -4708.0 283 y=391.5 sol=garder cle=crx_5
brasillon_maison_haute 16624.0 -4871.0 106 y=407.8 sol=garder cle=crx_6
cruxmont_maison_wagons 16760.0 -4945.0 332 y=399.6 sol=garder cle=crx_7
cruxmont_maison_chevalement 16394.0 -4752.0 152 y=427.9 sol=garder cle=crx_8
cruxmont_maison_wagons 17032.5 -5256.6 118 y=370.4 sol=garder cle=crx_9
cruxmont_maison_echelles 17073.5 -5195.4 127 y=369.7 sol=garder cle=crx_10
cruxmont_maison_echelles 17079.3 -5296.6 295 y=367.8 sol=garder cle=crx_11
cruxmont_maison_chevalement 17110.3 -5245.4 297 y=367.8 sol=garder cle=crx_12
cruxmont_maison_double 17143.1 -5185.7 303 y=368.0 sol=garder cle=crx_13
cruxmont_maison_wagons 17187.0 -5120.4 299 y=367.9 sol=garder cle=crx_14
cruxmont_maison_echelles 16829.6 -5406.5 111 y=379.4 sol=garder cle=crx_15
cruxmont_maison_double 16856.7 -5324.3 114 y=380.2 sol=garder cle=crx_16
cruxmont_maison_chevalement 16889.3 -5260.7 113 y=379.9 sol=garder cle=crx_17
cruxmont_maison_echelles 16922.4 -5206.9 109 y=379.7 sol=garder cle=crx_18
cruxmont_maison_double 16965.2 -5097.8 120 y=380.8 sol=garder cle=crx_19
cruxmont_maison_echelles 17013.3 -5022.0 122 y=380.5 sol=garder cle=crx_20
cruxmont_maison_chevalement 17051.7 -4974.3 121 y=379.6 sol=garder cle=crx_21
cruxmont_maison_echelles 17103.5 -4882.8 124 y=380.3 sol=garder cle=crx_22
cruxmont_maison_wagons 17132.3 -4822.0 108 y=379.6 sol=garder cle=crx_23
cruxmont_maison_echelles 17150.2 -4758.1 101 y=379.4 sol=garder cle=crx_24
cruxmont_maison_wagons 17162.0 -4693.5 90 y=378.8 sol=garder cle=crx_25
cruxmont_maison_echelles 17155.7 -4625.2 75 y=378.9 sol=garder cle=crx_26
cruxmont_maison_double 17129.2 -4534.0 72 y=378.4 sol=garder cle=crx_27
cruxmont_maison_chevalement 16887.9 -5431.8 286 y=375.2 sol=garder cle=crx_28
cruxmont_maison_encastree 16900.0 -5375.8 288 y=374.9 sol=garder cle=crx_29
cruxmont_maison_echelles 16930.2 -5319.7 300 y=374.6 sol=garder cle=crx_30
cruxmont_maison_double 16958.9 -5254.5 291 y=375.3 sol=garder cle=crx_31
cruxmont_maison_echelles 16991.5 -5191.3 296 y=375.1 sol=garder cle=crx_32
cruxmont_maison_wagons 17089.6 -5032.5 303 y=375.6 sol=garder cle=crx_33
cruxmont_maison_echelles 17128.8 -4980.8 296 y=375.2 sol=garder cle=crx_34
cruxmont_maison_double 17170.7 -4879.6 297 y=375.5 sol=garder cle=crx_35
cruxmont_maison_encastree 17195.7 -4804.9 288 y=375.4 sol=garder cle=crx_36
cruxmont_maison_chevalement 17219.8 -4740.0 281 y=375.5 sol=garder cle=crx_37
cruxmont_maison_encastree 17218.1 -4676.4 267 y=375.6 sol=garder cle=crx_38
cruxmont_maison_wagons 17211.6 -4597.9 256 y=375.6 sol=garder cle=crx_39
cruxmont_maison_echelles 17197.0 -4534.1 247 y=375.3 sol=garder cle=crx_40
cruxmont_maison_wagons 17168.8 -4473.2 257 y=375.8 sol=garder cle=crx_41
cruxmont_maison_double 16737.4 -5404.5 105 y=386.5 sol=garder cle=crx_42
cruxmont_maison_echelles 16753.2 -5318.5 113 y=386.6 sol=garder cle=crx_43
cruxmont_maison_echelles 16790.9 -5263.2 114 y=386.2 sol=garder cle=crx_44
cruxmont_maison_chevalement 16836.5 -5133.0 117 y=386.7 sol=garder cle=crx_45
cruxmont_maison_echelles 16882.7 -5086.0 120 y=386.0 sol=garder cle=crx_46
cruxmont_maison_wagons 16911.0 -5008.1 116 y=386.9 sol=garder cle=crx_47
cruxmont_maison_double 16961.2 -4947.5 120 y=386.0 sol=garder cle=crx_48
cruxmont_maison_encastree 16994.9 -4873.2 122 y=386.5 sol=garder cle=crx_49
cruxmont_maison_chevalement 17026.4 -4815.8 106 y=385.9 sol=garder cle=crx_50
cruxmont_maison_double 17045.3 -4742.3 96 y=385.5 sol=garder cle=crx_51
cruxmont_maison_echelles 17034.2 -4629.2 70 y=385.4 sol=garder cle=crx_52
cruxmont_maison_double 16977.1 -4536.5 42 y=385.4 sol=garder cle=crx_53
cruxmont_maison_wagons 16914.7 -4489.9 32 y=385.7 sol=garder cle=crx_54
cruxmont_maison_double 16849.1 -4450.1 25 y=385.4 sol=garder cle=crx_55
cruxmont_maison_echelles 16784.6 -4412.6 38 y=385.7 sol=garder cle=crx_56
cruxmont_maison_chevalement 16687.0 -4343.9 50 y=386.1 sol=garder cle=crx_57
cruxmont_maison_double 16663.7 -4208.9 126 y=385.6 sol=garder cle=crx_58
cruxmont_maison_echelles 16754.0 -4184.4 179 y=385.3 sol=garder cle=crx_59
cruxmont_maison_wagons 16813.6 -4184.3 176 y=385.6 sol=garder cle=crx_60
cruxmont_maison_encastree 16882.9 -4188.7 190 y=385.8 sol=garder cle=crx_61
cruxmont_maison_chevalement 16945.1 -4198.3 195 y=385.7 sol=garder cle=crx_62
cruxmont_maison_encastree 16777.3 -5451.7 288 y=382.4 sol=garder cle=crx_63
cruxmont_maison_encastree 17097.3 -4745.0 271 y=382.7 sol=garder cle=crx_64
cruxmont_maison_chevalement 17097.4 -4622.5 258 y=382.9 sol=garder cle=crx_65
cruxmont_maison_wagons 17074.6 -4542.8 241 y=382.0 sol=garder cle=crx_66
cruxmont_maison_echelles 17016.8 -4496.2 226 y=382.4 sol=garder cle=crx_67
cruxmont_maison_chevalement 16972.7 -4454.5 220 y=382.4 sol=garder cle=crx_68
cruxmont_maison_encastree 16915.7 -4425.5 208 y=382.4 sol=garder cle=crx_69
cruxmont_maison_wagons 16856.7 -4390.8 205 y=382.5 sol=garder cle=crx_70
cruxmont_maison_double 16788.2 -4350.3 214 y=382.4 sol=garder cle=crx_71
cruxmont_maison_wagons 16730.8 -4298.6 230 y=382.2 sol=garder cle=crx_72
cruxmont_maison_double 16773.0 -4240.8 357 y=382.7 sol=garder cle=crx_73
cruxmont_maison_echelles 16843.5 -4244.0 0 y=382.8 sol=garder cle=crx_74
cruxmont_maison_double 16910.3 -4249.4 14 y=382.8 sol=garder cle=crx_75
cruxmont_maison_wagons 16581.5 -5426.2 122 y=397.0 sol=garder cle=crx_76
cruxmont_maison_chevalement 16609.4 -5362.3 112 y=396.8 sol=garder cle=crx_77
cruxmont_maison_echelles 16637.6 -5296.1 111 y=395.9 sol=garder cle=crx_78
cruxmont_maison_echelles 16666.1 -5240.8 112 y=396.0 sol=garder cle=crx_79
cruxmont_maison_echelles 16725.3 -5090.5 114 y=397.1 sol=garder cle=crx_80
cruxmont_maison_echelles 16756.3 -5016.8 121 y=396.8 sol=garder cle=crx_81
cruxmont_maison_echelles 16829.4 -4853.0 105 y=395.6 sol=garder cle=crx_82
cruxmont_maison_chevalement 16835.5 -4697.9 63 y=395.2 sol=garder cle=crx_83
cruxmont_maison_wagons 16794.3 -4627.1 48 y=395.6 sol=garder cle=crx_84
cruxmont_maison_echelles 16737.9 -4571.7 39 y=396.2 sol=garder cle=crx_85
cruxmont_maison_double 16652.7 -4489.1 43 y=396.3 sol=garder cle=crx_86
cruxmont_maison_echelles 16599.3 -4437.1 53 y=397.2 sol=garder cle=crx_87
cruxmont_maison_wagons 16548.1 -4357.2 63 y=398.1 sol=garder cle=crx_88
cruxmont_maison_echelles 16516.9 -4302.0 60 y=397.7 sol=garder cle=crx_89
cruxmont_maison_chevalement 16486.4 -4251.5 66 y=397.6 sol=garder cle=crx_90
cruxmont_maison_chevalement 16641.5 -5462.1 299 y=390.4 sol=garder cle=crx_91
cruxmont_maison_echelles 16659.6 -5408.3 294 y=390.8 sol=garder cle=crx_92
cruxmont_maison_double 16732.3 -5236.1 294 y=390.7 sol=garder cle=crx_93
cruxmont_maison_double 16765.9 -5139.3 293 y=390.9 sol=garder cle=crx_94
cruxmont_maison_double 16830.2 -5003.7 296 y=391.2 sol=garder cle=crx_95
cruxmont_maison_chevalement 16867.0 -4942.0 292 y=390.6 sol=garder cle=crx_96
cruxmont_maison_double 16898.6 -4840.1 280 y=391.5 sol=garder cle=crx_97
cruxmont_maison_echelles 16884.6 -4623.0 236 y=390.2 sol=garder cle=crx_98
cruxmont_maison_wagons 16770.3 -4499.8 224 y=389.6 sol=garder cle=crx_99
cruxmont_maison_echelles 16716.6 -4470.9 220 y=390.7 sol=garder cle=crx_100
cruxmont_maison_wagons 16670.5 -4426.9 230 y=390.6 sol=garder cle=crx_101
cruxmont_maison_encastree 16614.7 -4348.2 235 y=389.5 sol=garder cle=crx_102
cruxmont_maison_chevalement 16582.2 -4289.3 241 y=390.3 sol=garder cle=crx_103
cruxmont_maison_double 16533.2 -4194.9 249 y=389.8 sol=garder cle=crx_104
cruxmont_maison_wagons 16362.6 -5297.3 117 y=418.4 sol=garder cle=crx_105
cruxmont_maison_chevalement 16390.1 -5236.0 119 y=418.5 sol=garder cle=crx_106
cruxmont_maison_wagons 16416.3 -5153.0 111 y=419.8 sol=garder cle=crx_107
cruxmont_maison_double 16459.5 -5089.5 103 y=417.6 sol=garder cle=crx_108
cruxmont_maison_wagons 16494.8 -4988.5 113 y=417.7 sol=garder cle=crx_109
cruxmont_maison_chevalement 16509.1 -4928.4 105 y=418.0 sol=garder cle=crx_110
cruxmont_maison_echelles 16526.3 -4862.3 96 y=417.2 sol=garder cle=crx_111
cruxmont_maison_wagons 16524.2 -4767.9 88 y=418.3 sol=garder cle=crx_112
cruxmont_maison_echelles 16506.7 -4681.9 64 y=418.4 sol=garder cle=crx_113
cruxmont_maison_wagons 16476.3 -4624.7 64 y=418.7 sol=garder cle=crx_114
cruxmont_maison_echelles 16441.7 -4566.9 55 y=418.6 sol=garder cle=crx_115
cruxmont_maison_double 16389.4 -4484.6 57 y=418.6 sol=garder cle=crx_116
cruxmont_maison_wagons 16338.1 -4396.5 61 y=419.0 sol=garder cle=crx_117
cruxmont_maison_echelles 16305.3 -4338.9 59 y=418.8 sol=garder cle=crx_118
cruxmont_maison_double 16440.7 -5268.9 295 y=411.8 sol=garder cle=crx_119
cruxmont_maison_encastree 16495.3 -5146.5 293 y=411.5 sol=garder cle=crx_120
cruxmont_maison_chevalement 16522.0 -5088.5 287 y=411.7 sol=garder cle=crx_121
cruxmont_maison_echelles 16582.2 -4859.9 271 y=411.7 sol=garder cle=crx_122
cruxmont_maison_encastree 16580.1 -4677.9 256 y=410.4 sol=garder cle=crx_123
cruxmont_maison_chevalement 16543.9 -4616.1 241 y=411.3 sol=garder cle=crx_124
cruxmont_maison_wagons 16480.4 -4492.9 233 y=409.4 sol=garder cle=crx_125
cruxmont_maison_chevalement 16407.3 -4392.4 239 y=411.1 sol=garder cle=crx_126
cruxmont_maison_encastree 16370.6 -4339.9 241 y=411.3 sol=garder cle=crx_127
cruxmont_maison_echelles 16277.6 -5230.2 118 y=425.8 sol=garder cle=crx_128
cruxmont_maison_chevalement 16300.3 -5181.5 119 y=425.2 sol=garder cle=crx_129
cruxmont_maison_echelles 16334.4 -5124.8 114 y=424.9 sol=garder cle=crx_130
cruxmont_maison_echelles 16356.5 -5065.0 114 y=425.2 sol=garder cle=crx_131
cruxmont_maison_wagons 16387.5 -4966.1 107 y=425.3 sol=garder cle=crx_132
cruxmont_maison_echelles 16405.2 -4901.2 98 y=425.4 sol=garder cle=crx_133
cruxmont_maison_echelles 16399.1 -4842.3 95 y=426.3 sol=garder cle=crx_134
cruxmont_maison_double 16394.9 -4674.7 73 y=425.8 sol=garder cle=crx_135
cruxmont_maison_echelles 16365.7 -4609.9 64 y=425.7 sol=garder cle=crx_136
cruxmont_maison_echelles 16330.3 -4556.2 58 y=426.6 sol=garder cle=crx_137
cruxmont_maison_echelles 16276.8 -4467.8 62 y=426.6 sol=garder cle=crx_138
cruxmont_maison_chevalement 16249.1 -4420.1 62 y=426.9 sol=garder cle=crx_139
cruxmont_maison_chevalement 16422.1 -5068.4 288 y=421.7 sol=garder cle=crx_140
cruxmont_maison_double 16446.5 -4966.2 287 y=421.5 sol=garder cle=crx_141
cruxmont_maison_wagons 16467.6 -4888.1 278 y=421.6 sol=garder cle=crx_142
cruxmont_maison_encastree 16468.7 -4767.8 265 y=420.9 sol=garder cle=crx_143
cruxmont_maison_chevalement 16204.2 -5114.9 111 y=435.9 sol=garder cle=crx_144
cruxmont_maison_double 16242.1 -5051.5 113 y=434.9 sol=garder cle=crx_145
cruxmont_maison_echelles 16262.0 -4983.0 106 y=435.2 sol=garder cle=crx_146
cruxmont_maison_echelles 16268.0 -4636.2 68 y=436.4 sol=garder cle=crx_147
cruxmont_maison_echelles 16242.1 -4576.2 63 y=436.1 sol=garder cle=crx_148
cruxmont_maison_echelles 16196.6 -4533.7 62 y=437.9 sol=garder cle=crx_149
cruxmont_maison_wagons 16265.0 -5132.4 292 y=429.7 sol=garder cle=crx_150
cruxmont_maison_chevalement 16301.0 -5066.3 291 y=430.2 sol=garder cle=crx_151
cruxmont_maison_double 16328.3 -4951.5 282 y=429.7 sol=garder cle=crx_152
cruxmont_maison_double 16153.8 -4909.0 106 y=442.0 sol=garder cle=crx_153
cruxmont_maison_wagons 16157.5 -4837.1 103 y=442.8 sol=garder cle=crx_154
cruxmont_maison_double 16178.8 -4764.8 93 y=441.7 sol=garder cle=crx_155
cruxmont_maison_echelles 16165.3 -4691.9 73 y=442.1 sol=garder cle=crx_156
cruxmont_maison_echelles 16218.1 -4876.6 281 y=440.0 sol=garder cle=crx_157
cruxmont_maison_chevalement 16231.3 -4818.2 276 y=440.0 sol=garder cle=crx_158
cruxmont_maison_wagons 16202.5 -4620.9 246 y=440.0 sol=garder cle=crx_159
cruxmont_maison_encastree 16498.8 -5290.0 184 y=407.2 sol=garder cle=crx_160
cruxmont_maison_double 16577.7 -5287.9 191 y=403.3 sol=garder cle=crx_161
cruxmont_maison_echelles 16424.5 -5344.4 0 y=411.3 sol=garder cle=crx_162
cruxmont_maison_wagons 16491.0 -5341.2 1 y=406.7 sol=garder cle=crx_163
cruxmont_maison_double 16569.9 -5164.6 185 y=406.5 sol=garder cle=crx_164
cruxmont_maison_wagons 16645.7 -5163.3 181 y=402.3 sol=garder cle=crx_165
cruxmont_maison_chevalement 17053.4 -5098.9 183 y=374.9 sol=garder cle=crx_166
cruxmont_maison_echelles 16480.4 -5214.8 1 y=412.0 sol=garder cle=crx_167
cruxmont_maison_wagons 16546.9 -5216.4 1 y=406.9 sol=garder cle=crx_168
cruxmont_maison_chevalement 16608.9 -5221.2 358 y=402.7 sol=garder cle=crx_169
cruxmont_maison_wagons 16799.1 -5206.0 350 y=387.9 sol=garder cle=crx_170
cruxmont_maison_double 16568.4 -5015.5 187 y=412.6 sol=garder cle=crx_171
cruxmont_maison_echelles 16638.0 -5021.1 185 y=405.4 sol=garder cle=crx_172
cruxmont_maison_encastree 17144.5 -5062.5 189 y=371.7 sol=garder cle=crx_173
cruxmont_maison_wagons 16588.3 -5071.3 10 y=407.7 sol=garder cle=crx_174
cruxmont_maison_wagons 16810.0 -5075.3 358 y=391.2 sol=garder cle=crx_175
cruxmont_maison_wagons 16645.3 -4671.0 170 y=405.4 sol=garder cle=crx_176
cruxmont_maison_wagons 16950.7 -4631.0 182 y=388.1 sol=garder cle=crx_177
cruxmont_maison_echelles 16652.9 -4726.8 349 y=406.6 sol=garder cle=crx_178
cruxmont_maison_chevalement 16548.6 -4506.3 178 y=405.9 sol=garder cle=crx_179
cruxmont_maison_echelles 16836.1 -4516.8 193 y=388.3 sol=garder cle=crx_180
cruxmont_maison_double 16534.6 -4562.3 358 y=411.4 sol=garder cle=crx_181
cruxmont_maison_encastree 16610.0 -4557.1 357 y=405.0 sol=garder cle=crx_182
cruxmont_maison_chevalement 16672.2 -4561.3 0 y=400.4 sol=garder cle=crx_183
cruxmont_maison_chevalement 16843.3 -4578.8 11 y=391.4 sol=garder cle=crx_184
cruxmont_maison_double 16473.8 -4391.2 168 y=406.6 sol=garder cle=crx_185
cruxmont_maison_encastree 16513.5 -4431.6 348 y=404.3 sol=garder cle=crx_186
cruxmont_maison_encastree 16595.4 -4216.7 186 y=387.4 sol=garder cle=crx_187
cruxmont_maison_echelles 16644.5 -4277.8 15 y=386.1 sol=garder cle=crx_188
cruxmont_maison_echelles 16949.9 -4808.7 351 y=388.8 sol=garder cle=crx_189
cruxmont_maison_double 16709.3 -4624.4 119 y=402.2 sol=garder cle=crx_190
cruxmont_maison_double 16659.9 -5098.5 90 y=402.3 sol=garder cle=crx_191
cruxmont_maison_double 17250.5 -4955.4 10 y=367.6 sol=garder cle=crx_192
cruxmont_maison_wagons 17256.7 -4899.3 189 y=370.2 sol=garder cle=crx_193
]], [[
cruxmont_ascenseur_tour 16610.0 -4760.0 90 y=406.6 sol=garder cle=crx_objet_0
cruxmont_ascenseur_cabine 16610.6 -4760.0 90 y=407.8 sol=garder cle=crx_cabine
cruxmont_ascenseur_contrepoids 16604.8 -4760.0 90 y=408.6 sol=garder cle=crx_contrepoids
falaise_granit 16270.0 -4885.0 90 y=427.2 sol=garder cle=crx_objet_1
falaise_granit_b 16268.0 -4693.0 90 y=428.1 sol=garder cle=crx_objet_2
falaise_granit_b 16232.0 -4930.0 70 y=429.6 sol=garder cle=crx_objet_3
falaise_granit 16230.0 -4672.0 110 y=430.5 sol=garder cle=crx_objet_4
lampadaire_pierre_fer 16678.2 -5506.0 0 y=385.1 sol=garder cle=crx_lampe_0
lampadaire_pierre_fer 16693.7 -5338.5 0 y=388.4 sol=garder cle=crx_lampe_1
lampadaire_pierre_fer 16687.6 -5173.1 0 y=394.3 sol=garder cle=crx_lampe_2
lampadaire_pierre_fer 16704.9 -5089.3 0 y=397.4 sol=garder cle=crx_lampe_3
lampadaire_pierre_fer 16691.6 -5002.5 0 y=400.2 sol=garder cle=crx_lampe_4
lampadaire_pierre_fer 16703.7 -4915.5 0 y=402.3 sol=garder cle=crx_lampe_5
lampadaire_pierre_fer 17220.2 -4916.8 0 y=364.9 sol=garder cle=crx_lampe_6
lampadaire_pierre_fer 17132.8 -4931.7 0 y=373.4 sol=garder cle=crx_lampe_7
lampadaire_pierre_fer 17050.8 -4900.4 0 y=380.8 sol=garder cle=crx_lampe_8
lampadaire_pierre_fer 16799.7 -4898.8 0 y=395.8 sol=garder cle=crx_lampe_9
lampadaire_pierre_fer 16714.2 -4884.8 0 y=402.7 sol=garder cle=crx_lampe_10
lampadaire_pierre_fer 17040.5 -5289.1 0 y=368.3 sol=garder cle=crx_lampe_11
lampadaire_pierre_fer 17096.0 -5222.8 0 y=367.8 sol=garder cle=crx_lampe_12
lampadaire_pierre_fer 17128.6 -5142.7 0 y=368.1 sol=garder cle=crx_lampe_13
lampadaire_pierre_fer 16862.8 -5429.8 0 y=375.3 sol=garder cle=crx_lampe_14
lampadaire_pierre_fer 16875.5 -5344.3 0 y=376.7 sol=garder cle=crx_lampe_15
lampadaire_pierre_fer 16928.6 -5275.0 0 y=375.3 sol=garder cle=crx_lampe_16
lampadaire_pierre_fer 16947.9 -5190.3 0 y=376.1 sol=garder cle=crx_lampe_17
lampadaire_pierre_fer 17006.9 -5125.4 0 y=375.2 sol=garder cle=crx_lampe_18
lampadaire_pierre_fer 17037.2 -5044.2 0 y=377.1 sol=garder cle=crx_lampe_19
lampadaire_pierre_fer 17096.4 -4980.9 0 y=375.7 sol=garder cle=crx_lampe_20
lampadaire_pierre_fer 17120.5 -4896.5 0 y=377.2 sol=garder cle=crx_lampe_21
lampadaire_pierre_fer 17171.3 -4826.8 0 y=375.5 sol=garder cle=crx_lampe_22
lampadaire_pierre_fer 17177.1 -4739.8 0 y=376.6 sol=garder cle=crx_lampe_23
lampadaire_pierre_fer 17200.3 -4656.2 0 y=375.8 sol=garder cle=crx_lampe_24
lampadaire_pierre_fer 17164.7 -4575.2 0 y=376.7 sol=garder cle=crx_lampe_25
lampadaire_pierre_fer 17151.6 -4493.1 0 y=375.5 sol=garder cle=crx_lampe_26
lampadaire_pierre_fer 16741.3 -5452.8 0 y=384.1 sol=garder cle=crx_lampe_27
lampadaire_pierre_fer 16782.7 -5376.7 0 y=382.2 sol=garder cle=crx_lampe_28
lampadaire_pierre_fer 16800.4 -5292.2 0 y=384.0 sol=garder cle=crx_lampe_29
lampadaire_pierre_fer 16853.9 -5224.1 0 y=382.5 sol=garder cle=crx_lampe_30
lampadaire_pierre_fer 16877.1 -5140.5 0 y=383.8 sol=garder cle=crx_lampe_31
lampadaire_pierre_fer 16934.2 -5075.0 0 y=382.7 sol=garder cle=crx_lampe_32
lampadaire_pierre_fer 16959.3 -4992.0 0 y=383.6 sol=garder cle=crx_lampe_33
lampadaire_pierre_fer 17014.3 -4925.0 0 y=383.0 sol=garder cle=crx_lampe_34
lampadaire_pierre_fer 17041.7 -4842.8 0 y=383.9 sol=garder cle=crx_lampe_35
lampadaire_pierre_fer 17079.3 -4765.8 0 y=382.9 sol=garder cle=crx_lampe_36
lampadaire_pierre_fer 17063.6 -4681.2 0 y=383.9 sol=garder cle=crx_lampe_37
lampadaire_pierre_fer 17061.7 -4594.5 0 y=383.1 sol=garder cle=crx_lampe_38
lampadaire_pierre_fer 17000.5 -4534.4 0 y=383.9 sol=garder cle=crx_lampe_39
lampadaire_pierre_fer 16947.6 -4466.1 0 y=382.9 sol=garder cle=crx_lampe_40
lampadaire_pierre_fer 16865.0 -4438.0 0 y=383.5 sol=garder cle=crx_lampe_41
lampadaire_pierre_fer 16800.2 -4381.8 0 y=382.2 sol=garder cle=crx_lampe_42
lampadaire_pierre_fer 16721.8 -4344.3 0 y=383.5 sol=garder cle=crx_lampe_43
lampadaire_pierre_fer 16695.5 -4265.6 0 y=382.2 sol=garder cle=crx_lampe_44
lampadaire_pierre_fer 16742.1 -4207.2 0 y=383.3 sol=garder cle=crx_lampe_45
lampadaire_pierre_fer 16828.0 -4222.5 0 y=382.9 sol=garder cle=crx_lampe_46
lampadaire_pierre_fer 16914.7 -4213.9 0 y=383.5 sol=garder cle=crx_lampe_47
lampadaire_pierre_fer 16608.9 -5455.0 0 y=391.3 sol=garder cle=crx_lampe_48
lampadaire_pierre_fer 16632.1 -5372.2 0 y=393.2 sol=garder cle=crx_lampe_49
lampadaire_pierre_fer 16678.2 -5299.1 0 y=391.6 sol=garder cle=crx_lampe_50
lampadaire_pierre_fer 16689.9 -5214.3 0 y=392.6 sol=garder cle=crx_lampe_51
lampadaire_pierre_fer 16744.9 -5142.8 0 y=391.4 sol=garder cle=crx_lampe_52
lampadaire_pierre_fer 16762.6 -5057.9 0 y=392.7 sol=garder cle=crx_lampe_53
lampadaire_pierre_fer 16817.2 -4989.9 0 y=391.8 sol=garder cle=crx_lampe_54
lampadaire_pierre_fer 16838.0 -4905.4 0 y=392.6 sol=garder cle=crx_lampe_55
lampadaire_pierre_fer 16882.3 -4831.3 0 y=391.6 sol=garder cle=crx_lampe_56
lampadaire_pierre_fer 16873.6 -4746.4 0 y=393.0 sol=garder cle=crx_lampe_57
lampadaire_pierre_fer 16864.2 -4664.1 0 y=391.5 sol=garder cle=crx_lampe_58
lampadaire_pierre_fer 16800.7 -4601.3 0 y=393.3 sol=garder cle=crx_lampe_59
lampadaire_pierre_fer 16751.0 -4529.5 0 y=391.3 sol=garder cle=crx_lampe_60
lampadaire_pierre_fer 16676.8 -4486.7 0 y=392.7 sol=garder cle=crx_lampe_61
lampadaire_pierre_fer 16630.0 -4413.6 0 y=391.2 sol=garder cle=crx_lampe_62
lampadaire_pierre_fer 16569.9 -4352.2 0 y=393.0 sol=garder cle=crx_lampe_63
lampadaire_pierre_fer 16543.1 -4269.8 0 y=390.9 sol=garder cle=crx_lampe_64
lampadaire_pierre_fer 16490.7 -4200.3 0 y=392.5 sol=garder cle=crx_lampe_65
lampadaire_pierre_fer 16384.5 -5336.0 0 y=412.1 sol=garder cle=crx_lampe_66
lampadaire_pierre_fer 16409.4 -5253.2 0 y=413.6 sol=garder cle=crx_lampe_67
lampadaire_pierre_fer 16461.0 -5183.5 0 y=412.4 sol=garder cle=crx_lampe_68
lampadaire_pierre_fer 16475.7 -5098.2 0 y=413.8 sol=garder cle=crx_lampe_69
lampadaire_pierre_fer 16520.7 -5024.5 0 y=412.1 sol=garder cle=crx_lampe_70
lampadaire_pierre_fer 16532.1 -4939.4 0 y=413.9 sol=garder cle=crx_lampe_71
lampadaire_pierre_fer 16560.8 -4857.7 0 y=412.4 sol=garder cle=crx_lampe_72
lampadaire_pierre_fer 16545.9 -4772.2 0 y=413.6 sol=garder cle=crx_lampe_73
lampadaire_pierre_fer 16549.0 -4685.9 0 y=412.5 sol=garder cle=crx_lampe_74
lampadaire_pierre_fer 16496.4 -4616.8 0 y=414.0 sol=garder cle=crx_lampe_75
lampadaire_pierre_fer 16466.3 -4531.2 0 y=412.0 sol=garder cle=crx_lampe_76
lampadaire_pierre_fer 16404.2 -4474.1 0 y=414.1 sol=garder cle=crx_lampe_77
lampadaire_pierre_fer 16378.9 -4391.2 0 y=411.5 sol=garder cle=crx_lampe_78
lampadaire_pierre_fer 16322.5 -4325.7 0 y=414.2 sol=garder cle=crx_lampe_79
lampadaire_pierre_fer 16308.8 -5253.7 0 y=421.5 sol=garder cle=crx_lampe_80
lampadaire_pierre_fer 16332.5 -5170.6 0 y=422.7 sol=garder cle=crx_lampe_81
lampadaire_pierre_fer 16382.9 -5100.1 0 y=421.9 sol=garder cle=crx_lampe_82
lampadaire_pierre_fer 16395.2 -5014.1 0 y=422.7 sol=garder cle=crx_lampe_83
lampadaire_pierre_fer 16436.3 -4937.8 0 y=421.7 sol=garder cle=crx_lampe_84
lampadaire_pierre_fer 16430.8 -4851.0 0 y=422.2 sol=garder cle=crx_lampe_85
lampadaire_pierre_fer 16444.3 -4765.8 0 y=421.2 sol=garder cle=crx_lampe_86
lampadaire_pierre_fer 16416.0 -4684.4 0 y=422.3 sol=garder cle=crx_lampe_87
lampadaire_pierre_fer 16399.4 -4600.3 0 y=421.9 sol=garder cle=crx_lampe_88
lampadaire_pierre_fer 16342.9 -4534.6 0 y=422.7 sol=garder cle=crx_lampe_89
lampadaire_pierre_fer 16313.2 -4454.4 0 y=420.8 sol=garder cle=crx_lampe_90
lampadaire_pierre_fer 16258.1 -4388.0 0 y=422.5 sol=garder cle=crx_lampe_91
lampadaire_pierre_fer 16239.5 -5139.0 0 y=429.9 sol=garder cle=crx_lampe_92
lampadaire_pierre_fer 16260.2 -5055.4 0 y=431.9 sol=garder cle=crx_lampe_93
lampadaire_pierre_fer 16302.3 -4980.6 0 y=430.3 sol=garder cle=crx_lampe_94
lampadaire_pierre_fer 16306.8 -4894.1 0 y=432.0 sol=garder cle=crx_lampe_95
lampadaire_pierre_fer 16339.9 -4813.4 0 y=430.8 sol=garder cle=crx_lampe_96
lampadaire_pierre_fer 16320.4 -4728.9 0 y=432.0 sol=garder cle=crx_lampe_97
lampadaire_pierre_fer 16313.5 -4643.2 0 y=430.2 sol=garder cle=crx_lampe_98
lampadaire_pierre_fer 16260.7 -4574.7 0 y=431.7 sol=garder cle=crx_lampe_99
lampadaire_pierre_fer 16234.8 -4488.9 0 y=430.1 sol=garder cle=crx_lampe_100
lampadaire_pierre_fer 16161.1 -4945.1 0 y=440.6 sol=garder cle=crx_lampe_101
lampadaire_pierre_fer 16197.8 -4867.8 0 y=439.9 sol=garder cle=crx_lampe_102
lampadaire_pierre_fer 16194.7 -4781.1 0 y=440.4 sol=garder cle=crx_lampe_103
lampadaire_pierre_fer 16207.5 -4696.4 0 y=440.0 sol=garder cle=crx_lampe_104
lampadaire_pierre_fer 16161.8 -4621.7 0 y=440.4 sol=garder cle=crx_lampe_105
lampadaire_pierre_fer 16542.4 -4826.6 0 y=413.8 sol=garder cle=crx_lampe_106
lampadaire_pierre_fer 16629.2 -4815.2 0 y=406.9 sol=garder cle=crx_lampe_107
lampadaire_pierre_fer 16415.1 -5323.3 0 y=410.4 sol=garder cle=crx_lampe_108
lampadaire_pierre_fer 16499.8 -5307.1 0 y=404.6 sol=garder cle=crx_lampe_109
lampadaire_pierre_fer 16583.4 -5327.0 0 y=398.4 sol=garder cle=crx_lampe_110
lampadaire_pierre_fer 16669.0 -5330.4 0 y=390.9 sol=garder cle=crx_lampe_111
lampadaire_pierre_fer 16749.5 -5360.6 0 y=385.0 sol=garder cle=crx_lampe_112
lampadaire_pierre_fer 16834.5 -5357.8 0 y=379.3 sol=garder cle=crx_lampe_113
lampadaire_pierre_fer 16351.2 -5214.2 0 y=420.6 sol=garder cle=crx_lampe_114
lampadaire_pierre_fer 16432.5 -5185.0 0 y=414.4 sol=garder cle=crx_lampe_115
lampadaire_pierre_fer 16517.7 -5194.2 0 y=407.0 sol=garder cle=crx_lampe_116
lampadaire_pierre_fer 16603.0 -5183.5 0 y=401.8 sol=garder cle=crx_lampe_117
lampadaire_pierre_fer 16688.0 -5197.3 0 y=393.4 sol=garder cle=crx_lampe_118
lampadaire_pierre_fer 16771.3 -5175.5 0 y=388.2 sol=garder cle=crx_lampe_119
lampadaire_pierre_fer 16857.0 -5171.4 0 y=384.2 sol=garder cle=crx_lampe_120
lampadaire_pierre_fer 16936.9 -5139.0 0 y=378.9 sol=garder cle=crx_lampe_121
lampadaire_pierre_fer 17022.7 -5139.1 0 y=373.6 sol=garder cle=crx_lampe_122
lampadaire_pierre_fer 17107.1 -5124.5 0 y=368.8 sol=garder cle=crx_lampe_123
lampadaire_pierre_fer 16318.9 -5005.4 0 y=428.2 sol=garder cle=crx_lampe_124
lampadaire_pierre_fer 16401.7 -4999.9 0 y=422.6 sol=garder cle=crx_lampe_125
lampadaire_pierre_fer 16485.3 -5029.9 0 y=415.2 sol=garder cle=crx_lampe_126
lampadaire_pierre_fer 16571.0 -5034.3 0 y=407.8 sol=garder cle=crx_lampe_127
lampadaire_pierre_fer 16653.4 -5057.9 0 y=401.9 sol=garder cle=crx_lampe_128
lampadaire_pierre_fer 16738.8 -5044.8 0 y=395.4 sol=garder cle=crx_lampe_129
lampadaire_pierre_fer 16824.4 -5052.9 0 y=388.1 sol=garder cle=crx_lampe_130
lampadaire_pierre_fer 16991.9 -5061.2 0 y=379.0 sol=garder cle=crx_lampe_131
lampadaire_pierre_fer 17158.3 -5096.1 0 y=368.4 sol=garder cle=crx_lampe_132
lampadaire_pierre_fer 16234.5 -4716.7 0 y=439.0 sol=garder cle=crx_lampe_133
lampadaire_pierre_fer 16319.6 -4721.7 0 y=432.2 sol=garder cle=crx_lampe_134
lampadaire_pierre_fer 16489.9 -4725.8 0 y=418.1 sol=garder cle=crx_lampe_135
lampadaire_pierre_fer 16573.6 -4707.0 0 y=410.6 sol=garder cle=crx_lampe_136
lampadaire_pierre_fer 16659.2 -4703.2 0 y=404.4 sol=garder cle=crx_lampe_137
lampadaire_pierre_fer 16739.1 -4671.4 0 y=399.1 sol=garder cle=crx_lampe_138
lampadaire_pierre_fer 16825.0 -4668.7 0 y=394.0 sol=garder cle=crx_lampe_139
lampadaire_pierre_fer 16909.0 -4651.2 0 y=388.5 sol=garder cle=crx_lampe_140
lampadaire_pierre_fer 16993.6 -4666.7 0 y=386.6 sol=garder cle=crx_lampe_141
lampadaire_pierre_fer 17078.8 -4656.1 0 y=383.0 sol=garder cle=crx_lampe_142
lampadaire_pierre_fer 16255.5 -4491.3 0 y=427.9 sol=garder cle=crx_lampe_143
lampadaire_pierre_fer 16336.0 -4521.6 0 y=422.6 sol=garder cle=crx_lampe_144
lampadaire_pierre_fer 16421.8 -4524.6 0 y=415.5 sol=garder cle=crx_lampe_145
lampadaire_pierre_fer 16505.3 -4543.5 0 y=409.0 sol=garder cle=crx_lampe_146
lampadaire_pierre_fer 16589.9 -4528.3 0 y=402.2 sol=garder cle=crx_lampe_147
lampadaire_pierre_fer 16675.2 -4536.7 0 y=395.9 sol=garder cle=crx_lampe_148
lampadaire_pierre_fer 16760.6 -4527.8 0 y=390.5 sol=garder cle=crx_lampe_149
lampadaire_pierre_fer 16842.4 -4553.5 0 y=387.8 sol=garder cle=crx_lampe_150
lampadaire_pierre_fer 16928.3 -4558.9 0 y=386.1 sol=garder cle=crx_lampe_151
lampadaire_pierre_fer 17009.7 -4586.2 0 y=384.6 sol=garder cle=crx_lampe_152
lampadaire_pierre_fer 17095.1 -4576.5 0 y=380.4 sol=garder cle=crx_lampe_153
lampadaire_pierre_fer 16325.6 -4443.2 0 y=419.9 sol=garder cle=crx_lampe_154
lampadaire_pierre_fer 16494.5 -4418.3 0 y=403.2 sol=garder cle=crx_lampe_155
lampadaire_pierre_fer 16574.7 -4387.2 0 y=394.2 sol=garder cle=crx_lampe_156
lampadaire_pierre_fer 16660.3 -4385.3 0 y=387.1 sol=garder cle=crx_lampe_157
lampadaire_pierre_fer 16744.6 -4370.3 0 y=384.1 sol=garder cle=crx_lampe_158
lampadaire_pierre_fer 16544.7 -4243.5 0 y=389.3 sol=garder cle=crx_lampe_159
lampadaire_pierre_fer 16630.7 -4239.9 0 y=384.8 sol=garder cle=crx_lampe_160
lampadaire_pierre_fer 16778.6 -4824.1 0 y=398.4 sol=garder cle=crx_lampe_161
lampadaire_pierre_fer 16859.0 -4793.5 0 y=393.8 sol=garder cle=crx_lampe_162
lampadaire_pierre_fer 16945.2 -4787.6 0 y=387.5 sol=garder cle=crx_lampe_163
lampadaire_pierre_fer 16692.5 -4754.0 0 y=403.3 sol=garder cle=crx_lampe_164
lampadaire_pierre_fer 16720.6 -4675.6 0 y=400.6 sol=garder cle=crx_lampe_165
lampadaire_pierre_fer 16753.5 -4595.9 0 y=394.6 sol=garder cle=crx_lampe_166
etal_poteries 16726.0 -4808.0 233 y=402.4 sol=garder cle=crx_place_0
etal_fruits 16716.0 -4788.0 210 y=402.9 sol=garder cle=crx_place_1
banc_pierre 16656.0 -4810.0 126 y=405.1 sol=garder cle=crx_place_2
banc_pierre 16691.0 -4876.0 0 y=403.2 sol=garder cle=crx_place_3
panneau_affichage 16744.0 -4836.0 271 y=401.0 sol=garder cle=crx_place_4
puits_couvert 16662.0 -4864.0 44 y=404.7 sol=garder cle=crx_place_5
abreuvoir 16748.0 -4910.0 322 y=398.7 sol=garder cle=crx_place_6
charrette 16735.0 -4915.0 331 y=399.8 sol=garder cle=crx_place_7
tonneaux_caisses 16271.8 -4736.0 0 y=436.1 sol=garder cle=crx_travail_1_0
tas_de_bois 16292.8 -4867.0 40 y=433.5 sol=garder cle=crx_travail_1_1
charrette 16285.8 -4730.0 80 y=434.7 sol=garder cle=crx_travail_1_2
tonneaux_caisses 16548.2 -4962.7 0 y=412.1 sol=garder cle=crx_travail_2_0
tas_de_bois 16678.9 -4955.7 40 y=403.4 sol=garder cle=crx_travail_2_1
tas_de_bois 16723.8 -4704.7 230 y=401.1 sol=garder cle=crx_cour_3
tonneaux_caisses 16617.6 -4893.4 106 y=407.0 sol=garder cle=crx_cour_6
tas_de_bois 17014.3 -5286.5 118 y=368.8 sol=garder cle=crx_cour_9
tonneaux_caisses 17118.2 -5218.5 297 y=367.1 sol=garder cle=crx_cour_12
tas_de_bois 16817.3 -5433.2 111 y=378.0 sol=garder cle=crx_cour_15
tonneaux_caisses 16912.0 -5234.0 109 y=378.4 sol=garder cle=crx_cour_18
tas_de_bois 17037.1 -4998.4 121 y=378.2 sol=garder cle=crx_cour_21
tonneaux_caisses 17144.7 -4786.4 101 y=377.9 sol=garder cle=crx_cour_24
tonneaux_caisses 16945.5 -5295.1 300 y=373.5 sol=garder cle=crx_cour_30
tonneaux_caisses 17214.3 -4775.2 288 y=374.0 sol=garder cle=crx_cour_36
tonneaux_caisses 16725.1 -5443.7 105 y=385.0 sol=garder cle=crx_cour_42
tas_de_bois 16823.6 -5157.9 117 y=385.5 sol=garder cle=crx_cour_45
tonneaux_caisses 16943.2 -4984.1 120 y=385.1 sol=garder cle=crx_cour_48
tas_de_bois 17039.3 -4782.9 96 y=384.8 sol=garder cle=crx_cour_51
tonneaux_caisses 16943.3 -4510.2 32 y=384.8 sol=garder cle=crx_cour_54
tas_de_bois 16705.3 -4365.6 50 y=384.9 sol=garder cle=crx_cour_57
tas_de_bois 16795.9 -5422.0 288 y=379.8 sol=garder cle=crx_cour_63
tonneaux_caisses 17059.4 -4511.2 241 y=380.2 sol=garder cle=crx_cour_66
tonneaux_caisses 16709.9 -4270.5 230 y=381.4 sol=garder cle=crx_cour_72
tas_de_bois 16949.7 -4262.0 14 y=382.1 sol=garder cle=crx_cour_75
tas_de_bois 16735.5 -5038.2 121 y=395.9 sol=garder cle=crx_cour_81
tonneaux_caisses 16816.2 -4654.5 48 y=394.4 sol=garder cle=crx_cour_84
tas_de_bois 16616.0 -4460.8 53 y=395.0 sol=garder cle=crx_cour_87
tonneaux_caisses 16498.3 -4276.5 66 y=395.2 sol=garder cle=crx_cour_90
tas_de_bois 16750.6 -5199.4 294 y=388.6 sol=garder cle=crx_cour_93
tonneaux_caisses 16876.7 -4916.1 292 y=389.3 sol=garder cle=crx_cour_96
tas_de_bois 16749.5 -4470.0 224 y=387.7 sol=garder cle=crx_cour_99
tonneaux_caisses 16602.1 -4315.5 235 y=387.7 sol=garder cle=crx_cour_102
tas_de_bois 16343.9 -5327.6 117 y=415.7 sol=garder cle=crx_cour_105
tonneaux_caisses 16448.6 -5129.1 103 y=415.9 sol=garder cle=crx_cour_108
tas_de_bois 16522.3 -4891.0 96 y=415.8 sol=garder cle=crx_cour_111
tonneaux_caisses 16489.8 -4657.1 64 y=416.7 sol=garder cle=crx_cour_114
tas_de_bois 16359.3 -4425.1 61 y=415.8 sol=garder cle=crx_cour_117
tas_de_bois 16580.1 -4642.9 256 y=407.5 sol=garder cle=crx_cour_123
tonneaux_caisses 16392.5 -4369.1 239 y=408.9 sol=garder cle=crx_cour_126
tonneaux_caisses 16289.6 -4493.9 62 y=423.9 sol=garder cle=crx_cour_138
tas_de_bois 16464.2 -4928.5 287 y=420.4 sol=garder cle=crx_cour_141
tonneaux_caisses 16194.9 -5141.0 111 y=434.3 sol=garder cle=crx_cour_144
tas_de_bois 16278.0 -4663.5 68 y=434.5 sol=garder cle=crx_cour_147
tonneaux_caisses 16280.0 -5100.7 292 y=428.1 sol=garder cle=crx_cour_150
tas_de_bois 16139.8 -4947.9 106 y=441.3 sol=garder cle=crx_cour_153
tonneaux_caisses 16172.9 -4719.9 73 y=441.1 sol=garder cle=crx_cour_156
tas_de_bois 16190.1 -4588.1 246 y=438.4 sol=garder cle=crx_cour_159
tonneaux_caisses 16453.5 -5345.4 0 y=406.4 sol=garder cle=crx_cour_162
tonneaux_caisses 16622.4 -5079.4 10 y=403.5 sol=garder cle=crx_cour_174
tas_de_bois 16915.8 -4623.7 182 y=387.5 sol=garder cle=crx_cour_177
tonneaux_caisses 16809.1 -4504.3 193 y=387.0 sol=garder cle=crx_cour_180
tas_de_bois 16699.8 -4560.6 0 y=396.3 sol=garder cle=crx_cour_183
tonneaux_caisses 16548.5 -4432.8 348 y=399.8 sol=garder cle=crx_cour_186
tas_de_bois 16978.7 -4804.1 351 y=386.8 sol=garder cle=crx_cour_189
tonneaux_caisses 17290.6 -4964.2 10 y=362.8 sol=garder cle=crx_cour_192
]] } do
	rapport ..= require(Poseur:Clone())({ dossier = "Cruxmont", bib = "ModelesCruxmont", poses = poses }) .. " ; "
end
local ville = workspace.Carte.Cruxmont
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
-- Lanternes : lumière. Bâtiments empruntés à Brasillon : repeints aux couleurs de Cruxmont.
local TEINTES = {
	Stone = Color3.fromRGB(102, 112, 122), Wall = Color3.fromRGB(138, 142, 144), Roof = Color3.fromRGB(92, 88, 92),
	Trim = Color3.fromRGB(176, 96, 58), Wood = Color3.fromRGB(122, 88, 58), Accent = Color3.fromRGB(176, 96, 58),
	Glow = Color3.fromRGB(255, 196, 104),
}
for _, m in ville:GetChildren() do
	if string.match(m.Name, "^crx_lampe_") then
		local p = piece(m, "crx_lueur", Vector3.one, m:GetPivot() * CFrame.new(0, 9, 1.6),
			Color3.fromRGB(255, 196, 104), Enum.Material.Neon)
		p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = p.Color, 22, 1, p
	elseif string.match(tostring(m:GetAttribute("Modele")), "^brasillon_") then
		for _, q in m:GetDescendants() do
			if q:IsA("BasePart") and TEINTES[q.Name] then
				q.Color = TEINTES[q.Name]
			end
		end
	end
end
-- Pavage, traits de cuivre, voiles d'ombre, marches et socles.
local STYLES = { -- couleur, matière, on marche dessus (collision)
	Rue = { Color3.fromRGB(122, 124, 128), Enum.Material.Cobblestone, false },
	Ruelle = { Color3.fromRGB(104, 96, 88), Enum.Material.Ground, false },
	Place = { Color3.fromRGB(142, 138, 132), Enum.Material.Cobblestone, false },
	Marche = { Color3.fromRGB(112, 118, 126), Enum.Material.Slate, true },
	Socle = { Color3.fromRGB(92, 100, 110), Enum.Material.Slate, true },
}
local ouvrages = dossier("crx_ouvrages")
lire([[
Rue 16685.29 385.04 -5532.14 20 0.5 12.59 12.38 -0.48
Rue 16687.86 385.18 -5520.43 20 0.5 12.59 12.38 -0.84
Rue 16690.43 385.33 -5508.71 20 0.5 12.59 12.38 -0.6
Rue 16693 385.48 -5497 20 0.5 12.59 12.38 -0.84
Rue 16695.57 385.63 -5485.29 20 0.5 12.59 12.38 -0.6
Rue 16698.14 385.78 -5473.57 20 0.5 12.59 12.38 -0.9
Rue 16700.71 385.96 -5461.86 20 0.5 12.59 12.38 -0.78
Rue 16702.3 386.14 -5450.06 20 0.5 12.5 2.92 -0.96
Rue 16702.91 386.38 -5438.18 20 0.5 12.5 2.92 -1.38
Rue 16703.52 386.63 -5426.3 20 0.5 12.5 2.92 -1.02
Rue 16704.12 386.89 -5414.42 20 0.5 12.5 2.92 -1.44
Rue 16704.73 387.13 -5402.55 20 0.5 12.5 2.92 -0.84
Rue 16705.33 387.35 -5390.67 20 0.5 12.5 2.92 -1.32
Rue 16705.94 387.6 -5378.79 20 0.5 12.5 2.92 -1.08
Rue 16706.55 387.84 -5366.91 20 0.5 12.5 2.92 -1.23
Rue 16706.47 388.14 -5355.03 20 0.5 12.51 -3.69 -1.65
Rue 16705.47 388.47 -5343.15 20 0.5 12.54 -5.89 -1.44
Rue 16704.24 388.81 -5331.28 20 0.5 12.55 -5.89 -1.92
Rue 16703.02 389.21 -5319.4 20 0.5 12.55 -5.89 -1.92
Rue 16701.8 389.6 -5307.52 20 0.5 12.55 -5.89 -1.8
Rue 16700.57 389.99 -5295.64 20 0.5 12.55 -5.89 -1.92
Rue 16699.35 390.43 -5283.77 20 0.5 12.55 -5.89 -2.28
Rue 16698.12 390.85 -5271.89 20 0.5 12.55 -5.89 -1.8
Rue 16697.47 391.21 -5261.02 20 0.5 10.47 -0.42 -2.03
Rue 16697.96 391.62 -5250.19 20 0.5 12.44 5.1 -2.18
Rue 16699.02 392.04 -5238.4 20 0.5 12.44 5.1 -1.94
Rue 16700.07 392.44 -5226.61 20 0.5 12.44 5.1 -1.94
Rue 16701.12 392.88 -5214.82 20 0.5 12.45 5.1 -2.3
Rue 16701.69 393.33 -5203.1 20 0.5 12.26 0.37 -2.09
Rue 16701.52 393.76 -5191.48 20 0.5 12.2 -2.05 -2.22
Rue 16700.9 394.24 -5179.89 20 0.5 12.24 -4.03 -2.46
Rue 16699.48 394.72 -5168.25 20 0.5 12.45 -9.87 -2.18
Rue 16697.45 395.15 -5156.59 20 0.5 12.44 -9.87 -2.06
Rue 16695.42 395.62 -5144.93 20 0.5 12.45 -9.87 -2.42
Rue 16693.39 396.12 -5133.27 20 0.5 12.45 -9.87 -2.42
Rue 16691.37 396.58 -5121.61 20 0.5 12.44 -9.87 -2.06
Rue 16689.76 396.97 -5111.4 20 0.5 9.44 -7.71 -2.39
Rue 16690.17 397.36 -5101.17 20 0.5 12.49 9.69 -1.96
Rue 16692.17 397.77 -5089.45 20 0.5 12.49 9.69 -1.99
Rue 16694.17 398.16 -5077.74 20 0.5 12.49 9.69 -1.75
Rue 16696.17 398.53 -5066.02 20 0.5 12.49 9.69 -1.87
Rue 16698.17 398.9 -5054.31 20 0.5 12.49 9.69 -1.69
Rue 16700.17 399.25 -5042.6 20 0.5 12.49 9.69 -1.63
Rue 16702.11 399.57 -5030.88 20 0.5 12.47 9.12 -1.54
Rue 16703.33 399.92 -5019.16 20 0.5 12.34 2.73 -1.86
Rue 16703.88 400.25 -5007.44 20 0.5 12.34 2.73 -1.34
Rue 16704.44 400.54 -4995.72 20 0.5 12.34 2.73 -1.46
Rue 16704.51 400.84 -4984 20 0.5 12.33 -2.05 -1.47
Rue 16703.6 401.18 -4972.28 20 0.5 12.41 -6.79 -1.82
Rue 16702.21 401.51 -4960.56 20 0.5 12.41 -6.79 -1.46
Rue 16700.81 401.85 -4948.84 20 0.5 12.41 -6.79 -1.82
Rue 16698.2 402.14 -4937.38 20 0.5 12.44 -18.9 -0.97
Rue 16694.25 402.38 -4926.2 20 0.5 12.47 -19.98 -1.33
Rue 16690.2 402.67 -4915.04 20 0.5 12.47 -19.98 -1.45
Rue 16686.14 402.95 -4903.89 20 0.5 12.47 -19.98 -1.33
Rue 16682.08 403.18 -4892.73 20 0.5 12.47 -19.98 -0.84
Rue 16678.03 403.38 -4881.58 20 0.5 12.47 -19.98 -1.09
Rue 17287.19 357.59 -4932.89 12 0.5 12.61 -83.6 -5.73
Rue 17275.31 358.81 -4931.56 12 0.5 12.62 -83.6 -5.88
Rue 17263.43 360.01 -4930.22 12 0.5 12.61 -83.6 -5.58
Rue 17251.56 361.14 -4928.89 12 0.5 12.6 -83.6 -5.26
Rue 17239.68 362.32 -4927.56 12 0.5 12.62 -83.6 -5.97
Rue 17227.8 363.52 -4926.22 12 0.5 12.61 -83.6 -5.5
Rue 17215.92 364.69 -4924.89 12 0.5 12.61 -83.6 -5.73
Rue 17203.99 365.94 -4924.11 12 0.5 12.65 -88.94 -6.19
Rue 17192 367.24 -4924 12 0.5 12.67 -90 -6.18
Rue 17180 368.54 -4924 12 0.5 12.67 -90 -6.18
Rue 17168 369.84 -4924 12 0.5 12.67 -90 -6.18
Rue 17156 371.14 -4924 12 0.5 12.67 -90 -6.18
Rue 17144 372.46 -4924 12 0.5 12.67 -90 -6.3
Rue 17132.14 373.76 -4922.93 12 0.5 12.58 -79.63 -6.11
Rue 17120.43 374.92 -4920.79 12 0.5 12.55 -79.63 -5.04
Rue 17108.71 376.07 -4918.64 12 0.5 12.57 -79.63 -5.99
Rue 17097 377.24 -4916.5 12 0.5 12.56 -79.63 -5.25
Rue 17085.29 378.27 -4914.36 12 0.5 12.55 -79.63 -4.62
Rue 17073.57 379.21 -4912.21 12 0.5 12.54 -79.63 -4.41
Rue 17061.86 380.13 -4910.07 12 0.5 12.54 -79.63 -4.44
Rue 17050.08 380.98 -4908.92 12 0.5 12.46 -89.18 -3.75
Rue 17038.25 381.72 -4908.75 12 0.5 12.45 -89.18 -3.39
Rue 17026.42 382.39 -4908.58 12 0.5 12.45 -89.18 -3.14
Rue 17014.59 383.08 -4908.41 12 0.5 12.45 -89.18 -3.45
Rue 17002.76 383.79 -4908.24 12 0.5 12.45 -89.18 -3.45
Rue 16990.95 384.51 -4907.93 12 0.5 12.42 -87.81 -3.58
Rue 16979.39 385.18 -4905.93 12 0.5 12.48 -72.6 -2.83
Rue 16968.07 385.79 -4902.38 12 0.5 12.48 -72.6 -3.07
Rue 16956.75 386.43 -4898.83 12 0.5 12.48 -72.6 -3.08
Rue 16945.42 387.07 -4895.28 12 0.5 12.48 -72.6 -3.14
Rue 16934.1 387.69 -4891.73 12 0.5 12.48 -72.6 -2.89
Rue 16922.75 388.31 -4888.34 12 0.5 12.44 -74.12 -3.03
Rue 16911.28 388.98 -4885.9 12 0.5 12.33 -81.87 -3.51
Rue 16899.69 389.65 -4884.24 12 0.5 12.32 -81.87 -3.09
Rue 16888 390.33 -4883.58 12 0.5 12.42 -91.63 -3.52
Rue 16876.18 391.11 -4884.25 12 0.5 12.53 -94.82 -3.97
Rue 16864.32 391.93 -4885.25 12 0.5 12.53 -94.82 -3.97
Rue 16852.46 392.69 -4886.25 12 0.5 12.52 -94.82 -3.37
Rue 16840.61 393.44 -4887.25 12 0.5 12.53 -94.82 -3.85
Rue 16828.75 394.24 -4888.25 12 0.5 12.53 -94.82 -3.85
Rue 16816.89 395.06 -4889.25 12 0.5 12.53 -94.82 -3.97
Rue 16805.02 395.86 -4890.03 12 0.5 12.52 -92.74 -3.73
Rue 16793.13 396.62 -4890.53 12 0.5 12.53 -92.05 -3.64
Rue 16781.24 397.4 -4890.96 12 0.5 12.53 -92.05 -3.85
Rue 16769.35 398.18 -4891.38 12 0.5 12.53 -92.05 -3.64
Rue 16757.45 398.93 -4891.81 12 0.5 12.52 -92.05 -3.55
Rue 16745.56 400.12 -4892.23 12 0.5 12.62 -92.05 -7.89
Rue 16733.66 401.77 -4892.65 12 0.5 12.62 -92.05 -7.89
Rue 16724.74 402.84 -4892.97 12 0.5 6.57 -92.05 -4.8
Rue 16715.82 403.09 -4893.29 12 0.5 12.5 -92.05 -0
Rue 16703.93 403.12 -4893.72 12 0.5 12.5 -92.05 -0.24
Rue 16696.12 403.16 -4893.56 12 0.5 4.39 -78.9 -0.38
Rue 16689.07 403.18 -4890.8 12 0.5 12.05 -65.22 -0.13
Rue 16681.43 403.3 -4884.77 12 0.5 9.34 -33.85 -1.35
Rue 16677.5 403.45 -4878.57 12 0.5 6.55 -30.26 -0.9
Rue 17038.69 368.2 -5314.55 12 0.5 12.51 23.63 -0
Rue 17043.46 368.22 -5303.64 12 0.5 12.51 23.63 -0.24
Rue 17048.23 368.15 -5292.73 12 0.5 12.51 23.63 0.96
Rue 17053.16 368.02 -5281.9 12 0.5 12.48 25.29 0.24
Rue 17058.53 368 -5271.33 12 0.5 12.45 28.64 -0
Rue 17064.21 368.11 -5260.93 12 0.5 12.45 28.64 -1.09
Rue 17069.89 368.15 -5250.53 12 0.5 12.45 28.64 0.73
Rue 17075.57 367.98 -5240.13 12 0.5 12.45 28.64 0.91
Rue 17081.43 367.85 -5229.82 12 0.5 12.47 30.53 0.3
Rue 17087.8 367.87 -5219.78 12 0.5 12.54 34.28 -0.45
Rue 17094.53 367.94 -5209.92 12 0.5 12.54 34.28 -0.21
Rue 17101.25 367.98 -5200.05 12 0.5 12.54 34.28 -0.15
Rue 17107.97 368.12 -5190.19 12 0.5 12.54 34.28 -1.23
Rue 17114.7 368.25 -5180.33 12 0.5 12.54 34.28 -0
Rue 17121.36 368.27 -5170.42 12 0.5 12.55 33.53 -0.24
Rue 17127.77 368.21 -5160.31 12 0.5 12.6 31.3 0.81
Rue 17134.01 368 -5150.06 12 0.5 12.6 31.3 1.19
Rue 17140.24 367.94 -5139.82 12 0.5 12.6 31.3 -0.57
Rue 17146.47 367.97 -5129.57 12 0.5 12.6 31.3 0.24
Rue 17152.71 368.02 -5119.32 12 0.5 12.6 31.3 -0.72
Rue 17158.94 368.1 -5109.07 12 0.5 12.6 31.3 -0
Rue 17165.17 368.15 -5098.82 12 0.5 12.6 31.3 -0.48
Rue 17171.14 368.12 -5089 12 0.5 11.6 31.3 0.78
Rue 16847.63 376.04 -5450.33 12 0.5 12.46 17 -0.36
Rue 16851.1 376.11 -5438.98 12 0.5 12.46 17 -0.36
Rue 16854.57 376.13 -5427.64 12 0.5 12.46 17 0.24
Rue 16858.04 375.95 -5416.29 12 0.5 12.47 17 1.45
Rue 16861.68 375.88 -5404.99 12 0.5 12.48 18.65 -0.72
Rue 16865.71 376.05 -5393.8 12 0.5 12.52 20.95 -0.96
Rue 16869.97 376.25 -5382.67 12 0.5 12.52 20.95 -0.96
Rue 16874.23 376.38 -5371.54 12 0.5 12.52 20.95 -0.24
Rue 16878.49 376.3 -5360.41 12 0.5 12.52 20.95 0.96
Rue 16882.75 376.11 -5349.28 12 0.5 12.52 20.95 0.84
Rue 16887.37 375.93 -5338.31 12 0.5 12.49 24.8 0.96
Rue 16892.54 375.81 -5327.61 12 0.5 12.49 26.73 0.12
Rue 16897.89 375.73 -5316.99 12 0.5 12.49 26.73 0.66
Rue 16903.24 375.68 -5306.37 12 0.5 12.49 26.73 -0.12
Rue 16908.59 375.78 -5295.75 12 0.5 12.49 26.73 -0.9
Rue 16913.94 375.84 -5285.13 12 0.5 12.49 26.73 0.36
Rue 16919.29 375.85 -5274.51 12 0.5 12.49 26.73 -0.48
Rue 16924.64 375.99 -5263.89 12 0.5 12.49 26.73 -0.87
Rue 16929.99 376.21 -5253.27 12 0.5 12.49 26.73 -1.17
Rue 16935.07 376.4 -5242.49 12 0.5 12.55 23.8 -0.72
Rue 16939.81 376.36 -5231.51 12 0.5 12.57 22.83 1.08
Rue 16944.45 376.2 -5220.48 12 0.5 12.57 22.83 0.48
Rue 16949.1 375.92 -5209.45 12 0.5 12.58 22.83 2.21
Rue 16953.74 375.66 -5198.41 12 0.5 12.57 22.83 0.3
Rue 16958.87 375.64 -5187.63 12 0.5 12.54 28.04 -0.12
Rue 16964.83 375.68 -5177.27 12 0.5 12.57 31.76 -0.24
Rue 16971.13 375.9 -5167.09 12 0.5 12.58 31.76 -1.91
Rue 16977.43 376.22 -5156.92 12 0.5 12.57 31.76 -1.14
Rue 16983.73 376.41 -5146.74 12 0.5 12.57 31.76 -0.66
Rue 16990.03 376.29 -5136.56 12 0.5 12.58 31.76 1.82
Rue 16996.33 376 -5126.38 12 0.5 12.57 31.76 0.93
Rue 17002.63 375.84 -5116.2 12 0.5 12.57 31.76 0.6
Rue 17008.93 375.81 -5106.02 12 0.5 12.57 31.76 -0.36
Rue 17015.24 375.81 -5095.84 12 0.5 12.57 31.76 0.42
Rue 17021.54 375.67 -5085.66 12 0.5 12.57 31.76 0.9
Rue 17027.84 375.71 -5075.48 12 0.5 12.57 31.76 -1.32
Rue 17034.14 375.98 -5065.31 12 0.5 12.57 31.76 -1.2
Rue 17040.44 376.3 -5055.13 12 0.5 12.58 31.76 -1.91
Rue 17046.74 376.51 -5044.95 12 0.5 12.57 31.76 -0.12
Rue 17053.04 376.41 -5034.77 12 0.5 12.57 31.76 1.08
Rue 17059.34 376.23 -5024.59 12 0.5 12.57 31.76 0.72
Rue 17065.65 376.21 -5014.41 12 0.5 12.57 31.76 -0.6
Rue 17071.95 376.35 -5004.23 12 0.5 12.57 31.76 -0.69
Rue 17078.25 376.39 -4994.05 12 0.5 12.57 31.76 0.33
Rue 17084.55 376.34 -4983.88 12 0.5 12.57 31.76 0.12
Rue 17090.66 376.34 -4973.62 12 0.5 12.52 29.8 -0.12
Rue 17096.2 376.35 -4963.11 12 0.5 12.45 25.82 -0
Rue 17101.36 376.46 -4952.44 12 0.5 12.45 25.82 -1.09
Rue 17106.53 376.59 -4941.78 12 0.5 12.45 25.82 -0.12
Rue 17110.18 376.35 -4934.22 12 0.5 5.56 25.82 5.93
Rue 17112.55 375.68 -4929.33 12 0.5 6.58 25.82 7.93
Rue 17116.42 375.13 -4921.33 12 0.5 12.45 25.82 1.27
Rue 17119.5 374.9 -4915.15 12 0.5 2.58 30.15 5.79
Rue 17121.48 375.26 -4911.74 12 0.5 6.59 30.15 -8.83
Rue 17124.2 376.12 -4907.05 12 0.5 5.59 30.15 -9.29
Rue 17128.41 376.53 -4899.8 12 0.5 12.43 30.15 -0
Rue 17134.35 376.46 -4889.57 12 0.5 12.43 30.15 0.61
Rue 17140.29 376.28 -4879.34 12 0.5 12.43 30.15 1.21
Rue 17146.23 376.05 -4869.11 12 0.5 12.43 30.15 0.97
Rue 17151.16 375.96 -4858.43 12 0.5 12.41 19.39 -0.03
Rue 17155.08 376.01 -4847.29 12 0.5 12.41 19.39 -0.45
Rue 17159 376 -4836.14 12 0.5 12.41 19.39 0.48
Rue 17162.93 375.93 -4825 12 0.5 12.41 19.39 0.21
Rue 17166.69 375.93 -4813.78 12 0.5 12.46 17.67 -0.21
Rue 17169.96 375.88 -4802.32 12 0.5 12.59 14.27 0.72
Rue 17172.92 375.86 -4790.69 12 0.5 12.59 14.27 -0.6
Rue 17175.87 375.95 -4779.07 12 0.5 12.59 14.27 -0.24
Rue 17178.83 375.94 -4767.45 12 0.5 12.59 14.27 0.36
Rue 17181.79 376.01 -4755.83 12 0.5 12.59 14.27 -1.07
Rue 17184.74 376.16 -4744.21 12 0.5 12.59 14.27 -0.36
Rue 17187.7 376.26 -4732.59 12 0.5 12.59 14.27 -0.51
Rue 17190.09 376.44 -4721.92 12 0.5 10.5 10.68 -1.56
Rue 17191.23 376.57 -4711.16 12 0.5 12.4 2.15 0.03
Rue 17191.67 376.49 -4699.37 12 0.5 12.4 2.15 0.82
Rue 17192.12 376.3 -4687.58 12 0.5 12.4 2.15 0.97
Rue 17192.56 376.18 -4675.79 12 0.5 12.4 2.15 0.24
Rue 17192.63 376.23 -4665.47 12 0.5 9.45 -1.92 -0.97
Rue 17191.45 376.3 -4655.14 12 0.5 12.59 -9.93 0.06
Rue 17189.38 376.35 -4643.32 12 0.5 12.6 -9.93 -0.54
Rue 17187.31 376.35 -4631.51 12 0.5 12.6 -9.93 0.48
Rue 17185.25 376.25 -4619.69 12 0.5 12.6 -9.93 0.48
Rue 17183.18 376.15 -4607.88 12 0.5 12.6 -9.93 0.48
Rue 17180.25 376.19 -4596.3 12 0.5 12.56 -18.51 -0.84
Rue 17176.28 376.2 -4585.01 12 0.5 12.58 -20.22 0.72
Rue 17172.14 376.15 -4573.77 12 0.5 12.58 -20.22 -0.24
Rue 17168 376.23 -4562.52 12 0.5 12.58 -20.22 -0.54
Rue 17163.86 376.17 -4551.28 12 0.5 12.58 -20.22 1.14
Rue 17159.72 375.98 -4540.04 12 0.5 12.58 -20.22 0.72
Rue 17155.58 375.88 -4528.79 12 0.5 12.58 -20.22 0.18
Rue 17151.44 375.92 -4517.55 12 0.5 12.58 -20.22 -0.54
Rue 17147.3 376 -4506.31 12 0.5 12.58 -20.22 -0.24
Rue 17143.58 375.99 -4494.98 12 0.5 12.47 -16.11 0.36
Rue 17140.59 375.81 -4483.52 12 0.5 12.43 -13.13 1.33
Rue 17138.45 375.69 -4472.5 12 0.5 11.24 -8.55 -0.13
Rue 17137.38 375.8 -4461.52 12 0.5 12.04 -2.86 -1
Rue 17137 375.93 -4453.9 12 0.5 4.41 -2.86 -0.75
Rue 16742.27 383.51 -5478.3 12 0.5 12.56 17.24 -2.4
Rue 16745.81 383.73 -5466.89 12 0.5 12.55 17.24 0.24
Rue 16749.35 383.54 -5455.48 12 0.5 12.55 17.24 1.56
Rue 16752.89 383.33 -5444.07 12 0.5 12.55 17.24 0.48
Rue 16756.43 383.27 -5432.66 12 0.5 12.55 17.24 0.12
Rue 16759.98 383.19 -5421.25 12 0.5 12.55 17.24 0.6
Rue 16763.52 383.14 -5409.84 12 0.5 12.55 17.24 -0.12
Rue 16767.06 383.15 -5398.43 12 0.5 12.55 17.24 0.09
Rue 16770.6 383.17 -5387.02 12 0.5 12.55 17.24 -0.33
Rue 16774.14 383.06 -5375.61 12 0.5 12.55 17.24 1.44
Rue 16778.12 382.89 -5364.36 12 0.5 12.53 21.77 0.12
Rue 16782.64 382.92 -5353.31 12 0.5 12.54 22.68 -0.36
Rue 16787.24 382.96 -5342.3 12 0.5 12.54 22.68 -0.06
Rue 16791.84 382.94 -5331.28 12 0.5 12.54 22.68 0.3
Rue 16796.45 382.87 -5320.26 12 0.5 12.54 22.68 0.36
Rue 16801.35 383.02 -5309.37 12 0.5 12.57 25.8 -1.8
Rue 16806.66 383.27 -5298.64 12 0.5 12.58 26.83 -0.63
Rue 16812.07 383.21 -5287.94 12 0.5 12.58 26.83 1.23
Rue 16817.48 383.12 -5277.25 12 0.5 12.58 26.83 -0.36
Rue 16822.89 383.12 -5266.56 12 0.5 12.58 26.83 0.3
Rue 16828.29 383.15 -5255.87 12 0.5 12.58 26.83 -0.57
Rue 16833.7 383.18 -5245.18 12 0.5 12.58 26.83 0.27
Rue 16839.11 383.14 -5234.48 12 0.5 12.58 26.83 0.12
Rue 16844.52 383.09 -5223.79 12 0.5 12.58 26.83 0.36
Rue 16849.93 383.1 -5213.1 12 0.5 12.58 26.83 -0.42
Rue 16855.34 383.14 -5202.41 12 0.5 12.58 26.83 -0
Rue 16860.75 383.16 -5191.72 12 0.5 12.58 26.83 -0.18
Rue 16866.15 383.17 -5181.02 12 0.5 12.58 26.83 0.12
Rue 16871.56 383.3 -5170.33 12 0.5 12.59 26.83 -1.37
Rue 16876.97 383.37 -5159.64 12 0.5 12.58 26.83 0.66
Rue 16882.38 383.32 -5148.95 12 0.5 12.58 26.83 -0.12
Rue 16887.79 383.38 -5138.26 12 0.5 12.58 26.83 -0.48
Rue 16893.26 383.42 -5127.6 12 0.5 12.57 27.51 0.12
Rue 16899.08 383.38 -5117.19 12 0.5 12.51 30.93 0.24
Rue 16905.2 383.33 -5106.98 12 0.5 12.51 30.93 0.24
Rue 16911.32 383.26 -5096.77 12 0.5 12.51 30.93 0.48
Rue 16917.44 383.23 -5086.56 12 0.5 12.51 30.93 -0.24
Rue 16923.56 383.33 -5076.34 12 0.5 12.51 30.93 -0.72
Rue 16929.68 383.49 -5066.13 12 0.5 12.51 30.93 -0.84
Rue 16935.8 383.52 -5055.92 12 0.5 12.51 30.93 0.6
Rue 16941.92 383.37 -5045.71 12 0.5 12.51 30.93 0.81
Rue 16947.65 383.42 -5035.29 12 0.5 12.49 26.7 -1.3
Rue 16952.91 383.48 -5024.63 12 0.5 12.49 25.86 0.72
Rue 16958.1 383.28 -5013.93 12 0.5 12.49 25.86 1.2
Rue 16963.29 383.08 -5003.23 12 0.5 12.49 25.86 0.72
Rue 16968.47 382.88 -4992.53 12 0.5 12.49 25.86 1.17
Rue 16973.66 382.88 -4981.83 12 0.5 12.49 25.86 -1.17
Rue 16978.84 383.02 -4971.13 12 0.5 12.49 25.86 -0.12
Rue 16984.34 382.98 -4960.56 12 0.5 12.56 29.08 0.48
Rue 16990.22 382.93 -4950.13 12 0.5 12.58 29.72 -0
Rue 16996.16 383.14 -4939.72 12 0.5 12.59 29.72 -2.03
Rue 17002.1 383.47 -4929.31 12 0.5 12.58 29.72 -1.14
Rue 17008.05 383.32 -4918.91 12 0.5 12.59 29.72 2.57
Rue 17013.24 383.06 -4909.8 12 0.5 9.59 29.72 -0
Rue 17017.2 382.86 -4902.87 12 0.5 7.6 29.72 3.17
Rue 17021.91 382.92 -4894.63 12 0.5 12.59 29.72 -2.45
Rue 17027.85 383.17 -4884.22 12 0.5 12.58 29.72 0.12
Rue 17033.79 383.12 -4873.82 12 0.5 12.58 29.72 0.33
Rue 17039.73 383.11 -4863.41 12 0.5 12.58 29.72 -0.21
Rue 17045.67 383.2 -4853.01 12 0.5 12.58 29.72 -0.66
Rue 17051.34 383.36 -4842.5 12 0.5 12.5 26.97 -0.84
Rue 17055.92 383.5 -4831.6 12 0.5 12.41 18.56 -0.55
Rue 17059.68 383.46 -4820.4 12 0.5 12.42 18.56 0.97
Rue 17062.91 383.24 -4809.01 12 0.5 12.49 13.11 1.08
Rue 17065.43 383.05 -4797.37 12 0.5 12.54 11.31 0.78
Rue 17067.77 383.06 -4785.66 12 0.5 12.54 11.31 -0.9
Rue 17069.81 383.26 -4773.93 12 0.5 12.48 8.41 -0.96
Rue 17070.94 383.42 -4762.14 12 0.5 12.45 2.54 -0.66
Rue 17071.46 383.52 -4750.3 12 0.5 12.45 2.54 -0.3
Rue 17071.99 383.58 -4738.47 12 0.5 12.45 2.54 -0.24
Rue 17072.52 383.64 -4726.63 12 0.5 12.45 2.54 -0.36
Rue 17073.04 383.66 -4714.79 12 0.5 12.45 2.54 0.24
Rue 17073.38 383.54 -4702.97 12 0.5 12.42 0.73 0.88
Rue 17072.97 383.43 -4691.17 12 0.5 12.41 -4.73 0.21
Rue 17072 383.41 -4679.4 12 0.5 12.41 -4.73 -0
Rue 17071.02 383.53 -4667.62 12 0.5 12.42 -4.73 -1.21
Rue 17070.05 383.58 -4655.85 12 0.5 12.41 -4.73 0.73
Rue 17068.33 383.53 -4644.12 12 0.5 12.55 -11.88 -0.24
Rue 17065.72 383.54 -4632.43 12 0.5 12.6 -13.28 0.12
Rue 17062.97 383.52 -4620.76 12 0.5 12.6 -13.28 0.12
Rue 17059.51 383.48 -4609.95 12 0.5 11.38 -22.71 0.27
Rue 17054.82 383.38 -4599.71 12 0.5 12.36 -26.31 0.73
Rue 17049.61 383.34 -4589.17 12 0.5 12.35 -26.31 -0.37
Rue 17044.18 383.24 -4578.75 12 0.5 12.36 -28.74 1.34
Rue 17037.86 383.06 -4568.78 12 0.5 12.49 -35.97 0.48
Rue 17030.88 383.04 -4559.16 12 0.5 12.49 -35.97 -0.36
Rue 17023.89 383.19 -4549.53 12 0.5 12.49 -35.97 -1.08
Rue 17016.85 383.39 -4539.96 12 0.5 12.47 -36.72 -0.84
Rue 17009.13 383.45 -4531.05 12 0.5 12.39 -45.09 0.27
Rue 17000.78 383.32 -4522.72 12 0.5 12.39 -45.09 1.03
Rue 16992.43 383.16 -4514.4 12 0.5 12.39 -45.09 0.52
Rue 16983.97 383.16 -4506.21 12 0.5 12.39 -46.78 -0.49
Rue 16975.01 383.26 -4498.51 12 0.5 12.45 -51.83 -0.48
Rue 16965.7 383.34 -4491.19 12 0.5 12.45 -51.83 -0.3
Rue 16956.38 383.39 -4483.86 12 0.5 12.45 -51.83 -0.18
Rue 16947.07 383.5 -4476.54 12 0.5 12.45 -51.83 -0.91
Rue 16937.64 383.59 -4469.42 12 0.5 12.39 -54.06 0.06
Rue 16927.86 383.55 -4462.9 12 0.5 12.33 -58.57 0.31
Rue 16917.85 383.41 -4456.79 12 0.5 12.33 -58.57 1.04
Rue 16907.84 383.24 -4450.67 12 0.5 12.33 -58.57 0.67
Rue 16897.53 383.14 -4444.89 12 0.5 12.53 -62.85 0.3
Rue 16886.89 383.1 -4439.48 12 0.5 12.55 -63.23 0.06
Rue 16876.22 383.05 -4434.09 12 0.5 12.55 -63.23 0.45
Rue 16865.56 383.1 -4428.71 12 0.5 12.55 -63.23 -0.99
Rue 16854.89 383.11 -4423.33 12 0.5 12.55 -63.23 0.96
Rue 16844.22 383.02 -4417.95 12 0.5 12.55 -63.23 -0.15
Rue 16833.56 382.97 -4412.57 12 0.5 12.55 -63.23 0.63
Rue 16822.89 382.91 -4407.18 12 0.5 12.55 -63.23 -0
Rue 16812.58 382.96 -4401.2 12 0.5 12.53 -56.54 -0.48
Rue 16802.8 382.99 -4394.33 12 0.5 12.59 -53.21 0.12
Rue 16793.2 382.99 -4387.15 12 0.5 12.59 -53.21 -0.12
Rue 16783.6 383.05 -4379.97 12 0.5 12.59 -53.21 -0.42
Rue 16774 383.18 -4372.79 12 0.5 12.59 -53.21 -0.81
Rue 16764.4 383.23 -4365.61 12 0.5 12.59 -53.21 0.27
Rue 16754.8 383.25 -4358.43 12 0.5 12.59 -53.21 -0.42
Rue 16745.2 383.32 -4351.26 12 0.5 12.59 -53.21 -0.3
Rue 16735.6 383.27 -4344.08 12 0.5 12.59 -53.21 0.78
Rue 16726.7 383.12 -4336.89 12 0.5 11.51 -48.73 0.82
Rue 16718.53 382.9 -4328.97 12 0.5 12.49 -43.31 1.36
Rue 16710.38 382.68 -4320.32 12 0.5 12.49 -43.31 0.72
Rue 16703.28 382.71 -4311 12 0.5 12.29 -31.17 -0.98
Rue 16697.22 382.87 -4301 12 0.5 12.29 -31.17 -0.61
Rue 16692.52 382.84 -4290.46 12 0.5 12.18 -16.92 0.9
Rue 16689.15 382.72 -4279.38 12 0.5 12.18 -16.92 0.34
Rue 16687.25 382.67 -4268.16 12 0.5 11.98 -2.11 0.13
Rue 16687.33 382.77 -4256.79 12 0.5 11.98 2.86 -1.13
Rue 16690.08 382.83 -4245.78 12 0.5 12.35 24.82 0.49
Rue 16693.95 382.76 -4237.92 12 0.5 6.37 29.12 0.5
Rue 16699.89 382.57 -4231.8 12 0.5 12.18 51.53 1.61
Rue 16707.52 382.47 -4225.94 12 0.5 8.28 53.98 -1.03
Rue 16716.16 382.72 -4221.8 12 0.5 12.3 71.23 -1.78
Rue 16727.29 383 -4218.35 12 0.5 12.22 74.29 -0.89
Rue 16738.64 383.02 -4216.13 12 0.5 12.19 83.58 0.65
Rue 16750.19 382.93 -4214.93 12 0.5 12.24 84.62 0.25
Rue 16761.94 382.91 -4214.36 12 0.5 12.5 89.68 -0
Rue 16773.84 383.11 -4214.29 12 0.5 12.51 89.68 -1.92
Rue 16785.74 383.36 -4214.22 12 0.5 12.5 89.68 -0.48
Rue 16797.65 383.41 -4214.15 12 0.5 12.5 89.68 -0
Rue 16809.55 383.31 -4214.09 12 0.5 12.51 89.68 0.96
Rue 16821.46 383.21 -4214.02 12 0.5 12.5 89.68 -0
Rue 16833.36 383.07 -4213.95 12 0.5 12.51 89.68 1.32
Rue 16845.26 382.92 -4213.88 12 0.5 12.5 89.68 0.12
Rue 16857.17 382.91 -4213.82 12 0.5 12.5 89.68 -0
Rue 16869.07 382.86 -4213.75 12 0.5 12.5 89.68 0.48
Rue 16880.37 382.75 -4214.58 12 0.5 11.44 99.14 0.59
Rue 16891.52 382.72 -4216.74 12 0.5 12.48 102.68 -0.3
Rue 16903.08 382.92 -4219.5 12 0.5 12.5 104.15 -1.57
Rue 16914.53 383.03 -4222.85 12 0.5 12.59 108.51 0.48
Rue 16925.89 383.03 -4226.66 12 0.5 12.59 108.51 -0.48
Rue 16937.26 383.2 -4230.46 12 0.5 12.59 108.51 -1.13
Rue 16948.63 383.39 -4234.27 12 0.5 12.59 108.51 -0.66
Rue 16960 383.43 -4238.08 12 0.5 12.59 108.51 0.24
Rue 16971.37 383.38 -4241.88 12 0.5 12.59 108.51 0.24
Rue 16977.53 383.36 -4243.94 12 0.5 1.6 108.51 -0
Rue 16589.13 391.73 -5471.09 12 0.5 12.59 31.44 -0.72
Rue 16595.38 391.8 -5460.85 12 0.5 12.59 31.44 0.06
Rue 16601.64 391.93 -5450.62 12 0.5 12.59 31.44 -1.25
Rue 16607.89 392.28 -5440.4 12 0.5 12.6 31.44 -2.15
Rue 16614.15 392.52 -5430.16 12 0.5 12.59 31.44 -0.12
Rue 16620.4 392.32 -5419.93 12 0.5 12.6 31.44 2.03
Rue 16626.14 391.99 -5410.01 12 0.5 11.55 28.48 1.31
Rue 16630.85 391.88 -5399.59 12 0.5 12.58 20.56 -0.24
Rue 16635.06 391.98 -5388.37 12 0.5 12.58 20.56 -0.63
Rue 16639.27 392.15 -5377.16 12 0.5 12.58 20.56 -1.05
Rue 16643.3 392.24 -5366.41 12 0.5 11.58 20.56 0.26
Rue 16647.33 392.07 -5355.66 12 0.5 12.58 20.56 1.32
Rue 16651.53 391.88 -5344.45 12 0.5 12.58 20.56 0.48
Rue 16655.74 391.85 -5333.23 12 0.5 12.58 20.56 -0.12
Rue 16659.94 391.9 -5322.02 12 0.5 12.58 20.56 -0.36
Rue 16664.21 391.98 -5310.83 12 0.5 12.58 21.19 -0.48
Rue 16668.72 392.16 -5299.74 12 0.5 12.58 23.09 -1.2
Rue 16673.42 392.28 -5288.72 12 0.5 12.58 23.09 -0
Rue 16678.12 392.05 -5277.71 12 0.5 12.58 23.09 2.27
Rue 16682.42 391.45 -5267.61 12 0.5 10.61 23.09 4.16
Rue 16686.73 391.18 -5257.51 12 0.5 12.58 23.09 -0.9
Rue 16691.42 391.58 -5246.49 12 0.5 12.59 23.09 -2.93
Rue 16696.12 392.12 -5235.48 12 0.5 12.58 23.09 -2.27
Rue 16700.81 392.56 -5224.46 12 0.5 12.58 23.09 -1.91
Rue 16705.51 392.88 -5213.45 12 0.5 12.58 23.09 -1.2
Rue 16710.21 393.05 -5202.43 12 0.5 12.58 23.09 -0.36
Rue 16714.51 393.02 -5192.33 12 0.5 10.58 23.09 0.72
Rue 16717.25 392.76 -5185.91 12 0.5 4.61 23.09 5.72
Rue 16720.38 392.17 -5178.56 12 0.5 12.6 23.09 3.73
Rue 16725.08 391.78 -5167.55 12 0.5 12.58 23.09 -0.03
Rue 16729.78 391.82 -5156.53 12 0.5 12.58 23.09 -0.36
Rue 16734.47 392 -5145.52 12 0.5 12.58 23.09 -1.38
Rue 16739.17 392.17 -5134.5 12 0.5 12.58 23.09 -0.18
Rue 16743.86 392.25 -5123.48 12 0.5 12.58 23.09 -0.6
Rue 16748.56 392.33 -5112.47 12 0.5 12.58 23.09 -0.24
Rue 16753.26 392.24 -5101.45 12 0.5 12.58 23.09 1.2
Rue 16757.95 391.97 -5090.44 12 0.5 12.58 23.09 1.32
Rue 16762.65 391.84 -5079.42 12 0.5 12.58 23.09 -0
Rue 16767.35 391.88 -5068.41 12 0.5 12.58 23.09 -0.48
Rue 16772.08 391.91 -5057.41 12 0.5 12.57 23.5 0.24
Rue 16777.28 391.87 -5046.65 12 0.5 12.54 28.08 0.12
Rue 16782.9 391.78 -5036.11 12 0.5 12.55 28.08 0.78
Rue 16788.52 391.83 -5025.57 12 0.5 12.55 28.08 -1.26
Rue 16794.14 391.97 -5015.03 12 0.5 12.54 28.08 -0.12
Rue 16799.77 392.19 -5004.5 12 0.5 12.55 28.08 -1.92
Rue 16805.39 392.46 -4993.96 12 0.5 12.55 28.08 -0.72
Rue 16811.01 392.35 -4983.42 12 0.5 12.55 28.08 1.8
Rue 16816.49 392.1 -4972.8 12 0.5 12.56 26.57 0.6
Rue 16821.65 392.06 -4962 12 0.5 12.59 24.47 -0.24
Rue 16826.61 392.2 -4951.09 12 0.5 12.59 24.47 -1.08
Rue 16831.58 392.16 -4940.18 12 0.5 12.59 24.47 1.43
Rue 16836.54 391.88 -4929.27 12 0.5 12.59 24.47 1.19
Rue 16841.5 391.7 -4918.36 12 0.5 12.59 24.47 0.6
Rue 16846.47 391.69 -4907.45 12 0.5 12.59 24.47 -0.48
Rue 16851.43 392.07 -4896.55 12 0.5 12.6 24.47 -3.22
Rue 16855.57 392.38 -4887.45 12 0.5 8.59 24.47 0.45
Rue 16858.88 392.09 -4880.18 12 0.5 8.61 24.47 3.71
Rue 16862.46 392.13 -4870.93 12 0.5 12.49 18.99 -2.92
Rue 16865.94 392.45 -4859.58 12 0.5 12.47 15.04 -0.12
Rue 16869.02 392.37 -4848.12 12 0.5 12.47 15.04 0.84
Rue 16872.1 392.27 -4836.66 12 0.5 12.47 15.04 0.18
Rue 16875.18 392.27 -4825.19 12 0.5 12.47 15.04 -0.18
Rue 16878.26 392.4 -4813.73 12 0.5 12.47 15.04 -1.09
Rue 16880.23 392.55 -4802.11 12 0.5 12.41 4.18 -0.36
Rue 16881.09 392.61 -4790.34 12 0.5 12.41 4.18 -0.24
Rue 16881.95 392.62 -4778.57 12 0.5 12.41 4.18 0.18
Rue 16882.81 392.48 -4766.79 12 0.5 12.41 4.18 1.15
Rue 16883.13 392.32 -4756.51 12 0.5 9.39 -1.46 0.57
Rue 16882.15 392.28 -4746.3 12 0.5 12.37 -8.53 -0.06
Rue 16880.4 392.23 -4734.67 12 0.5 12.37 -8.53 0.49
Rue 16878.23 392.13 -4723.13 12 0.5 12.33 -12.81 0.49
Rue 16875.32 392.12 -4711.76 12 0.5 12.34 -15.87 -0.37
Rue 16872.11 392.28 -4700.47 12 0.5 12.34 -15.87 -1.19
Rue 16868.06 392.44 -4689.47 12 0.5 12.37 -24.59 -0.4
Rue 16862.88 392.5 -4678.88 12 0.5 12.43 -27.46 -0.12
Rue 16857.42 392.42 -4668.38 12 0.5 12.43 -27.46 0.85
Rue 16851.97 392.36 -4657.88 12 0.5 12.43 -27.46 -0.24
Rue 16846.51 392.3 -4647.38 12 0.5 12.43 -27.46 0.85
Rue 16841.24 392.2 -4637.92 12 0.5 10.42 -31.15 0.15
Rue 16834.9 392.26 -4629.15 12 0.5 12.47 -39.76 -0.72
Rue 16827.31 392.3 -4620.03 12 0.5 12.47 -39.76 0.36
Rue 16819.72 392.44 -4610.9 12 0.5 12.48 -39.76 -1.69
Rue 16812.12 392.62 -4601.77 12 0.5 12.47 -39.76 -0.12
Rue 16804.43 392.52 -4592.73 12 0.5 12.47 -41.06 1.09
Rue 16796.12 392.31 -4584.23 12 0.5 12.55 -47.58 0.96
Rue 16787.31 392.06 -4576.17 12 0.5 12.55 -47.58 1.44
Rue 16778.49 391.91 -4568.11 12 0.5 12.54 -47.58 -0
Rue 16769.67 391.97 -4560.06 12 0.5 12.54 -47.58 -0.6
Rue 16760.86 392.2 -4552 12 0.5 12.55 -47.58 -1.56
Rue 16752.04 392.41 -4543.94 12 0.5 12.54 -47.58 -0.48
Rue 16743.22 392.36 -4535.89 12 0.5 12.55 -47.58 0.96
Rue 16734.41 392.28 -4527.83 12 0.5 12.54 -47.58 -0.24
Rue 16725.59 392.33 -4519.77 12 0.5 12.54 -47.58 -0.18
Rue 16716.78 392.35 -4511.71 12 0.5 12.54 -47.58 -0.06
Rue 16707.96 392.26 -4503.66 12 0.5 12.55 -47.58 0.96
Rue 16699.14 392.07 -4495.6 12 0.5 12.54 -47.58 0.84
Rue 16690.33 391.95 -4487.54 12 0.5 12.54 -47.58 0.36
Rue 16681.51 391.91 -4479.49 12 0.5 12.54 -47.58 -0
Rue 16672.69 391.8 -4471.43 12 0.5 12.55 -47.58 1.08
Rue 16663.88 391.78 -4463.37 12 0.5 12.55 -47.58 -0.96
Rue 16655.46 391.73 -4454.98 12 0.5 12.45 -42.57 1.48
Rue 16647.53 391.49 -4446.19 12 0.5 12.44 -41.56 0.82
Rue 16639.67 391.62 -4437.33 12 0.5 12.45 -41.56 -2.06
Rue 16631.82 391.9 -4428.47 12 0.5 12.44 -41.56 -0.6
Rue 16624.1 392.01 -4419.49 12 0.5 12.44 -39.77 -0.48
Rue 16616.95 391.98 -4410.03 12 0.5 12.52 -34.42 0.72
Rue 16610.21 391.78 -4400.19 12 0.5 12.52 -34.42 1.23
Rue 16603.47 391.62 -4390.36 12 0.5 12.52 -34.42 0.33
Rue 16596.74 391.61 -4380.53 12 0.5 12.52 -34.42 -0.24
Rue 16590.22 391.57 -4370.56 12 0.5 12.51 -31.88 0.6
Rue 16584.16 391.66 -4360.3 12 0.5 12.53 -29.33 -1.44
Rue 16578.32 391.95 -4349.91 12 0.5 12.53 -29.33 -1.32
Rue 16572.47 392.07 -4339.51 12 0.5 12.53 -29.33 0.12
Rue 16566.63 391.98 -4329.11 12 0.5 12.53 -29.33 0.72
Rue 16560.79 392.01 -4318.71 12 0.5 12.53 -29.33 -0.96
Rue 16554.95 392.05 -4308.32 12 0.5 12.53 -29.33 0.6
Rue 16549.1 392.02 -4297.92 12 0.5 12.53 -29.33 -0.3
Rue 16543.26 392.08 -4287.52 12 0.5 12.53 -29.33 -0.3
Rue 16537.42 392.11 -4277.13 12 0.5 12.53 -29.33 -0
Rue 16531.58 391.97 -4266.73 12 0.5 12.53 -29.33 1.32
Rue 16525.76 391.75 -4256.32 12 0.5 12.53 -29.01 0.84
Rue 16520.3 391.62 -4245.71 12 0.5 12.54 -25.51 0.36
Rue 16515.16 391.56 -4234.94 12 0.5 12.54 -25.51 0.24
Rue 16510.01 391.7 -4224.16 12 0.5 12.54 -25.51 -1.56
Rue 16504.87 391.8 -4213.39 12 0.5 12.54 -25.51 0.6
Rue 16500.39 391.65 -4202.35 12 0.5 12.52 -18.65 0.84
Rue 16496.58 391.42 -4191.06 12 0.5 12.52 -18.65 1.32
Rue 16493.09 391.37 -4180.71 12 0.5 10.53 -18.65 -1.01
Rue 16365 412.85 -5352.45 12 0.5 12.51 30.25 0.6
Rue 16371 412.78 -5342.17 12 0.5 12.51 30.25 0.06
Rue 16377 412.83 -5331.88 12 0.5 12.51 30.25 -0.54
Rue 16383 412.99 -5321.59 12 0.5 12.51 30.25 -0.96
Rue 16389 413.1 -5311.3 12 0.5 12.51 30.25 -0.12
Rue 16395 413.11 -5301 12 0.5 12.51 30.25 -0
Rue 16400.84 412.99 -5290.63 12 0.5 12.51 28.55 1.2
Rue 16406.22 412.8 -5280.01 12 0.5 12.52 25.15 0.57
Rue 16411.29 412.74 -5269.22 12 0.5 12.52 25.15 0.03
Rue 16416.36 412.75 -5258.42 12 0.5 12.52 25.15 -0.09
Rue 16421.43 412.79 -5247.63 12 0.5 12.52 25.15 -0.27
Rue 16426.49 412.89 -5236.84 12 0.5 12.52 25.15 -0.72
Rue 16431.56 412.99 -5226.05 12 0.5 12.52 25.15 -0.24
Rue 16436.63 413.1 -5215.26 12 0.5 12.52 25.15 -0.84
Rue 16441.7 413.24 -5204.47 12 0.5 12.52 25.15 -0.48
Rue 16446.76 413.19 -5193.68 12 0.5 12.52 25.15 0.96
Rue 16451.83 413.1 -5182.88 12 0.5 12.52 25.15 -0.12
Rue 16456.9 413.09 -5172.09 12 0.5 12.52 25.15 0.24
Rue 16461.71 413.04 -5161.26 12 0.5 12.4 22.74 0.24
Rue 16466.19 413.1 -5150.36 12 0.5 12.36 21.92 -0.85
Rue 16470.58 413.3 -5139.45 12 0.5 12.36 21.92 -1.1
Rue 16474.93 413.35 -5128.52 12 0.5 12.38 21.48 0.58
Rue 16478.81 413.18 -5117.3 12 0.5 12.6 16.7 1.1
Rue 16482.26 413.09 -5105.8 12 0.5 12.6 16.7 -0.24
Rue 16485.71 413.11 -5094.31 12 0.5 12.6 16.7 -0
Rue 16489.15 413.06 -5082.82 12 0.5 12.6 16.7 0.48
Rue 16492.6 412.84 -5071.32 12 0.5 12.6 16.7 1.67
Rue 16496.17 412.66 -5059.88 12 0.5 12.58 17.95 -0
Rue 16500.47 412.65 -5048.73 12 0.5 12.56 24.23 0.12
Rue 16505.38 412.73 -5037.82 12 0.5 12.56 24.23 -0.84
Rue 16510.29 412.89 -5026.91 12 0.5 12.56 24.23 -0.75
Rue 16515.2 413.09 -5016 12 0.5 12.57 24.23 -1.17
Rue 16520.11 413.28 -5005.09 12 0.5 12.56 24.23 -0.6
Rue 16525.02 413.48 -4994.18 12 0.5 12.57 24.23 -1.35
Rue 16529.93 413.52 -4983.27 12 0.5 12.56 24.23 0.99
Rue 16533.8 413.35 -4972.03 12 0.5 12.52 13.74 0.6
Rue 16536.42 413.18 -4960.39 12 0.5 12.56 11.65 1.08
Rue 16538.83 413.03 -4948.68 12 0.5 12.55 11.65 0.36
Rue 16541.25 413.13 -4936.98 12 0.5 12.56 11.65 -1.38
Rue 16543.66 413.38 -4925.27 12 0.5 12.56 11.65 -1.02
Rue 16546.08 413.52 -4913.56 12 0.5 12.55 11.65 -0.3
Rue 16548.49 413.3 -4901.85 12 0.5 12.56 11.65 2.46
Rue 16550.09 413.05 -4890.09 12 0.5 12.45 3.79 -0.12
Rue 16550.87 413.11 -4878.26 12 0.5 12.45 3.79 -0.48
Rue 16551.66 413.25 -4866.43 12 0.5 12.45 3.79 -0.85
Rue 16552.44 413.28 -4854.61 12 0.5 12.45 3.79 0.6
Rue 16553.22 413.15 -4842.78 12 0.5 12.45 3.79 0.6
Rue 16553.91 413 -4830.96 12 0.5 12.44 2.89 0.91
Rue 16554.23 412.92 -4819.15 12 0.5 12.4 0.19 -0.18
Rue 16554.27 413.02 -4807.34 12 0.5 12.4 0.19 -0.79
Rue 16554.31 412.96 -4795.54 12 0.5 12.41 0.19 1.4
Rue 16554.35 412.86 -4783.74 12 0.5 12.4 0.19 -0.49
Rue 16554.28 412.89 -4771.93 12 0.5 12.4 -0.89 0.24
Rue 16553.53 412.99 -4760.13 12 0.5 12.48 -6.28 -1.21
Rue 16552.24 413.31 -4748.33 12 0.5 12.48 -6.28 -1.93
Rue 16550.94 413.5 -4736.52 12 0.5 12.47 -6.28 0.12
Rue 16549.64 413.45 -4724.72 12 0.5 12.47 -6.28 0.36
Rue 16548.23 413.34 -4712.94 12 0.5 12.46 -7.38 0.72
Rue 16545.47 413.31 -4701.41 12 0.5 12.58 -19.5 -0.48
Rue 16541.47 413.42 -4690.12 12 0.5 12.58 -19.5 -0.54
Rue 16537.47 413.52 -4678.82 12 0.5 12.58 -19.5 -0.45
Rue 16533.47 413.55 -4667.53 12 0.5 12.58 -19.5 0.15
Rue 16528.68 413.48 -4656.63 12 0.5 12.49 -27.95 0.54
Rue 16522.95 413.43 -4646.21 12 0.5 12.5 -29.64 -0.06
Rue 16517.07 413.31 -4635.86 12 0.5 12.5 -29.64 1.2
Rue 16511.18 413.13 -4625.52 12 0.5 12.5 -29.64 0.6
Rue 16505.29 413.11 -4615.17 12 0.5 12.5 -29.64 -0.48
Rue 16499.41 413.21 -4604.83 12 0.5 12.5 -29.64 -0.48
Rue 16493.52 413.16 -4594.48 12 0.5 12.5 -29.64 0.96
Rue 16487.63 413.05 -4584.14 12 0.5 12.5 -29.64 0.09
Rue 16481.75 413.05 -4573.79 12 0.5 12.5 -29.64 -0.06
Rue 16475.77 413.09 -4563.51 12 0.5 12.49 -30.72 -0.27
Rue 16469.22 413.31 -4553.6 12 0.5 12.5 -36.15 -1.87
Rue 16462.21 413.52 -4544 12 0.5 12.49 -36.15 -0.15
Rue 16455.2 413.57 -4534.4 12 0.5 12.49 -36.15 -0.39
Rue 16448.18 413.32 -4524.8 12 0.5 12.5 -36.15 2.83
Rue 16441.17 412.7 -4515.2 12 0.5 12.51 -36.15 3.19
Rue 16434.16 412.26 -4505.6 12 0.5 12.49 -36.15 0.99
Rue 16427.14 412.25 -4496 12 0.5 12.49 -36.15 -0.87
Rue 16420.58 412.51 -4486.09 12 0.5 12.52 -30.9 -1.62
Rue 16414.68 412.8 -4475.71 12 0.5 12.57 -28.29 -1.14
Rue 16409.01 413.04 -4465.17 12 0.5 12.57 -28.29 -1.2
Rue 16403.34 413.11 -4454.63 12 0.5 12.57 -28.29 0.48
Rue 16397.67 413.07 -4444.1 12 0.5 12.57 -28.29 -0.09
Rue 16392 412.93 -4433.56 12 0.5 12.57 -28.29 1.47
Rue 16386.33 412.76 -4423.02 12 0.5 12.57 -28.29 0.18
Rue 16380.66 412.69 -4412.49 12 0.5 12.57 -28.29 0.48
Rue 16374.99 412.66 -4401.95 12 0.5 12.57 -28.29 -0.24
Rue 16369.32 412.93 -4391.41 12 0.5 12.58 -28.29 -2.27
Rue 16363.65 413.13 -4380.88 12 0.5 12.57 -28.29 0.36
Rue 16357.98 413.18 -4370.34 12 0.5 12.57 -28.29 -0.87
Rue 16352.31 413.28 -4359.8 12 0.5 12.57 -28.29 -0.09
Rue 16346.64 413.25 -4349.27 12 0.5 12.57 -28.29 0.36
Rue 16340.7 413.31 -4338.98 12 0.5 12.4 -31.66 -0.97
Rue 16334.51 413.39 -4328.93 12 0.5 12.4 -31.66 0.24
Rue 16328.31 413.25 -4318.88 12 0.5 12.41 -31.66 1.09
Rue 16323.41 413.03 -4310.93 12 0.5 7.49 -31.66 1.87
Rue 16289.84 421.93 -5270.77 12 0.5 12.5 28.47 1.57
Rue 16295.51 421.8 -5260.31 12 0.5 12.5 28.47 -0.3
Rue 16301.18 421.84 -5249.86 12 0.5 12.5 28.47 -0.06
Rue 16306.85 421.91 -5239.4 12 0.5 12.5 28.47 -0.6
Rue 16312.52 422.09 -5228.94 12 0.5 12.5 28.47 -1.14
Rue 16318.19 422.19 -5218.49 12 0.5 12.5 28.47 0.18
Rue 16323.86 422.1 -5208.03 12 0.5 12.5 28.47 0.69
Rue 16329.37 422.15 -5197.47 12 0.5 12.53 26.72 -1.17
Rue 16334.52 422.28 -5186.69 12 0.5 12.58 24.3 -0.15
Rue 16339.45 422.36 -5175.76 12 0.5 12.58 24.3 -0.57
Rue 16344.38 422.33 -5164.84 12 0.5 12.59 24.3 0.81
Rue 16349.31 422.18 -5153.92 12 0.5 12.58 24.3 0.63
Rue 16354.25 422.02 -5143 12 0.5 12.59 24.3 0.96
Rue 16359.18 421.83 -5132.07 12 0.5 12.59 24.3 0.84
Rue 16364.11 421.81 -5121.15 12 0.5 12.58 24.3 -0.6
Rue 16369.04 422.01 -5110.23 12 0.5 12.59 24.3 -1.31
Rue 16373.97 422.23 -5099.31 12 0.5 12.59 24.3 -0.84
Rue 16378.9 422.24 -5088.38 12 0.5 12.59 24.3 0.72
Rue 16383.83 422.19 -5077.46 12 0.5 12.58 24.3 -0.24
Rue 16388.06 422.18 -5066.26 12 0.5 12.6 17.04 0.36
Rue 16391.58 422.22 -5054.79 12 0.5 12.6 17.04 -0.72
Rue 16395.09 422.28 -5043.32 12 0.5 12.6 17.04 0.12
Rue 16398.61 422.29 -5031.85 12 0.5 12.6 17.04 -0.24
Rue 16402.13 422.36 -5020.38 12 0.5 12.6 17.04 -0.36
Rue 16405.64 422.37 -5008.91 12 0.5 12.6 17.04 0.21
Rue 16409.16 422.26 -4997.43 12 0.5 12.6 17.04 0.81
Rue 16412.68 422.15 -4985.96 12 0.5 12.6 17.04 0.3
Rue 16416.19 422.06 -4974.49 12 0.5 12.6 17.04 0.6
Rue 16419.71 422.09 -4963.02 12 0.5 12.6 17.04 -0.95
Rue 16423.23 422.21 -4951.55 12 0.5 12.6 17.04 -0.12
Rue 16426.75 422.24 -4940.08 12 0.5 12.6 17.04 -0.24
Rue 16430.26 422.24 -4928.6 12 0.5 12.6 17.04 0.24
Rue 16433.08 422.12 -4917.06 12 0.5 12.42 10.33 0.91
Rue 16434.97 422.02 -4905.41 12 0.5 12.39 8.06 0.06
Rue 16436.62 421.94 -4893.73 12 0.5 12.39 8.06 0.73
Rue 16437.89 421.93 -4882 12 0.5 12.41 4.25 -0.61
Rue 16438.57 421.91 -4870.2 12 0.5 12.44 2.36 0.85
Rue 16439.06 421.74 -4858.38 12 0.5 12.44 2.36 0.73
Rue 16439.54 421.72 -4846.55 12 0.5 12.44 2.36 -0.48
Rue 16440.03 421.94 -4834.72 12 0.5 12.44 2.36 -1.69
Rue 16440.52 422.04 -4822.9 12 0.5 12.44 2.36 0.73
Rue 16440.23 421.93 -4811.04 12 0.5 12.53 -5.09 0.36
Rue 16439.1 421.8 -4799.16 12 0.5 12.55 -5.76 0.9
Rue 16437.9 421.69 -4787.27 12 0.5 12.55 -5.76 0.18
Rue 16436.7 421.68 -4775.38 12 0.5 12.55 -5.76 -0.12
Rue 16435.5 421.69 -4763.49 12 0.5 12.55 -5.76 -0
Rue 16434.3 421.83 -4751.6 12 0.5 12.55 -5.76 -1.32
Rue 16433.1 421.89 -4739.71 12 0.5 12.55 -5.76 0.72
Rue 16431.9 421.81 -4727.82 12 0.5 12.55 -5.76 0.12
Rue 16430.7 421.68 -4715.93 12 0.5 12.55 -5.76 1.08
Rue 16428.92 421.54 -4704.13 12 0.5 12.55 -11.4 0.24
Rue 16426.44 421.63 -4692.43 12 0.5 12.56 -12.53 -1.08
Rue 16423.85 421.81 -4680.76 12 0.5 12.56 -12.53 -0.6
Rue 16420.82 421.92 -4669.31 12 0.5 12.35 -17.15 -0.49
Rue 16417.21 422.13 -4658.15 12 0.5 12.3 -18.72 -1.56
Rue 16413.45 422.3 -4647.08 12 0.5 12.3 -18.72 -0.15
Rue 16409.42 422.26 -4636.61 12 0.5 11.37 -23.61 0.67
Rue 16404.34 422.17 -4626.48 12 0.5 12.52 -29.38 0.24
Rue 16398.49 422.19 -4616.09 12 0.5 12.52 -29.38 -0.48
Rue 16392.64 422.37 -4605.7 12 0.5 12.52 -29.38 -1.2
Rue 16386.8 422.46 -4595.31 12 0.5 12.52 -29.38 0.36
Rue 16380.95 422.23 -4584.93 12 0.5 12.53 -29.38 1.8
Rue 16375.1 421.87 -4574.54 12 0.5 12.53 -29.38 1.68
Rue 16369.25 421.74 -4564.15 12 0.5 12.52 -29.38 -0.42
Rue 16363.41 421.79 -4553.76 12 0.5 12.52 -29.38 -0.06
Rue 16357.56 421.86 -4543.37 12 0.5 12.52 -29.38 -0.6
Rue 16351.71 421.93 -4532.99 12 0.5 12.52 -29.38 -0.12
Rue 16345.79 421.97 -4522.66 12 0.5 12.49 -30.29 -0.24
Rue 16339.56 422.03 -4512.56 12 0.5 12.43 -33.04 -0.36
Rue 16333.11 422.12 -4502.64 12 0.5 12.43 -33.04 -0.48
Rue 16326.66 422.07 -4492.72 12 0.5 12.43 -33.04 0.91
Rue 16320.21 421.89 -4482.8 12 0.5 12.43 -33.04 0.91
Rue 16313.76 421.67 -4472.89 12 0.5 12.43 -33.04 1.15
Rue 16307.84 421.57 -4462.59 12 0.5 12.57 -26.85 -0.18
Rue 16302.48 421.62 -4451.88 12 0.5 12.59 -26.29 -0.24
Rue 16297.17 421.69 -4441.13 12 0.5 12.59 -26.29 -0.42
Rue 16291.86 421.87 -4430.39 12 0.5 12.59 -26.29 -1.34
Rue 16286.55 422.21 -4419.64 12 0.5 12.59 -26.29 -1.94
Rue 16281.05 422.47 -4409.08 12 0.5 12.45 -28.76 -0.48
Rue 16275.07 422.57 -4398.94 12 0.5 12.29 -32.3 -0.49
Rue 16268.83 422.41 -4389.06 12 0.5 12.3 -32.3 2.08
Rue 16264.4 422.16 -4382.06 12 0.5 5.47 -32.3 0.74
Rue 16222.95 431.02 -5158.4 12 0.5 12.6 21 -0
Rue 16227.25 430.97 -5147.2 12 0.5 12.6 21 0.48
Rue 16231.55 430.82 -5136 12 0.5 12.6 21 0.95
Rue 16235.85 430.7 -5124.8 12 0.5 12.6 21 0.24
Rue 16240.64 430.67 -5113.89 12 0.5 12.45 26.43 -0
Rue 16245.91 430.81 -5103.28 12 0.5 12.45 26.43 -1.33
Rue 16251.18 431.1 -5092.67 12 0.5 12.45 26.43 -1.51
Rue 16256.46 431.26 -5082.06 12 0.5 12.45 26.43 -0.03
Rue 16261.73 431.29 -5071.45 12 0.5 12.45 26.43 -0.27
Rue 16267.01 431.26 -5060.84 12 0.5 12.45 26.43 0.6
Rue 16271.84 431.25 -5050.05 12 0.5 12.43 21.84 -0.55
Rue 16276.02 431.42 -5038.98 12 0.5 12.45 19.54 -1.03
Rue 16279.99 431.52 -5027.81 12 0.5 12.45 19.54 -0
Rue 16283.91 431.48 -5016.63 12 0.5 12.45 19.1 0.42
Rue 16287.32 431.34 -5005.25 12 0.5 12.54 14.27 0.9
Rue 16290.26 431.23 -4993.67 12 0.5 12.54 14.27 0.12
Rue 16293.21 431.2 -4982.1 12 0.5 12.54 14.27 0.24
Rue 16296.15 431.15 -4970.52 12 0.5 12.54 14.27 0.24
Rue 16299.1 431.07 -4958.95 12 0.5 12.54 14.27 0.48
Rue 16302.04 430.97 -4947.38 12 0.5 12.54 14.27 0.48
Rue 16304.99 431 -4935.8 12 0.5 12.54 14.27 -0.72
Rue 16307.93 431.07 -4924.23 12 0.5 12.54 14.27 -0
Rue 16310.88 431.13 -4912.65 12 0.5 12.54 14.27 -0.6
Rue 16313.82 431.29 -4901.08 12 0.5 12.54 14.27 -0.93
Rue 16316.76 431.28 -4889.5 12 0.5 12.55 14.27 1.05
Rue 16319.59 431 -4877.93 12 0.5 12.5 13.16 1.69
Rue 16322.06 430.71 -4866.34 12 0.5 12.4 10.92 1.09
Rue 16324.3 430.72 -4854.76 12 0.5 12.4 10.92 -1.18
Rue 16326.53 431.04 -4843.17 12 0.5 12.41 10.92 -1.97
Rue 16328.77 431.36 -4831.59 12 0.5 12.4 10.92 -1.09
Rue 16330.63 431.6 -4819.97 12 0.5 12.35 7.33 -1.22
Rue 16331.76 431.62 -4808.29 12 0.5 12.33 3.72 0.98
Rue 16332.52 431.37 -4796.59 12 0.5 12.34 3.72 1.46
Rue 16333.21 431.18 -4784.87 12 0.5 12.33 2.97 0.43
Rue 16332.98 431.13 -4773.11 12 0.5 12.46 -5.18 0.06
Rue 16331.9 431.26 -4761.29 12 0.5 12.47 -5.18 -1.33
Rue 16330.83 431.28 -4749.48 12 0.5 12.47 -5.18 1.09
Rue 16329.76 431.13 -4737.66 12 0.5 12.46 -5.18 0.36
Rue 16328.69 431.16 -4725.85 12 0.5 12.46 -5.18 -0.6
Rue 16326.89 431.25 -4714.17 12 0.5 12.41 -12.36 -0.24
Rue 16324 431.3 -4702.71 12 0.5 12.45 -15.95 -0.3
Rue 16320.75 431.25 -4691.32 12 0.5 12.45 -15.95 0.79
Rue 16317.49 431.2 -4679.93 12 0.5 12.45 -15.95 -0.24
Rue 16314.24 431.19 -4668.54 12 0.5 12.45 -15.95 0.33
Rue 16310.36 431.26 -4657.36 12 0.5 12.46 -22.29 -1.06
Rue 16305.66 431.41 -4646.45 12 0.5 12.5 -24.39 -0.36
Rue 16300.74 431.33 -4635.61 12 0.5 12.5 -24.39 1.08
Rue 16295.83 431.21 -4624.78 12 0.5 12.5 -24.39 0.12
Rue 16290.91 431.25 -4613.94 12 0.5 12.5 -24.39 -0.48
Rue 16285.79 431.25 -4603.18 12 0.5 12.54 -26.56 0.48
Rue 16280.24 431.19 -4592.59 12 0.5 12.59 -28.72 0.09
Rue 16274.48 431.01 -4582.08 12 0.5 12.59 -28.72 1.58
Rue 16268.72 430.78 -4571.56 12 0.5 12.59 -28.72 0.6
Rue 16262.96 430.65 -4561.05 12 0.5 12.59 -28.72 0.72
Rue 16257.2 430.64 -4550.54 12 0.5 12.59 -28.72 -0.66
Rue 16251.44 430.83 -4540.03 12 0.5 12.59 -28.72 -1.14
Rue 16245.68 431.11 -4529.52 12 0.5 12.59 -28.72 -1.55
Rue 16239.92 431.35 -4519 12 0.5 12.59 -28.72 -0.72
Rue 16234.16 431.41 -4508.49 12 0.5 12.59 -28.72 0.12
Rue 16228.4 431.37 -4497.98 12 0.5 12.59 -28.72 0.24
Rue 16222.64 431.23 -4487.47 12 0.5 12.59 -28.72 1.08
Rue 16216.88 431.02 -4476.96 12 0.5 12.59 -28.72 0.96
Rue 16159.34 440.06 -4970.6 12 0.5 12.37 23.43 -0.37
Rue 16164.02 440.11 -4959.8 12 0.5 12.37 23.43 -0.12
Rue 16168.7 440.13 -4949 12 0.5 12.37 23.43 -0.06
Rue 16172.87 440.16 -4938.07 12 0.5 12.26 18.33 -0.18
Rue 16176.29 440.06 -4926.93 12 0.5 12.24 15.76 1.11
Rue 16179.37 439.88 -4915.69 12 0.5 12.28 14.96 0.74
Rue 16182.03 439.83 -4904.21 12 0.5 12.52 11.09 -0.24
Rue 16184.32 439.85 -4892.51 12 0.5 12.51 11.09 -0.03
Rue 16186.61 439.97 -4880.82 12 0.5 12.52 11.09 -1.05
Rue 16188.91 440.13 -4869.13 12 0.5 12.52 11.09 -0.48
Rue 16191.2 440.23 -4857.44 12 0.5 12.52 11.09 -0.48
Rue 16193.49 440.31 -4845.74 12 0.5 12.52 11.09 -0.36
Rue 16195.58 440.19 -4834 12 0.5 12.56 9.11 1.5
Rue 16197.38 440.06 -4822.16 12 0.5 12.58 8.13 -0.18
Rue 16199.07 440.1 -4810.31 12 0.5 12.58 8.13 -0.24
Rue 16200.76 440.08 -4798.45 12 0.5 12.58 8.13 0.42
Rue 16202.46 440.06 -4786.59 12 0.5 12.58 8.13 -0.18
Rue 16204.15 440.2 -4774.73 12 0.5 12.58 8.13 -1.2
Rue 16205.85 440.44 -4762.87 12 0.5 12.58 8.13 -1.11
Rue 16206.91 440.6 -4752.54 12 0.5 9.41 2.8 -0.61
Rue 16206.71 440.56 -4742.34 12 0.5 12.22 -4.09 0.86
Rue 16205.88 440.45 -4730.76 12 0.5 12.22 -4.09 0.28
Rue 16204.16 440.39 -4719.22 12 0.5 12.38 -12.82 0.33
Rue 16201.47 440.34 -4707.74 12 0.5 12.41 -13.59 0.12
Rue 16198.51 440.27 -4696.31 12 0.5 12.41 -15.39 0.52
Rue 16194.84 440.21 -4685.05 12 0.5 12.51 -20.72 0.09
Rue 16190.63 440.2 -4673.91 12 0.5 12.51 -20.72 -0
Rue 16186.41 440.2 -4662.77 12 0.5 12.51 -20.72 -0
Rue 16182.2 440.11 -4651.63 12 0.5 12.51 -20.72 0.84
Rue 16177.99 439.99 -4640.49 12 0.5 12.51 -20.72 0.36
Rue 16173.78 439.94 -4629.35 12 0.5 12.51 -20.72 0.12
Rue 16169.56 439.99 -4618.21 12 0.5 12.51 -20.72 -0.6
Rue 16166.58 440.01 -4610.32 12 0.5 5.56 -20.72 0.87
Rue 16350.96 429.77 -4800.26 16 0.5 12.56 92.54 4.2
Rue 16362.87 428.77 -4800.79 16 0.5 12.58 92.54 5.36
Rue 16374.78 427.63 -4801.32 16 0.5 12.58 92.54 5.54
Rue 16386.69 426.38 -4801.85 16 0.5 12.6 92.54 6.46
Rue 16398.6 425.03 -4802.38 16 0.5 12.6 92.54 6.46
Rue 16410.51 423.86 -4802.91 16 0.5 12.57 92.54 4.79
Rue 16422.43 422.92 -4803.44 16 0.5 12.56 92.54 4.2
Rue 16434.34 422.18 -4803.97 16 0.5 12.54 92.54 2.88
Rue 16446.25 421.69 -4804.5 16 0.5 12.53 92.54 1.8
Rue 16458.16 421.12 -4805.03 16 0.5 12.55 92.54 3.72
Rue 16470.07 420.48 -4805.56 16 0.5 12.53 92.54 2.4
Rue 16481.94 419.83 -4806.54 16 0.5 12.53 96.91 3.85
Rue 16493.73 419.08 -4808.2 16 0.5 12.53 99.09 3.36
Rue 16505.49 418.14 -4810.08 16 0.5 12.57 99.09 5.66
Rue 16517.25 416.8 -4811.96 16 0.5 12.61 99.09 7.15
Rue 16529.02 415.35 -4813.84 16 0.5 12.6 99.09 6.73
Rue 16540.78 414.03 -4815.73 16 0.5 12.58 99.09 5.96
Rue 16552.55 412.99 -4817.61 16 0.5 12.54 99.09 4.02
Rue 16564.31 412.02 -4819.49 16 0.5 12.56 99.09 5.22
Rue 16576.09 410.98 -4821.29 16 0.5 12.55 98.29 4.8
Rue 16587.9 409.92 -4822.59 16 0.5 12.54 94.29 5.41
Rue 16599.75 408.86 -4823.48 16 0.5 12.53 94.29 4.81
Rue 16611.6 407.91 -4824.37 16 0.5 12.52 94.29 4.27
Rue 16623.46 407.17 -4825.26 16 0.5 12.5 94.29 2.83
Rue 16635.31 406.48 -4826.15 16 0.5 12.51 94.29 3.85
Rue 16647.16 405.68 -4827.04 16 0.5 12.51 94.29 3.85
Rue 16656.54 405.08 -4827.74 16 0.5 7.54 94.29 3.3
Ruelle 16390.75 412.54 -5318.25 8 0.5 12.55 86.63 3.72
Ruelle 16402.65 411.58 -5317.55 8 0.5 12.58 86.63 5.51
Ruelle 16414.55 410.65 -5316.85 8 0.5 12.54 86.63 3.36
Ruelle 16426.45 409.88 -5316.15 8 0.5 12.55 86.63 4.08
Ruelle 16438.35 409.08 -5315.45 8 0.5 12.54 86.63 3.6
Ruelle 16450.25 408.03 -5314.75 8 0.5 12.6 86.63 6.46
Ruelle 16462.15 406.85 -5314.05 8 0.5 12.56 86.63 4.8
Ruelle 16474.05 405.9 -5313.35 8 0.5 12.55 86.63 4.32
Ruelle 16485.9 405.07 -5313.18 8 0.5 12.43 91.72 3.75
Ruelle 16497.7 404.57 -5313.53 8 0.5 12.41 91.72 1.09
Ruelle 16509.51 404.23 -5313.89 8 0.5 12.42 91.72 2.18
Ruelle 16521.31 403.84 -5314.24 8 0.5 12.41 91.72 1.58
Ruelle 16533.11 403.35 -5314.59 8 0.5 12.43 91.72 3.15
Ruelle 16544.92 402.45 -5315.49 8 0.5 12.55 96.94 5.58
Ruelle 16556.72 401.21 -5316.97 8 0.5 12.57 97.41 6.29
Ruelle 16568.52 400.07 -5318.51 8 0.5 12.54 97.41 4.68
Ruelle 16580.33 398.9 -5320.04 8 0.5 12.58 97.41 6.47
Ruelle 16592.13 397.54 -5321.58 8 0.5 12.58 97.41 6.59
Ruelle 16603.91 396.3 -5323.5 8 0.5 12.63 101.12 5.31
Ruelle 16615.65 395.24 -5325.89 8 0.5 12.64 101.86 4.82
Ruelle 16627.39 394.29 -5328.35 8 0.5 12.63 101.86 4.17
Ruelle 16639.13 393.29 -5330.82 8 0.5 12.65 101.86 5.36
Ruelle 16650.87 392.18 -5333.28 8 0.5 12.65 101.86 5.24
Ruelle 16662.61 391.1 -5335.75 8 0.5 12.64 101.86 5
Ruelle 16674.35 390.05 -5338.21 8 0.5 12.64 101.86 5
Ruelle 16686.09 388.89 -5340.68 8 0.5 12.66 101.86 6.07
Ruelle 16697.83 388.33 -5343.14 8 0.5 12.6 101.86 -0.72
Ruelle 16709.57 388.24 -5345.61 8 0.5 12.6 101.86 1.55
Ruelle 16719.35 387.63 -5347.66 8 0.5 8.65 101.86 6.42
Ruelle 16726.2 386.75 -5349.1 8 0.5 6.66 101.86 8.07
Ruelle 16735 386.01 -5350.95 8 0.5 12.61 101.86 3.04
Ruelle 16746.74 385.29 -5353.42 8 0.5 12.62 101.86 3.88
Ruelle 16758.48 384.53 -5355.88 8 0.5 12.62 101.86 3.34
Ruelle 16770.22 383.64 -5358.35 8 0.5 12.64 101.86 5.12
Ruelle 16782 382.6 -5360.27 8 0.5 12.54 96.67 4.8
Ruelle 16793.84 381.78 -5361.38 8 0.5 12.51 94.06 3.13
Ruelle 16805.71 381.07 -5362.22 8 0.5 12.52 94.06 3.73
Ruelle 16817.57 380.29 -5363.06 8 0.5 12.52 94.06 3.73
Ruelle 16829.43 379.45 -5363.91 8 0.5 12.53 94.06 4.39
Ruelle 16841.3 378.41 -5364.75 8 0.5 12.55 94.06 5.58
Ruelle 16853.16 377.5 -5365.59 8 0.5 12.51 94.06 3.13
Ruelle 16865.02 376.89 -5366.43 8 0.5 12.51 94.06 2.77
Ruelle 16873.43 376.47 -5367.02 8 0.5 5.56 94.06 3.18
Ruelle 16326.35 421.84 -5212.94 8 0.5 12.59 77.86 2.63
Ruelle 16338.06 421.3 -5210.42 8 0.5 12.59 77.86 2.51
Ruelle 16349.76 420.77 -5207.91 8 0.5 12.59 77.86 2.51
Ruelle 16361.47 420.15 -5205.39 8 0.5 12.6 77.86 3.47
Ruelle 16373.18 419.29 -5202.87 8 0.5 12.62 77.86 4.77
Ruelle 16384.88 418.23 -5200.35 8 0.5 12.62 77.86 5.25
Ruelle 16396.59 417.17 -5197.84 8 0.5 12.62 77.86 4.89
Ruelle 16408.29 416.23 -5195.32 8 0.5 12.6 77.86 4.06
Ruelle 16420.02 415.29 -5193.13 8 0.5 12.55 81.01 5.04
Ruelle 16431.8 414.25 -5191.6 8 0.5 12.51 84.19 4.88
Ruelle 16443.61 413.3 -5190.4 8 0.5 12.5 84.19 4.28
Ruelle 16455.41 412.46 -5189.2 8 0.5 12.49 84.19 3.86
Ruelle 16467.21 411.6 -5188 8 0.5 12.5 84.19 4.46
Ruelle 16479.04 410.45 -5187.12 8 0.5 12.55 87.27 6.58
Ruelle 16490.94 409.19 -5187 8 0.5 12.59 91.56 5.53
Ruelle 16502.87 408.06 -5187.32 8 0.5 12.59 91.56 5.23
Ruelle 16514.81 407.08 -5187.65 8 0.5 12.57 91.56 4.22
Ruelle 16526.74 406.12 -5187.97 8 0.5 12.58 91.56 4.91
Ruelle 16538.67 405.14 -5188.3 8 0.5 12.58 91.56 4.55
Ruelle 16550.61 404.36 -5188.62 8 0.5 12.55 91.56 2.88
Ruelle 16562.54 403.71 -5188.95 8 0.5 12.56 91.56 3.36
Ruelle 16574.48 403.09 -5189.27 8 0.5 12.55 91.56 2.64
Ruelle 16586.41 402.41 -5189.6 8 0.5 12.56 91.56 3.83
Ruelle 16598.34 401.76 -5189.92 8 0.5 12.55 91.56 2.4
Ruelle 16610.28 401.11 -5190.25 8 0.5 12.56 91.56 3.83
Ruelle 16622.21 400.21 -5190.57 8 0.5 12.58 91.56 4.79
Ruelle 16634.14 399.23 -5190.9 8 0.5 12.58 91.56 4.55
Ruelle 16646.08 398.06 -5191.22 8 0.5 12.62 91.56 6.69
Ruelle 16657.99 396.66 -5191.43 8 0.5 12.57 90.47 6.72
Ruelle 16669.84 395.37 -5191.3 8 0.5 12.47 88.28 5.68
Ruelle 16681.64 394.14 -5190.95 8 0.5 12.48 88.28 6.28
Ruelle 16693.44 393.59 -5190.6 8 0.5 12.41 88.28 -0.97
Ruelle 16705.25 393.57 -5190.24 8 0.5 12.41 88.28 1.09
Ruelle 16714.1 393 -5189.98 8 0.5 6.58 88.28 8.9
Ruelle 16719.5 391.97 -5189.7 8 0.5 5.65 85.52 12.87
Ruelle 16727.83 390.91 -5188.62 8 0.5 12.51 81.41 4.81
Ruelle 16739.57 389.91 -5186.84 8 0.5 12.51 81.41 4.81
Ruelle 16751.3 389 -5185.07 8 0.5 12.5 81.41 3.91
Ruelle 16763.04 388.38 -5183.3 8 0.5 12.48 81.41 2.11
Ruelle 16774.78 387.86 -5181.52 8 0.5 12.49 81.41 2.86
Ruelle 16786.52 387.33 -5179.75 8 0.5 12.48 81.41 2.32
Ruelle 16798.26 386.8 -5177.97 8 0.5 12.49 81.41 2.77
Ruelle 16809.97 386.16 -5175.93 8 0.5 12.52 78.83 3.37
Ruelle 16821.61 385.61 -5173.36 8 0.5 12.56 76.28 1.92
Ruelle 16833.23 385.23 -5170.53 8 0.5 12.56 76.28 1.68
Ruelle 16844.84 384.8 -5167.69 8 0.5 12.57 76.28 2.51
Ruelle 16856.45 384.35 -5164.86 8 0.5 12.56 76.28 1.74
Ruelle 16868.06 383.82 -5162.02 8 0.5 12.57 76.28 3.35
Ruelle 16879.68 383.12 -5159.19 8 0.5 12.58 76.28 3.41
Ruelle 16891.29 382.49 -5156.35 8 0.5 12.57 76.28 2.54
Ruelle 16902.9 381.72 -5153.52 8 0.5 12.6 76.28 4.87
Ruelle 16914.52 380.57 -5150.68 8 0.5 12.62 76.28 6.09
Ruelle 16926.13 379.46 -5147.9 8 0.5 12.57 76.78 4.55
Ruelle 16937.74 378.57 -5145.44 8 0.5 12.45 79.33 3.99
Ruelle 16949.35 378 -5143.25 8 0.5 12.42 79.33 1.58
Ruelle 16960.97 377.72 -5141.07 8 0.5 12.42 79.33 1.15
Ruelle 16972.58 377.35 -5138.88 8 0.5 12.43 79.33 2.36
Ruelle 16984.19 376.69 -5136.69 8 0.5 12.45 79.33 4.11
Ruelle 16995.9 375.71 -5135.05 8 0.5 12.51 84.67 5.3
Ruelle 17007.7 374.79 -5133.95 8 0.5 12.48 84.67 3.62
Ruelle 17019.51 373.88 -5132.85 8 0.5 12.5 84.67 5.12
Ruelle 17031.31 372.87 -5131.74 8 0.5 12.49 84.67 4.64
Ruelle 17043.11 371.97 -5130.64 8 0.5 12.48 84.67 3.98
Ruelle 17054.96 371.26 -5130.14 8 0.5 12.51 90.44 2.89
Ruelle 17066.86 370.61 -5130.28 8 0.5 12.52 90.96 3.37
Ruelle 17078.76 370 -5130.48 8 0.5 12.51 90.96 2.53
Ruelle 17090.66 369.36 -5130.68 8 0.5 12.52 90.96 3.58
Ruelle 17102.56 368.68 -5130.88 8 0.5 12.52 90.96 3.04
Ruelle 17114.46 368.27 -5131.08 8 0.5 12.5 90.96 0.84
Ruelle 17126.36 368.13 -5131.28 8 0.5 12.5 90.96 0.48
Ruelle 17138.26 368 -5131.48 8 0.5 12.5 90.96 0.84
Ruelle 17144.7 367.9 -5131.59 8 0.5 1.59 90.96 1.44
Ruelle 16294.77 430.61 -4998.97 8 0.5 12.39 89.72 5.11
Ruelle 16306.51 429.49 -4998.91 8 0.5 12.4 89.72 5.83
Ruelle 16318.26 428.33 -4998.86 8 0.5 12.4 89.72 5.47
Ruelle 16330.02 427.03 -4999.05 8 0.5 12.47 92.11 7.14
Ruelle 16341.8 425.6 -4999.72 8 0.5 12.52 94.48 6.62
Ruelle 16353.61 424.43 -5000.65 8 0.5 12.48 94.48 4.71
Ruelle 16365.41 423.65 -5001.57 8 0.5 12.45 94.48 2.78
Ruelle 16377.21 423.19 -5002.5 8 0.5 12.44 94.48 1.69
Ruelle 16389 422.93 -5003.74 8 0.5 12.48 97.51 0.84
Ruelle 16400.76 422.51 -5005.73 8 0.5 12.61 101.71 3.13
Ruelle 16412.5 421.84 -5008.16 8 0.5 12.61 101.71 3.31
Ruelle 16424.24 421.14 -5010.6 8 0.5 12.61 101.71 3.34
Ruelle 16435.98 420.28 -5013.03 8 0.5 12.63 101.71 4.89
Ruelle 16447.72 419.18 -5015.46 8 0.5 12.65 101.71 5.6
Ruelle 16459.46 418.03 -5017.89 8 0.5 12.64 101.71 5.33
Ruelle 16471.2 416.84 -5020.33 8 0.5 12.65 101.71 5.98
Ruelle 16482.93 415.65 -5022.76 8 0.5 12.64 101.71 5.42
Ruelle 16494.67 414.43 -5025.19 8 0.5 12.66 101.71 6.13
Ruelle 16506.41 413.18 -5027.62 8 0.5 12.65 101.71 5.83
Ruelle 16518.15 411.91 -5030.06 8 0.5 12.66 101.71 6.19
Ruelle 16529.89 410.74 -5032.49 8 0.5 12.63 101.71 5.01
Ruelle 16541.63 409.76 -5034.92 8 0.5 12.62 101.71 4.29
Ruelle 16553.37 408.82 -5037.35 8 0.5 12.63 101.71 4.74
Ruelle 16565.11 407.83 -5039.75 8 0.5 12.62 101.33 4.68
Ruelle 16576.92 406.91 -5041.68 8 0.5 12.59 97.22 4.06
Ruelle 16588.79 406.01 -5043.18 8 0.5 12.6 97.22 4.6
Ruelle 16600.66 405.26 -5044.68 8 0.5 12.58 97.22 2.57
Ruelle 16612.53 404.63 -5046.19 8 0.5 12.58 97.22 3.47
Ruelle 16624.4 403.9 -5047.69 8 0.5 12.58 97.22 3.47
Ruelle 16636.26 403.1 -5049.19 8 0.5 12.59 97.22 4.18
Ruelle 16648.13 402.36 -5050.7 8 0.5 12.58 97.22 2.87
Ruelle 16659.98 401.7 -5051.83 8 0.5 12.48 93.73 3.5
Ruelle 16671.31 400.84 -5052.24 8 0.5 11.47 90.19 5.28
Ruelle 16680.66 399.52 -5052.27 8 0.5 8.64 90.19 11.76
Ruelle 16688.03 398.7 -5052.29 8 0.5 7.49 90.19 -0
Ruelle 16697.38 398.76 -5052.32 8 0.5 12.4 90.19 -0.61
Ruelle 16708.2 398.48 -5052.36 8 0.5 10.46 90.19 4.07
Ruelle 16718.05 397.36 -5052.3 8 0.5 10.58 89.14 8.79
Ruelle 16728.94 395.96 -5051.89 8 0.5 12.61 86.72 6.15
Ruelle 16740.86 394.79 -5051.2 8 0.5 12.59 86.72 5.03
Ruelle 16752.78 393.68 -5050.52 8 0.5 12.6 86.72 5.62
Ruelle 16764.7 392.61 -5049.84 8 0.5 12.58 86.72 4.55
Ruelle 16776.62 391.64 -5049.15 8 0.5 12.58 86.72 4.76
Ruelle 16788.54 390.57 -5048.47 8 0.5 12.59 86.72 5.47
Ruelle 16800.46 389.61 -5047.79 8 0.5 12.57 86.72 3.77
Ruelle 16812.38 388.84 -5047.1 8 0.5 12.56 86.72 3.59
Ruelle 16824.3 388.14 -5046.42 8 0.5 12.56 86.72 3.12
Ruelle 16836.23 387.48 -5045.74 8 0.5 12.56 86.72 3.18
Ruelle 16848.15 386.97 -5045.05 8 0.5 12.55 86.72 1.74
Ruelle 16860.07 386.58 -5044.37 8 0.5 12.55 86.72 2.04
Ruelle 16871.95 386.04 -5044.06 8 0.5 12.46 90.29 3.14
Ruelle 16883.77 385.5 -5044.3 8 0.5 12.42 92.1 2.06
Ruelle 16895.57 385.14 -5044.74 8 0.5 12.42 92.1 1.45
Ruelle 16907.38 384.84 -5045.17 8 0.5 12.42 92.1 1.46
Ruelle 16919.18 384.44 -5045.6 8 0.5 12.42 92.1 2.42
Ruelle 16930.98 383.9 -5046.38 8 0.5 12.47 95.43 2.78
Ruelle 16942.79 383.15 -5047.75 8 0.5 12.55 97.78 4.44
Ruelle 16954.59 382.3 -5049.36 8 0.5 12.54 97.78 3.72
Ruelle 16966.39 381.44 -5050.97 8 0.5 12.55 97.78 4.56
Ruelle 16978.2 380.36 -5052.59 8 0.5 12.57 97.78 5.75
Ruelle 16989.97 379.26 -5054.41 8 0.5 12.57 99.81 4.79
Ruelle 17001.7 378.24 -5056.65 8 0.5 12.6 101.84 5.02
Ruelle 17013.4 377.35 -5059.1 8 0.5 12.58 101.84 3.53
Ruelle 17025.1 376.55 -5061.56 8 0.5 12.59 101.84 4.13
Ruelle 17036.8 375.74 -5064.01 8 0.5 12.58 101.84 3.62
Ruelle 17048.5 374.92 -5066.46 8 0.5 12.59 101.84 4.16
Ruelle 17060.2 374.1 -5068.91 8 0.5 12.58 101.84 3.71
Ruelle 17071.9 373.28 -5071.37 8 0.5 12.59 101.84 4.19
Ruelle 17083.6 372.43 -5073.82 8 0.5 12.58 101.84 3.95
Ruelle 17095.3 371.64 -5076.27 8 0.5 12.58 101.84 3.59
Ruelle 17107 370.81 -5078.72 8 0.5 12.59 101.84 4.37
Ruelle 17118.7 369.96 -5081.17 8 0.5 12.58 101.84 3.77
Ruelle 17130.4 369.26 -5083.63 8 0.5 12.57 101.84 2.87
Ruelle 17142.1 368.78 -5086.08 8 0.5 12.56 101.84 1.8
Ruelle 17153.8 368.45 -5088.53 8 0.5 12.56 101.84 1.32
Ruelle 17164.53 368.18 -5090.78 8 0.5 10.57 101.84 1.51
Ruelle 16211.5 440.09 -4726.23 8 0.5 12.51 82.58 2.35
Ruelle 16223.3 439.53 -4724.69 8 0.5 12.52 82.58 3.01
Ruelle 16235.1 438.88 -4723.16 8 0.5 12.52 82.58 3.25
Ruelle 16246.9 438.1 -4721.62 8 0.5 12.53 82.58 4.3
Ruelle 16258.7 437.13 -4720.08 8 0.5 12.54 82.58 4.95
Ruelle 16270.5 436.02 -4718.54 8 0.5 12.56 82.58 5.76
Ruelle 16282.3 434.92 -4717.01 8 0.5 12.54 82.58 4.8
Ruelle 16294.1 433.97 -4715.47 8 0.5 12.53 82.58 4.33
Ruelle 16305.97 433.08 -4714.86 8 0.5 12.57 91.56 4.19
Ruelle 16317.9 432.09 -4715.19 8 0.5 12.59 91.56 5.26
Ruelle 16329.83 430.91 -4715.51 8 0.5 12.61 91.56 6.1
Ruelle 16341.77 429.79 -4715.84 8 0.5 12.58 91.56 4.55
Ruelle 16353.7 428.74 -4716.16 8 0.5 12.59 91.56 5.5
Ruelle 16365.64 427.74 -4716.49 8 0.5 12.57 91.56 4.07
Ruelle 16377.57 426.67 -4716.81 8 0.5 12.61 91.56 6.21
Ruelle 16389.5 425.46 -4717.14 8 0.5 12.59 91.56 5.35
Ruelle 16401.44 424.22 -4717.46 8 0.5 12.61 91.56 6.48
Ruelle 16413.37 423.02 -4717.79 8 0.5 12.58 91.56 5.03
Ruelle 16425.3 422.04 -4718.11 8 0.5 12.57 91.56 4.31
Ruelle 16437.24 421.28 -4718.44 8 0.5 12.55 91.56 3
Ruelle 16449.17 420.68 -4718.76 8 0.5 12.55 91.56 2.76
Ruelle 16461.1 420.1 -4719.09 8 0.5 12.55 91.56 2.79
Ruelle 16473.04 419.4 -4719.41 8 0.5 12.57 91.56 3.92
Ruelle 16484.91 418.52 -4719.42 8 0.5 12.46 88.56 4.57
Ruelle 16496.72 417.62 -4719.1 8 0.5 12.44 88.28 4.15
Ruelle 16508.52 416.77 -4718.74 8 0.5 12.44 88.28 4.12
Ruelle 16520.33 415.91 -4718.39 8 0.5 12.44 88.28 4.24
Ruelle 16532.13 414.94 -4718.04 8 0.5 12.46 88.28 5.08
Ruelle 16543.93 413.81 -4717.21 8 0.5 12.54 83.69 5.89
Ruelle 16555.74 412.47 -4715.81 8 0.5 12.59 82.78 6.95
Ruelle 16567.54 411.23 -4714.31 8 0.5 12.54 82.78 4.92
Ruelle 16579.34 410.01 -4712.82 8 0.5 12.58 82.78 6.77
Ruelle 16591.15 408.64 -4711.32 8 0.5 12.57 82.78 6.41
Ruelle 16602.9 407.32 -4709.37 8 0.5 12.62 78.43 6.15
Ruelle 16614.59 406.12 -4706.83 8 0.5 12.63 76.99 5.3
Ruelle 16626.27 405.22 -4704.13 8 0.5 12.6 76.99 3.34
Ruelle 16637.95 404.69 -4701.43 8 0.5 12.59 76.99 1.67
Ruelle 16649.62 404.48 -4698.73 8 0.5 12.58 76.99 0.39
Ruelle 16661.3 404.21 -4696.03 8 0.5 12.59 76.99 2.15
Ruelle 16672.97 403.7 -4693.34 8 0.5 12.6 76.99 2.72
Ruelle 16684.65 403.06 -4690.64 8 0.5 12.6 76.99 3.4
Ruelle 16696.32 402.34 -4687.94 8 0.5 12.61 76.99 3.46
Ruelle 16708 401.62 -4685.24 8 0.5 12.6 76.99 3.4
Ruelle 16719.68 400.8 -4682.54 8 0.5 12.62 76.99 4.47
Ruelle 16731.35 399.79 -4679.84 8 0.5 12.63 76.99 5.19
Ruelle 16743.03 398.77 -4677.14 8 0.5 12.62 76.99 4.53
Ruelle 16754.7 397.76 -4674.45 8 0.5 12.63 76.99 5.13
Ruelle 16766.38 396.92 -4671.75 8 0.5 12.6 76.99 2.87
Ruelle 16778.08 396.37 -4669.22 8 0.5 12.56 78.6 2.4
Ruelle 16789.84 395.82 -4667.19 8 0.5 12.54 81.84 2.88
Ruelle 16801.64 395.23 -4665.5 8 0.5 12.54 81.84 2.76
Ruelle 16813.44 394.66 -4663.81 8 0.5 12.54 81.84 2.76
Ruelle 16825.25 393.98 -4662.11 8 0.5 12.55 81.84 3.75
Ruelle 16837.05 393.25 -4660.57 8 0.5 12.5 83.25 3.22
Ruelle 16848.85 392.49 -4659.62 8 0.5 12.45 87.52 4.15
Ruelle 16860.66 391.59 -4659.1 8 0.5 12.45 87.52 4.57
Ruelle 16872.46 390.82 -4658.59 8 0.5 12.43 87.52 2.91
Ruelle 16884.26 390.09 -4658.08 8 0.5 12.44 87.52 4.12
Ruelle 16896.08 389.24 -4657.64 8 0.5 12.46 88.22 4.11
Ruelle 16907.96 388.69 -4657.63 8 0.5 12.54 91.69 1.2
Ruelle 16919.89 388.29 -4657.99 8 0.5 12.55 91.69 2.64
Ruelle 16931.82 387.91 -4658.34 8 0.5 12.54 91.69 1.02
Ruelle 16943.76 387.61 -4658.69 8 0.5 12.55 91.69 1.92
Ruelle 16955.69 387.25 -4659.04 8 0.5 12.54 91.69 1.5
Ruelle 16967.62 386.92 -4659.39 8 0.5 12.54 91.69 1.68
Ruelle 16979.56 386.64 -4659.74 8 0.5 12.54 91.69 0.96
Ruelle 16991.49 386.44 -4660.09 8 0.5 12.54 91.69 1.02
Ruelle 17003.43 386.14 -4660.45 8 0.5 12.54 91.69 1.83
Ruelle 17015.36 385.66 -4660.8 8 0.5 12.55 91.69 2.79
Ruelle 17027.29 385.13 -4661.15 8 0.5 12.55 91.69 2.28
Ruelle 17039.23 384.74 -4661.5 8 0.5 12.54 91.69 1.44
Ruelle 17051.16 384.38 -4661.85 8 0.5 12.55 91.69 2.04
Ruelle 17063.09 383.92 -4662.2 8 0.5 12.55 91.69 2.4
Ruelle 17075.02 383.2 -4662.5 8 0.5 12.56 91.15 4.52
Ruelle 17086.89 382.18 -4662.11 8 0.5 12.5 85.14 5.22
Ruelle 17098.69 381.13 -4661.11 8 0.5 12.49 85.14 4.95
Ruelle 17110.49 380.29 -4660.11 8 0.5 12.46 85.14 3.14
Ruelle 17122.3 379.59 -4659.1 8 0.5 12.47 85.14 3.62
Ruelle 17134.1 378.92 -4658.1 8 0.5 12.46 85.14 2.9
Ruelle 17145.8 378.32 -4656.56 8 0.5 12.41 79.86 2.91
Ruelle 17157.41 377.83 -4654.48 8 0.5 12.4 79.86 1.82
Ruelle 17169.02 377.32 -4652.41 8 0.5 12.41 79.86 3.16
Ruelle 17180.63 376.71 -4650.33 8 0.5 12.41 79.86 2.79
Ruelle 17188.37 376.31 -4648.95 8 0.5 4.54 79.86 3.09
Ruelle 16230.67 430.67 -4492.64 8 0.5 12.64 101.96 5
Ruelle 16242.4 429.68 -4495.13 8 0.5 12.63 101.96 4.41
Ruelle 16254.13 428.55 -4497.61 8 0.5 12.67 101.96 6.42
Ruelle 16265.86 427.12 -4500.1 8 0.5 12.68 101.96 7.13
Ruelle 16277.59 425.85 -4502.58 8 0.5 12.64 101.96 5
Ruelle 16289.32 424.91 -4505.07 8 0.5 12.62 101.96 3.94
Ruelle 16301.05 424.16 -4507.55 8 0.5 12.61 101.96 3.22
Ruelle 16312.78 423.38 -4510.04 8 0.5 12.62 101.96 4.17
Ruelle 16324.51 422.73 -4512.52 8 0.5 12.6 101.96 2.03
Ruelle 16336.24 422.22 -4515.01 8 0.5 12.61 101.96 2.86
Ruelle 16347.97 421.62 -4517.49 8 0.5 12.61 101.96 2.86
Ruelle 16359.7 420.98 -4519.98 8 0.5 12.61 101.96 3.22
Ruelle 16371.43 420.22 -4522.47 8 0.5 12.62 101.96 4.05
Ruelle 16383.16 419.31 -4524.95 8 0.5 12.63 101.96 4.65
Ruelle 16394.92 418.29 -4527.11 8 0.5 12.59 98.82 5.09
Ruelle 16406.72 417.25 -4528.91 8 0.5 12.58 98.53 4.85
Ruelle 16418.52 416.38 -4530.68 8 0.5 12.56 98.53 3.48
Ruelle 16430.33 415.62 -4532.45 8 0.5 12.56 98.53 3.83
Ruelle 16442.13 414.76 -4534.22 8 0.5 12.57 98.53 4.43
Ruelle 16453.96 413.68 -4535.4 8 0.5 12.53 92.8 5.89
Ruelle 16465.82 412.42 -4535.86 8 0.5 12.54 91.65 6.25
Ruelle 16477.69 411.12 -4536.2 8 0.5 12.54 91.65 6.25
Ruelle 16489.56 410.05 -4536.54 8 0.5 12.5 91.65 4.09
Ruelle 16501.43 409.01 -4536.89 8 0.5 12.54 91.65 5.92
Ruelle 16513.3 407.78 -4537.23 8 0.5 12.54 91.65 5.86
Ruelle 16525.16 406.55 -4537.57 8 0.5 12.54 91.65 6.01
Ruelle 16537.04 405.4 -4537.78 8 0.5 12.52 90.32 5.05
Ruelle 16548.93 404.65 -4537.43 8 0.5 12.53 86.33 2.13
Ruelle 16560.83 404.09 -4536.66 8 0.5 12.54 86.33 3.27
Ruelle 16572.73 403.43 -4535.9 8 0.5 12.54 86.33 3
Ruelle 16584.63 402.87 -4535.14 8 0.5 12.54 86.33 2.43
Ruelle 16596.53 402.19 -4534.37 8 0.5 12.56 86.33 4.05
Ruelle 16608.43 401.35 -4533.61 8 0.5 12.56 86.33 4.08
Ruelle 16620.33 400.5 -4532.85 8 0.5 12.56 86.33 4.08
Ruelle 16632.23 399.51 -4532.08 8 0.5 12.58 86.33 5.39
Ruelle 16644.13 398.27 -4531.32 8 0.5 12.6 86.33 6.52
Ruelle 16656.02 397.03 -4530.61 8 0.5 12.55 86.86 5.34
Ruelle 16667.87 396.05 -4530.23 8 0.5 12.43 89.52 4.12
Ruelle 16679.67 395.27 -4530.14 8 0.5 12.42 89.52 3.39
Ruelle 16691.48 394.65 -4530.04 8 0.5 12.42 89.52 2.67
Ruelle 16703.28 394.01 -4529.94 8 0.5 12.43 89.52 3.51
Ruelle 16715.08 393.31 -4529.9 8 0.5 12.43 90.1 3.27
Ruelle 16726.92 392.7 -4530.57 8 0.5 12.55 96.34 2.64
Ruelle 16738.79 392.2 -4531.89 8 0.5 12.55 96.34 2.16
Ruelle 16750.66 391.61 -4533.21 8 0.5 12.56 96.34 3.47
Ruelle 16762.53 390.87 -4534.53 8 0.5 12.56 96.34 3.59
Ruelle 16774.4 390.31 -4535.84 8 0.5 12.55 96.34 1.8
Ruelle 16786.26 389.87 -4537.16 8 0.5 12.55 96.34 2.4
Ruelle 16798.13 389.3 -4538.48 8 0.5 12.56 96.34 3.12
Ruelle 16809.96 388.78 -4540.11 8 0.5 12.54 99.32 1.8
Ruelle 16821.69 388.33 -4542.35 8 0.5 12.57 102.3 2.51
Ruelle 16833.38 387.91 -4544.9 8 0.5 12.57 102.3 1.56
Ruelle 16845.06 387.49 -4547.44 8 0.5 12.57 102.3 2.48
Ruelle 16856.75 386.93 -4549.99 8 0.5 12.58 102.3 2.9
Ruelle 16868.44 386.55 -4552.54 8 0.5 12.56 102.3 0.72
Ruelle 16880.13 386.41 -4555.09 8 0.5 12.56 102.3 0.6
Ruelle 16891.82 386.38 -4557.64 8 0.5 12.56 102.3 -0.3
Ruelle 16903.51 386.38 -4560.18 8 0.5 12.56 102.3 0.27
Ruelle 16915.19 386.36 -4562.73 8 0.5 12.56 102.3 -0.09
Ruelle 16926.88 386.24 -4565.28 8 0.5 12.57 102.3 1.23
Ruelle 16938.57 385.92 -4567.83 8 0.5 12.57 102.3 1.89
Ruelle 16950.26 385.72 -4570.38 8 0.5 12.56 102.3 -0
Ruelle 16961.99 385.62 -4572.64 8 0.5 12.53 99.54 0.96
Ruelle 16973.77 385.37 -4574.47 8 0.5 12.53 98.16 1.44
Ruelle 16985.57 385.21 -4576.17 8 0.5 12.52 98.16 0.09
Ruelle 16997.38 385.02 -4577.86 8 0.5 12.53 98.16 1.8
Ruelle 17009.18 384.59 -4579.55 8 0.5 12.53 98.16 2.31
Ruelle 17020.98 384.04 -4580.9 8 0.5 12.46 94.91 2.99
Ruelle 17032.79 383.53 -4581.68 8 0.5 12.42 92.58 1.97
Ruelle 17044.59 383.22 -4582.21 8 0.5 12.42 92.58 0.97
Ruelle 17056.39 382.91 -4582.74 8 0.5 12.42 92.58 2.06
Ruelle 17068.2 382.53 -4583.27 8 0.5 12.42 92.58 1.58
Ruelle 17080.02 381.92 -4583.51 8 0.5 12.47 89.79 4.41
Ruelle 17091.87 380.91 -4583.18 8 0.5 12.54 87.02 5.29
Ruelle 17103.75 379.79 -4582.56 8 0.5 12.54 87.02 5.46
Ruelle 17115.62 378.77 -4581.94 8 0.5 12.52 87.02 4.33
Ruelle 17127.49 378.08 -4581.32 8 0.5 12.5 87.02 2.29
Ruelle 17139.37 377.63 -4580.71 8 0.5 12.5 87.02 2.05
Ruelle 17151.24 377.23 -4580.09 8 0.5 12.5 87.02 1.87
Ruelle 17163.12 376.7 -4579.47 8 0.5 12.51 87.02 3.19
Ruelle 17171.53 376.21 -4579.03 8 0.5 5.56 87.02 3.75
Ruelle 16301.36 421.24 -4437.34 8 0.5 12.57 88.49 4.43
Ruelle 16313.29 420.37 -4437.03 8 0.5 12.56 88.49 3.93
Ruelle 16325.22 419.6 -4436.72 8 0.5 12.55 88.49 3.39
Ruelle 16337.14 418.64 -4436.4 8 0.5 12.59 88.49 5.86
Ruelle 16349.07 417.54 -4436.09 8 0.5 12.57 88.49 4.67
Ruelle 16360.96 416.41 -4435.43 8 0.5 12.56 85.16 6.12
Ruelle 16372.79 414.99 -4434.18 8 0.5 12.6 82.78 7.57
Ruelle 16384.59 413.57 -4432.69 8 0.5 12.56 82.78 5.97
Ruelle 16396.39 412.24 -4431.19 8 0.5 12.58 82.78 6.83
Ruelle 16408.2 410.9 -4429.7 8 0.5 12.56 82.78 6
Ruelle 16419.97 409.59 -4427.93 8 0.5 12.59 80.13 6.58
Ruelle 16431.67 408.25 -4425.61 8 0.5 12.62 77.49 6.21
Ruelle 16443.33 407.09 -4423.02 8 0.5 12.59 77.49 4.9
Ruelle 16455 406.14 -4420.43 8 0.5 12.58 77.49 4.19
Ruelle 16466.67 405.2 -4417.84 8 0.5 12.59 77.49 4.78
Ruelle 16478.33 404.26 -4415.26 8 0.5 12.58 77.49 4.19
Ruelle 16490 403.3 -4412.67 8 0.5 12.6 77.49 5.02
Ruelle 16501.67 402.19 -4410.08 8 0.5 12.61 77.49 5.62
Ruelle 16513.33 401.06 -4407.49 8 0.5 12.6 77.49 5.14
Ruelle 16525 399.8 -4404.9 8 0.5 12.64 77.49 6.92
Ruelle 16536.67 398.58 -4402.31 8 0.5 12.59 77.49 4.72
Ruelle 16548.33 397.51 -4399.72 8 0.5 12.61 77.49 5.56
Ruelle 16560 396.34 -4397.13 8 0.5 12.61 77.49 5.62
Ruelle 16571.67 395.04 -4394.54 8 0.5 12.63 77.49 6.74
Ruelle 16583.33 393.66 -4391.96 8 0.5 12.63 77.49 6.47
Ruelle 16595 392.28 -4389.37 8 0.5 12.63 77.49 6.71
Ruelle 16606.67 391.18 -4386.78 8 0.5 12.58 77.49 3.83
Ruelle 16618.33 390.1 -4384.19 8 0.5 12.63 77.49 6.45
Ruelle 16630.03 388.8 -4381.97 8 0.5 12.54 81.06 6.01
Ruelle 16641.8 387.78 -4380.5 8 0.5 12.48 84.67 3.86
Ruelle 16653.61 387.16 -4379.4 8 0.5 12.46 84.67 2.05
Ruelle 16665.41 386.76 -4378.3 8 0.5 12.46 84.67 1.81
Ruelle 16677.21 386.27 -4377.19 8 0.5 12.47 84.67 2.93
Ruelle 16689.03 385.81 -4376.36 8 0.5 12.45 87.24 1.54
Ruelle 16700.89 385.43 -4376.16 8 0.5 12.49 90.83 2.17
Ruelle 16712.77 384.93 -4376.33 8 0.5 12.49 90.83 2.59
Ruelle 16724.65 384.61 -4376.5 8 0.5 12.48 90.83 0.51
Ruelle 16736.54 384.49 -4376.67 8 0.5 12.48 90.83 0.63
Ruelle 16748.42 384.24 -4376.84 8 0.5 12.49 90.83 1.81
Ruelle 16760.3 383.88 -4377.01 8 0.5 12.49 90.83 1.69
Ruelle 16772.18 383.39 -4377.19 8 0.5 12.5 90.83 2.95
Ruelle 16779.11 383.04 -4377.29 8 0.5 2.58 90.83 2.53
Ruelle 16521.19 391 -4235.49 8 0.5 12.64 93.71 4.91
Ruelle 16533.16 389.93 -4236.26 8 0.5 12.65 93.71 5.24
Ruelle 16545.13 388.98 -4237.04 8 0.5 12.62 93.71 3.82
Ruelle 16557.1 388.28 -4237.82 8 0.5 12.61 93.71 2.86
Ruelle 16569.07 387.61 -4238.59 8 0.5 12.62 93.71 3.55
Ruelle 16581.04 386.85 -4239.37 8 0.5 12.62 93.71 3.67
Ruelle 16593.02 386.26 -4240.15 8 0.5 12.6 93.71 1.97
Ruelle 16604.88 385.84 -4241.61 8 0.5 12.57 100.37 2.07
Ruelle 16616.64 385.47 -4243.83 8 0.5 12.57 100.98 1.5
Ruelle 16628.38 385.01 -4246.11 8 0.5 12.58 100.98 2.84
Ruelle 16640.12 384.5 -4248.39 8 0.5 12.57 100.98 2.09
Ruelle 16651.87 384.03 -4250.66 8 0.5 12.57 100.98 2.39
Ruelle 16663.61 383.58 -4252.94 8 0.5 12.57 100.98 1.92
Ruelle 16675.36 383.16 -4255.22 8 0.5 12.57 100.98 2.09
Ruelle 16684.16 382.81 -4256.93 8 0.5 6.59 100.98 2.51
Rue 16753.92 400.48 -4819.34 10 0.5 12.55 83.66 4.68
Rue 16765.75 399.56 -4818.03 10 0.5 12.54 83.66 4.08
Rue 16777.59 398.68 -4816.71 10 0.5 12.54 83.66 4.44
Rue 16789.42 397.71 -4815.4 10 0.5 12.55 83.66 4.83
Rue 16801.26 396.75 -4814.08 10 0.5 12.54 83.66 4.41
Rue 16813.1 395.86 -4812.77 10 0.5 12.54 83.66 4.08
Rue 16824.81 395.02 -4810.6 10 0.5 12.61 75.37 3.97
Rue 16836.39 394.39 -4807.49 10 0.5 12.6 74.62 2.12
Rue 16847.95 393.98 -4804.31 10 0.5 12.6 74.62 1.79
Rue 16859.52 393.55 -4801.13 10 0.5 12.61 74.62 2.27
Rue 16871.08 393.06 -4797.95 10 0.5 12.61 74.62 2.39
Rue 16882.65 392.46 -4794.77 10 0.5 12.62 74.62 3.34
Rue 16894.22 391.56 -4791.59 10 0.5 12.65 74.62 5.24
Rue 16905.81 390.45 -4788.71 10 0.5 12.55 77.47 5.4
Rue 16917.42 389.49 -4786.13 10 0.5 12.52 77.47 3.82
Rue 16929.03 388.64 -4783.55 10 0.5 12.53 77.47 4.36
Rue 16940.65 387.95 -4780.97 10 0.5 12.51 77.47 2.29
Rue 16952.26 387.5 -4778.39 10 0.5 12.5 77.47 2.05
Rue 16963.87 387.19 -4775.81 10 0.5 12.5 77.47 0.96
Rue 16975.48 386.99 -4773.23 10 0.5 12.5 77.47 0.96
Rue 16985.65 386.7 -4770.97 10 0.5 9.53 77.47 2.41
Rue 16700 403.42 -4778 10 0.5 12.6 0 1.43
Rue 16700 403.19 -4766 10 0.5 12.6 0 0.72
Rue 16700 403.09 -4754 10 0.5 12.6 0 0.24
Rue 16700 403.02 -4742 10 0.5 12.6 0 0.48
Rue 16700 402.92 -4730 10 0.5 12.6 0 0.48
Rue 16700 402.69 -4718 10 0.5 12.61 0 1.67
Rue 16700 402.49 -4706 10 0.5 12.6 0 0.24
Rue 16702.67 402.2 -4694.67 10 0.5 12.54 26.57 2.61
Rue 16708 401.66 -4684 10 0.5 12.54 26.57 2.55
Rue 16713.33 401.06 -4673.33 10 0.5 12.54 26.57 3.24
Rue 16718.67 400.25 -4662.67 10 0.5 12.56 26.57 4.47
Rue 16724 399.18 -4652 10 0.5 12.59 26.57 5.84
Rue 16729.33 397.94 -4641.33 10 0.5 12.59 26.57 5.98
Rue 16734.67 396.86 -4630.67 10 0.5 12.56 26.57 4.44
Rue 16739.37 396.14 -4621.96 10 0.5 8.5 31.16 3.63
Rue 16745.65 395.61 -4614.35 10 0.5 12.59 45 2.75
Rue 16754.12 394.99 -4605.88 10 0.5 12.6 45 3.11
Rue 16762.59 394.42 -4597.41 10 0.5 12.59 45 2.39
Rue 16771.06 393.83 -4588.94 10 0.5 12.6 45 3.23
Rue 16779.53 392.83 -4580.47 10 0.5 12.65 45 6.31
Rue 16788 391.62 -4572 10 0.5 12.63 45 5.25
Rue 16796.12 390.74 -4563.88 10 0.5 11.6 45 3.39
Place 16644 406 -4838 8.1 0.5 8.1 0 -0.72 -3.58
Place 16644 406 -4830 8.1 0.5 8.1 0 1.43 -4.29
Place 16644 405.9 -4822 8.1 0.5 8.1 0 -0 -4.29
Place 16652 405.5 -4870 8.1 0.5 8.1 0 -0.72 -2.86
Place 16652 405.6 -4862 8.1 0.5 8.1 0 -1.43 -1.43
Place 16652 405.6 -4854 8.1 0.5 8.1 0 0.72 -2.15
Place 16652 405.5 -4846 8.1 0.5 8.1 0 -0 -2.15
Place 16652 405.6 -4838 8.1 0.5 8.1 0 -0 -2.86
Place 16652 405.5 -4830 8.1 0.5 8.1 0 1.43 -3.58
Place 16652 405.3 -4822 8.1 0.5 8.1 0 -0 -3.58
Place 16652 405.4 -4814 8.1 0.5 8.1 0 -0.72 -3.58
Place 16652 405.5 -4806 8.1 0.5 8.1 0 -0.72 -4.29
Place 16660 404.2 -4878 8.1 0.5 8.1 0 2.15 -12
Place 16660 404.5 -4870 8.1 0.5 8.1 0 -5 -11.31
Place 16660 405.3 -4862 8.1 0.5 8.1 0 -3.58 -5
Place 16660 405.4 -4854 8.1 0.5 8.1 0 0.72 -1.43
Place 16660 405.3 -4846 8.1 0.5 8.1 0 0.72 -1.43
Place 16660 405.2 -4838 8.1 0.5 8.1 0 0.72 -2.15
Place 16660 405 -4830 8.1 0.5 8.1 0 1.43 -2.86
Place 16660 404.8 -4822 8.1 0.5 8.1 0 0.72 -3.58
Place 16660 404.9 -4814 8.1 0.5 8.1 0 -0.72 -4.29
Place 16660 405 -4806 8.1 0.5 8.1 0 -0.72 -3.58
Place 16660 405.1 -4798 8.1 0.5 8.1 0 -1.43 -3.58
Place 16668 403.2 -4886 8.1 0.5 8.1 0 -0 -3.58
Place 16668 403.4 -4878 8.1 0.5 8.1 0 -0.72 1.43
Place 16668 403.3 -4870 8.1 0.5 8.1 0 -0.72 -0.72
Place 16668 404.2 -4862 8.1 0.5 8.1 0 -9.93 -7.13
Place 16668 405.1 -4854 8.1 0.5 8.1 0 -1.43 -2.86
Place 16668 405.1 -4846 8.1 0.5 8.1 0 0.72 -2.15
Place 16668 404.9 -4838 8.1 0.5 8.1 0 1.43 -2.86
Place 16668 404.6 -4830 8.1 0.5 8.1 0 2.86 -3.58
Place 16668 404.3 -4822 8.1 0.5 8.1 0 0.72 -3.58
Place 16668 404.4 -4814 8.1 0.5 8.1 0 -1.43 -2.86
Place 16668 404.5 -4806 8.1 0.5 8.1 0 -0.72 -2.15
Place 16668 404.7 -4798 8.1 0.5 8.1 0 -1.43 -1.43
Place 16668 405 -4790 8.1 0.5 8.1 0 -2.15 -2.86
Place 16676 403.4 -4886 8.1 0.5 8.1 0 -1.43 0.72
Place 16676 403.6 -4878 8.1 0.5 8.1 0 -0.72 -0.72
Place 16676 403.5 -4870 8.1 0.5 8.1 0 2.15 0
Place 16676 403.7 -4862 8.1 0.5 8.1 0 -7.13 -0.72
Place 16676 404.7 -4854 8.1 0.5 8.1 0 -2.86 -2.86
Place 16676 404.7 -4846 8.1 0.5 8.1 0 0.72 -3.58
Place 16676 404.5 -4838 8.1 0.5 8.1 0 2.15 -2.86
Place 16676 404.1 -4830 8.1 0.5 8.1 0 2.15 -2.15
Place 16676 403.9 -4822 8.1 0.5 8.1 0 0.72 -2.15
Place 16676 404 -4814 8.1 0.5 8.1 0 -1.43 -2.86
Place 16676 404.2 -4806 8.1 0.5 8.1 0 -2.15 -2.15
Place 16676 404.5 -4798 8.1 0.5 8.1 0 -1.43 -2.15
Place 16676 404.6 -4790 8.1 0.5 8.1 0 -0.72 -2.86
Place 16684 403.3 -4886 8.1 0.5 8.1 0 -0.72 -2.15
Place 16684 403.4 -4878 8.1 0.5 8.1 0 -0 -2.15
Place 16684 403.3 -4870 8.1 0.5 8.1 0 -0 0
Place 16684 403.9 -4862 8.1 0.5 8.1 0 -5.71 2.15
Place 16684 404.3 -4854 8.1 0.5 8.1 0 -0 -2.86
Place 16684 404.2 -4846 8.1 0.5 8.1 0 0.72 -2.86
Place 16684 404.1 -4838 8.1 0.5 8.1 0 0.72 -2.86
Place 16684 403.8 -4830 8.1 0.5 8.1 0 2.15 -2.15
Place 16684 403.7 -4822 8.1 0.5 8.1 0 0.72 -1.43
Place 16684 403.7 -4814 8.1 0.5 8.1 0 -1.43 -1.43
Place 16684 403.9 -4806 8.1 0.5 8.1 0 -2.15 -2.15
Place 16684 404.1 -4798 8.1 0.5 8.1 0 -0.72 -2.15
Place 16684 404.2 -4790 8.1 0.5 8.1 0 -0 -2.86
Place 16692 403 -4886 8.1 0.5 8.1 0 1.43 -0.72
Place 16692 403.3 -4878 8.1 0.5 8.1 0 -2.86 0.72
Place 16692 403.7 -4870 8.1 0.5 8.1 0 -2.15 0.72
Place 16692 403.9 -4862 8.1 0.5 8.1 0 -0.72 -2.15
Place 16692 403.9 -4854 8.1 0.5 8.1 0 0.72 -3.58
Place 16692 403.8 -4846 8.1 0.5 8.1 0 -0 -2.86
Place 16692 403.7 -4838 8.1 0.5 8.1 0 1.43 -2.15
Place 16692 403.6 -4830 8.1 0.5 8.1 0 0.72 -2.15
Place 16692 403.6 -4822 8.1 0.5 8.1 0 -0.72 -0.72
Place 16692 403.6 -4814 8.1 0.5 8.1 0 -0.72 0
Place 16692 403.8 -4806 8.1 0.5 8.1 0 -1.43 -0.72
Place 16692 403.9 -4798 8.1 0.5 8.1 0 -0 -0.72
Place 16692 403.9 -4790 8.1 0.5 8.1 0 0.72 -1.43
Place 16700 402.9 -4886 8.1 0.5 8.1 0 1.43 -0.72
Place 16700 403.1 -4878 8.1 0.5 8.1 0 -2.86 -2.86
Place 16700 403.4 -4870 8.1 0.5 8.1 0 -0.72 -3.58
Place 16700 403.4 -4862 8.1 0.5 8.1 0 -0 -3.58
Place 16700 403.3 -4854 8.1 0.5 8.1 0 -0 -3.58
Place 16700 403.4 -4846 8.1 0.5 8.1 0 -0 -2.86
Place 16700 403.4 -4838 8.1 0.5 8.1 0 0.72 -2.86
Place 16700 403.3 -4830 8.1 0.5 8.1 0 -0 -1.43
Place 16700 403.4 -4822 8.1 0.5 8.1 0 -1.43 -1.43
Place 16700 403.5 -4814 8.1 0.5 8.1 0 -0 -1.43
Place 16700 403.6 -4806 8.1 0.5 8.1 0 -0.72 -2.15
Place 16700 403.7 -4798 8.1 0.5 8.1 0 -1.43 -2.15
Place 16700 403.7 -4790 8.1 0.5 8.1 0 0.72 -1.43
Place 16708 402.9 -4886 8.1 0.5 8.1 0 2.86 0
Place 16708 402.7 -4878 8.1 0.5 8.1 0 -0 -2.86
Place 16708 402.9 -4870 8.1 0.5 8.1 0 -0.72 -3.58
Place 16708 402.9 -4862 8.1 0.5 8.1 0 -0 -4.29
Place 16708 402.9 -4854 8.1 0.5 8.1 0 -0 -2.86
Place 16708 403 -4846 8.1 0.5 8.1 0 -0.72 -2.15
Place 16708 403.1 -4838 8.1 0.5 8.1 0 -0.72 -1.43
Place 16708 403.1 -4830 8.1 0.5 8.1 0 -0 -1.43
Place 16708 403.2 -4822 8.1 0.5 8.1 0 -0.72 -1.43
Place 16708 403.2 -4814 8.1 0.5 8.1 0 -0.72 -2.15
Place 16708 403.3 -4806 8.1 0.5 8.1 0 -0.72 -1.43
Place 16708 403.5 -4798 8.1 0.5 8.1 0 -0.72 -2.15
Place 16708 403.5 -4790 8.1 0.5 8.1 0 0.72 -2.15
Place 16716 402.3 -4878 8.1 0.5 8.1 0 2.86 -2.15
Place 16716 402.3 -4870 8.1 0.5 8.1 0 -1.43 -3.58
Place 16716 402.4 -4862 8.1 0.5 8.1 0 -0 -2.15
Place 16716 402.5 -4854 8.1 0.5 8.1 0 -1.43 -2.86
Place 16716 402.7 -4846 8.1 0.5 8.1 0 -1.43 -2.86
Place 16716 402.9 -4838 8.1 0.5 8.1 0 -0.72 -2.15
Place 16716 402.9 -4830 8.1 0.5 8.1 0 0.72 -2.86
Place 16716 402.8 -4822 8.1 0.5 8.1 0 -0 -3.58
Place 16716 402.9 -4814 8.1 0.5 8.1 0 -1.43 -2.86
Place 16716 403.1 -4806 8.1 0.5 8.1 0 -1.43 -2.15
Place 16716 403.1 -4798 8.1 0.5 8.1 0 0.72 -2.86
Place 16716 403 -4790 8.1 0.5 8.1 0 0.72 -4.29
Place 16724 402 -4878 8.1 0.5 8.1 0 5 -4.29
Place 16724 401.9 -4870 8.1 0.5 8.1 0 -1.43 -3.58
Place 16724 402.1 -4862 8.1 0.5 8.1 0 -0.72 -3.58
Place 16724 402.1 -4854 8.1 0.5 8.1 0 -0.72 -2.86
Place 16724 402.3 -4846 8.1 0.5 8.1 0 -1.43 -2.86
Place 16724 402.4 -4838 8.1 0.5 8.1 0 -0 -3.58
Place 16724 402.4 -4830 8.1 0.5 8.1 0 -0 -3.58
Place 16724 402.3 -4822 8.1 0.5 8.1 0 -0 -3.58
Place 16724 402.4 -4814 8.1 0.5 8.1 0 -1.43 -2.86
Place 16724 402.6 -4806 8.1 0.5 8.1 0 -0.72 -3.58
Place 16724 402.6 -4798 8.1 0.5 8.1 0 1.43 -3.58
Place 16732 401.2 -4870 8.1 0.5 8.1 0 -2.15 -5
Place 16732 401.6 -4862 8.1 0.5 8.1 0 -2.15 -3.58
Place 16732 401.7 -4854 8.1 0.5 8.1 0 -0.72 -2.86
Place 16732 401.9 -4846 8.1 0.5 8.1 0 -0.72 -2.86
Place 16732 401.9 -4838 8.1 0.5 8.1 0 -0 -3.58
Place 16732 401.9 -4830 8.1 0.5 8.1 0 -0 -3.58
Place 16732 402 -4822 8.1 0.5 8.1 0 -1.43 -2.15
Place 16732 402.2 -4814 8.1 0.5 8.1 0 -0.72 -2.15
Place 16732 402.2 -4806 8.1 0.5 8.1 0 -0 -2.86
Place 16732 402.2 -4798 8.1 0.5 8.1 0 0.72 -2.86
Place 16740 400.6 -4870 8.1 0.5 8.1 0 -2.15 -3.58
Place 16740 401 -4862 8.1 0.5 8.1 0 -2.86 -3.58
Place 16740 401.3 -4854 8.1 0.5 8.1 0 -0.72 -3.58
Place 16740 401.4 -4846 8.1 0.5 8.1 0 -1.43 -4.29
Place 16740 401.5 -4838 8.1 0.5 8.1 0 0.72 -3.58
Place 16740 401.4 -4830 8.1 0.5 8.1 0 -0 -3.58
Place 16740 401.6 -4822 8.1 0.5 8.1 0 -2.15 -3.58
Place 16740 401.8 -4814 8.1 0.5 8.1 0 -0.72 -3.58
Place 16740 401.8 -4806 8.1 0.5 8.1 0 -0 -3.58
Place 16748 400.5 -4862 8.1 0.5 8.1 0 -1.43 -4.29
Place 16748 400.6 -4854 8.1 0.5 8.1 0 -0.72 -5
Place 16748 400.7 -4846 8.1 0.5 8.1 0 -0.72 -5
Place 16748 400.8 -4838 8.1 0.5 8.1 0 -0 -5
Place 16748 400.8 -4830 8.1 0.5 8.1 0 -0.72 -4.29
Place 16748 401 -4822 8.1 0.5 8.1 0 -1.43 -4.29
Place 16748 401.2 -4814 8.1 0.5 8.1 0 -0.72 -5
Marche 16313.6 434.42 -4800 6 4.56 1.3 90 0
Marche 16314.8 433.88 -4800 6 3.64 1.3 90 0
Marche 16316 433.34 -4800 6 2.72 1.3 90 0
Marche 16317.2 432.8 -4800 6 1.79 1.3 90 0
Marche 16318.4 432.23 -4800 6 0.93 1.3 90 0
Socle 16285.75 434.4 -4800 111 6.8 53.5 90 0
Marche 16600 409.56 -4905.6 6 4.56 1.3 0 0
Marche 16600 409.07 -4904.4 6 3.54 1.3 0 0
Marche 16600 408.58 -4903.2 6 2.51 1.3 0 0
Marche 16600 408.09 -4902 6 1.49 1.3 0 0
Socle 16612.05 407.93 -4948.69 110.7 9.95 84.88 0 0
Socle 16761.21 399.08 -4748.06 98.24 7.45 54 -130 0
Socle 16845.77 394.23 -4757.11 53.11 2.95 34.38 -115 0
Marche 16907.06 390.38 -4702.24 6 2.25 1.3 -77 0
Marche 16905.89 389.91 -4701.97 6 1.19 1.3 -77 0
Socle 16934.18 389.01 -4708.5 73.91 5.18 64.68 -77 0
Marche 16634.19 406.33 -4873.92 6 1.95 1.3 106 0
Marche 16635.34 405.8 -4874.25 6 1 1.3 106 0
Socle 16623.72 406.51 -4871.99 29.54 2.78 27.47 106 0
Marche 16737.74 398.89 -4943.81 6 1.82 1.3 -28 0
Marche 16754.6 398.28 -4934.85 6 3.05 1.3 -28 0
Marche 16754.04 397.8 -4933.79 6 2 1.3 -28 0
Marche 16753.47 397.3 -4932.73 6 1 1.3 -28 0
Marche 16768.64 397.97 -4927.38 6 3.65 1.3 -28 0
Marche 16768.08 397.5 -4926.32 6 2.6 1.3 -28 0
Marche 16767.51 397.01 -4925.26 6 1.57 1.3 -28 0
Socle 16759.85 396.94 -4947.4 57.52 5.53 28.9 -28 0
Marche 16404.74 425.85 -4759.43 6 4.1 1.3 152 0
Marche 16405.31 425.32 -4760.48 6 3.15 1.3 152 0
Marche 16405.87 424.76 -4761.54 6 2.27 1.3 152 0
Marche 16406.43 424.25 -4762.6 6 1.3 1.3 152 0
Socle 16396.25 425.1 -4751.59 44.64 5.8 29.8 152 0
Marche 17051.62 369.36 -5245.13 6 2.48 1.3 118 0
Marche 17052.68 368.84 -5245.7 6 1.52 1.3 118 0
Marche 17042.65 369.25 -5262 6 2.7 1.3 118 0
Marche 17043.71 368.73 -5262.56 6 1.75 1.3 118 0
Marche 17035.19 369.1 -5276.04 6 3 1.3 118 0
Marche 17036.25 368.6 -5276.6 6 2 1.3 118 0
Marche 17037.31 368.1 -5277.16 6 0.99 1.3 118 0
Socle 17031.28 369.05 -5254.52 57.52 2.9 28.9 118 0
Marche 17087.31 368.72 -5196.15 6 1.96 1.3 125.5 0
Marche 17088.28 368.2 -5196.85 6 1 1.3 125.5 0
Socle 17072.73 368.74 -5194.82 43 2.13 27.07 127 0
Marche 17065.64 367.3 -5298.73 6 1.01 1.3 -66.5 0
Socle 17080.18 366.65 -5297.01 43 2.5 27.07 -65 0
Marche 17097.24 367.27 -5245.48 6 1.05 1.3 -63 0
Socle 17108.69 366.75 -5247.02 44.64 2.3 29.8 -63 0
Marche 17134.35 367.49 -5196.23 6 1.02 1.3 -57 0
Marche 17149.17 367.31 -5173.42 6 1.39 1.3 -57 0
Socle 17144.57 367.03 -5186.65 67 2.15 21.5 -57 0
Marche 17167.68 367.57 -5131.53 6 1.05 1.3 -61 0
Marche 17176.94 367.4 -5114.82 6 1.4 1.3 -61 0
Marche 17184.65 367.34 -5100.92 6 1.52 1.3 -61 0
Socle 17188.18 366.79 -5122.5 57.52 2.42 28.9 -61 0
Marche 16843.08 378.1 -5403.42 6 2.6 1.3 109.5 0
Marche 16844.21 377.55 -5403.82 6 1.7 1.3 109.5 0
Marche 16845.34 377 -5404.22 6 0.8 1.3 109.5 0
Socle 16828.7 378.09 -5406.15 43 2.83 27.07 111 0
Marche 16863.69 379.08 -5312.53 6 2.25 1.3 114 0
Marche 16864.79 378.51 -5313.01 6 1.37 1.3 114 0
Marche 16852.63 379.04 -5337.37 6 2.32 1.3 114 0
Marche 16853.73 378.48 -5337.86 6 1.45 1.3 114 0
Socle 16855.1 378.72 -5323.59 67 3.16 21.5 114 0
Marche 16902.32 378.5 -5259.71 6 2.8 1.3 113 0
Marche 16903.43 377.97 -5260.18 6 1.85 1.3 113 0
Marche 16904.53 377.44 -5260.65 6 0.92 1.3 113 0
Socle 16890.8 378.32 -5258.97 44.64 3.37 29.8 113 0
Marche 16935.76 378.04 -5203.35 6 3.32 1.3 107.5 0
Marche 16936.91 377.49 -5203.71 6 2.43 1.3 107.5 0
Marche 16938.05 376.95 -5204.07 6 1.5 1.3 107.5 0
Socle 16921.49 377.88 -5206.59 43 3.85 27.07 109 0
Marche 16973.39 379.76 -5086.82 6 2.07 1.3 120 0
Marche 16974.42 379.22 -5087.42 6 1.15 1.3 120 0
Marche 16959.79 379.6 -5110.38 6 2.4 1.3 120 0
Marche 16960.82 379.08 -5110.98 6 1.45 1.3 120 0
Socle 16963.69 379.32 -5096.93 67 3.15 21.5 120 0
Marche 17027.12 379.11 -5021.55 6 2.77 1.3 120.5 0
Marche 17028.15 378.55 -5022.16 6 1.9 1.3 120.5 0
Marche 17029.19 378.02 -5022.77 6 0.95 1.3 120.5 0
Socle 17012.48 379.04 -5021.49 43 3.11 27.07 122 0
Marche 17064.73 378.24 -4975.13 6 2.71 1.3 121 0
Marche 17065.76 377.72 -4975.75 6 1.76 1.3 121 0
Marche 17066.79 377.2 -4976.37 6 0.8 1.3 121 0
Socle 17053.42 378.16 -4972.79 44.64 3.09 29.8 121 0
Marche 17117.33 378.82 -4882.83 6 2.96 1.3 122.5 0
Marche 17118.34 378.25 -4883.48 6 2.1 1.3 122.5 0
Marche 17119.35 377.71 -4884.12 6 1.18 1.3 122.5 0
Socle 17102.7 378.43 -4882.26 43 3.95 27.07 124 0
Marche 17149.14 378.09 -4807.39 6 3.43 1.3 108 0
Marche 17150.28 377.55 -4807.76 6 2.5 1.3 108 0
Marche 17151.42 377.03 -4808.13 6 1.55 1.3 108 0
Marche 17143.24 378.11 -4825.55 6 3.38 1.3 108 0
Marche 17144.38 377.59 -4825.92 6 2.43 1.3 108 0
Marche 17145.52 377.08 -4826.3 6 1.45 1.3 108 0
Marche 17138.32 378.14 -4840.68 6 3.32 1.3 108 0
Marche 17139.47 377.6 -4841.05 6 2.4 1.3 108 0
Marche 17140.61 377.05 -4841.42 6 1.5 1.3 108 0
Socle 17130.74 378.01 -4820.17 57.52 3.37 28.9 108 0
Marche 17162.94 377.97 -4752.73 6 2.85 1.3 99.5 0
Marche 17164.12 377.44 -4752.92 6 1.92 1.3 99.5 0
Marche 17165.31 376.89 -4753.12 6 1.02 1.3 99.5 0
Socle 17149.25 377.95 -4757.92 43 3.1 27.07 101 0
Marche 17173.5 377.8 -4674.4 6 2.4 1.3 90 0
Marche 17174.7 377.27 -4674.4 6 1.45 1.3 90 0
Marche 17173.5 377.84 -4693.5 6 2.31 1.3 90 0
Marche 17174.7 377.33 -4693.5 6 1.34 1.3 90 0
Marche 17173.5 378.04 -4709.4 6 1.92 1.3 90 0
Marche 17174.7 377.51 -4709.4 6 0.99 1.3 90 0
Socle 17159.95 377.75 -4692.24 57.52 2.3 28.9 90 0
Marche 17164.79 377.87 -4614.79 6 2.06 1.3 73.5 0
Marche 17165.94 377.33 -4614.44 6 1.14 1.3 73.5 0
Socle 17154.77 377.77 -4625.45 43 2.45 27.07 75 0
Marche 17126.52 377.54 -4520.57 6 1.73 1.3 72 0
Marche 17127.66 377 -4520.2 6 0.8 1.3 72 0
Marche 17134.92 377.43 -4546.44 6 1.95 1.3 72 0
Marche 17136.07 376.88 -4546.07 6 1.05 1.3 72 0
Socle 17127.54 377.19 -4534.54 67 2.62 21.5 72 0
Marche 16875.1 374.4 -5434.37 6 1.6 1.3 -74 0
Socle 16886.63 373.63 -5433.7 44.64 3.35 29.8 -74 0
Marche 16893.37 374.31 -5381.01 6 1.17 1.3 -72 0
Socle 16908.05 373.07 -5378.42 53 3.85 33.07 -72 0
Marche 16916.41 374.13 -5320.63 6 0.94 1.3 -61.5 0
Socle 16931.04 373.31 -5320.18 43 2.78 27.07 -60 0
Marche 16952.53 374.29 -5266.62 6 2.03 1.3 -69 0
Marche 16951.41 373.83 -5266.19 6 0.93 1.3 -69 0
Marche 16962.28 374.47 -5241.23 6 1.65 1.3 -69 0
Socle 16960.53 373.59 -5255.13 67 3.63 21.5 -69 0
Marche 16977.8 374.42 -5193.19 6 1.36 1.3 -65.5 0
Socle 16992.37 373.45 -5191.72 43 3.51 27.07 -64 0
Marche 17069.55 375.16 -5042.26 6 1.28 1.3 -57 0
Marche 17079.96 375.1 -5026.24 6 1.4 1.3 -57 0
Marche 17088.62 374.96 -5012.9 6 1.68 1.3 -57 0
Socle 17090.63 373.78 -5034.68 57.52 3.85 28.9 -57 0
Marche 17115.1 374.36 -4982.69 6 1.68 1.3 -65.5 0
Socle 17129.67 373.28 -4981.22 43 4.05 27.07 -64 0
Marche 17163.1 374.9 -4890.99 6 1.2 1.3 -63 0
Marche 17175.45 374.88 -4866.76 6 1.25 1.3 -63 0
Socle 17172.26 372.77 -4880.39 67 5.67 21.5 -63 0
Marche 17189.07 374.86 -4810.11 6 1.07 1.3 -72 0
Socle 17203.75 373.8 -4807.52 53 3.4 33.07 -72 0
Marche 17207.27 374.94 -4743.68 6 1.12 1.3 -79 0
Socle 17218.7 373.93 -4742.01 44.64 3.35 29.8 -79 0
Marche 17213.77 375.12 -4683.64 6 0.95 1.3 -93 0
Socle 17226.55 373.9 -4675.96 53 3.6 33.07 -93 0
Marche 17205.06 375.08 -4619.21 6 1.45 1.3 -104 0
Marche 17200.44 375.3 -4600.68 6 1 1.3 -104 0
Marche 17196.6 375.16 -4585.25 6 1.28 1.3 -104 0
Socle 17213.9 374.12 -4598.63 57.52 3.15 28.9 -104 0
Marche 17189.44 374.82 -4545.68 6 0.96 1.3 -114.5 0
Socle 17197.89 373.94 -4533.72 43 2.92 27.07 -113 0
Marche 17161.89 375.14 -4494.4 6 1.73 1.3 -103 0
Marche 17157.59 375.07 -4475.79 6 1.85 1.3 -103 0
Marche 17156.43 374.61 -4476.06 6 0.77 1.3 -103 0
Marche 17154.02 375.31 -4460.29 6 1.38 1.3 -103 0
Socle 17171.08 374.14 -4473.97 57.52 3.53 28.9 -103 0
Marche 16742.47 385.59 -5391.78 6 1.81 1.3 105 0
Marche 16743.62 385.02 -5392.09 6 0.95 1.3 105 0
Marche 16735.43 385.55 -5418.05 6 1.9 1.3 105 0
Marche 16736.58 385.02 -5418.36 6 0.95 1.3 105 0
Socle 16735.71 385.25 -5404.05 67 2.7 21.5 105 0
Marche 16766.78 385.29 -5315.89 6 2.62 1.3 111.5 0
Marche 16767.89 384.76 -5316.33 6 1.68 1.3 111.5 0
Marche 16769.01 384.24 -5316.77 6 0.73 1.3 111.5 0
Socle 16752.31 385.31 -5318.12 43 2.78 27.07 113 0
Marche 16804.52 385.03 -5260.83 6 2.35 1.3 112.5 0
Marche 16805.63 384.48 -5261.29 6 1.45 1.3 112.5 0
Socle 16790.02 385.03 -5262.81 43 2.55 27.07 114 0
Marche 16849.56 385.62 -5132.92 6 2.16 1.3 117 0
Marche 16850.63 385.09 -5133.47 6 1.22 1.3 117 0
Socle 16838.11 385.55 -5131.38 44.64 2.5 29.8 117 0
Marche 16896.49 384.9 -5085.07 6 2.2 1.3 118.5 0
Marche 16897.55 384.38 -5085.64 6 1.25 1.3 118.5 0
Socle 16881.86 384.94 -5085.52 43 2.33 27.07 120 0
Marche 16929.71 386.07 -4995.97 6 2.05 1.3 116 0
Marche 16930.79 385.55 -4996.5 6 1.1 1.3 116 0
Marche 16921.34 385.81 -5013.14 6 2.58 1.3 116 0
Marche 16922.41 385.28 -5013.67 6 1.65 1.3 116 0
Marche 16914.37 385.81 -5027.43 6 2.58 1.3 116 0
Marche 16915.44 385.28 -5027.96 6 1.65 1.3 116 0
Marche 16916.52 384.74 -5028.48 6 0.73 1.3 116 0
Socle 16909.71 385.73 -5006.07 57.52 2.55 28.9 116 0
Marche 16969.39 384.91 -4936.52 6 2.17 1.3 120 0
Marche 16970.42 384.39 -4937.12 6 1.23 1.3 120 0
Marche 16955.79 385.1 -4960.08 6 1.8 1.3 120 0
Marche 16956.82 384.56 -4960.68 6 0.88 1.3 120 0
Socle 16959.69 384.82 -4946.63 67 2.56 21.5 120 0
Marche 17002.6 385.65 -4869.75 6 1.7 1.3 122 0
Marche 17003.61 385.12 -4870.39 6 0.77 1.3 122 0
Socle 16987.72 385.28 -4868.71 53 2.65 33.07 122 0
Marche 17039.2 385.06 -4813.23 6 1.67 1.3 106 0
Socle 17027.67 384.8 -4813.9 44.64 2.4 29.8 106 0
Marche 17048.31 384.75 -4728.94 6 1.5 1.3 96 0
Marche 17045.47 384.9 -4755.99 6 1.2 1.3 96 0
Socle 17043.56 384.65 -4742.12 67 1.9 21.5 96 0
Marche 17042.35 384.5 -4618.03 6 1.8 1.3 68.5 0
Marche 17043.47 383.97 -4617.59 6 0.85 1.3 68.5 0
Socle 17033.29 384.43 -4629.53 43 2.15 27.07 70 0
Marche 16968.06 384.79 -4526.21 6 1.23 1.3 42 0
Marche 16988.28 384.83 -4544.41 6 1.13 1.3 42 0
Socle 16975.93 384.57 -4537.8 67 1.85 21.5 42 0
Marche 16904.6 384.93 -4470.03 6 1.95 1.3 32 0
Marche 16905.23 384.38 -4469.01 6 1.04 1.3 32 0
Marche 16920.79 384.89 -4480.15 6 2.02 1.3 32 0
Marche 16921.43 384.38 -4479.13 6 1.05 1.3 32 0
Marche 16934.28 384.91 -4488.57 6 1.98 1.3 32 0
Marche 16934.91 384.4 -4487.56 6 1 1.3 32 0
Socle 16912.54 384.77 -4490.97 57.52 2.06 28.9 32 0
Marche 16837.45 384.73 -4442.9 6 1.33 1.3 25 0
Marche 16862.1 384.68 -4454.4 6 1.45 1.3 25 0
Socle 16848.36 384.46 -4451.68 67 2.08 21.5 25 0
Marche 16785.6 384.53 -4398.81 6 2.35 1.3 36.5 0
Marche 16786.31 383.99 -4397.85 6 1.41 1.3 36.5 0
Socle 16784.01 384.55 -4413.36 43 2.5 27.07 38 0
Marche 16692.03 384.75 -4331.85 6 2.7 1.3 50 0
Marche 16692.95 384.22 -4331.08 6 1.76 1.3 50 0
Marche 16693.87 383.7 -4330.3 6 0.8 1.3 50 0
Socle 16686.14 384.67 -4341.78 44.64 3.05 29.8 50 0
Marche 16672.99 384.59 -4198.84 6 2.02 1.3 126 0
Marche 16673.96 384.1 -4199.54 6 1.01 1.3 126 0
Marche 16657 384.36 -4220.84 6 2.48 1.3 126 0
Marche 16657.97 383.86 -4221.55 6 1.48 1.3 126 0
Socle 16662.29 384.4 -4207.87 67 2.61 21.5 126 0
Marche 16761.9 384.35 -4195.74 6 1.9 1.3 177.5 0
Marche 16761.96 383.83 -4196.94 6 0.95 1.3 177.5 0
Socle 16753.98 384.21 -4183.43 43 2.38 27.07 179 0
Marche 16833.46 384.74 -4194.44 6 2.11 1.3 176 0
Marche 16833.54 384.2 -4195.64 6 1.2 1.3 176 0
Marche 16814.4 384.77 -4195.77 6 2.06 1.3 176 0
Marche 16814.49 384.25 -4196.97 6 1.09 1.3 176 0
Marche 16798.54 384.72 -4196.88 6 2.15 1.3 176 0
Marche 16798.62 384.2 -4198.08 6 1.2 1.3 176 0
Socle 16814.72 384.54 -4182.17 57.52 2.33 28.9 176 0
Marche 16888.98 384.69 -4194.54 6 2.22 1.3 -170 0
Marche 16888.77 384.17 -4195.73 6 1.26 1.3 -170 0
Socle 16884.37 384.55 -4180.36 53 2.7 33.07 -170 0
Marche 16947.89 384.73 -4211.06 6 1.94 1.3 -165 0
Marche 16947.58 384.21 -4212.22 6 0.99 1.3 -165 0
Socle 16947.02 384.62 -4199.54 44.64 2.36 29.8 -165 0
Marche 16770.67 381.81 -5456.91 6 1.18 1.3 -72 0
Socle 16785.35 380.22 -5454.32 53 4.56 33.07 -72 0
Marche 17092.48 382.05 -4751.92 6 1.3 1.3 -89 0
Socle 17105.76 380.84 -4745.15 53 3.93 33.07 -89 0
Marche 17087.3 382.05 -4630.78 6 1.7 1.3 -102 0
Socle 17097.17 381.15 -4624.78 44.64 3.7 29.8 -102 0
Marche 17073.8 381.69 -4565.08 6 1.03 1.3 -119 0
Marche 17064.54 381.55 -4548.38 6 1.3 1.3 -119 0
Marche 17056.83 381.4 -4534.47 6 1.6 1.3 -119 0
Socle 17077.01 380.45 -4542.91 57.52 3.3 28.9 -119 0
Marche 17013.89 381.97 -4509.72 6 0.85 1.3 -135.5 0
Socle 17017.49 381.11 -4495.53 43 2.77 27.07 -134 0
Marche 16969.84 381.82 -4467.24 6 1.15 1.3 -140 0
Socle 16973.92 380.75 -4456.44 44.64 3.5 29.8 -140 0
Marche 16919.67 381.82 -4432.94 6 1.16 1.3 -152 0
Socle 16919.67 380.73 -4418.03 53 3.54 33.07 -152 0
Marche 16869.15 382.03 -4409.29 6 1.34 1.3 -155 0
Marche 16851.84 382.1 -4401.22 6 1.2 1.3 -155 0
Marche 16837.43 381.97 -4394.5 6 1.47 1.3 -155 0
Socle 16858.71 380.82 -4389.47 57.52 3.55 28.9 -155 0
Marche 16798.58 381.5 -4359.23 6 1.8 1.3 -146 0
Marche 16776.03 381.57 -4344.02 6 1.65 1.3 -146 0
Socle 16789.18 380.93 -4348.85 67 3.15 21.5 -146 0
Marche 16734.27 381.82 -4320.62 6 1.17 1.3 -130 0
Marche 16721.99 381.64 -4305.99 6 1.53 1.3 -130 0
Marche 16711.77 381.78 -4293.81 6 1.24 1.3 -130 0
Socle 16733.18 380.85 -4298.25 57.52 2.9 28.9 -130 0
Marche 16759.33 381.8 -4239.91 6 1.8 1.3 -3 0
Marche 16786.5 381.92 -4238.49 6 1.55 1.3 -3 0
Socle 16773.09 381.45 -4242.55 67 2.7 21.5 -3 0
Marche 16835.79 382.27 -4232.52 6 1.06 1.3 -1.5 0
Socle 16843.5 381.3 -4244.97 43 3.2 27.07 0 0
Marche 16897.49 381.79 -4244.56 6 2.03 1.3 14 0
Marche 16897.78 381.31 -4243.39 6 0.97 1.3 14 0
Marche 16923.88 381.95 -4251.14 6 1.7 1.3 14 0
Socle 16909.88 381.34 -4251.1 67 3.13 21.5 14 0
Marche 16601.37 395.35 -5416.1 6 3.7 1.3 122 0
Marche 16602.39 394.79 -5416.73 6 2.83 1.3 122 0
Marche 16603.41 394.23 -5417.37 6 1.95 1.3 122 0
Marche 16604.43 393.67 -5418 6 1.05 1.3 122 0
Marche 16591.25 395.26 -5432.29 6 3.87 1.3 122 0
Marche 16592.27 394.7 -5432.93 6 3 1.3 122 0
Marche 16593.29 394.12 -5433.57 6 2.15 1.3 122 0
Marche 16594.31 393.59 -5434.2 6 1.22 1.3 122 0
Marche 16582.83 395.16 -5445.78 6 4.08 1.3 122 0
Marche 16583.84 394.61 -5446.41 6 3.18 1.3 122 0
Marche 16584.86 394.03 -5447.05 6 2.35 1.3 122 0
Marche 16585.88 393.45 -5447.69 6 1.5 1.3 122 0
Socle 16580.43 395.07 -5424.04 57.52 4.06 28.9 122 0
Marche 16622.4 395.33 -5361.08 6 2.94 1.3 112 0
Marche 16623.52 394.76 -5361.53 6 2.07 1.3 112 0
Marche 16624.63 394.22 -5361.98 6 1.15 1.3 112 0
Socle 16610.87 394.95 -5360.54 44.64 3.9 29.8 112 0
Marche 16651.08 394.49 -5293.02 6 2.82 1.3 109.5 0
Marche 16652.21 393.97 -5293.42 6 1.86 1.3 109.5 0
Marche 16653.34 393.43 -5293.82 6 0.95 1.3 109.5 0
Socle 16636.7 394.43 -5295.75 43 3.15 27.07 111 0
Marche 16679.63 394.14 -5237.96 6 3.71 1.3 110.5 0
Marche 16680.75 393.54 -5238.38 6 2.92 1.3 110.5 0
Marche 16681.88 392.92 -5238.8 6 2.17 1.3 110.5 0
Marche 16683 392.3 -5239.22 6 1.4 1.3 110.5 0
Socle 16665.2 393.98 -5240.44 43 4.25 27.07 112 0
Marche 16738.92 395.24 -5088.13 6 3.73 1.3 112.5 0
Marche 16740.03 394.68 -5088.59 6 2.83 1.3 112.5 0
Marche 16741.14 394.11 -5089.05 6 1.98 1.3 112.5 0
Marche 16742.25 393.53 -5089.51 6 1.13 1.3 112.5 0
Socle 16724.42 395.16 -5090.11 43 4.08 27.07 114 0
Marche 16770.11 394.85 -5016.11 6 3.9 1.3 119.5 0
Marche 16771.15 394.3 -5016.7 6 3 1.3 119.5 0
Marche 16772.2 393.75 -5017.29 6 2.11 1.3 119.5 0
Marche 16773.24 393.21 -5017.88 6 1.19 1.3 119.5 0
Socle 16755.47 394.85 -5016.3 43 4.1 27.07 121 0
Marche 16842.48 394.48 -4848.53 6 2.23 1.3 103.5 0
Marche 16843.65 393.95 -4848.81 6 1.3 1.3 103.5 0
Socle 16828.47 394.37 -4852.75 43 2.65 27.07 105 0
Marche 16843.11 394.2 -4687.29 6 2 1.3 63 0
Marche 16844.18 393.65 -4686.74 6 1.1 1.3 63 0
Socle 16835.13 394.01 -4695.64 44.64 2.57 29.8 63 0
Marche 16790.07 394.59 -4605.21 6 2.41 1.3 48 0
Marche 16790.96 394.07 -4604.41 6 1.46 1.3 48 0
Marche 16802.85 394.51 -4619.4 6 2.57 1.3 48 0
Marche 16803.74 394 -4618.6 6 1.6 1.3 48 0
Marche 16813.49 394.47 -4631.22 6 2.65 1.3 48 0
Marche 16814.38 393.92 -4630.42 6 1.75 1.3 48 0
Marche 16815.27 393.4 -4629.62 6 0.8 1.3 48 0
Socle 16791.93 394.4 -4627.54 57.52 2.61 28.9 48 0
Marche 16739.14 394.85 -4557.93 6 2.71 1.3 37.5 0
Marche 16739.87 394.3 -4556.98 6 1.8 1.3 37.5 0
Marche 16740.6 393.78 -4556.03 6 0.85 1.3 37.5 0
Socle 16737.29 394.57 -4572.45 43 3.46 27.07 39 0
Marche 16643.84 395.1 -4478.65 6 2.4 1.3 43 0
Marche 16644.66 394.56 -4477.78 6 1.47 1.3 43 0
Marche 16663.74 395.01 -4497.21 6 2.57 1.3 43 0
Marche 16664.56 394.44 -4496.33 6 1.72 1.3 43 0
Marche 16665.37 393.9 -4495.45 6 0.8 1.3 43 0
Socle 16651.51 394.72 -4490.38 67 3.36 21.5 43 0
Marche 16603.83 395.1 -4424.04 6 4.2 1.3 51.5 0
Marche 16604.77 394.53 -4423.29 6 3.35 1.3 51.5 0
Marche 16605.71 393.95 -4422.54 6 2.5 1.3 51.5 0
Marche 16606.65 393.39 -4421.8 6 1.62 1.3 51.5 0
Marche 16607.59 392.81 -4421.05 6 0.78 1.3 51.5 0
Socle 16598.53 395.09 -4437.68 43 4.43 27.07 53 0
Marche 16549.68 396.04 -4334.96 6 4.52 1.3 63 0
Marche 16550.74 395.44 -4334.42 6 3.72 1.3 63 0
Marche 16551.81 394.84 -4333.87 6 2.92 1.3 63 0
Marche 16552.88 394.29 -4333.33 6 2.03 1.3 63 0
Marche 16553.95 393.69 -4332.78 6 1.22 1.3 63 0
Marche 16558.35 395.95 -4351.98 6 4.7 1.3 63 0
Marche 16559.42 395.42 -4351.43 6 3.75 1.3 63 0
Marche 16560.48 394.83 -4350.89 6 2.94 1.3 63 0
Marche 16561.55 394.26 -4350.34 6 2.09 1.3 63 0
Marche 16562.62 393.7 -4349.8 6 1.2 1.3 63 0
Marche 16565.57 395.88 -4366.15 6 4.85 1.3 63 0
Marche 16566.63 395.31 -4365.6 6 3.97 1.3 63 0
Marche 16567.7 394.76 -4365.06 6 3.07 1.3 63 0
Marche 16568.77 394.2 -4364.51 6 2.2 1.3 63 0
Marche 16569.84 393.64 -4363.97 6 1.32 1.3 63 0
Socle 16545.7 395.7 -4357.01 57.52 5 28.9 63 0
Marche 16522.99 395.55 -4289.59 6 4.3 1.3 58.5 0
Marche 16524.01 395 -4288.96 6 3.4 1.3 58.5 0
Marche 16525.04 394.45 -4288.33 6 2.5 1.3 58.5 0
Marche 16526.06 393.9 -4287.71 6 1.61 1.3 58.5 0
Socle 16516.06 395.53 -4302.48 43 4.55 27.07 60 0
Marche 16494.56 395.43 -4241.3 6 4.35 1.3 66 0
Marche 16495.65 394.87 -4240.81 6 3.45 1.3 66 0
Marche 16496.75 394.3 -4240.32 6 2.6 1.3 66 0
Marche 16497.85 393.74 -4239.84 6 1.72 1.3 66 0
Marche 16498.94 393.19 -4239.35 6 0.83 1.3 66 0
Socle 16486.15 395.28 -4249.22 44.64 4.85 29.8 66 0
Marche 16628.45 389.71 -5461.72 6 1.38 1.3 -61 0
Socle 16639.83 388.73 -5463.67 44.64 3.55 29.8 -61 0
Marche 16645.98 390.31 -5410.67 6 0.97 1.3 -67.5 0
Socle 16660.48 389.13 -5408.69 43 3.55 27.07 -66 0
Marche 16725.31 389.36 -5247.87 6 2.68 1.3 -66 0
Marche 16724.21 388.94 -5247.39 6 1.53 1.3 -66 0
Marche 16736.37 389.44 -5223.03 6 2.53 1.3 -66 0
Marche 16735.27 389.02 -5222.54 6 1.36 1.3 -66 0
Socle 16733.9 388.81 -5236.81 67 3.97 21.5 -66 0
Marche 16759.11 390.06 -5151.19 6 1.68 1.3 -67 0
Marche 16769.74 390.01 -5126.16 6 1.77 1.3 -67 0
Socle 16767.51 389.46 -5139.98 67 3.08 21.5 -67 0
Marche 16822.8 390.35 -5015.22 6 1.7 1.3 -64 0
Marche 16834.72 390.4 -4990.78 6 1.6 1.3 -64 0
Socle 16831.77 389.55 -5004.47 67 3.49 21.5 -64 0
Marche 16854 390.06 -4943.22 6 1.08 1.3 -68 0
Socle 16865.53 389.19 -4943.76 44.64 3.03 29.8 -68 0
Marche 16894.66 390.82 -4853.22 6 1.35 1.3 -80 0
Marche 16899.39 390.8 -4826.43 6 1.4 1.3 -80 0
Socle 16900.32 390.11 -4840.4 67 2.98 21.5 -80 0
Marche 16879.39 389.6 -4635.81 6 1.2 1.3 -125.5 0
Socle 16885.4 388.8 -4622.46 43 3 27.07 -124 0
Marche 16776.05 389.26 -4521.34 6 1.07 1.3 -136 0
Marche 16762.31 389.17 -4508.07 6 1.25 1.3 -136 0
Marche 16750.87 389.1 -4497.03 6 1.4 1.3 -136 0
Socle 16772.63 388.1 -4499.2 57.52 3.2 28.9 -136 0
Marche 16715.12 390.23 -4484.65 6 0.95 1.3 -141.5 0
Socle 16717.22 389.16 -4470.16 43 3.28 27.07 -140 0
Marche 16673.97 389.97 -4448.92 6 1.67 1.3 -130 0
Marche 16661.69 389.78 -4434.29 6 2.05 1.3 -130 0
Marche 16660.77 389.35 -4435.06 6 0.9 1.3 -130 0
Marche 16651.47 389.92 -4422.11 6 1.75 1.3 -130 0
Socle 16672.88 388.6 -4426.55 57.52 4.2 28.9 -130 0
Marche 16614.87 388.77 -4356.63 6 1.45 1.3 -125 0
Socle 16621.63 387.75 -4343.35 53 3.7 33.07 -125 0
Marche 16574.96 389.58 -4300.17 6 1.45 1.3 -119 0
Socle 16582.64 388.36 -4291.55 44.64 4.07 29.8 -119 0
Marche 16536.58 388.9 -4208.17 6 1.8 1.3 -111 0
Marche 16526.83 388.79 -4182.78 6 2.03 1.3 -111 0
Marche 16525.71 388.33 -4183.21 6 0.94 1.3 -111 0
Socle 16534.83 388.31 -4194.27 67 3.17 21.5 -111 0
Marche 16381.52 416.68 -5285.5 6 3.85 1.3 117 0
Marche 16382.59 416.1 -5286.05 6 3 1.3 117 0
Marche 16383.66 415.53 -5286.59 6 2.15 1.3 117 0
Marche 16384.73 414.98 -5287.14 6 1.24 1.3 117 0
Marche 16372.85 416.32 -5302.52 6 4.55 1.3 117 0
Marche 16373.92 415.78 -5303.07 6 3.65 1.3 117 0
Marche 16374.98 415.21 -5303.61 6 2.77 1.3 117 0
Marche 16376.05 414.68 -5304.16 6 1.85 1.3 117 0
Marche 16377.12 414.12 -5304.7 6 0.95 1.3 117 0
Marche 16365.63 416.25 -5316.69 6 4.7 1.3 117 0
Marche 16366.7 415.7 -5317.23 6 3.8 1.3 117 0
Marche 16367.77 415.18 -5317.78 6 2.85 1.3 117 0
Marche 16368.84 414.62 -5318.32 6 1.95 1.3 117 0
Marche 16369.9 414.07 -5318.87 6 1.05 1.3 117 0
Socle 16361.34 416.12 -5295.24 57.52 4.75 28.9 117 0
Marche 16403.15 416.41 -5236.38 6 4.17 1.3 119 0
Marche 16404.2 415.86 -5236.96 6 3.29 1.3 119 0
Marche 16405.25 415.32 -5237.54 6 2.36 1.3 119 0
Marche 16406.3 414.75 -5238.12 6 1.5 1.3 119 0
Socle 16391.77 416.27 -5234.43 44.64 4.67 29.8 119 0
Marche 16433.88 417.96 -5139.29 6 4.08 1.3 111 0
Marche 16435 417.4 -5139.72 6 3.2 1.3 111 0
Marche 16436.12 416.85 -5140.15 6 2.31 1.3 111 0
Marche 16437.24 416.27 -5140.58 6 1.45 1.3 111 0
Marche 16427.04 417.88 -5157.12 6 4.25 1.3 111 0
Marche 16428.16 417.32 -5157.55 6 3.35 1.3 111 0
Marche 16429.28 416.76 -5157.98 6 2.49 1.3 111 0
Marche 16430.4 416.19 -5158.41 6 1.61 1.3 111 0
Marche 16431.52 415.64 -5158.84 6 0.73 1.3 111 0
Marche 16421.34 417.85 -5171.97 6 4.3 1.3 111 0
Marche 16422.46 417.27 -5172.4 6 3.46 1.3 111 0
Marche 16423.58 416.72 -5172.83 6 2.57 1.3 111 0
Marche 16424.7 416.12 -5173.26 6 1.75 1.3 111 0
Marche 16425.82 415.56 -5173.69 6 0.88 1.3 111 0
Socle 16414.84 417.7 -5151.09 57.52 4.41 28.9 111 0
Marche 16464.12 416.24 -5076.61 6 2.73 1.3 103 0
Marche 16465.29 415.68 -5076.88 6 1.85 1.3 103 0
Marche 16466.46 415.11 -5077.15 6 0.98 1.3 103 0
Marche 16458 416.33 -5103.11 6 2.54 1.3 103 0
Marche 16459.17 415.79 -5103.38 6 1.62 1.3 103 0
Socle 16457.8 415.9 -5089.11 67 3.6 21.5 103 0
Marche 16512.85 416.25 -4975.41 6 3.3 1.3 113 0
Marche 16513.95 415.7 -4975.88 6 2.4 1.3 113 0
Marche 16515.06 415.15 -4976.35 6 1.5 1.3 113 0
Marche 16505.39 416.2 -4992.99 6 3.41 1.3 113 0
Marche 16506.49 415.64 -4993.46 6 2.53 1.3 113 0
Marche 16507.6 415.11 -4993.93 6 1.59 1.3 113 0
Marche 16499.17 416.11 -5007.63 6 3.57 1.3 113 0
Marche 16500.28 415.55 -5008.1 6 2.7 1.3 113 0
Marche 16501.38 414.97 -5008.57 6 1.85 1.3 113 0
Marche 16502.49 414.43 -5009.04 6 0.95 1.3 113 0
Socle 16493.4 416.02 -4986.54 57.52 3.57 28.9 113 0
Marche 16521.86 416.42 -4925.61 6 3.16 1.3 105 0
Marche 16523.02 415.84 -4925.92 6 2.31 1.3 105 0
Marche 16524.18 415.27 -4926.23 6 1.45 1.3 105 0
Socle 16510.34 416.1 -4926.48 44.64 4 29.8 105 0
Marche 16538.52 415.7 -4855.84 6 3 1.3 94.5 0
Marche 16539.72 415.15 -4855.93 6 2.1 1.3 94.5 0
Marche 16540.91 414.59 -4856.02 6 1.22 1.3 94.5 0
Socle 16525.34 415.6 -4862.2 43 3.4 27.07 96 0
Marche 16535.03 416.34 -4748.41 6 4.33 1.3 88 0
Marche 16536.23 415.8 -4748.37 6 3.4 1.3 88 0
Marche 16537.42 415.23 -4748.33 6 2.55 1.3 88 0
Marche 16538.62 414.69 -4748.28 6 1.63 1.3 88 0
Marche 16535.69 416.35 -4767.5 6 4.3 1.3 88 0
Marche 16536.89 415.8 -4767.46 6 3.41 1.3 88 0
Marche 16538.09 415.24 -4767.41 6 2.51 1.3 88 0
Marche 16539.29 414.65 -4767.37 6 1.7 1.3 88 0
Marche 16540.49 414.07 -4767.33 6 0.85 1.3 88 0
Marche 16536.25 416.35 -4783.39 6 4.3 1.3 88 0
Marche 16537.45 415.75 -4783.35 6 3.5 1.3 88 0
Marche 16538.65 415.2 -4783.31 6 2.6 1.3 88 0
Marche 16539.85 414.65 -4783.26 6 1.7 1.3 88 0
Marche 16541.04 414.1 -4783.22 6 0.8 1.3 88 0
Socle 16522.11 416.24 -4766.71 57.52 4.32 28.9 88 0
Marche 16513.64 416.72 -4669.94 6 3.35 1.3 62.5 0
Marche 16514.7 416.16 -4669.39 6 2.48 1.3 62.5 0
Marche 16515.77 415.59 -4668.83 6 1.63 1.3 62.5 0
Socle 16505.83 416.65 -4682.32 43 3.7 27.07 64 0
Marche 16478.26 416.79 -4602.49 6 4.21 1.3 64 0
Marche 16479.34 416.22 -4601.97 6 3.36 1.3 64 0
Marche 16480.42 415.68 -4601.44 6 2.45 1.3 64 0
Marche 16481.5 415.1 -4600.91 6 1.61 1.3 64 0
Marche 16482.58 414.52 -4600.39 6 0.75 1.3 64 0
Marche 16486.64 416.59 -4619.66 6 4.63 1.3 64 0
Marche 16487.71 416.05 -4619.13 6 3.7 1.3 64 0
Marche 16488.79 415.5 -4618.61 6 2.8 1.3 64 0
Marche 16489.87 414.95 -4618.08 6 1.9 1.3 64 0
Marche 16490.95 414.41 -4617.55 6 0.98 1.3 64 0
Marche 16493.61 416.72 -4633.95 6 4.36 1.3 64 0
Marche 16494.68 416.16 -4633.42 6 3.49 1.3 64 0
Marche 16495.76 415.59 -4632.9 6 2.63 1.3 64 0
Marche 16496.84 415.05 -4632.37 6 1.7 1.3 64 0
Socle 16473.9 416.51 -4624.47 57.52 4.57 28.9 64 0
Marche 16446.68 416.96 -4554 6 3.27 1.3 53.5 0
Marche 16447.65 416.41 -4553.29 6 2.37 1.3 53.5 0
Marche 16448.61 415.85 -4552.58 6 1.5 1.3 53.5 0
Socle 16440.91 416.58 -4567.45 43 4.25 27.07 55 0
Marche 16383.33 417.2 -4472.32 6 2.8 1.3 57 0
Marche 16384.34 416.65 -4471.67 6 1.9 1.3 57 0
Marche 16385.35 416.07 -4471.02 6 1.05 1.3 57 0
Marche 16398.15 417 -4495.13 6 3.2 1.3 57 0
Marche 16399.16 416.41 -4494.48 6 2.37 1.3 57 0
Marche 16400.16 415.82 -4493.83 6 1.55 1.3 57 0
Socle 16387.93 416.4 -4485.55 67 4.6 21.5 57 0
Marche 16338.9 417.03 -4374.22 6 4.35 1.3 61 0
Marche 16339.95 416.47 -4373.64 6 3.46 1.3 61 0
Marche 16341 415.91 -4373.06 6 2.58 1.3 61 0
Marche 16342.05 415.36 -4372.47 6 1.68 1.3 61 0
Marche 16343.1 414.8 -4371.89 6 0.8 1.3 61 0
Marche 16348.16 416.84 -4390.92 6 4.72 1.3 61 0
Marche 16349.21 416.31 -4390.34 6 3.78 1.3 61 0
Marche 16350.26 415.73 -4389.76 6 2.95 1.3 61 0
Marche 16351.31 415.17 -4389.18 6 2.07 1.3 61 0
Marche 16352.36 414.62 -4388.6 6 1.16 1.3 61 0
Marche 16355.87 416.85 -4404.83 6 4.7 1.3 61 0
Marche 16356.92 416.27 -4404.25 6 3.86 1.3 61 0
Marche 16357.97 415.7 -4403.67 6 2.99 1.3 61 0
Marche 16359.02 415.11 -4403.09 6 2.18 1.3 61 0
Marche 16360.06 414.53 -4402.5 6 1.35 1.3 61 0
Socle 16335.69 416.73 -4396.39 57.52 4.75 28.9 61 0
Marche 16311.17 416.85 -4326.38 6 3.9 1.3 57.5 0
Marche 16312.18 416.25 -4325.74 6 3.1 1.3 57.5 0
Marche 16313.2 415.7 -4325.09 6 2.2 1.3 57.5 0
Marche 16314.21 415.1 -4324.45 6 1.4 1.3 57.5 0
Socle 16304.47 416.66 -4339.4 43 4.48 27.07 59 0
Marche 16433.5 410.94 -5280.55 6 1.72 1.3 -65 0
Marche 16445 410.79 -5255.9 6 2.03 1.3 -65 0
Marche 16443.91 410.35 -5255.39 6 0.9 1.3 -65 0
Socle 16442.28 409.88 -5269.64 67 4.05 21.5 -65 0
Marche 16488.24 410.93 -5151.11 6 1.15 1.3 -67 0
Socle 16503.09 409.37 -5149.81 53 4.45 33.07 -67 0
Marche 16509.15 410.92 -5090.85 6 1.55 1.3 -73 0
Socle 16520.69 409.47 -5090.38 44.64 4.65 29.8 -73 0
Marche 16570.59 411.01 -4867.4 6 1.37 1.3 -90.5 0
Socle 16583.17 409.76 -4859.92 43 4.08 27.07 -89 0
Marche 16577.23 409.82 -4685.83 6 1.15 1.3 -104 0
Socle 16588.31 407.89 -4675.85 53 5.23 33.07 -104 0
Marche 16536.66 410.52 -4626.97 6 1.55 1.3 -119 0
Socle 16544.34 409.13 -4618.35 44.64 4.55 29.8 -119 0
Marche 16482.71 408.96 -4515.07 6 1.27 1.3 -127 0
Marche 16471.22 408.8 -4499.82 6 1.6 1.3 -127 0
Marche 16461.65 408.75 -4487.12 6 1.7 1.3 -127 0
Socle 16482.8 407.06 -4492.67 57.52 4.88 28.9 -127 0
Marche 16400.45 410.2 -4403.52 6 1.8 1.3 -121 0
Socle 16407.82 408.76 -4394.63 44.64 4.89 29.8 -121 0
Marche 16369.88 410.54 -4348.3 6 1.53 1.3 -119 0
Socle 16378 408.75 -4335.8 53 5.3 33.07 -119 0
Marche 16291.35 424.22 -5228.79 6 3.15 1.3 116.5 0
Marche 16292.43 423.67 -5229.32 6 2.25 1.3 116.5 0
Marche 16293.5 423.11 -5229.86 6 1.38 1.3 116.5 0
Socle 16276.75 424.13 -5229.75 43 3.55 27.07 118 0
Marche 16313.35 423.85 -5181.88 6 2.7 1.3 119 0
Marche 16314.4 423.33 -5182.46 6 1.75 1.3 119 0
Marche 16315.45 422.79 -5183.04 6 0.82 1.3 119 0
Socle 16301.97 423.78 -5179.93 44.64 3.05 29.8 119 0
Marche 16348.02 423.63 -5122.43 6 2.55 1.3 112.5 0
Marche 16349.13 423.07 -5122.89 6 1.65 1.3 112.5 0
Socle 16333.52 423.62 -5124.41 43 2.75 27.07 114 0
Marche 16370.12 423.85 -5062.63 6 2.7 1.3 112.5 0
Marche 16371.23 423.33 -5063.09 6 1.75 1.3 112.5 0
Marche 16372.34 422.8 -5063.55 6 0.8 1.3 112.5 0
Socle 16355.62 423.83 -5064.61 43 2.95 27.07 114 0
Marche 16404.08 424.07 -4951.2 6 2.85 1.3 107 0
Marche 16405.23 423.52 -4951.55 6 1.95 1.3 107 0
Marche 16406.38 423 -4951.9 6 1 1.3 107 0
Marche 16398.5 424.07 -4969.46 6 2.85 1.3 107 0
Marche 16399.65 423.55 -4969.81 6 1.9 1.3 107 0
Marche 16400.79 423.01 -4970.16 6 0.98 1.3 107 0
Marche 16393.85 424.07 -4984.67 6 2.85 1.3 107 0
Marche 16395 423.55 -4985.02 6 1.9 1.3 107 0
Marche 16396.14 423.02 -4985.37 6 0.95 1.3 107 0
Socle 16385.91 423.97 -4964.29 57.52 2.85 28.9 107 0
Marche 16417.64 423.96 -4895.17 6 2.89 1.3 96.5 0
Marche 16418.83 423.4 -4895.3 6 2 1.3 96.5 0
Marche 16420.03 422.85 -4895.44 6 1.1 1.3 96.5 0
Socle 16404.24 423.97 -4901.07 43 3.06 27.07 98 0
Marche 16411.21 424.88 -4835.62 6 2.85 1.3 93.5 0
Marche 16412.41 424.33 -4835.7 6 1.95 1.3 93.5 0
Marche 16413.6 423.75 -4835.77 6 1.1 1.3 93.5 0
Socle 16398.14 424.74 -4842.22 43 3.32 27.07 95 0
Marche 16392.45 424.58 -4661.23 6 2.45 1.3 73 0
Marche 16393.6 424.01 -4660.88 6 1.57 1.3 73 0
Marche 16400.41 424.54 -4687.24 6 2.53 1.3 73 0
Marche 16401.55 423.97 -4686.89 6 1.65 1.3 73 0
Marche 16402.7 423.35 -4686.54 6 0.9 1.3 73 0
Socle 16393.23 424.05 -4675.21 67 3.7 21.5 73 0
Marche 16372.64 424.03 -4597.94 6 3.35 1.3 62.5 0
Marche 16373.7 423.5 -4597.39 6 2.4 1.3 62.5 0
Marche 16374.77 422.98 -4596.83 6 1.45 1.3 62.5 0
Socle 16364.83 423.97 -4610.32 43 3.65 27.07 64 0
Marche 16335.95 424.95 -4543.58 6 3.3 1.3 56.5 0
Marche 16336.95 424.37 -4542.92 6 2.45 1.3 56.5 0
Marche 16337.95 423.82 -4542.26 6 1.55 1.3 56.5 0
Socle 16329.48 424.61 -4556.71 43 4.18 27.07 58 0
Marche 16283.32 424.7 -4455.61 6 3.8 1.3 60.5 0
Marche 16284.36 424.14 -4455.02 6 2.93 1.3 60.5 0
Marche 16285.41 423.57 -4454.43 6 2.05 1.3 60.5 0
Marche 16286.45 423.03 -4453.83 6 1.15 1.3 60.5 0
Socle 16275.95 424.46 -4468.25 43 4.47 27.07 62 0
Marche 16256.53 425.13 -4409.36 6 3.55 1.3 62 0
Marche 16257.58 424.6 -4408.79 6 2.6 1.3 62 0
Marche 16258.64 424.05 -4408.23 6 1.7 1.3 62 0
Socle 16248.69 424.7 -4417.85 44.64 4.6 29.8 62 0
Marche 16409.21 421.08 -5070.52 6 1.25 1.3 -72 0
Socle 16420.76 419.83 -5070.26 44.64 3.95 29.8 -72 0
Marche 16440.99 420.6 -4978.74 6 1.8 1.3 -73 0
Marche 16439.85 420.12 -4978.39 6 0.75 1.3 -73 0
Marche 16448.95 420.73 -4952.73 6 1.55 1.3 -73 0
Socle 16448.17 420.04 -4966.71 67 3.12 21.5 -73 0
Marche 16453.55 421.25 -4905.41 6 1.1 1.3 -82 0
Marche 16456.21 421.22 -4886.5 6 1.15 1.3 -82 0
Marche 16458.42 421.08 -4870.75 6 1.45 1.3 -82 0
Socle 16469.46 420.06 -4889.63 57.52 3.28 28.9 -82 0
Marche 16464.63 420.49 -4775.18 6 0.82 1.3 -95 0
Socle 16477.13 419.42 -4767.06 53 3.16 33.07 -95 0
Marche 16217.18 434.17 -5113.46 6 3.46 1.3 111 0
Marche 16218.3 433.6 -5113.89 6 2.6 1.3 111 0
Marche 16219.42 433.02 -5114.32 6 1.75 1.3 111 0
Marche 16220.54 432.47 -5114.75 6 0.86 1.3 111 0
Socle 16205.63 433.98 -5113.12 44.64 4.05 29.8 111 0
Marche 16248.89 433.6 -5039.61 6 2.6 1.3 113 0
Marche 16249.99 433.07 -5040.08 6 1.65 1.3 113 0
Marche 16238.26 433.74 -5064.64 6 2.31 1.3 113 0
Marche 16239.36 433.2 -5065.11 6 1.4 1.3 113 0
Socle 16240.49 433.39 -5050.82 67 3.23 21.5 113 0
Marche 16275.16 433.65 -4978.76 6 3.1 1.3 104.5 0
Marche 16276.32 433.12 -4979.06 6 2.16 1.3 104.5 0
Marche 16277.48 432.59 -4979.36 6 1.21 1.3 104.5 0
Socle 16261.07 433.67 -4982.73 43 3.25 27.07 106 0
Marche 16275.76 434.45 -4624.75 6 3.9 1.3 66.5 0
Marche 16276.86 433.9 -4624.28 6 3 1.3 66.5 0
Marche 16277.96 433.34 -4623.8 6 2.13 1.3 66.5 0
Marche 16279.06 432.77 -4623.32 6 1.25 1.3 66.5 0
Socle 16267.1 434.43 -4636.56 43 4.15 27.07 68 0
Marche 16248.83 433.9 -4564.12 6 4.4 1.3 61.5 0
Marche 16249.88 433.31 -4563.55 6 3.58 1.3 61.5 0
Marche 16250.94 432.75 -4562.98 6 2.7 1.3 61.5 0
Marche 16251.99 432.18 -4562.4 6 1.85 1.3 61.5 0
Marche 16253.05 431.59 -4561.83 6 1.02 1.3 61.5 0
Socle 16241.24 433.8 -4576.64 43 4.8 27.07 63 0
Marche 16203.12 436.04 -4521.51 6 3.73 1.3 60.5 0
Marche 16204.16 435.5 -4520.92 6 2.8 1.3 60.5 0
Marche 16205.21 434.94 -4520.33 6 1.92 1.3 60.5 0
Marche 16206.25 434.38 -4519.73 6 1.05 1.3 60.5 0
Socle 16195.75 435.88 -4534.15 43 4.25 27.07 62 0
Marche 16247.18 429.08 -5145.8 6 1.65 1.3 -68 0
Marche 16254.34 429.02 -5128.09 6 1.75 1.3 -68 0
Marche 16260.29 429.11 -5113.35 6 1.57 1.3 -68 0
Socle 16266.43 427.86 -5134.34 57.52 3.89 28.9 -68 0
Marche 16288.02 429.54 -5067.74 6 1.32 1.3 -69 0
Socle 16299.57 428.11 -5068.08 44.64 4.38 29.8 -69 0
Marche 16323.91 428.81 -4964.47 6 1.78 1.3 -78 0
Marche 16329.56 429.03 -4937.86 6 1.35 1.3 -78 0
Socle 16330.01 428.16 -4951.86 67 3.28 21.5 -78 0
Marche 16159.09 441.12 -4896.37 6 1.76 1.3 106 0
Marche 16160.24 440.6 -4896.7 6 0.8 1.3 106 0
Marche 16151.59 441.18 -4922.51 6 1.65 1.3 106 0
Socle 16152.12 441 -4908.52 67 2.2 21.5 106 0
Marche 16173 441.57 -4821.08 6 2.87 1.3 103 0
Marche 16174.17 441.04 -4821.35 6 1.92 1.3 103 0
Marche 16175.34 440.51 -4821.62 6 0.98 1.3 103 0
Marche 16168.71 441.49 -4839.69 6 3.02 1.3 103 0
Marche 16169.87 440.98 -4839.96 6 2.05 1.3 103 0
Marche 16171.04 440.45 -4840.23 6 1.1 1.3 103 0
Marche 16165.13 441.59 -4855.18 6 2.81 1.3 103 0
Marche 16166.3 441.07 -4855.45 6 1.86 1.3 103 0
Marche 16167.47 440.55 -4855.72 6 0.9 1.3 103 0
Socle 16155.78 441.43 -4835.41 57.52 2.95 28.9 103 0
Marche 16181.11 441.14 -4751.3 6 1.12 1.3 93 0
Marche 16179.69 441.05 -4778.47 6 1.3 1.3 93 0
Socle 16177.05 440.88 -4764.71 67 1.85 21.5 93 0
Marche 16174.03 441.1 -4681.17 6 2 1.3 71.5 0
Marche 16175.16 440.6 -4680.79 6 1 1.3 71.5 0
Socle 16164.38 441.05 -4692.18 43 2.3 27.07 73 0
Marche 16205.36 439.38 -4881.97 6 1.25 1.3 -80.5 0
Socle 16219.05 438.85 -4876.78 43 2.5 27.07 -79 0
Marche 16219.14 439.52 -4822.95 6 0.95 1.3 -84 0
Socle 16230.38 438.55 -4820.29 44.64 3.1 29.8 -84 0
Marche 16199.76 439.7 -4643.03 6 1 1.3 -114 0
Marche 16191.99 439.58 -4625.58 6 1.25 1.3 -114 0
Marche 16185.53 439.44 -4611.05 6 1.53 1.3 -114 0
Socle 16204.89 438.68 -4621.22 57.52 2.85 28.9 -114 0
Marche 16505.46 405.55 -5295.18 6 3.3 1.3 -176 0
Marche 16505.37 405.05 -5296.37 6 2.3 1.3 -176 0
Marche 16505.29 404.55 -5297.57 6 1.3 1.3 -176 0
Socle 16499.39 405.29 -5281.56 53 4.03 33.07 -176 0
Marche 16590.74 400.55 -5292.07 6 5.5 1.3 -169 0
Marche 16590.52 400.05 -5293.24 6 4.5 1.3 -169 0
Marche 16590.29 399.55 -5294.42 6 3.5 1.3 -169 0
Marche 16590.06 399.05 -5295.6 6 2.5 1.3 -169 0
Marche 16589.83 398.6 -5296.78 6 1.4 1.3 -169 0
Marche 16564.04 401.91 -5286.88 6 2.78 1.3 -169 0
Marche 16563.82 401.46 -5288.05 6 1.69 1.3 -169 0
Socle 16578.03 399.68 -5286.18 67 7.45 21.5 -169 0
Marche 16416.79 410.3 -5332.92 6 2 1.3 -1.5 0
Marche 16416.76 409.81 -5331.72 6 0.97 1.3 -1.5 0
Socle 16424.5 408.67 -5345.37 43 5.46 27.07 0 0
Marche 16472.1 405.94 -5329.37 6 1.92 1.3 1 0
Marche 16491.2 405.52 -5329.7 6 2.75 1.3 1 0
Marche 16491.22 405.02 -5328.5 6 1.75 1.3 1 0
Marche 16507.1 405.25 -5329.98 6 3.3 1.3 1 0
Marche 16507.12 404.76 -5328.78 6 2.28 1.3 1 0
Marche 16507.14 404.27 -5327.58 6 1.25 1.3 1 0
Socle 16489.7 404.5 -5343.23 57.52 4.6 28.9 1 0
Marche 16583.31 404.55 -5167.38 6 3.9 1.3 -175 0
Marche 16583.2 404.02 -5168.57 6 2.95 1.3 -175 0
Marche 16583.1 403.5 -5169.77 6 2 1.3 -175 0
Marche 16583 402.98 -5170.97 6 1.04 1.3 -175 0
Marche 16556.21 405.04 -5165.01 6 2.92 1.3 -175 0
Marche 16556.11 404.52 -5166.2 6 1.96 1.3 -175 0
Marche 16556 404.04 -5167.4 6 0.92 1.3 -175 0
Socle 16570.05 404.12 -5162.86 67 4.96 21.5 -175 0
Marche 16664.6 399.1 -5175.13 6 6.8 1.3 -179 0
Marche 16664.58 398.6 -5176.33 6 5.8 1.3 -179 0
Marche 16664.55 398.1 -5177.53 6 4.8 1.3 -179 0
Marche 16664.53 397.59 -5178.73 6 3.83 1.3 -179 0
Marche 16664.51 397.07 -5179.93 6 2.85 1.3 -179 0
Marche 16664.49 396.56 -5181.13 6 1.88 1.3 -179 0
Marche 16645.5 400.23 -5174.8 6 4.55 1.3 -179 0
Marche 16645.48 399.7 -5176 6 3.6 1.3 -179 0
Marche 16645.46 399.18 -5177.2 6 2.65 1.3 -179 0
Marche 16645.44 398.64 -5178.4 6 1.73 1.3 -179 0
Marche 16629.6 401.18 -5174.52 6 2.65 1.3 -179 0
Marche 16629.58 400.65 -5175.72 6 1.7 1.3 -179 0
Socle 16647 398.57 -5161.27 57.52 7.65 28.9 -179 0
Marche 17058.78 373.25 -5110.8 6 3.3 1.3 -177 0
Marche 17058.72 372.72 -5112 6 2.35 1.3 -177 0
Marche 17058.66 372.2 -5113.19 6 1.4 1.3 -177 0
Socle 17055.54 372.71 -5099.71 44.64 4.58 29.8 -177 0
Marche 16472.9 410.88 -5203.19 6 2.25 1.3 -0.5 0
Marche 16472.89 410.4 -5201.99 6 1.2 1.3 -0.5 0
Socle 16480.38 408.93 -5215.77 43 6.35 27.07 1 0
Marche 16528 406.11 -5204.57 6 1.98 1.3 1 0
Marche 16528.02 405.61 -5203.37 6 0.98 1.3 1 0
Marche 16547.1 405.34 -5204.9 6 3.51 1.3 1 0
Marche 16547.12 404.86 -5203.7 6 2.48 1.3 1 0
Marche 16547.14 404.38 -5202.5 6 1.44 1.3 1 0
Marche 16563 404.99 -5205.18 6 4.23 1.3 1 0
Marche 16563.02 404.5 -5203.98 6 3.2 1.3 1 0
Marche 16563.04 404.01 -5202.78 6 2.18 1.3 1 0
Marche 16563.06 403.53 -5201.58 6 1.15 1.3 1 0
Socle 16545.6 404.32 -5218.43 57.52 5.36 28.9 1 0
Marche 16602.5 401.56 -5209.82 6 2.28 1.3 -2 0
Marche 16602.46 401.08 -5208.62 6 1.25 1.3 -2 0
Socle 16606.7 399.64 -5220.58 44.64 6.32 29.8 -2 0
Marche 16778.29 387.43 -5197.99 6 1.33 1.3 -10 0
Marche 16797.1 387.05 -5194.67 6 2.1 1.3 -10 0
Marche 16796.89 386.57 -5193.49 6 1.05 1.3 -10 0
Marche 16812.76 386.61 -5191.91 6 2.99 1.3 -10 0
Marche 16812.55 386.12 -5190.73 6 1.95 1.3 -10 0
Marche 16812.34 385.64 -5189.55 6 0.93 1.3 -10 0
Socle 16798.21 385.83 -5208.24 57.52 4.34 28.9 -10 0
Marche 16581.7 409.73 -5018.75 6 5.75 1.3 -173 0
Marche 16581.56 409.2 -5019.94 6 4.8 1.3 -173 0
Marche 16581.41 408.65 -5021.13 6 3.9 1.3 -173 0
Marche 16581.26 408.12 -5022.32 6 2.95 1.3 -173 0
Marche 16581.12 407.6 -5023.51 6 2 1.3 -173 0
Marche 16580.97 407.12 -5024.7 6 0.95 1.3 -173 0
Marche 16554.71 411.03 -5015.43 6 3.14 1.3 -173 0
Marche 16554.56 410.52 -5016.62 6 2.17 1.3 -173 0
Marche 16554.41 410 -5017.81 6 1.2 1.3 -173 0
Socle 16568.61 408.95 -5013.77 67 7.5 21.5 -173 0
Marche 16644.68 404.06 -5033.21 6 2.67 1.3 -176.5 0
Marche 16644.6 403.54 -5034.41 6 1.72 1.3 -176.5 0
Socle 16638.08 403.88 -5020.14 43 3.25 27.07 -175 0
Marche 17150.68 370.06 -5068.24 6 3.28 1.3 -171 0
Marche 17150.49 369.55 -5069.42 6 2.3 1.3 -171 0
Marche 17150.3 369.05 -5070.61 6 1.3 1.3 -171 0
Socle 17145.82 369.83 -5054.14 53 3.95 33.07 -171 0
Marche 16571.49 407.03 -5056.66 6 1.74 1.3 10 0
Marche 16590.3 406.34 -5059.97 6 3.13 1.3 10 0
Marche 16590.51 405.86 -5058.79 6 2.07 1.3 10 0
Marche 16590.71 405.38 -5057.61 6 1.05 1.3 10 0
Marche 16605.96 405.95 -5062.74 6 3.9 1.3 10 0
Marche 16606.16 405.43 -5061.55 6 2.95 1.3 10 0
Marche 16606.37 404.93 -5060.37 6 1.93 1.3 10 0
Marche 16606.58 404.44 -5059.19 6 0.91 1.3 10 0
Socle 16586.7 405.54 -5073.1 57.52 4.53 28.9 10 0
Marche 16790.51 390.35 -5064.47 6 2.1 1.3 -2 0
Marche 16790.47 389.85 -5063.27 6 1.1 1.3 -2 0
Marche 16809.6 389.65 -5063.81 6 3.5 1.3 -2 0
Marche 16809.56 389.18 -5062.61 6 2.45 1.3 -2 0
Marche 16809.51 388.71 -5061.41 6 1.38 1.3 -2 0
Marche 16825.49 389.24 -5063.25 6 4.32 1.3 -2 0
Marche 16825.45 388.75 -5062.05 6 3.3 1.3 -2 0
Marche 16825.41 388.26 -5060.85 6 2.28 1.3 -2 0
Marche 16825.36 387.77 -5059.65 6 1.25 1.3 -2 0
Socle 16808.81 388.69 -5077.39 57.52 5.21 28.9 -2 0
Marche 16666.11 404.49 -4679.01 6 2.23 1.3 170 0
Marche 16666.32 403.99 -4680.19 6 1.23 1.3 170 0
Marche 16647.3 404.68 -4682.33 6 1.85 1.3 170 0
Marche 16647.51 404.19 -4683.51 6 0.81 1.3 170 0
Marche 16631.64 404.83 -4685.09 6 1.54 1.3 170 0
Socle 16646.19 403.8 -4668.76 57.52 3.4 28.9 170 0
Marche 16969.39 387.21 -4643.16 6 2.18 1.3 -178 0
Marche 16969.35 386.72 -4644.36 6 1.15 1.3 -178 0
Marche 16950.3 387.39 -4642.49 6 1.82 1.3 -178 0
Marche 16934.41 387.63 -4641.94 6 1.35 1.3 -178 0
Socle 16952.03 386.72 -4628.99 57.52 2.96 28.9 -178 0
Marche 16643.15 405.64 -4717 6 1.93 1.3 -12.5 0
Marche 16642.89 405.11 -4715.83 6 0.98 1.3 -12.5 0
Socle 16653.08 405.2 -4727.75 43 3 27.07 -11 0
Marche 16555 404.52 -4517.68 6 2.75 1.3 178 0
Marche 16555.04 404.04 -4518.88 6 1.71 1.3 178 0
Socle 16550.8 403.23 -4506.92 44.64 5.55 29.8 178 0
Marche 16841.03 387.5 -4529.72 6 1.6 1.3 -168.5 0
Socle 16836.32 386.95 -4515.86 43 2.9 27.07 -167 0
Marche 16520.95 409.38 -4561.18 6 4.05 1.3 -2 0
Marche 16520.91 408.84 -4559.98 6 3.13 1.3 -2 0
Marche 16520.87 408.3 -4558.78 6 2.2 1.3 -2 0
Marche 16520.83 407.74 -4557.58 6 1.32 1.3 -2 0
Marche 16548.14 408.21 -4560.23 6 6.39 1.3 -2 0
Marche 16548.09 407.69 -4559.03 6 5.42 1.3 -2 0
Marche 16548.05 407.18 -4557.83 6 4.45 1.3 -2 0
Marche 16548.01 406.65 -4556.63 6 3.5 1.3 -2 0
Marche 16547.97 406.13 -4555.43 6 2.55 1.3 -2 0
Marche 16547.93 405.6 -4554.23 6 1.6 1.3 -2 0
Socle 16534.66 407.62 -4564.05 67 7.75 21.5 -2 0
Marche 16602.76 403.73 -4552.77 6 2.55 1.3 -3 0
Marche 16602.7 403.15 -4551.57 6 1.7 1.3 -3 0
Socle 16610.44 402.37 -4565.55 53 5.45 33.07 -3 0
Marche 16666.2 398.47 -4549.7 6 3.85 1.3 0 0
Marche 16666.2 397.93 -4548.5 6 2.95 1.3 0 0
Marche 16666.2 397.4 -4547.3 6 2 1.3 0 0
Marche 16666.2 396.88 -4546.1 6 1.05 1.3 0 0
Socle 16670.02 397.8 -4560.6 44.64 5.4 29.8 0 0
Marche 16839.62 389.67 -4566.27 6 3.46 1.3 11 0
Marche 16839.85 389.13 -4565.09 6 2.54 1.3 11 0
Marche 16840.08 388.58 -4563.91 6 1.64 1.3 11 0
Socle 16841.29 389.12 -4577.7 44.64 4.75 29.8 11 0
Marche 16487.44 404.43 -4389.94 6 4.34 1.3 168 0
Marche 16487.68 403.95 -4391.11 6 3.3 1.3 168 0
Marche 16487.93 403.48 -4392.28 6 2.25 1.3 168 0
Marche 16488.18 402.94 -4393.46 6 1.33 1.3 168 0
Marche 16460.83 405.55 -4395.59 6 2.1 1.3 168 0
Marche 16461.08 405.06 -4396.77 6 1.08 1.3 168 0
Socle 16473.44 403.6 -4389.49 67 6.2 21.5 168 0
Marche 16505.68 403.13 -4428.46 6 2.35 1.3 -12 0
Marche 16505.43 402.61 -4427.28 6 1.38 1.3 -12 0
Socle 16515.26 401.57 -4439.88 53 5.65 33.07 -12 0
Marche 16601.87 386.35 -4222.11 6 2.1 1.3 -174 0
Marche 16601.74 385.86 -4223.3 6 1.07 1.3 -174 0
Socle 16596.28 386.02 -4208.28 53 2.95 33.07 -174 0
Marche 16640.03 385.21 -4264.72 6 1.77 1.3 13.5 0
Socle 16644.25 384.68 -4278.73 43 3.04 27.07 15 0
Marche 16940.49 387.91 -4798.57 6 1.78 1.3 -10.5 0
Socle 16950.05 387.68 -4809.65 43 2.45 27.07 -9 0
Marche 16717.29 399.46 -4613.28 6 5.47 1.3 119 0
Marche 16718.34 398.95 -4613.86 6 4.5 1.3 119 0
Marche 16719.39 398.41 -4614.44 6 3.57 1.3 119 0
Marche 16720.44 397.9 -4615.03 6 2.6 1.3 119 0
Marche 16721.49 397.39 -4615.61 6 1.62 1.3 119 0
Marche 16704.11 400.78 -4637.07 6 2.85 1.3 119 0
Marche 16705.16 400.24 -4637.65 6 1.93 1.3 119 0
Marche 16706.21 399.67 -4638.23 6 1.05 1.3 119 0
Socle 16707.77 398.75 -4623.55 67 7.1 21.5 119 0
Marche 16661.5 401.1 -5084.9 6 2.4 1.3 90 0
Marche 16662.7 400.54 -5084.9 6 1.53 1.3 90 0
Marche 16661.5 400.35 -5112.1 6 3.9 1.3 90 0
Marche 16662.7 399.81 -5112.1 6 2.97 1.3 90 0
Marche 16663.9 399.27 -5112.1 6 2.05 1.3 90 0
Marche 16665.1 398.74 -5112.1 6 1.13 1.3 90 0
Socle 16658.15 399.87 -5098.5 67 5.06 21.5 90 0
Marche 17237.38 365.85 -4951.46 6 3.5 1.3 10 0
Marche 17237.59 365.32 -4950.28 6 2.55 1.3 10 0
Marche 17237.8 364.79 -4949.1 6 1.62 1.3 10 0
Marche 17264.17 364.98 -4956.19 6 5.25 1.3 10 0
Marche 17264.38 364.41 -4955 6 4.37 1.3 10 0
Marche 17264.59 363.86 -4953.82 6 3.48 1.3 10 0
Marche 17264.8 363.33 -4952.64 6 2.54 1.3 10 0
Marche 17265 362.78 -4951.46 6 1.64 1.3 10 0
Socle 17250.2 364.24 -4957.12 67 6.93 21.5 10 0
Marche 17273.77 366.35 -4913.65 6 8.1 1.3 -171 0
Marche 17273.58 365.64 -4914.83 6 7.53 1.3 -171 0
Marche 17273.39 364.71 -4916.02 6 7.38 1.3 -171 0
Marche 17273.2 364 -4917.2 6 6.8 1.3 -171 0
Marche 17273.01 363.29 -4918.39 6 6.23 1.3 -171 0
Marche 17272.83 362.55 -4919.57 6 5.7 1.3 -171 0
Marche 17272.64 361.81 -4920.76 6 5.17 1.3 -171 0
Marche 17272.45 360.99 -4921.94 6 4.81 1.3 -171 0
Marche 17272.26 360.41 -4923.13 6 3.98 1.3 -171 0
Marche 17272.08 359.83 -4924.31 6 3.14 1.3 -171 0
Marche 17271.89 359.3 -4925.5 6 2.2 1.3 -171 0
Marche 17271.7 358.83 -4926.68 6 1.15 1.3 -171 0
Marche 17254.9 367.36 -4910.66 6 6.07 1.3 -171 0
Marche 17254.71 366.75 -4911.84 6 5.3 1.3 -171 0
Marche 17254.53 366.02 -4913.03 6 4.75 1.3 -171 0
Marche 17254.34 365.26 -4914.21 6 4.28 1.3 -171 0
Marche 17254.15 364.5 -4915.4 6 3.8 1.3 -171 0
Marche 17253.96 363.76 -4916.58 6 3.28 1.3 -171 0
Marche 17253.77 363 -4917.77 6 2.8 1.3 -171 0
Marche 17253.59 362.31 -4918.95 6 2.17 1.3 -171 0
Marche 17253.4 361.44 -4920.14 6 1.92 1.3 -171 0
Marche 17253.21 360.75 -4921.33 6 1.3 1.3 -171 0
Marche 17239.2 368.08 -4908.17 6 4.65 1.3 -171 0
Marche 17239.01 367.56 -4909.36 6 3.67 1.3 -171 0
Marche 17238.82 366.88 -4910.54 6 3.04 1.3 -171 0
Marche 17238.63 366.19 -4911.73 6 2.41 1.3 -171 0
Marche 17238.45 365.51 -4912.91 6 1.78 1.3 -171 0
Marche 17238.26 364.58 -4914.1 6 1.63 1.3 -171 0
Socle 17258.27 365.53 -4897.47 57.52 9.55 28.9 -171 0
]], function(v)
	local s = STYLES[v[1]]
	local n = {}
	for i = 2, 10 do
		n[i] = tonumber(v[i]) or 0
	end
	local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		* CFrame.Angles(math.rad(n[9]), 0, math.rad(n[10]))
	local p = piece(ouvrages, "crx_" .. v[1], Vector3.new(n[5], n[6], n[7]), cadre, s[1], s[2])
	p.CanCollide = s[3]
	if not s[3] then
		p.CanQuery, p.CastShadow = false, false
	end
end)
-- Rails couchés sur la pente et wagonnets : « nom x y z lacet pente ».
local voie = dossier("crx_voie")
lire([[
rail_droit 16363.41 428.82 -4800.53 92.68 5.09
rail_droit 16387.22 426.47 -4801.65 92.68 6.39
rail_droit 16411.04 423.85 -4802.77 92.68 5.03
rail_droit 16434.85 422.23 -4803.88 92.68 2.61
rail_droit 16458.67 421.09 -4805 92.68 2.92
rail_droit 16482.4 419.81 -4806.89 96.58 3.3
rail_droit 16505.98 418.15 -4810.16 99.09 5.65
rail_droit 16529.51 415.32 -4813.92 99.09 6.82
rail_droit 16553.04 412.97 -4817.69 99.09 4.47
rail_droit 16576.57 410.96 -4821.13 97.47 4.91
rail_droit 16600.11 408.93 -4823.55 94.4 4.72
wagonnet_plein 16411.04 424.75 -4802.77 92.68 5.03
wagonnet_vide 16505.98 419.05 -4810.16 99.09 5.65
wagonnet_plein 16600.11 409.82 -4823.55 94.4 4.72
]], function(v)
	local source = game.ServerStorage.ModelesCruxmont:FindFirstChild(v[1])
	if not source then
		rapport ..= " ; absent de la bibliothèque : " .. v[1]
		return
	end
	local m = source:Clone()
	local solide = string.sub(v[1], 1, 4) ~= "rail"
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") then
			q.Anchored = true
			if not solide then
				q.CanCollide = false
			end
		end
	end
	m.WorldPivot = CFrame.identity
	m:PivotTo(CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4]))
		* CFrame.Angles(0, math.rad(tonumber(v[5])), 0) * CFrame.Angles(math.rad(tonumber(v[6])), 0, 0))
	m.Parent = voie
end)
-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = game.ServerStorage.ModelesCruxmont, dossier("crx_arbres")
local absents = {}
lire([[
pin_sylvestre_droit 17022.1 366.3 -5487.2 225 0.95 1.33
pin_sylvestre_droit 16213.0 419.8 -4261.6 10 0.97 1.36
pin_sylvestre_droit 16630.3 403.2 -4631.7 130 1.1 1.54
pin_sylvestre_droit 16893.8 378.8 -4289.3 50 1.21 1.69
pin_sylvestre_droit 17096.2 380.8 -4789.9 125 1.16 1.62
pin_sylvestre_droit 17283.8 362.9 -5106.7 255 1.25 1.75
pin_sylvestre_droit 16970.4 369.2 -5420.2 245 1.12 1.57
pin_sylvestre_droit 17286.3 369.3 -4797.1 285 1.2 1.68
pin_sylvestre_droit 16192.8 432.7 -5165.9 355 0.9 1.26
pin_sylvestre_droit 17092.0 364.7 -5352.8 270 1.14 1.60
pin_sylvestre_droit 17070.7 378.0 -4367.3 75 1.07 1.50
pin_sylvestre_droit 16674.3 400.8 -5037.6 295 1.24 1.74
pin_sylvestre_droit 16626.1 398.3 -4514.9 340 1.1 1.54
pin_sylvestre_droit 16796.1 378.1 -5507.6 205 1.13 1.58
pin_sylvestre_droit 16247.4 415.6 -4234.5 245 1.1 1.54
pin_sylvestre_droit 17274.0 366.4 -5041.1 55 0.86 1.20
pin_sylvestre_droit 17220.3 366.3 -5268.9 45 0.98 1.37
pin_sylvestre_droit 16578.6 398.3 -4468.8 325 1.02 1.43
pin_sylvestre_droit 17114.9 364.1 -5332.2 240 1.15 1.61
pin_sylvestre_droit 16839.0 375.3 -5497.6 150 1.21 1.69
pin_sylvestre_droit 17010.9 385.6 -4192.6 200 1.04 1.46
pin_sylvestre_droit 16246.2 412.7 -4193.0 355 0.96 1.34
pin_sylvestre_droit 16997.6 386.9 -4151.3 260 1.04 1.46
pin_sylvestre_droit 16456.3 406.6 -4455.5 90 1.02 1.43
pin_sylvestre_droit 16660.4 404.7 -4755.6 340 1.25 1.75
pin_sylvestre_droit 16359.6 428.3 -4769.1 200 1.1 1.54
pin_sylvestre_droit 16532.1 390.2 -4113.9 325 1.02 1.43
pin_sylvestre_droit 16694.2 385.6 -4396.9 105 1.01 1.41
pin_sylvestre_droit 16499.2 395.3 -5518.4 20 0.88 1.23
pin_sylvestre_droit 16270.2 413.6 -5457.8 355 1.07 1.50
pin_sylvestre_droit 16736.2 390.2 -4508.1 255 1.18 1.65
pin_sylvestre_droit 17066.7 381.6 -4296.6 185 1.02 1.43
pin_sylvestre_droit 17238.1 363.2 -5215.2 220 0.99 1.39
pin_sylvestre_droit 17088.4 381.0 -4818.4 160 1.07 1.50
pin_sylvestre_droit 16203.8 430.0 -5221.3 155 1.1 1.54
pin_sylvestre_droit 16123.6 440.2 -5027.9 130 1.02 1.43
pin_sylvestre_droit 16427.0 401.5 -4250.1 70 1.02 1.43
pin_sylvestre_droit 16451.9 410.1 -4503.9 105 1.09 1.53
pin_sylvestre_droit 16443.1 398.7 -4228.9 295 0.92 1.29
pin_sylvestre_droit 16109.5 442.3 -4617.0 75 1.22 1.71
pin_sylvestre_droit 16981.2 377.6 -4402.1 70 0.97 1.36
pin_sylvestre_droit 17061.3 384.1 -4247.0 235 1.05 1.47
pin_sylvestre_droit 17149.6 376.9 -4382.5 235 0.96 1.34
pin_sylvestre_droit 16358.9 401.7 -4117.2 25 1.22 1.71
pin_sylvestre_droit 16375.1 420.0 -5154.1 195 1.1 1.54
pin_sylvestre_droit 17075.2 387.3 -4148.8 185 1.15 1.61
pin_sylvestre_droit 16890.1 378.0 -4369.6 290 1.08 1.51
pin_sylvestre_droit 16103.5 437.9 -5204.6 280 1.12 1.57
pin_sylvestre_droit 16345.1 413.2 -5366.4 310 1.18 1.65
pin_sylvestre_tordu 17224.3 367.8 -4994.9 260 0.96 1.34
pin_sylvestre_tordu 16214.0 436.8 -4987.5 20 1.2 1.68
pin_sylvestre_tordu 16346.3 406.8 -5472.8 335 1.17 1.64
pin_sylvestre_tordu 16276.0 421.2 -5307.2 260 1.2 1.68
pin_sylvestre_tordu 16336.3 405.2 -5514.1 295 1.16 1.62
pin_sylvestre_tordu 16904.6 386.9 -4934.8 110 0.89 1.25
pin_sylvestre_tordu 16555.3 397.7 -5408.6 85 0.95 1.33
pin_sylvestre_tordu 17146.0 375.4 -4426.3 350 1.13 1.58
pin_sylvestre_tordu 16124.4 438.2 -4479.2 125 1.16 1.62
pin_sylvestre_tordu 16551.4 394.6 -5466.5 200 0.88 1.23
pin_sylvestre_tordu 16814.7 376.9 -5480.4 250 1.02 1.43
pin_sylvestre_tordu 16400.8 397.4 -4106.4 330 0.96 1.34
pin_sylvestre_tordu 16457.4 399.1 -4273.3 315 1.19 1.67
pin_sylvestre_tordu 16218.4 426.2 -5264.7 275 1.21 1.69
pin_sylvestre_tordu 17005.0 385.4 -4734.4 45 1.15 1.61
pin_sylvestre_tordu 16131.6 442.0 -4659.1 185 1.03 1.44
pin_sylvestre_tordu 16111.3 440.9 -4997.5 160 0.94 1.32
pin_sylvestre_tordu 16187.3 421.3 -4274.1 75 0.91 1.27
pin_sylvestre_tordu 16928.7 370.0 -5502.8 250 0.96 1.34
pin_sylvestre_tordu 16719.0 385.7 -4128.6 160 1.24 1.74
pin_sylvestre_tordu 17296.9 369.3 -4585.5 155 0.89 1.25
pin_sylvestre_tordu 16225.2 422.7 -5326.2 70 0.89 1.25
pin_sylvestre_tordu 17054.9 366.8 -5342.0 65 1.22 1.71
pin_sylvestre_tordu 17265.7 371.1 -4743.5 290 1 1.40
pin_sylvestre_tordu 16523.6 398.9 -4381.6 5 0.97 1.36
pin_sylvestre_tordu 16183.6 427.9 -5295.8 85 1.12 1.57
pin_sylvestre_tordu 17015.1 389.4 -4112.6 305 1.13 1.58
pin_sylvestre_tordu 16264.9 422.8 -5281.6 60 1 1.40
pin_sylvestre_tordu 16111.7 442.4 -4915.6 90 1.23 1.72
pin_sylvestre_tordu 17111.1 379.8 -4699.1 85 1.18 1.65
pin_sylvestre_tordu 17101.1 376.1 -4409.9 135 1.02 1.43
pin_sylvestre_tordu 16955.6 378.8 -4305.9 0 1.04 1.46
pin_sylvestre_tordu 16747.0 386.4 -4100.5 155 0.92 1.29
pin_sylvestre_tordu 16101.6 444.6 -4752.2 275 1.14 1.60
pin_sylvestre_tordu 16127.4 437.2 -5175.6 95 1.25 1.75
pin_sylvestre_tordu 16124.1 435.4 -4419.7 155 1.16 1.62
pin_sylvestre_tordu 16248.7 421.0 -4354.6 190 1.22 1.71
pin_sylvestre_tordu 16606.4 386.3 -4155.6 60 1.09 1.53
pin_sylvestre_tordu 17065.3 376.2 -4416.9 180 1.15 1.61
pin_sylvestre_tordu 16412.8 403.6 -4299.6 55 1.03 1.44
pin_sylvestre_tordu 17273.8 370.3 -4655.3 165 1 1.40
pin_sylvestre_tordu 16250.3 420.4 -5370.0 350 1.13 1.58
pin_sylvestre_tordu 16450.5 394.3 -4157.4 170 1.1 1.54
pin_sylvestre_tordu 16614.9 396.7 -5267.4 235 1.12 1.57
pin_sylvestre_tordu 17273.3 370.8 -4716.0 240 1.17 1.64
pin_sylvestre_tordu 17243.9 367.1 -5047.8 330 0.9 1.26
pin_sylvestre_tordu 17142.7 381.3 -4296.2 185 1.1 1.54
pin_sylvestre_tordu 16808.7 386.8 -5108.4 200 0.88 1.23
pin_sylvestre_tordu 16910.6 389.9 -4773.2 320 0.99 1.39
pin_sylvestre_tordu 16169.8 438.2 -5008.3 300 1.12 1.57
pin_sylvestre_tordu 16778.8 385.6 -4131.8 5 1.19 1.67
pin_sylvestre_tordu 16392.7 404.4 -5468.7 315 1.08 1.51
pin_sylvestre_tordu 17101.2 385.9 -4190.5 45 0.99 1.39
pin_sylvestre_tordu 16295.8 413.2 -4278.4 160 1.15 1.61
pin_sylvestre_tordu 16869.1 385.9 -4539.2 160 1.24 1.74
pin_sylvestre_tordu 17096.7 382.4 -4278.7 50 0.87 1.22
pin_sylvestre_tordu 17211.7 376.6 -4380.6 235 1.2 1.68
pin_sylvestre_tordu 16085.5 445.1 -4802.9 235 1.24 1.74
pin_sylvestre_tordu 17048.5 385.3 -4202.1 55 1.24 1.74
pin_sylvestre_tordu 16450.8 403.6 -4361.2 100 1.03 1.44
pin_sylvestre_tordu 17016.1 377.9 -4436.1 215 0.92 1.29
pin_sylvestre_tordu 16201.0 423.4 -4339.2 0 1.05 1.47
cedre_jeune 16787.3 396.2 -4698.0 340 0.92 1.29
cedre_jeune 16437.0 402.4 -4310.8 65 1.03 1.44
cedre_jeune 16256.0 417.7 -4287.3 240 1.16 1.62
cedre_jeune 16337.7 404.3 -4187.2 205 1.09 1.53
cedre_jeune 16413.3 406.8 -5390.3 175 1.18 1.65
cedre_jeune 16182.8 426.4 -4361.2 225 0.92 1.29
cedre_jeune 16576.6 404.7 -5111.6 220 0.85 1.19
cedre_jeune 17287.5 369.6 -4496.4 105 0.95 1.33
cedre_jeune 16177.0 430.0 -4412.3 195 1.23 1.72
cedre_jeune 17064.7 365.8 -5401.5 155 1.2 1.68
cedre_jeune 16462.3 402.8 -5426.8 115 1.05 1.47
cedre_jeune 16858.8 386.8 -5018.0 295 0.85 1.19
cedre_jeune 16941.1 370.2 -5396.8 195 0.9 1.26
cedre_jeune 16673.0 400.4 -4608.8 330 1.07 1.50
cedre_jeune 16378.8 420.4 -5127.1 110 0.94 1.32
cedre_jeune 16384.9 407.1 -5424.6 110 1.01 1.41
cedre_jeune 16106.5 441.2 -4577.6 180 0.96 1.34
cedre_jeune 17215.7 372.2 -4472.2 80 1.04 1.46
cedre_jeune 16931.1 386.3 -4925.3 60 0.86 1.20
cedre_jeune 16377.0 405.2 -4261.4 270 1.16 1.62
cedre_jeune 16373.9 410.3 -5382.6 170 1.13 1.58
cedre_jeune 16081.5 441.0 -5064.0 265 0.88 1.23
cedre_jeune 16169.1 432.3 -5210.8 235 1.08 1.51
cedre_jeune 16427.1 420.1 -5026.6 190 1.07 1.50
cedre_jeune 16881.4 381.7 -5185.6 320 0.94 1.32
cedre_jeune 17209.1 374.1 -4439.0 100 1.18 1.65
cedre_jeune 16328.3 407.7 -4247.2 330 1.04 1.46
conifere_mort 16969.4 369.3 -5368.5 170 0.99 1.39
conifere_mort 17105.7 364.8 -5385.1 255 1.14 1.60
conifere_mort 17254.9 363.2 -5139.6 135 0.96 1.34
conifere_mort 17171.5 377.7 -4356.9 240 1.17 1.64
conifere_mort 17190.2 368.7 -5003.8 200 1.02 1.43
conifere_mort 16423.0 403.3 -5460.4 310 1.18 1.65
conifere_mort 17221.1 371.5 -4498.6 80 1.03 1.44
conifere_mort 16195.6 436.5 -5034.9 285 1 1.40
conifere_mort 16511.9 403.8 -4476.6 245 1.03 1.44
conifere_mort 16215.3 422.3 -5370.2 115 1.06 1.48
conifere_mort 16867.6 373.8 -5476.9 160 1 1.40
conifere_mort 16396.4 400.2 -4179.9 90 1.15 1.61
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
-- Repères des services, des habitants et de l'histoire : points invisibles.
local reperes = dossier("crx_reperes")
lire([[
service_coffre 16724.07 402.3 -4838.02 -71.57
service_marche 16719.67 402.35 -4848.15 -71.57
service_passeur 16680.03 403.7 -4826 101.31
service_poste 16700.46 403 -4878.05 0
porte_porte_fermee 16316 437.7 -4800 90
porte_maitre 16600 413.8 -4912 0
porte_halle 16738.25 403.7 -4768.93 -130
porte_auberge 16837.84 396.3 -4760.8 -115
porte_hospice 16904.72 392.5 -4701.7 -77
porte_garde 16636.5 408.3 -4874.58 106
porte_ecurie 16737.36 400.6 -4943.11 -28
habitant_Fondeuse_Oda 16700 403.3 -4860 0
habitant_Chef_de_fosse_Barrak 16420 422.9 -4776 0
habitant_Intendante_Moire 16714 403.1 -4796 0
habitant_Muletier_Horn 16736 400.9 -4902 0
habitant_tavernier_de_la_Tablée 16762 400.12 -4800 0
habitant_baigneuse 16790 395.75 -4660 0
habitant_guetteur 16668 403.92 -4905 0
habitant_accordeur_de_carillons 16560 412.3 -4822 0
cruxmont_habitant 16700 403.3 -4860 0
galerie_muree 16299 437.7 -4835 0
arrivee 16690 402.25 -4930 0
]], function(v)
	local p = piece(reperes, v[1], Vector3.one,
		CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4])) * CFrame.Angles(0, math.rad(tonumber(v[5])), 0),
		Color3.new(1, 1, 0), Enum.Material.SmoothPlastic)
	p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
end)
for nom in absents do
	rapport ..= "arbre absent de la bibliothèque : " .. nom
end
return rapport
