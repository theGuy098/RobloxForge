-- Écrit par tools/carte/cantelame_ville.py : ne pas retoucher à la main. Aucun terrain modifié (sol=garder).
-- En Edit, après la Fabrique (bib = "ModelesCantelame"). Relançable : remplace seulement ce qu'il a posé lui-même.
-- Pour tout retirer : détruire Workspace.Carte.Cantelame (attribut cnt = true). Rien d'autre n'est touché.
local function lire(t, f)
	for ligne in string.gmatch(t, "[^\n]+") do
		f(string.split(ligne, " "))
	end
end
local Carte = workspace:FindFirstChild("Carte")
local vieux = Carte and Carte:FindFirstChild("Cantelame")
if vieux then
	if vieux:GetAttribute("cnt") then
		vieux:Destroy()
	else -- un dossier du même nom posé par quelqu'un d'autre : mis de côté, jamais effacé
		local cote = game.ServerStorage:FindFirstChild("cnt_anciens") or Instance.new("Folder")
		cote.Name, cote.Parent = "cnt_anciens", game.ServerStorage
		vieux.Parent = cote
	end
end
-- Le dossier est marqué avant la pose : un essai interrompu se relance sans rien mettre de côté.
Carte = Carte or Instance.new("Folder")
Carte.Name, Carte.Parent = "Carte", workspace
local neuf = Instance.new("Folder")
neuf.Name = "Cantelame"
neuf:SetAttribute("cnt", true)
neuf.Parent = Carte
local Poseur = game.ServerStorage._Outils_carte.Poseur
local rapport = ""
for _, poses in { [[
tour_de_midi -1478.0 20478.0 2 y=44.2 sol=garder cle=cnt_1
porte_du_pont -1672.0 20192.0 231 y=39.7 sol=garder cle=cnt_2
citerne_aux_marches -1487.7 20194.7 40 y=36.7 sol=garder cle=cnt_3
souk_des_lentilles -1578.3 20395.1 62 y=38.9 sol=garder cle=cnt_4
caravanserail_cantelame -1605.3 20298.3 101 y=33.3 sol=garder cle=cnt_5
atelier_mina -1384.3 20515.1 191 y=51.4 sol=garder cle=cnt_6
comptoir_de_l_eau -1446.3 20338.7 289 y=39.4 sol=garder cle=cnt_7
forge_cantelame -1270.3 20345.7 54 y=49.9 sol=garder cle=cnt_8
parc_des_dromadaires -1283.9 20119.7 212 y=36.2 sol=garder cle=cnt_9
maison_des_ombres -1702.4 20423.7 147 y=37.0 sol=garder cle=cnt_10
porte_des_dunes -1500.0 20770.0 186 y=52.4 sol=garder cle=cnt_11
maison_de_la_huitieme_heure -1310.0 20578.9 243 y=58.0 sol=garder cle=cnt_12
cantelame_maison_terrasse -1437.5 20626.3 44 y=51.9 sol=garder cle=cnt_13
cantelame_maison_porteur -1395.5 20623.5 314 y=54.6 sol=garder cle=cnt_14
cantelame_maison_angle -1407.0 20677.4 202 y=54.7 sol=garder cle=cnt_15
cantelame_maison_graveur -1675.0 20604.6 163 y=41.9 sol=garder cle=cnt_16
cantelame_maison_tour -1701.0 20576.3 91 y=40.5 sol=garder cle=cnt_17
cantelame_maison_verrier -1651.6 20551.4 327 y=41.6 sol=garder cle=cnt_18
cantelame_maison_colombier -1176.2 20217.7 55 y=44.7 sol=garder cle=cnt_19
cantelame_maison_ecrasee -1132.7 20205.6 326 y=45.3 sol=garder cle=cnt_20
cantelame_maison_moucharabieh -1173.6 20603.2 96 y=67.7 sol=garder cle=cnt_21
cantelame_maison_arcade -1119.5 20581.7 302 y=68.8 sol=garder cle=cnt_22
cantelame_maison_badgir -1486.1 20137.5 125 y=38.6 sol=garder cle=cnt_23
cantelame_maison_arcade -1467.2 20091.1 10 y=39.1 sol=garder cle=cnt_24
cantelame_maison_terrasse -1428.6 20120.5 280 y=38.2 sol=garder cle=cnt_25
cantelame_maison_moucharabieh -1174.1 20143.4 187 y=40.8 sol=garder cle=cnt_26
cantelame_maison_verrier -1213.3 20117.8 96 y=37.2 sol=garder cle=cnt_27
cantelame_maison_colombier -1180.9 20085.8 2 y=36.1 sol=garder cle=cnt_28
cantelame_maison_arcade -1079.3 20420.4 131 y=62.5 sol=garder cle=cnt_29
cantelame_maison_porteur -1064.7 20376.2 22 y=59.4 sol=garder cle=cnt_30
cantelame_maison_badgir -1027.3 20381.5 312 y=60.7 sol=garder cle=cnt_31
cantelame_maison_tour -1626.9 20669.0 77 y=43.9 sol=garder cle=cnt_32
cantelame_maison_badgir -1596.7 20642.7 358 y=44.1 sol=garder cle=cnt_33
cantelame_maison_graveur -1581.3 20697.9 224 y=45.2 sol=garder cle=cnt_34
cantelame_maison_verrier -1816.7 20585.1 68 y=38.4 sol=garder cle=cnt_35
cantelame_maison_arcade -1764.5 20575.6 309 y=39.1 sol=garder cle=cnt_36
cantelame_maison_colombier -1771.6 20622.1 222 y=39.0 sol=garder cle=cnt_37
cantelame_maison_terrasse -1304.4 20712.2 168 y=62.8 sol=garder cle=cnt_38
cantelame_maison_ecrasee -1313.1 20652.1 27 y=61.6 sol=garder cle=cnt_39
cantelame_maison_moucharabieh -1268.9 20666.7 298 y=64.9 sol=garder cle=cnt_40
cantelame_maison_tour -1884.3 20526.9 153 y=36.0 sol=garder cle=cnt_41
cantelame_maison_colombier -1884.7 20483.2 23 y=35.1 sol=garder cle=cnt_42
cantelame_maison_badgir -1811.1 20465.7 91 y=36.0 sol=garder cle=cnt_43
cantelame_maison_porteur -1773.3 20439.9 344 y=35.8 sol=garder cle=cnt_44
cantelame_maison_graveur -1694.9 20319.4 11 y=35.8 sol=garder cle=cnt_45
cantelame_maison_porteur -1664.7 20347.4 268 y=34.2 sol=garder cle=cnt_46
cantelame_maison_graveur -1119.7 20155.3 27 y=42.7 sol=garder cle=cnt_47
cantelame_maison_tour -1297.6 20621.6 146 y=61.1 sol=garder cle=cnt_48
cantelame_maison_arcade -1274.7 20580.0 341 y=61.3 sol=garder cle=cnt_49
cantelame_maison_tour -1570.2 20597.9 126 y=44.0 sol=garder cle=cnt_50
cantelame_maison_angle -1547.5 20554.2 352 y=44.0 sol=garder cle=cnt_51
cantelame_echoppe -1590.5 20492.9 171 y=40.8 sol=garder cle=cnt_52
cantelame_maison_graveur -1658.0 20494.4 203 y=39.6 sol=garder cle=cnt_53
cantelame_echoppe -1715.8 20514.1 193 y=39.2 sol=garder cle=cnt_54
cantelame_maison_double -1751.9 20522.9 185 y=39.0 sol=garder cle=cnt_55
cantelame_maison_terrasse -1810.0 20518.6 155 y=37.5 sol=garder cle=cnt_56
cantelame_echoppe -1830.8 20500.8 149 y=36.5 sol=garder cle=cnt_57
cantelame_maison_moucharabieh -1908.2 20496.7 204 y=34.8 sol=garder cle=cnt_58
cantelame_maison_tour -1592.1 20458.8 350 y=39.6 sol=garder cle=cnt_59
cantelame_maison_moucharabieh -1620.2 20451.1 348 y=39.1 sol=garder cle=cnt_60
cantelame_maison_double -1663.9 20454.9 17 y=38.6 sol=garder cle=cnt_61
cantelame_maison_moucharabieh -1736.2 20480.8 6 y=38.2 sol=garder cle=cnt_62
cantelame_maison_tour -1764.4 20485.3 5 y=37.9 sol=garder cle=cnt_63
cantelame_maison_cour -1854.4 20437.9 341 y=35.0 sol=garder cle=cnt_64
cantelame_maison_terrasse -1920.7 20457.8 24 y=34.1 sol=garder cle=cnt_65
cantelame_maison_ecrasee -1729.5 20388.8 136 y=34.7 sol=garder cle=cnt_66
cantelame_maison_colombier -1779.8 20372.9 194 y=33.9 sol=garder cle=cnt_67
cantelame_maison_double -1821.3 20380.0 170 y=34.7 sol=garder cle=cnt_68
cantelame_maison_verrier -1863.3 20359.5 145 y=35.8 sol=garder cle=cnt_69
cantelame_maison_verrier -1640.0 20404.6 335 y=36.9 sol=garder cle=cnt_70
cantelame_maison_terrasse -1754.9 20329.7 359 y=36.7 sol=garder cle=cnt_71
cantelame_maison_arcade -1804.0 20338.4 10 y=35.9 sol=garder cle=cnt_72
cantelame_maison_porteur -1842.8 20326.4 327 y=36.9 sol=garder cle=cnt_73
cantelame_echoppe -1541.2 20354.4 100 y=35.9 sol=garder cle=cnt_74
cantelame_maison_marchand -1501.5 20358.3 283 y=36.5 sol=garder cle=cnt_75
cantelame_maison_double -1530.1 20313.2 321 y=35.2 sol=garder cle=cnt_76
cantelame_echoppe -1472.7 20246.8 113 y=34.5 sol=garder cle=cnt_77
cantelame_maison_colombier -1456.2 20301.8 240 y=36.5 sol=garder cle=cnt_78
cantelame_maison_badgir -1438.7 20276.1 241 y=36.4 sol=garder cle=cnt_79
cantelame_maison_double -1323.5 20398.0 27 y=49.5 sol=garder cle=cnt_80
cantelame_maison_badgir -1289.5 20376.8 43 y=50.1 sol=garder cle=cnt_81
cantelame_maison_cour -1195.0 20320.2 355 y=52.7 sol=garder cle=cnt_82
cantelame_maison_marchand -1358.6 20455.1 195 y=47.8 sol=garder cle=cnt_83
cantelame_maison_verrier -1322.0 20442.4 202 y=52.2 sol=garder cle=cnt_84
cantelame_maison_cour -1285.3 20428.8 206 y=54.0 sol=garder cle=cnt_85
cantelame_maison_angle -1253.5 20400.2 229 y=53.9 sol=garder cle=cnt_86
cantelame_maison_double -1212.9 20364.3 176 y=54.4 sol=garder cle=cnt_87
cantelame_maison_moucharabieh -1157.5 20362.5 197 y=55.5 sol=garder cle=cnt_88
cantelame_maison_terrasse -1127.6 20347.8 213 y=55.5 sol=garder cle=cnt_89
cantelame_echoppe -1312.5 20466.1 12 y=53.0 sol=garder cle=cnt_90
cantelame_echoppe -1205.0 20478.4 328 y=60.2 sol=garder cle=cnt_91
cantelame_maison_angle -1176.7 20482.6 347 y=62.2 sol=garder cle=cnt_92
cantelame_maison_colombier -1123.7 20488.8 6 y=64.4 sol=garder cle=cnt_93
cantelame_echoppe -1097.6 20487.0 11 y=64.7 sol=garder cle=cnt_94
cantelame_maison_tour -1072.3 20478.4 11 y=64.6 sol=garder cle=cnt_95
cantelame_maison_angle -1336.1 20505.4 177 y=53.2 sol=garder cle=cnt_96
cantelame_maison_porteur -1304.6 20498.5 192 y=54.4 sol=garder cle=cnt_97
cantelame_maison_colombier -1279.8 20491.6 193 y=55.6 sol=garder cle=cnt_98
cantelame_maison_moucharabieh -1246.6 20496.1 153 y=58.3 sol=garder cle=cnt_99
cantelame_maison_marchand -1209.8 20520.0 153 y=61.5 sol=garder cle=cnt_100
cantelame_maison_porteur -1160.6 20525.9 177 y=65.1 sol=garder cle=cnt_101
cantelame_maison_marchand -1083.9 20522.4 192 y=65.8 sol=garder cle=cnt_102
cantelame_echoppe -1613.5 20244.6 147 y=37.2 sol=garder cle=cnt_103
cantelame_maison_badgir -1638.1 20236.4 151 y=38.1 sol=garder cle=cnt_104
cantelame_maison_arcade -1534.8 20254.0 324 y=35.5 sol=garder cle=cnt_105
cantelame_maison_terrasse -1563.0 20235.1 328 y=36.6 sol=garder cle=cnt_106
cantelame_maison_graveur -1607.7 20206.2 326 y=38.4 sol=garder cle=cnt_107
cantelame_maison_graveur -1434.8 20207.5 53 y=35.0 sol=garder cle=cnt_108
cantelame_maison_colombier -1419.2 20186.5 54 y=35.5 sol=garder cle=cnt_109
cantelame_echoppe -1390.3 20157.8 46 y=35.7 sol=garder cle=cnt_110
cantelame_maison_angle -1376.1 20131.1 46 y=37.0 sol=garder cle=cnt_111
cantelame_maison_cour -1352.5 20102.0 40 y=37.5 sol=garder cle=cnt_112
cantelame_maison_angle -1286.2 20060.3 30 y=38.2 sol=garder cle=cnt_113
cantelame_maison_cour -1259.9 20032.3 52 y=39.0 sol=garder cle=cnt_114
cantelame_maison_verrier -1391.0 20213.5 232 y=35.1 sol=garder cle=cnt_115
cantelame_maison_moucharabieh -1369.1 20188.2 231 y=35.3 sol=garder cle=cnt_116
cantelame_maison_arcade -1346.8 20161.0 227 y=35.5 sol=garder cle=cnt_117
cantelame_maison_graveur -1248.9 20082.6 218 y=36.2 sol=garder cle=cnt_118
cantelame_maison_terrasse -1219.5 20053.4 229 y=36.4 sol=garder cle=cnt_119
cantelame_maison_badgir -1467.7 20533.2 251 y=46.4 sol=garder cle=cnt_120
cantelame_maison_graveur -1478.3 20559.6 253 y=47.0 sol=garder cle=cnt_121
cantelame_maison_cour -1481.9 20594.4 259 y=48.5 sol=garder cle=cnt_122
cantelame_maison_moucharabieh -1486.0 20630.8 276 y=49.4 sol=garder cle=cnt_123
cantelame_maison_moucharabieh -1507.3 20517.5 69 y=44.7 sol=garder cle=cnt_124
cantelame_maison_porteur -1514.0 20547.2 73 y=44.8 sol=garder cle=cnt_125
cantelame_maison_ecrasee -1527.5 20643.5 92 y=47.0 sol=garder cle=cnt_126
cantelame_maison_porteur -1522.5 20686.0 96 y=48.2 sol=garder cle=cnt_127
cantelame_echoppe -1434.6 20529.5 131 y=47.7 sol=garder cle=cnt_128
cantelame_maison_arcade -1405.1 20563.2 162 y=52.2 sol=garder cle=cnt_129
cantelame_maison_colombier -1358.0 20576.6 158 y=54.6 sol=garder cle=cnt_130
cantelame_maison_double -1167.8 20561.3 255 y=66.3 sol=garder cle=cnt_131
cantelame_echoppe -1186.3 20629.8 269 y=66.9 sol=garder cle=cnt_132
cantelame_maison_terrasse -1181.3 20657.9 273 y=68.1 sol=garder cle=cnt_133
cantelame_maison_tour -1202.4 20556.2 74 y=64.4 sol=garder cle=cnt_134
cantelame_maison_colombier -1214.6 20607.4 83 y=65.1 sol=garder cle=cnt_135
cantelame_maison_angle -1220.2 20638.8 92 y=65.7 sol=garder cle=cnt_136
cantelame_maison_marchand -1219.1 20675.2 100 y=66.6 sol=garder cle=cnt_137
cantelame_maison_tour -1201.5 20715.2 110 y=68.2 sol=garder cle=cnt_138
cantelame_maison_terrasse -1708.7 20609.5 286 y=41.0 sol=garder cle=cnt_139
cantelame_maison_double -1702.1 20649.3 273 y=42.2 sol=garder cle=cnt_140
cantelame_echoppe -1707.8 20683.4 267 y=42.0 sol=garder cle=cnt_141
cantelame_maison_moucharabieh -1741.6 20637.4 98 y=40.5 sol=garder cle=cnt_142
cantelame_maison_angle -1742.4 20682.4 89 y=41.0 sol=garder cle=cnt_143
cantelame_maison_angle -1942.7 20397.9 193 y=35.3 sol=garder cle=cnt_144
cantelame_maison_colombier -1921.2 20349.2 31 y=36.9 sol=garder cle=cnt_145
cantelame_maison_badgir -1951.1 20359.4 9 y=37.2 sol=garder cle=cnt_146
cantelame_maison_porteur -1121.0 20255.7 35 y=49.7 sol=garder cle=cnt_147
cantelame_maison_tour -1097.0 20241.8 27 y=49.2 sol=garder cle=cnt_148
cantelame_maison_colombier -1058.8 20225.7 19 y=49.0 sol=garder cle=cnt_149
cantelame_maison_cour -1093.9 20285.7 214 y=53.5 sol=garder cle=cnt_150
cantelame_maison_moucharabieh -1046.9 20260.4 194 y=52.3 sol=garder cle=cnt_151
cantelame_maison_verrier -1353.5 20692.4 247 y=59.2 sol=garder cle=cnt_152
cantelame_maison_colombier -1365.7 20721.7 251 y=58.0 sol=garder cle=cnt_153
cantelame_maison_graveur -1398.6 20712.5 69 y=55.3 sol=garder cle=cnt_154
cantelame_maison_badgir -1798.3 20307.0 94 y=38.3 sol=garder cle=cnt_155
cantelame_maison_verrier -1799.0 20273.7 91 y=38.9 sol=garder cle=cnt_156
cantelame_maison_moucharabieh -1759.6 20298.9 274 y=38.6 sol=garder cle=cnt_157
cantelame_echoppe -1765.3 20271.3 272 y=38.6 sol=garder cle=cnt_158
cantelame_maison_double -1035.4 20548.5 285 y=69.2 sol=garder cle=cnt_159
cantelame_maison_double -1083.8 20646.4 221 y=71.5 sol=garder cle=cnt_160
cantelame_maison_ecrasee -1117.4 20670.6 213 y=70.7 sol=garder cle=cnt_161
cantelame_maison_badgir -1145.2 20691.6 221 y=70.3 sol=garder cle=cnt_162
cantelame_maison_porteur -1067.6 20576.7 77 y=69.7 sol=garder cle=cnt_163
cantelame_maison_colombier -1085.7 20600.9 45 y=70.3 sol=garder cle=cnt_164
cantelame_maison_graveur -1107.2 20621.4 37 y=70.3 sol=garder cle=cnt_165
cantelame_maison_tour -1131.7 20637.6 33 y=69.6 sol=garder cle=cnt_166
cantelame_echoppe -1147.6 20055.2 318 y=35.5 sol=garder cle=cnt_167
cantelame_maison_tour -1097.7 20100.4 313 y=39.9 sol=garder cle=cnt_168
cantelame_maison_porteur -1149.0 20093.9 136 y=37.7 sol=garder cle=cnt_169
cantelame_maison_terrasse -1131.8 20116.9 135 y=40.2 sol=garder cle=cnt_170
cantelame_maison_verrier -1327.6 20079.9 132 y=38.2 sol=garder cle=cnt_171
cantelame_echoppe -1357.0 20041.5 133 y=38.7 sol=garder cle=cnt_172
cantelame_maison_colombier -1316.6 20039.8 315 y=38.9 sol=garder cle=cnt_173
cantelame_maison_porteur -1842.9 20561.5 197 y=37.3 sol=garder cle=cnt_174
cantelame_maison_arcade -1888.0 20567.5 161 y=36.4 sol=garder cle=cnt_175
cantelame_echoppe -1935.3 20521.8 132 y=34.5 sol=garder cle=cnt_176
cantelame_maison_ecrasee -1594.9 20172.4 72 y=38.6 sol=garder cle=cnt_177
cantelame_maison_porteur -1567.3 20201.5 249 y=37.7 sol=garder cle=cnt_178
cantelame_maison_tour -1727.6 20297.3 58 y=37.3 sol=garder cle=cnt_179
cantelame_maison_cour -1726.3 20261.8 75 y=38.7 sol=garder cle=cnt_180
cantelame_maison_porteur -1711.8 20219.6 72 y=38.8 sol=garder cle=cnt_181
cantelame_maison_ecrasee -1683.8 20277.2 261 y=37.6 sol=garder cle=cnt_182
cantelame_echoppe -1674.2 20387.3 71 y=35.2 sol=garder cle=cnt_183
cantelame_maison_cour -1628.5 20369.5 247 y=35.5 sol=garder cle=cnt_184
cantelame_echoppe -1067.7 20306.8 0 y=54.9 sol=garder cle=cnt_185
cantelame_maison_angle -1082.2 20338.9 174 y=56.7 sol=garder cle=cnt_186
cantelame_maison_graveur -1048.6 20336.6 179 y=57.0 sol=garder cle=cnt_187
cantelame_maison_marchand -1544.6 20517.7 266 y=42.5 sol=garder cle=cnt_188
cantelame_maison_terrasse -1584.5 20518.0 80 y=42.2 sol=garder cle=cnt_189
cantelame_maison_verrier -1160.0 20448.7 93 y=61.9 sol=garder cle=cnt_190
cantelame_maison_badgir -1175.2 20411.8 128 y=57.5 sol=garder cle=cnt_191
cantelame_maison_ecrasee -1124.3 20428.4 283 y=62.0 sol=garder cle=cnt_192
cantelame_maison_verrier -1233.3 20549.4 242 y=62.5 sol=garder cle=cnt_193
cantelame_maison_tour -1338.2 20728.9 344 y=61.3 sol=garder cle=cnt_194
cantelame_echoppe -1274.8 20711.7 35 y=64.1 sol=garder cle=cnt_195
cantelame_maison_arcade -1363.2 20759.4 173 y=60.4 sol=garder cle=cnt_196
cantelame_maison_double -1274.6 20752.8 207 y=65.4 sol=garder cle=cnt_197
cantelame_maison_graveur -1244.5 20728.3 209 y=66.1 sol=garder cle=cnt_198
cantelame_maison_arcade -1532.7 20722.6 250 y=48.6 sol=garder cle=cnt_199
cantelame_echoppe -1554.0 20685.3 84 y=46.0 sol=garder cle=cnt_200
cantelame_maison_tour -1452.0 20736.9 15 y=53.8 sol=garder cle=cnt_201
cantelame_maison_double -1441.4 20771.2 193 y=55.8 sol=garder cle=cnt_202
cantelame_maison_arcade -1667.0 20704.5 344 y=44.0 sol=garder cle=cnt_203
cantelame_maison_verrier -1630.4 20720.7 330 y=44.6 sol=garder cle=cnt_204
cantelame_maison_moucharabieh -1598.7 20734.2 346 y=45.2 sol=garder cle=cnt_205
cantelame_maison_tour -1298.7 20184.8 112 y=37.6 sol=garder cle=cnt_206
cantelame_maison_badgir -1203.8 20157.9 25 y=39.8 sol=garder cle=cnt_207
cantelame_echoppe -1198.5 20192.7 207 y=42.2 sol=garder cle=cnt_208
cantelame_maison_double -1164.2 20180.2 205 y=43.1 sol=garder cle=cnt_209
cantelame_maison_terrasse -1331.1 20006.9 36 y=39.1 sol=garder cle=cnt_210
cantelame_maison_arcade -1296.3 19986.5 14 y=39.3 sol=garder cle=cnt_211
cantelame_echoppe -1263.3 19988.1 359 y=39.1 sol=garder cle=cnt_212
cantelame_maison_badgir -1384.2 20047.4 29 y=39.0 sol=garder cle=cnt_213
cantelame_maison_marchand -1415.9 20081.1 71 y=38.3 sol=garder cle=cnt_214
cantelame_maison_angle -1869.3 20300.0 60 y=38.5 sol=garder cle=cnt_215
cantelame_maison_double -1344.5 20224.0 0 y=37.9 sol=garder cle=cnt_216
cantelame_maison_tour -1413.1 20252.1 168 y=36.4 sol=garder cle=cnt_217
cantelame_maison_ecrasee -1356.5 20258.8 177 y=40.0 sol=garder cle=cnt_218
cantelame_maison_verrier -1226.6 20240.5 309 y=44.3 sol=garder cle=cnt_219
cantelame_maison_badgir -1255.9 20264.9 126 y=44.2 sol=garder cle=cnt_220
cantelame_echoppe -1234.4 20302.3 96 y=47.6 sol=garder cle=cnt_221
cantelame_maison_tour -1233.8 20326.2 95 y=50.1 sol=garder cle=cnt_222
cantelame_maison_graveur -1782.8 20403.4 7 y=34.6 sol=garder cle=cnt_223
cantelame_maison_porteur -1267.1 20635.0 95 y=63.7 sol=garder cle=cnt_224
cantelame_maison_arcade -1905.9 20314.1 327 y=38.7 sol=garder cle=cnt_225
cantelame_maison_terrasse -1246.9 20441.5 60 y=55.6 sol=garder cle=cnt_226
cantelame_maison_tour -1206.1 20438.3 245 y=57.8 sol=garder cle=cnt_227
cantelame_maison_cour -1966.1 20472.4 115 y=33.6 sol=garder cle=cnt_228
cantelame_echoppe -1416.1 20359.8 128 y=41.7 sol=garder cle=cnt_229
cantelame_maison_terrasse -1398.1 20330.0 301 y=41.5 sol=garder cle=cnt_230
cantelame_maison_marchand -1883.7 20403.0 143 y=34.9 sol=garder cle=cnt_231
cantelame_echoppe -1900.7 20377.4 137 y=35.4 sol=garder cle=cnt_232
cantelame_maison_moucharabieh -1526.6 20169.5 304 y=38.3 sol=garder cle=cnt_233
cantelame_echoppe -1551.0 20152.1 315 y=38.3 sol=garder cle=cnt_234
cantelame_maison_marchand -1363.9 20635.9 52 y=57.0 sol=garder cle=cnt_235
cantelame_maison_colombier -1637.3 20593.7 48 y=42.7 sol=garder cle=cnt_236
cantelame_maison_ecrasee -1617.0 20571.1 44 y=42.8 sol=garder cle=cnt_237
cantelame_maison_marchand -1561.7 20639.8 173 y=44.2 sol=garder cle=cnt_238
cantelame_maison_graveur -1300.9 20524.6 9 y=55.8 sol=garder cle=cnt_239
cantelame_maison_porteur -1266.4 20522.6 356 y=58.0 sol=garder cle=cnt_240
cantelame_echoppe -1803.6 20632.1 331 y=38.5 sol=garder cle=cnt_241
cantelame_maison_porteur -1623.0 20510.2 235 y=40.9 sol=garder cle=cnt_242
cantelame_maison_porteur -1331.6 20353.0 165 y=44.7 sol=garder cle=cnt_243
cantelame_maison_porteur -1928.6 20430.3 113 y=34.0 sol=garder cle=cnt_244
cantelame_maison_tour -1986.2 20338.5 57 y=37.7 sol=garder cle=cnt_245
cantelame_maison_graveur -1136.4 20395.1 198 y=58.9 sol=garder cle=cnt_246
cantelame_maison_marchand -1100.6 20380.1 221 y=57.2 sol=garder cle=cnt_247
cantelame_maison_verrier -1024.4 20289.1 294 y=54.8 sol=garder cle=cnt_248
cantelame_maison_colombier -1484.8 20713.7 76 y=51.1 sol=garder cle=cnt_249
cantelame_maison_badgir -1446.7 20705.2 273 y=53.2 sol=garder cle=cnt_250
cantelame_maison_verrier -1456.1 20671.3 286 y=52.3 sol=garder cle=cnt_251
cantelame_maison_angle -1374.7 20300.4 236 y=41.5 sol=garder cle=cnt_252
cantelame_maison_arcade -1189.0 20265.0 347 y=48.0 sol=garder cle=cnt_253
cantelame_maison_tour -1371.3 20403.8 72 y=45.9 sol=garder cle=cnt_254
cantelame_maison_terrasse -1032.8 20501.7 359 y=66.5 sol=garder cle=cnt_255
]], [[
rempart_tour -1090.0 20689.1 43 y=70.4 sol=garder cle=cnt_mur_0
rempart_tour -1010.0 20227.9 111 y=47.0 sol=garder cle=cnt_mur_1
rempart_tour -1877.2 20621.9 320 y=36.0 sol=garder cle=cnt_mur_2
rempart_droit -2002.7 20368.5 281 y=35.4 sol=garder cle=cnt_mur_3
rempart_droit -1998.1 20393.0 281 y=33.6 sol=garder cle=cnt_mur_4
rempart_droit -1993.5 20417.5 281 y=32.4 sol=garder cle=cnt_mur_5
rempart_droit -1989.0 20441.9 281 y=32.1 sol=garder cle=cnt_mur_6
rempart_droit -1966.1 20508.1 308 y=33.1 sol=garder cle=cnt_mur_7
rempart_droit -1950.9 20527.9 308 y=33.4 sol=garder cle=cnt_mur_8
rempart_droit -1935.6 20547.6 308 y=33.8 sol=garder cle=cnt_mur_9
rempart_droit -1920.4 20567.3 308 y=34.5 sol=garder cle=cnt_mur_10
rempart_droit -1905.2 20587.0 308 y=34.9 sol=garder cle=cnt_mur_11
rempart_droit -1858.3 20634.1 327 y=36.7 sol=garder cle=cnt_mur_12
rempart_droit -1837.3 20647.6 327 y=37.0 sol=garder cle=cnt_mur_13
rempart_droit -1816.3 20661.1 327 y=37.4 sol=garder cle=cnt_mur_14
rempart_droit -1795.4 20674.6 327 y=37.8 sol=garder cle=cnt_mur_15
rempart_droit -1774.4 20688.1 327 y=38.2 sol=garder cle=cnt_mur_16
rempart_droit -1743.1 20707.0 332 y=39.2 sol=garder cle=cnt_mur_17
rempart_droit -1720.7 20717.1 339 y=40.4 sol=garder cle=cnt_mur_18
rempart_droit -1697.3 20725.8 339 y=41.7 sol=garder cle=cnt_mur_19
rempart_droit -1674.0 20734.5 339 y=42.6 sol=garder cle=cnt_mur_20
rempart_droit -1650.7 20743.3 339 y=43.2 sol=garder cle=cnt_mur_21
rempart_droit -1585.0 20766.9 343 y=44.3 sol=garder cle=cnt_mur_22
rempart_droit -1560.9 20771.9 353 y=45.1 sol=garder cle=cnt_mur_23
rempart_droit -1536.2 20774.7 353 y=47.1 sol=garder cle=cnt_mur_24
rempart_droit -1408.6 20788.9 355 y=55.5 sol=garder cle=cnt_mur_25
rempart_droit -1384.3 20788.0 8 y=57.1 sol=garder cle=cnt_mur_26
rempart_droit -1359.6 20784.4 8 y=58.5 sol=garder cle=cnt_mur_27
rempart_droit -1334.9 20780.8 8 y=60.5 sol=garder cle=cnt_mur_28
rempart_droit -1313.6 20777.7 8 y=62.1 sol=garder cle=cnt_mur_29
rempart_droit -1255.8 20769.2 8 y=64.3 sol=garder cle=cnt_mur_30
rempart_droit -1231.6 20763.6 18 y=65.6 sol=garder cle=cnt_mur_31
rempart_droit -1208.8 20753.8 28 y=66.4 sol=garder cle=cnt_mur_32
rempart_droit -1186.8 20742.0 28 y=67.4 sol=garder cle=cnt_mur_33
rempart_droit -1164.8 20730.2 28 y=68.4 sol=garder cle=cnt_mur_34
rempart_droit -1142.8 20718.3 28 y=69.1 sol=garder cle=cnt_mur_35
rempart_droit -1120.8 20706.5 28 y=69.7 sol=garder cle=cnt_mur_36
rempart_droit -1051.9 20628.9 58 y=69.8 sol=garder cle=cnt_mur_37
rempart_droit -1038.8 20607.7 58 y=69.5 sol=garder cle=cnt_mur_38
rempart_droit -1025.8 20586.5 58 y=68.7 sol=garder cle=cnt_mur_39
rempart_droit -1008.5 20548.8 79 y=67.3 sol=garder cle=cnt_mur_40
rempart_droit -1004.2 20524.6 81 y=65.5 sol=garder cle=cnt_mur_41
rempart_droit -1000.3 20500.0 81 y=64.3 sol=garder cle=cnt_mur_42
rempart_droit -996.5 20475.5 81 y=63.2 sol=garder cle=cnt_mur_43
rempart_droit -992.6 20450.9 81 y=62.5 sol=garder cle=cnt_mur_44
rempart_droit -988.8 20426.4 81 y=61.1 sol=garder cle=cnt_mur_45
rempart_droit -986.5 20402.0 88 y=59.4 sol=garder cle=cnt_mur_46
rempart_droit -988.0 20377.4 98 y=57.4 sol=garder cle=cnt_mur_47
rempart_droit -991.6 20352.7 98 y=55.6 sol=garder cle=cnt_mur_48
rempart_droit -995.2 20328.0 98 y=54.5 sol=garder cle=cnt_mur_49
rempart_droit -998.8 20303.3 98 y=53.2 sol=garder cle=cnt_mur_50
rempart_droit -1002.4 20278.6 98 y=51.4 sol=garder cle=cnt_mur_51
rempart_droit -1006.0 20253.9 98 y=49.1 sol=garder cle=cnt_mur_52
rempart_droit -1024.0 20203.6 118 y=45.3 sol=garder cle=cnt_mur_53
rempart_droit -1035.7 20181.7 118 y=44.2 sol=garder cle=cnt_mur_54
rempart_droit -1047.5 20159.8 118 y=42.5 sol=garder cle=cnt_mur_55
rempart_droit -1059.3 20137.9 118 y=41.0 sol=garder cle=cnt_mur_56
rempart_droit -1071.0 20116.0 118 y=38.9 sol=garder cle=cnt_mur_57
rempart_droit -1107.2 20069.4 138 y=34.8 sol=garder cle=cnt_mur_58
rempart_droit -1125.7 20052.6 138 y=34.1 sol=garder cle=cnt_mur_59
rempart_droit -1144.1 20035.8 138 y=34.0 sol=garder cle=cnt_mur_60
rempart_droit -1162.6 20019.0 138 y=34.1 sol=garder cle=cnt_mur_61
lampadaire_pierre_fer -1590.6 20433.8 0 y=38.6 sol=garder cle=cnt_lampe_0
lampadaire_pierre_fer -1660.8 20424.6 0 y=36.5 sol=garder cle=cnt_lampe_1
lampadaire_pierre_fer -1708.5 20372.8 0 y=34.0 sol=garder cle=cnt_lampe_2
lampadaire_pierre_fer -1835.2 20346.1 0 y=34.7 sol=garder cle=cnt_lampe_3
lampadaire_pierre_fer -1517.5 20365.5 0 y=36.2 sol=garder cle=cnt_lampe_4
lampadaire_pierre_fer -1567.3 20316.1 0 y=32.9 sol=garder cle=cnt_lampe_5
lampadaire_pierre_fer -1460.1 20357.4 0 y=38.6 sol=garder cle=cnt_lampe_6
lampadaire_pierre_fer -1482.5 20288.4 0 y=34.4 sol=garder cle=cnt_lampe_7
lampadaire_pierre_fer -1451.5 20223.7 0 y=33.7 sol=garder cle=cnt_lampe_8
lampadaire_pierre_fer -1394.0 20391.9 0 y=43.3 sol=garder cle=cnt_lampe_9
lampadaire_pierre_fer -1362.8 20326.7 0 y=41.9 sol=garder cle=cnt_lampe_10
lampadaire_pierre_fer -1304.0 20284.6 0 y=42.4 sol=garder cle=cnt_lampe_11
lampadaire_pierre_fer -1246.5 20365.7 0 y=51.0 sol=garder cle=cnt_lampe_12
lampadaire_pierre_fer -1119.2 20327.8 0 y=53.5 sol=garder cle=cnt_lampe_13
lampadaire_pierre_fer -1358.2 20489.2 0 y=49.7 sol=garder cle=cnt_lampe_14
lampadaire_pierre_fer -1291.8 20467.1 0 y=53.3 sol=garder cle=cnt_lampe_15
lampadaire_pierre_fer -1226.6 20491.4 0 y=58.2 sol=garder cle=cnt_lampe_16
lampadaire_pierre_fer -1158.8 20499.0 0 y=62.8 sol=garder cle=cnt_lampe_17
lampadaire_pierre_fer -1881.2 20065.3 0 y=38.4 sol=garder cle=cnt_lampe_20
lampadaire_pierre_fer -1978.1 20091.4 0 y=38.1 sol=garder cle=cnt_lampe_21
lampadaire_pierre_fer -2078.8 20085.8 0 y=37.4 sol=garder cle=cnt_lampe_22
lampadaire_pierre_fer -2177.1 20088.2 0 y=35.8 sol=garder cle=cnt_lampe_23
lampadaire_pierre_fer -2275.0 20068.8 0 y=34.7 sol=garder cle=cnt_lampe_24
lampadaire_pierre_fer -1483.7 20276.9 0 y=34.5 sol=garder cle=cnt_lampe_25
lampadaire_pierre_fer -1341.6 20136.3 0 y=35.5 sol=garder cle=cnt_lampe_26
lampadaire_pierre_fer -1194.1 20006.0 0 y=36.4 sol=garder cle=cnt_lampe_27
lampadaire_pierre_fer -1129.5 19929.9 0 y=37.0 sol=garder cle=cnt_lampe_28
lampadaire_pierre_fer -1053.2 19863.8 0 y=37.3 sol=garder cle=cnt_lampe_29
lampadaire_pierre_fer -987.5 19788.3 0 y=37.5 sol=garder cle=cnt_lampe_30
lampadaire_pierre_fer -904.2 19733.9 0 y=37.8 sol=garder cle=cnt_lampe_31
lampadaire_pierre_fer -848.0 19650.9 0 y=38.2 sol=garder cle=cnt_lampe_32
lampadaire_pierre_fer -1498.3 20538.5 0 y=44.6 sol=garder cle=cnt_lampe_33
puits_couvert -1417.5 20641.9 0 y=52.3 sol=garder cle=cnt_bassin_0
fontaine_vasques -1659.3 20578.8 0 y=41.1 sol=garder cle=cnt_bassin_1
fontaine_vasques -1151.5 20225.5 0 y=44.8 sol=garder cle=cnt_bassin_2
fontaine_vasques -1144.5 20606.5 0 y=67.9 sol=garder cle=cnt_bassin_3
fontaine_vasques -1457.2 20112.6 0 y=37.9 sol=garder cle=cnt_bassin_4
fontaine_vasques -1170.4 20113.7 0 y=36.8 sol=garder cle=cnt_bassin_5
fontaine_vasques -1063.4 20401.7 0 y=60.3 sol=garder cle=cnt_bassin_6
fontaine_vasques -1602.6 20684.6 0 y=43.8 sol=garder cle=cnt_bassin_7
fontaine_vasques -1793.2 20606.7 0 y=38.3 sol=garder cle=cnt_bassin_8
fontaine_vasques -1289.4 20688.7 0 y=62.4 sol=garder cle=cnt_bassin_9
puits_couvert -1869.3 20510.5 0 y=35.3 sol=garder cle=cnt_bassin_10
puits_couvert -1781.2 20461.4 0 y=35.8 sol=garder cle=cnt_bassin_11
puits_couvert -1690.3 20340.6 0 y=34.0 sol=garder cle=cnt_bassin_12
fontaine_vasques -1117.2 20181.6 0 y=43.5 sol=garder cle=cnt_bassin_13
puits_couvert -1284.4 20600.4 0 y=59.8 sol=garder cle=cnt_bassin_14
fontaine_vasques -1541.3 20583.7 0 y=43.9 sol=garder cle=cnt_bassin_15
etal_etoffes -1572.2 20467.3 104 y=39.6 sol=garder cle=cnt_place_0
banc_pierre -1558.6 20428.3 79 y=38.9 sol=garder cle=cnt_place_1
etal_poteries -1533.2 20395.4 49 y=37.6 sol=garder cle=cnt_place_2
banc_pierre -1493.7 20381.5 15 y=38.2 sol=garder cle=cnt_place_3
etal_fruits -1454.5 20382.9 340 y=40.7 sol=garder cle=cnt_place_4
banc_pierre -1424.7 20396.5 306 y=42.6 sol=garder cle=cnt_place_5
etal_etoffes -1399.1 20435.9 276 y=45.3 sol=garder cle=cnt_place_6
banc_pierre -1387.5 20474.9 251 y=47.5 sol=garder cle=cnt_place_7
etal_poteries -1422.9 20491.7 229 y=46.2 sol=garder cle=cnt_place_8
banc_pierre -1463.6 20500.9 193 y=44.5 sol=garder cle=cnt_place_9
etal_fruits -1503.2 20497.3 154 y=43.2 sol=garder cle=cnt_place_10
banc_pierre -1545.5 20490.8 124 y=41.9 sol=garder cle=cnt_place_11
panneau_affichage -1560.7 20299.4 101 y=33.0 sol=garder cle=cnt_auberge
abreuvoir -1304.3 20088.9 212 y=35.8 sol=garder cle=cnt_ecurie
]] } do
	rapport ..= require(Poseur:Clone())({ dossier = "Cantelame", bib = "ModelesCantelame", poses = poses }) .. " ; "
end
local ville = workspace.Carte.Cantelame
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
-- Lampes et rempart : lumière sur chaque lampadaire, pierre du rempart recolorée en grès.
for _, m in ville:GetChildren() do
	if string.match(m.Name, "^cnt_lampe_") then
		local p = piece(m, "cnt_lueur", Vector3.one, m:GetPivot() * CFrame.new(0, 9, 1.6),
			Color3.fromRGB(255, 196, 120), Enum.Material.Neon)
		p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = p.Color, 22, 1, p
	elseif string.match(m.Name, "^cnt_mur_") then
		for _, q in m.Visuel:GetDescendants() do
			if q:IsA("BasePart") and (q.Name == "Stone" or q.Name == "Wall") then
				q.Color = Color3.fromRGB(201, 165, 114)
			end
		end
	end
end
-- Pavage, traits de cuivre, voiles d'ombre, marches et socles.
local STYLES = { -- couleur, matière, on marche dessus (collision)
	Rue = { Color3.fromRGB(196, 166, 122), Enum.Material.Sandstone, false },
	Ruelle = { Color3.fromRGB(170, 134, 96), Enum.Material.Ground, false },
	Place = { Color3.fromRGB(212, 184, 138), Enum.Material.Sandstone, false },
	Trait = { Color3.fromRGB(184, 110, 60), Enum.Material.Metal, false },
	Voile1 = { Color3.fromRGB(122, 90, 62), Enum.Material.Fabric, false },
	Voile2 = { Color3.fromRGB(176, 154, 192), Enum.Material.Fabric, false },
	Voile3 = { Color3.fromRGB(80, 160, 160), Enum.Material.Fabric, false },
	Marche = { Color3.fromRGB(190, 158, 112), Enum.Material.Sandstone, true },
	Socle = { Color3.fromRGB(168, 134, 92), Enum.Material.Sandstone, true },
}
local ouvrages = dossier("cnt_ouvrages")
lire([[
Rue -1524.96 35.05 20285.65 12 0.5 12.58 -124.07 -1.38
Rue -1534.88 35.32 20278.94 12 0.5 12.58 -124.07 -1.2
Rue -1544.8 35.62 20272.23 12 0.5 12.58 -124.07 -1.67
Rue -1554.72 35.91 20265.52 12 0.5 12.58 -124.07 -1.2
Rue -1564.65 36.15 20258.81 12 0.5 12.58 -124.07 -1.08
Rue -1574.57 36.41 20252.1 12 0.5 12.58 -124.07 -1.38
Rue -1584.49 36.71 20245.39 12 0.5 12.58 -124.07 -1.49
Rue -1594.41 36.98 20238.69 12 0.5 12.58 -124.07 -1.14
Rue -1604.33 37.23 20231.98 12 0.5 12.58 -124.07 -1.23
Rue -1614.25 37.52 20225.27 12 0.5 12.58 -124.07 -1.58
Rue -1624.25 37.8 20218.71 12 0.5 12.54 -122.48 -1.08
Rue -1634.43 38.13 20212.5 12 0.5 12.52 -120.26 -2.04
Rue -1644.71 38.49 20206.5 12 0.5 12.51 -120.26 -1.44
Rue -1655 38.82 20200.5 12 0.5 12.51 -120.26 -1.68
Rue -1664.55 39.13 20193.65 12 0.5 12.32 -131.14 -1.34
Rue -1673.31 39.38 20185.86 12 0.5 12.32 -132.14 -1.1
Rue -1679.83 38.89 20179.97 12 0.5 6.58 -132.14 11.57
Rue -1683.93 37.18 20175.72 12 0.5 6.97 -139.73 20.45
Rue -1686.18 36.07 20173.07 12 0.5 1.59 -139.73 -0
Rue -1686.82 35.85 20172.31 12 0.5 1.69 -139.73 23.74
Rue -1517.59 34.94 20284.55 10 0.5 12.48 114.38 0.45
Rue -1506.77 34.86 20279.65 10 0.5 12.48 114.38 0.3
Rue -1495.96 34.81 20274.75 10 0.5 12.48 114.38 0.18
Rue -1485.14 34.79 20269.85 10 0.5 12.48 114.38 0.06
Rue -1474.32 34.79 20264.94 10 0.5 12.48 114.38 -0.06
Rue -1463.56 34.74 20259.94 10 0.5 12.45 115.48 0.48
Rue -1453.5 34.74 20253.75 10 0.5 12.52 127.69 -0.48
Rue -1444.07 34.78 20246.46 10 0.5 12.52 127.69 0.09
Rue -1436.98 34.82 20240.31 10 0.5 7.52 136.55 -0.78
Rue -1431 34.89 20233 10 0.5 12.6 143.13 -0.24
Rue -1424.1 34.95 20223.8 10 0.5 11.6 143.13 -0.33
Rue -1417.5 35.03 20215 10 0.5 11.6 143.13 -0.46
Rue -1410.6 35.08 20205.8 10 0.5 12.6 143.13 -0.06
Rue -1403.4 35.11 20196.2 10 0.5 12.6 143.13 -0.3
Rue -1396.07 35.22 20186.72 10 0.5 12.57 141.4 -0.72
Rue -1388.33 35.31 20177.62 10 0.5 12.54 137.91 -0.18
Rue -1380.33 35.39 20168.76 10 0.5 12.54 137.91 -0.54
Rue -1372.33 35.49 20159.9 10 0.5 12.54 137.91 -0.42
Rue -1364.33 35.58 20151.05 10 0.5 12.54 137.91 -0.42
Rue -1356.33 35.68 20142.19 10 0.5 12.54 137.91 -0.6
Rue -1348.33 35.79 20133.33 10 0.5 12.54 137.91 -0.48
Rue -1340.15 35.89 20124.71 10 0.5 12.45 135.07 -0.42
Rue -1331.41 35.95 20116.79 10 0.5 12.36 129.29 -0.21
Rue -1322.31 35.98 20109.34 10 0.5 12.36 129.29 -0.09
Rue -1312.74 36.01 20102.4 10 0.5 12.52 122.68 -0.18
Rue -1302.67 36.06 20096.01 10 0.5 12.54 122.09 -0.3
Rue -1292.56 36.12 20089.67 10 0.5 12.54 122.09 -0.24
Rue -1282.44 36.17 20083.33 10 0.5 12.54 122.09 -0.24
Rue -1272.33 36.24 20076.99 10 0.5 12.54 122.09 -0.48
Rue -1262.31 36.29 20070.53 10 0.5 12.5 123.51 0.06
Rue -1253.47 36.34 20062.73 10 0.5 12.51 139.33 -0.54
Rue -1245.71 36.43 20053.69 10 0.5 12.51 139.33 -0.36
Rue -1237.94 36.48 20044.66 10 0.5 12.51 139.33 -0.12
Rue -1230.18 36.53 20035.62 10 0.5 12.51 139.33 -0.36
Rue -1222.41 36.57 20026.59 10 0.5 12.51 139.33 -0
Rue -1214.65 36.61 20017.55 10 0.5 12.51 139.33 -0.42
Rue -1206.88 36.67 20008.52 10 0.5 12.51 139.33 -0.12
Rue -1198.6 36.73 20000.7 10 0.5 11.6 126.87 -0.46
Rue -1189.8 36.78 19994.1 10 0.5 11.6 126.87 -0.07
Rue -1181 36.81 19987.5 10 0.5 11.6 126.87 -0.33
Rue -1173.4 36.87 19981.8 10 0.5 8.6 126.87 -0.36
Rue -1575.91 40.09 20480.06 10 0.5 12.56 -99.02 1.56
Rue -1587.72 39.64 20478.19 10 0.5 12.57 -99.02 2.75
Rue -1599.53 39.18 20476.31 10 0.5 12.57 -99.02 1.65
Rue -1611.34 38.95 20474.44 10 0.5 12.56 -99.02 0.51
Rue -1623.16 38.83 20472.56 10 0.5 12.56 -99.02 0.66
Rue -1635.03 38.65 20471.31 10 0.5 12.56 -93 1.02
Rue -1644.43 38.51 20471.27 10 0.5 7.49 -85.56 0.62
Rue -1653.47 38.51 20473.13 10 0.5 12.25 -74.05 -0.37
Rue -1664.6 38.65 20476.96 10 0.5 12.53 -68.05 -0.96
Rue -1675.65 38.79 20481.48 10 0.5 12.56 -67.52 -0.36
Rue -1686.7 38.76 20486.05 10 0.5 12.56 -67.52 0.6
Rue -1697.75 38.56 20490.62 10 0.5 12.56 -67.52 1.32
Rue -1708.79 38.3 20495.19 10 0.5 12.56 -67.52 1.2
Rue -1718.03 38.19 20498.5 10 0.5 8.3 -74.5 -0.19
Rue -1727.36 38.14 20500.3 10 0.5 11.95 -82.22 0.54
Rue -1738.88 38.06 20501.49 10 0.5 12.42 -85.91 0.33
Rue -1750.67 37.87 20502.33 10 0.5 12.42 -85.91 1.45
Rue -1762.46 37.71 20503.18 10 0.5 12.42 -85.91 0.12
Rue -1774.25 37.64 20504.02 10 0.5 12.42 -85.91 0.61
Rue -1784.53 37.43 20504.58 10 0.5 9.4 -88.2 1.91
Rue -1794.5 37.04 20503 10 0.5 12.27 -107.1 2.3
Rue -1805.11 36.62 20498.2 10 0.5 12.42 -121.51 1.88
Rue -1815.13 36.17 20491.9 10 0.5 12.47 -122.78 2.41
Rue -1825.1 35.71 20485.48 10 0.5 12.47 -122.78 2.05
Rue -1835.07 35.31 20479.06 10 0.5 12.47 -122.78 1.81
Rue -1845.04 35.05 20472.63 10 0.5 12.46 -122.78 0.72
Rue -1855.01 34.84 20466.21 10 0.5 12.46 -122.78 1.33
Rue -1865.54 34.65 20460.69 10 0.5 12.6 -112.62 0.48
Rue -1872.93 34.59 20458.62 10 0.5 4.34 -82.74 0.38
Rue -1880.34 34.44 20460.65 10 0.5 12.27 -72.13 1.35
Rue -1891.21 34.25 20465.06 10 0.5 12.47 -63.8 0.48
Rue -1901.86 34.14 20470.3 10 0.5 12.47 -63.8 0.51
Rue -1912.51 33.99 20475.54 10 0.5 12.47 -63.8 0.94
Rue -1923.15 33.8 20480.77 10 0.5 12.47 -63.8 0.97
Rue -1933.8 33.64 20486.01 10 0.5 12.47 -63.8 0.6
Rue -1943.56 33.49 20490.82 10 0.5 10.49 -63.8 1.01
Ruelle -1569.82 39.11 20444.89 9 0.5 12.44 -100.78 1.57
Ruelle -1581.45 38.82 20442.68 9 0.5 12.44 -100.78 1.21
Ruelle -1593.08 38.51 20440.46 9 0.5 12.45 -100.78 1.81
Ruelle -1604.71 38.06 20438.25 9 0.5 12.45 -100.78 2.57
Ruelle -1616.34 37.62 20436.03 9 0.5 12.44 -100.78 1.66
Ruelle -1625.87 37.32 20433.85 9 0.5 8.35 -106.13 1.85
Ruelle -1634.77 37.03 20430.32 9 0.5 12.07 -115.35 1.62
Ruelle -1645.13 36.58 20425.23 9 0.5 12.22 -116.97 2.84
Ruelle -1655.46 36.1 20419.72 9 0.5 12.43 -119.17 1.94
Ruelle -1665.78 35.61 20413.96 9 0.5 12.43 -119.17 2.76
Ruelle -1676.1 35.21 20408.2 9 0.5 12.42 -119.17 1.12
Ruelle -1685.83 34.93 20402.46 9 0.5 11.4 -122.05 1.73
Ruelle -1694.62 34.56 20395.38 9 0.5 12.54 -135 2.04
Ruelle -1703.06 34.2 20386.94 9 0.5 12.54 -135 1.44
Ruelle -1711.5 33.91 20378.5 9 0.5 12.54 -135 1.32
Ruelle -1719.94 33.82 20370.06 9 0.5 12.53 -135 -0.48
Ruelle -1728.38 34.01 20361.62 9 0.5 12.54 -135 -1.32
Ruelle -1737.23 34.11 20354.2 9 0.5 11.86 -124.67 0.38
Ruelle -1743.89 34.08 20350.04 9 0.5 5.11 -115.35 -0.32
Ruelle -1751.5 33.97 20349.5 9 0.5 11.78 -85.6 1.28
Ruelle -1762.82 33.78 20351.04 9 0.5 12.31 -79.03 0.61
Ruelle -1774.33 33.67 20353.33 9 0.5 12.37 -78.47 0.55
Ruelle -1785.86 33.67 20355.69 9 0.5 12.37 -78.47 -0.61
Ruelle -1797.39 33.84 20358.04 9 0.5 12.37 -78.47 -1.03
Ruelle -1808.79 34.07 20359.89 9 0.5 11.96 -83.14 -1.26
Ruelle -1817.68 34.21 20360.59 9 0.5 7.09 -89.61 -0.17
Ruelle -1826.46 34.28 20358.31 9 0.5 12.6 -112.62 -0.63
Ruelle -1836.97 34.43 20352.79 9 0.5 12.42 -122.86 -0.85
Ruelle -1846.9 34.75 20346.38 9 0.5 12.43 -122.86 -2.24
Ruelle -1856.83 35.29 20339.97 9 0.5 12.44 -122.86 -2.97
Ruelle -1866.76 36.03 20333.55 9 0.5 12.45 -122.86 -4.23
Ruelle -1875.86 36.7 20327.67 9 0.5 10.46 -122.86 -2.62
Ruelle -1516.91 37.37 20388.55 9 0.5 12.18 -160.71 3.31
Ruelle -1520.58 36.68 20377.58 9 0.5 12.19 -162.26 3.49
Ruelle -1523.38 36.01 20366.28 9 0.5 12.39 -169.88 3.04
Ruelle -1525.45 35.49 20354.69 9 0.5 12.38 -169.88 2.07
Ruelle -1527.6 35.09 20345.73 9 0.5 7.32 -160.57 3.2
Ruelle -1531.36 34.63 20338.79 9 0.5 9.85 -145.08 3.41
Ruelle -1539.11 34.17 20332.11 9 0.5 12.35 -119.48 1.77
Ruelle -1549.33 33.73 20326.33 9 0.5 12.35 -119.48 2.5
Ruelle -1555.97 33.38 20322.33 9 0.5 4.39 -126.12 3.03
Ruelle -1560.5 33.08 20316.5 9 0.5 11.78 -147.53 2.05
Ruelle -1564.82 32.83 20306.05 9 0.5 12.38 -167.05 0.49
Ruelle -1567.31 32.86 20294.47 9 0.5 12.5 -168.69 -0.84
Ruelle -1569.64 33.18 20282.81 9 0.5 12.51 -168.69 -2.23
Ruelle -1570.9 33.85 20273.99 9 0.5 6.64 -178.14 -8.39
Ruelle -1571 34.95 20267.5 9 0.5 7.72 180 -10.67
Ruelle -1571 35.9 20260 9 0.5 8.62 180 -4.11
Rue -1472.86 39.4 20379.29 14 0.5 12.27 168.69 3.31
Rue -1470.75 38.68 20367.89 14 0.5 12.14 170.36 3.73
Rue -1469.62 38.06 20356.68 14 0.5 11.69 178.26 2.58
Rue -1472.14 37.41 20345.97 14 0.5 12.29 -152.53 3.92
Rue -1477.52 36.53 20335.62 14 0.5 12.3 -152.53 4.66
Rue -1481.98 35.67 20325.66 14 0.5 10.84 -159.69 4.34
Rue -1483 35.22 20316.54 14 0.5 9.4 170.13 0.81
Rue -1479.97 35.07 20306.83 14 0.5 12.28 157.07 0.86
Rue -1475.41 34.87 20296.07 14 0.5 12.28 157.07 1.1
Rue -1470.32 34.61 20285.47 14 0.5 12.47 151.63 1.45
Rue -1464.5 34.38 20275.08 14 0.5 12.55 149.86 0.72
Rue -1458.5 34.43 20264.75 14 0.5 12.55 149.86 -1.2
Rue -1454.54 34.68 20257.01 14 0.5 6.11 159.49 -2.6
Rue -1453.5 34.68 20251.43 14 0.5 6.61 178.64 2.39
Rue -1454.35 34.36 20245.39 14 0.5 6.97 -163.16 3.6
Rue -1457.81 33.99 20237.04 14 0.5 12.37 -154.44 1.7
Rue -1462.35 33.95 20227.23 14 0.5 10.46 -156.06 -1.6
Rue -1460.41 33.9 20227.07 14 0.5 12.32 42.14 1.83
Rue -1453.53 33.92 20234.67 14 0.5 9.4 42.14 -2.77
Rue -1448.29 34.36 20240.47 14 0.5 7.45 42.14 -3.77
Rue -1415.16 43.21 20403.41 14 0.5 12.58 140.1 0.96
Rue -1407.48 43.04 20394.22 14 0.5 12.58 140.1 0.72
Rue -1399.79 42.88 20385.03 14 0.5 12.58 140.1 0.84
Rue -1392.11 42.73 20375.84 14 0.5 12.58 140.1 0.6
Rue -1384.43 42.65 20366.65 14 0.5 12.58 140.1 0.12
Rue -1376.75 42.63 20357.46 14 0.5 12.58 140.1 0.12
Rue -1369.07 42.58 20348.28 14 0.5 12.58 140.1 0.36
Rue -1361.38 42.43 20339.09 14 0.5 12.58 140.1 1.08
Rue -1353.7 42.19 20329.9 14 0.5 12.58 140.1 1.2
Rue -1346.02 42.09 20320.71 14 0.5 12.58 140.1 -0.24
Rue -1338.34 42.23 20311.52 14 0.5 12.58 140.1 -1.08
Rue -1330.66 42.26 20302.33 14 0.5 12.58 140.1 0.72
Rue -1322.97 42.12 20293.15 14 0.5 12.58 140.1 0.63
Rue -1315.29 41.81 20283.96 14 0.5 12.59 140.1 2.36
Rue -1307.61 41.24 20274.77 14 0.5 12.59 140.1 3.11
Rue -1299.93 40.84 20265.58 14 0.5 12.58 140.1 0.72
Rue -1292.25 40.8 20256.39 14 0.5 12.58 140.1 -0.36
Rue -1284.56 40.82 20247.21 14 0.5 12.58 140.1 0.21
Rue -1276.88 40.47 20238.02 14 0.5 12.59 140.1 3.14
Rue -1269.52 39.91 20229.21 14 0.5 11.59 140.1 2.35
Ruelle -1388.28 45.84 20439.43 9 0.5 12.47 105.33 -1.45
Ruelle -1376.83 46.23 20436.29 9 0.5 12.48 105.33 -2.29
Ruelle -1365.38 46.61 20433.15 9 0.5 12.47 105.33 -1.45
Ruelle -1353.94 47 20430.02 9 0.5 12.48 105.33 -2.29
Ruelle -1342.49 47.52 20426.88 9 0.5 12.48 105.33 -2.68
Ruelle -1332.18 48.02 20423.58 9 0.5 10.42 110.67 -2.59
Ruelle -1322.29 48.66 20419.25 9 0.5 12.42 116.05 -4.09
Ruelle -1311.71 49.26 20414.08 9 0.5 12.39 116.05 -1.73
Ruelle -1301.12 49.69 20408.9 9 0.5 12.4 116.05 -2.43
Ruelle -1290.63 50.18 20403.59 9 0.5 12.35 117.7 -2.41
Ruelle -1280.71 50.48 20397.43 9 0.5 12.26 126.03 -0.52
Ruelle -1272.4 50.59 20389.32 9 0.5 12.41 142.43 -0.49
Ruelle -1265.2 50.53 20379.96 9 0.5 12.41 142.43 1.09
Ruelle -1258 50.43 20370.6 9 0.5 12.41 142.43 -0.12
Ruelle -1250.8 50.38 20361.24 9 0.5 12.41 142.43 0.61
Ruelle -1243.39 50.15 20352.21 9 0.5 12.18 138.76 1.61
Ruelle -1237.82 49.95 20346.36 9 0.5 5.21 130.6 0.93
Ruelle -1230.5 50.1 20344 9 0.5 11.88 98.75 -1.91
Ruelle -1219.09 50.78 20343.46 9 0.5 12.33 86.94 -4.83
Ruelle -1207.4 51.71 20344.19 9 0.5 12.38 85.91 -4.2
Ruelle -1195.67 52.39 20345.02 9 0.5 12.36 85.91 -2.44
Ruelle -1183.91 52.79 20345.72 9 0.5 12.43 87.3 -1.45
Ruelle -1172.54 52.99 20345.82 9 0.5 11.53 91.87 -0.52
Ruelle -1161.5 52.91 20343.5 9 0.5 12.54 111.04 1.2
Ruelle -1150.75 52.69 20338.37 9 0.5 12.56 119.96 0.96
Ruelle -1140.43 52.61 20332.33 9 0.5 12.57 120.76 -0.24
Ruelle -1130.14 52.78 20326.2 9 0.5 12.57 120.76 -1.32
Ruelle -1119.86 52.96 20320.08 9 0.5 12.57 120.76 -0.48
Ruelle -1113.86 53.03 20316.51 9 0.5 2.6 120.76 -1.08
Rue -1380.09 48.36 20481.19 10 0.5 12.43 88.18 -3.03
Rue -1368.28 48.9 20481.56 10 0.5 12.43 88.18 -2.18
Rue -1356.47 49.57 20481.94 10 0.5 12.45 88.18 -4.35
Rue -1344.66 50.58 20482.31 10 0.5 12.47 88.18 -5.44
Rue -1332.84 51.44 20482.69 10 0.5 12.43 88.18 -2.88
Rue -1323.52 51.93 20482.56 10 0.5 7.47 95.23 -3.18
Rue -1314.32 52.46 20480.75 10 0.5 12.57 104.53 -3.23
Rue -1302.75 53.06 20477.75 10 0.5 12.57 104.53 -2.51
Rue -1291.18 53.63 20474.75 10 0.5 12.57 104.53 -2.99
Rue -1279.61 54.18 20471.75 10 0.5 12.56 104.53 -2.28
Rue -1268.16 54.7 20469.38 10 0.5 12.07 98.79 -2.75
Rue -1258.79 55.18 20468.43 10 0.5 8.04 91.1 -3.18
Rue -1249.5 55.75 20470.5 10 0.5 12.56 68.96 -3.53
Rue -1238.75 56.52 20475.57 10 0.5 12.53 60.51 -3.85
Rue -1228.43 57.41 20481.5 10 0.5 12.55 59.74 -4.68
Rue -1218.14 58.6 20487.5 10 0.5 12.59 59.74 -6.71
Rue -1207.86 59.9 20493.5 10 0.5 12.57 59.74 -5.75
Rue -1197.93 60.77 20499.04 10 0.5 11.45 62.08 -2.91
Rue -1187.57 61.4 20503.29 10 0.5 12.28 72.9 -3.44
Rue -1176.11 62.03 20505.32 10 0.5 12.42 86.93 -2.79
Rue -1164.32 62.72 20505.95 10 0.5 12.43 86.93 -3.88
Rue -1152.53 63.41 20506.58 10 0.5 12.42 86.93 -2.82
Rue -1140.74 63.94 20507.21 10 0.5 12.42 86.93 -2.33
Rue -1129.45 64.25 20507.56 10 0.5 11.39 89.61 -0.73
Rue -1118.23 64.38 20506.4 10 0.5 12.5 101.63 -0.6
Rue -1106.57 64.62 20504 10 0.5 12.51 101.63 -1.68
Rue -1094.91 64.91 20501.6 10 0.5 12.5 101.63 -1.08
Rue -1083.26 64.97 20499.2 10 0.5 12.5 101.63 0.48
Rue -1071.6 64.85 20496.8 10 0.5 12.5 101.63 0.72
Rue -1061.89 64.75 20494.8 10 0.5 8.53 101.63 0.36
Rue -1481.87 44.08 20507.69 10 0.5 12.58 -18.2 -1.43
Rue -1485.61 44.43 20519.06 10 0.5 12.58 -18.2 -1.94
Rue -1489.35 44.73 20530.44 10 0.5 12.58 -18.2 -0.93
Rue -1493.09 44.88 20541.82 10 0.5 12.58 -18.2 -0.54
Rue -1496.83 44.92 20553.19 10 0.5 12.58 -18.2 0.18
Rue -1500.57 45.01 20564.57 10 0.5 12.58 -18.2 -1.08
Rue -1503.89 45.15 20575.96 10 0.5 12.37 -14.23 -0.24
Rue -1506.48 45.24 20587.38 10 0.5 12.26 -11.31 -0.61
Rue -1508.04 45.45 20598.82 10 0.5 12.08 -4.17 -1.5
Rue -1508.73 45.68 20610.27 10 0.5 12.07 -2.73 -0.75
Rue -1508.61 46.03 20621.93 10 0.5 12.51 3.77 -2.65
Rue -1507.83 46.45 20633.8 10 0.5 12.5 3.77 -1.44
Rue -1507.04 46.81 20645.67 10 0.5 12.5 3.77 -1.99
Rue -1506.26 47.23 20657.54 10 0.5 12.5 3.77 -2.11
Rue -1505.48 47.63 20669.41 10 0.5 12.5 3.77 -1.69
Rue -1504.7 48.03 20681.28 10 0.5 12.5 3.77 -2.17
Rue -1503.91 48.46 20693.15 10 0.5 12.5 3.77 -2.05
Rue -1503.26 48.83 20703.04 10 0.5 8.54 3.77 -2.17
Ruelle -1445.24 45.5 20504.52 6 0.5 12.46 53.53 -3.87
Ruelle -1435.72 46.21 20511.55 6 0.5 12.45 53.53 -2.99
Ruelle -1428.42 46.76 20517.35 6 0.5 7.45 48.17 -4.03
Ruelle -1422.5 47.46 20524.5 6 0.5 12.49 34.7 -4.46
Ruelle -1416.18 48.44 20534.5 6 0.5 12.46 29.92 -4.96
Ruelle -1408.62 49.47 20543.31 6 0.5 12.47 51.34 -5.08
Ruelle -1398 50.3 20547 6 0.5 12.61 90 -2.86
Ruelle -1389.11 50.8 20547.43 6 0.5 6.46 81.57 -3.91
Ruelle -1380.66 51.29 20549.62 6 0.5 12.28 72.36 -2.82
Ruelle -1369.69 51.89 20553.75 6 0.5 12.42 66.5 -3.03
Ruelle -1358.86 52.55 20558.45 6 0.5 12.42 66.5 -3.42
Ruelle -1348.04 53.27 20563.16 6 0.5 12.42 66.5 -3.48
Ruelle -1337.22 53.94 20567.86 6 0.5 12.42 66.5 -3.03
Ruelle -1330.9 54.33 20570.61 6 0.5 2.57 66.5 -4.36
Ruelle -1498.07 47.59 20653.52 6 0.5 12.53 94.6 -3.73
Ruelle -1486.2 48.39 20652.57 6 0.5 12.53 94.6 -3.97
Ruelle -1474.34 49.22 20651.61 6 0.5 12.53 94.6 -3.97
Ruelle -1462.48 50.07 20650.66 6 0.5 12.53 94.6 -4.2
Ruelle -1450.61 50.8 20649.7 6 0.5 12.52 94.6 -2.86
Ruelle -1438.75 51.39 20648.75 6 0.5 12.52 94.6 -2.86
Ruelle -1426.89 51.96 20647.8 6 0.5 12.51 94.6 -2.59
Ruelle -1418.98 52.33 20647.16 6 0.5 4.57 94.6 -2.89
Ruelle -1701.64 38.53 20501.46 6 0.5 12.5 23.37 -1.93
Ruelle -1696.92 38.87 20512.38 6 0.5 12.5 23.37 -1.32
Ruelle -1692.2 39.13 20523.3 6 0.5 12.5 23.37 -1.2
Ruelle -1687.48 39.52 20534.22 6 0.5 12.51 23.37 -2.53
Ruelle -1682.76 39.9 20545.15 6 0.5 12.5 23.37 -1.08
Ruelle -1678.04 40.16 20556.07 6 0.5 12.5 23.37 -1.44
Ruelle -1673.33 40.42 20566.99 6 0.5 12.5 23.37 -1.08
Ruelle -1669.98 40.58 20574.72 6 0.5 5.56 23.37 -1.16
Ruelle -1115.56 52.39 20308.61 6 0.5 12.58 -154.59 4.79
Ruelle -1120.69 51.58 20297.82 6 0.5 12.56 -154.59 3
Ruelle -1125.81 50.89 20287.03 6 0.5 12.57 -154.59 3.59
Ruelle -1130.93 49.93 20276.25 6 0.5 12.6 -154.59 5.62
Ruelle -1136.06 48.73 20265.46 6 0.5 12.6 -154.59 5.86
Ruelle -1141.18 47.51 20254.67 6 0.5 12.6 -154.59 5.8
Ruelle -1146.3 46.36 20243.89 6 0.5 12.59 -154.59 5.2
Ruelle -1149.93 45.6 20236.25 6 0.5 5.59 -154.59 4.88
Ruelle -1140.27 64.14 20515.93 6 0.5 12.48 -2.6 -1.69
Ruelle -1140.81 64.56 20527.8 6 0.5 12.49 -2.6 -2.29
Ruelle -1141.35 65.11 20539.66 6 0.5 12.49 -2.6 -3.01
Ruelle -1141.89 65.59 20551.53 6 0.5 12.48 -2.6 -1.69
Ruelle -1142.43 65.91 20563.39 6 0.5 12.48 -2.6 -1.42
Ruelle -1142.97 66.43 20575.26 6 0.5 12.5 -2.6 -3.52
Ruelle -1143.51 67.08 20587.12 6 0.5 12.49 -2.6 -2.77
Ruelle -1143.89 67.49 20595.53 6 0.5 5.56 -2.6 -2.89
Ruelle -1396.95 35.05 20178.32 6 0.5 8.58 -132.23 1.79
Ruelle -1404.34 35.12 20171.61 6 0.5 12.58 -132.23 -1.85
Ruelle -1413.2 35.49 20163.57 6 0.5 12.58 -132.23 -1.73
Ruelle -1422.07 35.92 20155.52 6 0.5 12.58 -132.23 -2.39
Ruelle -1430.93 36.44 20147.48 6 0.5 12.58 -132.23 -2.54
Ruelle -1439.8 37 20139.43 6 0.5 12.59 -132.23 -2.84
Ruelle -1448.66 37.46 20131.39 6 0.5 12.57 -132.23 -1.56
Ruelle -1456.05 37.68 20124.68 6 0.5 8.58 -132.23 -0.9
Ruelle -1241.48 35.91 20060.91 6 0.5 12.57 49.12 3.26
Ruelle -1232.45 35.42 20068.73 6 0.5 12.55 49.12 1.41
Ruelle -1223.42 35.27 20076.55 6 0.5 12.55 49.12 0.06
Ruelle -1214.38 35.47 20084.37 6 0.5 12.56 49.12 -1.98
Ruelle -1205.35 35.69 20092.19 6 0.5 12.55 49.12 -0.18
Ruelle -1196.31 35.72 20100.01 6 0.5 12.55 49.12 -0.06
Ruelle -1187.28 35.91 20107.83 6 0.5 12.55 49.12 -1.8
Ruelle -1180.88 36.28 20113.37 6 0.5 5.59 49.12 -4.02
Ruelle -1057.67 64.39 20486.07 6 0.5 12.49 176.82 1.81
Ruelle -1057.01 63.91 20474.2 6 0.5 12.5 176.82 2.83
Ruelle -1056.35 63.45 20462.33 6 0.5 12.49 176.82 1.63
Ruelle -1055.69 63.23 20450.46 6 0.5 12.49 176.82 0.51
Ruelle -1055.03 62.9 20438.59 6 0.5 12.5 176.82 2.62
Ruelle -1054.37 62.29 20426.73 6 0.5 12.51 176.82 3.25
Ruelle -1053.71 61.48 20414.86 6 0.5 12.52 176.82 4.57
Ruelle -1053.19 60.74 20405.46 6 0.5 7.55 176.82 4.33
Ruelle -1512.94 47.21 20667.52 6 0.5 12.52 -85.03 1.92
Ruelle -1524.81 46.77 20668.55 6 0.5 12.53 -85.03 2.28
Ruelle -1536.68 46.15 20669.58 6 0.5 12.54 -85.03 3.72
Ruelle -1548.55 45.5 20670.61 6 0.5 12.53 -85.03 2.52
Ruelle -1560.42 44.91 20671.65 6 0.5 12.53 -85.03 3.12
Ruelle -1572.29 44.45 20672.68 6 0.5 12.52 -85.03 1.32
Ruelle -1584.16 44.12 20673.71 6 0.5 12.52 -85.03 1.8
Ruelle -1594.55 43.82 20674.61 6 0.5 9.54 -85.03 1.44
Ruelle -1788 37.41 20513 6 0.5 12.6 0 -0.9
Ruelle -1788 37.54 20525 6 0.5 12.6 0 -0.42
Ruelle -1788 37.68 20537 6 0.5 12.6 0 -0.84
Ruelle -1788 37.89 20549 6 0.5 12.6 0 -1.19
Ruelle -1788 38.11 20561 6 0.5 12.6 0 -0.95
Ruelle -1788 38.31 20573 6 0.5 12.6 0 -0.9
Ruelle -1788 38.47 20585 6 0.5 12.6 0 -0.66
Ruelle -1788 38.51 20594.5 6 0.5 7.6 0 0.41
Ruelle -1400.27 53.49 20650.75 6 0.5 12.63 73.01 -4.53
Ruelle -1388.8 54.49 20654.26 6 0.5 12.64 73.01 -4.94
Ruelle -1377.33 55.49 20657.76 6 0.5 12.63 73.01 -4.59
Ruelle -1365.86 56.26 20661.27 6 0.5 12.61 73.01 -2.8
Ruelle -1354.39 56.95 20664.77 6 0.5 12.62 73.01 -3.76
Ruelle -1342.92 57.88 20668.27 6 0.5 12.64 73.01 -5.12
Ruelle -1331.45 58.88 20671.78 6 0.5 12.63 73.01 -4.41
Ruelle -1319.98 59.83 20675.28 6 0.5 12.63 73.01 -4.65
Ruelle -1308.51 60.81 20678.79 6 0.5 12.63 73.01 -4.68
Ruelle -1300.39 61.47 20681.27 6 0.5 5.61 73.01 -3.94
Ruelle -1179.38 62.22 20511.87 6 0.5 12.39 -3.73 -3.16
Ruelle -1180.15 62.9 20523.62 6 0.5 12.39 -3.73 -3.4
Ruelle -1180.91 63.55 20535.36 6 0.5 12.38 -3.73 -2.92
Ruelle -1181.79 64.08 20547.09 6 0.5 12.36 -4.76 -2.31
Ruelle -1183.91 64.31 20558.62 6 0.5 12.41 -16.09 0.12
Ruelle -1187.18 64.31 20569.96 6 0.5 12.41 -16.09 -0.18
Ruelle -1190.45 64.48 20581.31 6 0.5 12.41 -16.09 -1.39
Ruelle -1193.73 64.86 20592.65 6 0.5 12.42 -16.09 -2.3
Ruelle -1196.5 65.12 20604.06 6 0.5 12.28 -11.25 -0.25
Ruelle -1198.29 65.22 20615.57 6 0.5 12.24 -6.34 -0.74
Ruelle -1199.43 65.29 20627.14 6 0.5 12.22 -4.95 0.06
Ruelle -1199.72 65.41 20638.72 6 0.5 12.2 2.05 -1.24
Ruelle -1199.31 65.7 20650.31 6 0.5 12.2 2.05 -1.61
Ruelle -1198.58 66.03 20661.81 6 0.5 12.08 5.26 -1.69
Ruelle -1197.22 66.41 20673.2 6 0.5 12.07 8.33 -2.12
Ruelle -1194.57 66.8 20684.48 6 0.5 12.4 18.03 -1.7
Ruelle -1190.91 67.31 20695.7 6 0.5 12.42 18.03 -3.27
Ruelle -1187.26 67.87 20706.91 6 0.5 12.41 18.03 -2.18
Ruelle -1184.22 68.1 20716.26 6 0.5 8.46 18.03 -0.09
Ruelle -1702.41 39.12 20520.91 6 0.5 12.56 -34.78 -1.2
Ruelle -1709.23 39.31 20530.73 6 0.5 12.55 -34.78 -0.6
Ruelle -1716.05 39.31 20540.55 6 0.5 12.55 -34.78 0.63
Ruelle -1722.31 39.2 20550.06 6 0.5 11.44 -31.8 0.46
Ruelle -1727.5 39.15 20560 6 0.5 12.24 -23.63 0.03
Ruelle -1731.42 39.07 20570.67 6 0.5 11.73 -16.53 0.84
Ruelle -1732.65 39.16 20581.65 6 0.5 11.92 3.58 -1.71
Ruelle -1731.72 39.4 20591.04 6 0.5 8.18 8.74 -1.09
Ruelle -1729.43 39.63 20600.36 6 0.5 12.26 17.1 -1.63
Ruelle -1726 39.97 20611.5 6 0.5 12.26 17.1 -1.66
Ruelle -1723.23 40.19 20622.73 6 0.5 12.11 10.61 -0.56
Ruelle -1721.58 40.24 20634.19 6 0.5 12.27 5.74 0.06
Ruelle -1721 40.39 20646 6 0.5 12.6 0 -1.49
Ruelle -1721 40.67 20658 6 0.5 12.6 0 -1.19
Ruelle -1721 40.86 20670 6 0.5 12.6 0 -0.6
Ruelle -1721 40.96 20682 6 0.5 12.6 0 -0.3
Ruelle -1721 41.09 20693.5 6 0.5 11.6 0 -1.11
Ruelle -1875.5 36.27 20334.83 6 0.5 12.43 -49.57 1.33
Ruelle -1884.5 36.08 20342.5 6 0.5 12.42 -49.57 0.48
Ruelle -1893.5 35.89 20350.17 6 0.5 12.43 -49.57 1.33
Ruelle -1902.89 35.7 20357.33 6 0.5 12.43 -55.71 0.54
Ruelle -1912.67 35.64 20364 6 0.5 12.43 -55.71 0.06
Ruelle -1922.01 35.67 20369.38 6 0.5 10.4 -65.33 -0.44
Ruelle -1932 35.63 20373.5 6 0.5 12.43 -69.44 0.73
Ruelle -1942.23 35.44 20377 6 0.5 10.4 -73.15 1.32
Ruelle -1952.75 35.31 20379.25 6 0.5 12.39 -81.87 0.18
Ruelle -1964.42 35.37 20380.92 6 0.5 12.39 -81.87 -0.79
Ruelle -1974.62 35.45 20382.38 6 0.5 9.44 -81.87 -0
Ruelle -1123.17 50.31 20278.5 6 0.5 12.54 125.91 1.92
Ruelle -1113.5 49.92 20271.5 6 0.5 12.54 125.91 1.86
Ruelle -1103.83 49.58 20264.5 6 0.5 12.54 125.91 1.35
Ruelle -1093.95 49.37 20258.16 6 0.5 12.2 119.36 0.68
Ruelle -1083.71 49.33 20252.74 6 0.5 12.18 116.45 -0.28
Ruelle -1073.16 49.34 20247.95 6 0.5 12.21 112.38 0.25
Ruelle -1062.27 49.16 20243.89 6 0.5 12.26 108.51 1.47
Ruelle -1051.19 48.91 20240.26 6 0.5 12.27 107.74 0.98
Ruelle -1043.31 48.86 20237.74 6 0.5 5.46 107.74 -1.25
Ruelle -1363.48 56.4 20668.38 6 0.5 12.45 -24.78 0.82
Ruelle -1368.45 56.09 20679.14 6 0.5 12.46 -24.78 2.17
Ruelle -1373.06 55.79 20690.04 6 0.5 12.44 -21.07 0.73
Ruelle -1377.06 55.57 20701.19 6 0.5 12.46 -18.43 1.42
Ruelle -1380.81 55.34 20712.44 6 0.5 12.46 -18.43 0.75
Ruelle -1384.56 55.36 20723.69 6 0.5 12.46 -18.43 -0.97
Ruelle -1388.55 55.59 20734.79 6 0.5 12.35 -21.04 -1.22
Ruelle -1392.93 55.75 20745.66 6 0.5 12.28 -22.93 -0.37
Ruelle -1397.1 55.85 20755.52 6 0.5 10.34 -22.93 -0.74
Ruelle -1778.13 33.97 20348.06 6 0.5 12.5 -178.78 -3.37
Ruelle -1778.38 34.71 20336.19 6 0.5 12.5 -178.78 -3.73
Ruelle -1778.63 35.71 20324.32 6 0.5 12.54 -178.78 -5.89
Ruelle -1778.88 36.83 20312.44 6 0.5 12.52 -178.78 -4.93
Ruelle -1779.14 37.75 20300.57 6 0.5 12.5 -178.78 -3.88
Ruelle -1779.39 38.21 20288.69 6 0.5 12.48 -178.78 -0.57
Ruelle -1779.64 38.31 20276.82 6 0.5 12.48 -178.78 -0.42
Ruelle -1779.88 38.37 20265.44 6 0.5 11.49 -178.78 -0.2
Ruelle -1058 65.01 20501.67 6 0.5 12.12 -10.01 -2.46
Ruelle -1059.39 65.41 20511.11 6 0.5 8.2 -5.88 -2.4
Ruelle -1059.11 65.9 20520.56 6 0.5 12.03 6.71 -3.26
Ruelle -1057.31 66.6 20531.93 6 0.5 12.26 11.21 -3.69
Ruelle -1054.82 67.46 20543.36 6 0.5 12.42 13.39 -4.73
Ruelle -1052.09 68.21 20554.82 6 0.5 12.39 13.39 -2.58
Ruelle -1049.36 68.74 20566.27 6 0.5 12.39 13.39 -2.52
Ruelle -1049 69.23 20577.75 6 0.5 12.28 -9.87 -2.33
Ruelle -1050.81 69.5 20585.63 6 0.5 5.16 -20.73 -0.63
Ruelle -1055.31 69.65 20592.38 6 0.5 12.42 -38.66 -1.24
Ruelle -1062.69 69.95 20601.62 6 0.5 12.43 -38.66 -1.67
Ruelle -1070.71 70.11 20610.33 6 0.5 12.51 -46.5 0.12
Ruelle -1079.41 70.14 20618.49 6 0.5 12.53 -47.2 -0.42
Ruelle -1088.16 70.12 20626.59 6 0.5 12.53 -47.2 0.63
Ruelle -1097.35 69.89 20634.09 6 0.5 12.43 -54.37 1.6
Ruelle -1107.05 69.63 20640.86 6 0.5 12.43 -55.81 0.85
Ruelle -1116.83 69.5 20647.51 6 0.5 12.43 -55.81 0.48
Ruelle -1126.62 69.38 20654.15 6 0.5 12.43 -55.81 0.61
Ruelle -1136.4 69.18 20660.8 6 0.5 12.43 -55.81 1.33
Ruelle -1145.95 68.96 20667.73 6 0.5 12.38 -52.27 0.88
Ruelle -1154.94 68.57 20675.33 6 0.5 12.41 -47.29 2.88
Ruelle -1163.61 68.12 20683.33 6 0.5 12.4 -47.29 1.46
Ruelle -1172.28 67.95 20691.33 6 0.5 12.39 -47.29 0.24
Ruelle -1180.94 67.92 20699.33 6 0.5 12.39 -47.29 0.03
Ruelle -1185.64 67.92 20703.67 6 0.5 1.58 -47.29 -0.36
Ruelle -1205.74 36.28 20016.2 6 0.5 12.58 45.44 3.35
Ruelle -1197.21 35.57 20024.59 6 0.5 12.58 45.44 3.38
Ruelle -1188.69 35.1 20032.98 6 0.5 12.57 45.44 1.17
Ruelle -1180.16 34.93 20041.38 6 0.5 12.56 45.44 0.48
Ruelle -1171.64 34.81 20049.77 6 0.5 12.56 45.44 0.6
Ruelle -1163.11 34.88 20058.16 6 0.5 12.57 45.44 -1.2
Ruelle -1154.59 35.18 20066.56 6 0.5 12.57 45.44 -1.68
Ruelle -1146.07 35.68 20074.95 6 0.5 12.58 45.44 -3.11
Ruelle -1137.54 36.48 20083.34 6 0.5 12.6 45.44 -4.6
Ruelle -1129.02 37.38 20091.74 6 0.5 12.59 45.44 -3.94
Ruelle -1120.49 38.12 20100.13 6 0.5 12.58 45.44 -3.17
Ruelle -1111.97 38.86 20108.52 6 0.5 12.59 45.44 -3.94
Ruelle -1103.44 39.71 20116.92 6 0.5 12.59 45.44 -4.15
Ruelle -1094.92 40.62 20125.31 6 0.5 12.6 45.44 -4.57
Ruelle -1086.39 41.56 20133.7 6 0.5 12.6 45.44 -4.42
Ruelle -1081.07 42.09 20138.95 6 0.5 3.59 45.44 -2.39
Ruelle -1296.11 35.97 20086.75 6 0.5 9.59 -136.25 1.75
Ruelle -1303.36 36.37 20079.18 6 0.5 12.64 -136.25 -5.12
Ruelle -1311.65 37.24 20070.52 6 0.5 12.61 -136.25 -3.22
Ruelle -1319.94 37.8 20061.86 6 0.5 12.6 -136.25 -2.15
Ruelle -1328.23 38.14 20053.2 6 0.5 12.59 -136.25 -1.02
Ruelle -1336.52 38.24 20044.54 6 0.5 12.59 -136.25 -0
Ruelle -1344.8 38.31 20035.88 6 0.5 12.59 -136.25 -0.66
Ruelle -1353.09 38.5 20027.22 6 0.5 12.59 -136.25 -1.16
Ruelle -1358.62 38.64 20021.44 6 0.5 4.6 -136.25 -0.45
Ruelle -1795.83 37.38 20541.83 6 0.5 12.27 -91.68 2.45
Ruelle -1807.49 37.05 20541.49 6 0.5 12.26 -91.68 0.86
Ruelle -1819.13 36.85 20541.24 6 0.5 12.24 -90.77 1.11
Ruelle -1830.63 36.74 20542.11 6 0.5 12.13 -80.54 -0.06
Ruelle -1842.04 36.64 20544.37 6 0.5 12.34 -77.07 1.04
Ruelle -1853.04 36.42 20547.22 6 0.5 11.6 -73.74 1.17
Ruelle -1863.16 36.21 20549.88 6 0.5 10.54 -76.97 1.15
Ruelle -1874 35.88 20551 6 0.5 12.61 -90 2.15
Ruelle -1884.76 35.46 20548.91 6 0.5 11.01 -113.67 2.2
Ruelle -1894.12 35.09 20543.29 6 0.5 12.18 -127.57 1.67
Ruelle -1902.95 34.75 20535.68 6 0.5 12.39 -133.87 1.7
Ruelle -1911.33 34.42 20527.33 6 0.5 12.48 -135.91 1.51
Ruelle -1919.6 34.2 20518.8 6 0.5 12.48 -135.91 0.54
Ruelle -1927.87 33.97 20510.27 6 0.5 12.49 -135.91 1.75
Ruelle -1936.24 33.63 20502.12 6 0.5 12.09 -132.51 1.5
Ruelle -1942.24 33.43 20496.62 6 0.5 5.39 -132.51 1.2
Ruelle -1602.03 37.12 20226.39 6 0.5 11.57 147.17 0.82
Ruelle -1595.81 37.14 20216.76 6 0.5 12.57 147.17 -0.96
Ruelle -1589.32 37.29 20206.7 6 0.5 12.57 147.17 -0.48
Ruelle -1583.78 37.45 20196.24 6 0.5 12.4 157.08 -1.09
Ruelle -1579.38 37.74 20185.3 6 0.5 12.41 159.08 -1.7
Ruelle -1575.16 38.02 20174.27 6 0.5 12.41 159.08 -1
Ruelle -1570.66 38.1 20163.34 6 0.5 12.43 156.18 0.15
Ruelle -1565.79 38.03 20152.55 6 0.5 12.45 155.22 0.6
Ruelle -1561.66 37.93 20143.59 6 0.5 8.5 155.22 0.54
Ruelle -1738.76 34.42 20345.14 6 0.5 12.31 146.31 -2.69
Ruelle -1732.27 34.88 20335.41 6 0.5 12.3 146.31 -1.84
Ruelle -1725.78 35.23 20325.68 6 0.5 12.3 146.31 -1.59
Ruelle -1719.72 35.48 20315.69 6 0.5 12.3 151.12 -0.89
Ruelle -1714.11 35.82 20305.43 6 0.5 12.31 151.56 -2.42
Ruelle -1709.21 36.22 20295.3 6 0.5 11.43 157.08 -1.59
Ruelle -1705.21 36.57 20284.63 6 0.5 12.59 161.57 -1.94
Ruelle -1702.56 36.98 20273.12 6 0.5 12.35 172.64 -2.04
Ruelle -1701.16 37.48 20261.46 6 0.5 12.36 173.66 -2.8
Ruelle -1699.86 37.96 20249.78 6 0.5 12.35 173.66 -1.89
Ruelle -1698.27 38.3 20238.25 6 0.5 12.15 170.61 -1.43
Ruelle -1696.2 38.44 20227.9 6 0.5 10.19 166.29 -0
Ruelle -1692.47 38.34 20218.38 6 0.5 11.6 151.93 1.04
Ruelle -1686.66 38.24 20208.62 6 0.5 12.35 146.67 0.06
Ruelle -1680 38.54 20199 6 0.5 12.27 143.97 -3.01
Ruelle -1674.29 39.04 20191.14 6 0.5 8.38 143.97 -2.95
Ruelle -1666.15 35.33 20407.31 6 0.5 12.57 162.03 1.32
Ruelle -1662.46 35.02 20395.92 6 0.5 12.57 162.03 1.68
Ruelle -1658.77 34.72 20384.54 6 0.5 12.57 162.03 1.23
Ruelle -1654.73 34.41 20373.27 6 0.5 12.59 158.54 1.7
Ruelle -1650.42 34.09 20362.62 6 0.5 11.6 157.38 1.5
Ruelle -1646 33.87 20352 6 0.5 12.6 157.38 0.72
Ruelle -1642.35 33.63 20343.23 6 0.5 7.61 157.38 2.66
Ruelle -1107.16 53.35 20316.47 6 0.5 12.34 85.36 -2.84
Ruelle -1095.47 53.95 20317.42 6 0.5 12.34 85.36 -2.96
Ruelle -1083.79 54.43 20318.37 6 0.5 12.33 85.36 -1.71
Ruelle -1072.06 54.71 20319.01 6 0.5 12.38 88.38 -1.09
Ruelle -1060.28 54.94 20319.28 6 0.5 12.39 88.98 -1.09
Ruelle -1048.49 55.12 20319.49 6 0.5 12.39 88.98 -0.73
Ruelle -1036.7 55.18 20319.7 6 0.5 12.39 88.98 0.24
Ruelle -1025.4 55.15 20319.9 6 0.5 11.41 88.98 -0
Ruelle -1567.51 40.59 20486.84 6 0.5 12.33 4.76 -2.81
Ruelle -1566.54 41.09 20498.51 6 0.5 12.32 4.76 -2.08
Ruelle -1565.57 41.6 20510.19 6 0.5 12.33 4.76 -2.93
Ruelle -1566.26 42.06 20521.71 6 0.5 12.21 -11.75 -1.51
Ruelle -1569.03 42.24 20533.02 6 0.5 12.29 -15.7 -0.25
Ruelle -1572.54 42.41 20544.21 6 0.5 12.4 -19.09 -1.43
Ruelle -1576.23 42.63 20554.89 6 0.5 11.41 -19.09 -0.8
Ruelle -1139.18 63.7 20502.09 6 0.5 12.43 -178.24 2.3
Ruelle -1139.55 63.2 20490.27 6 0.5 12.44 -178.24 2.54
Ruelle -1139.91 62.69 20478.45 6 0.5 12.43 -178.24 2.36
Ruelle -1140.27 62.09 20466.64 6 0.5 12.45 -178.24 3.45
Ruelle -1140.64 61.26 20454.82 6 0.5 12.46 -178.24 4.59
Ruelle -1141.38 60.41 20443.11 6 0.5 12.27 -174.44 3.68
Ruelle -1142.89 59.62 20431.63 6 0.5 12.15 -170.54 4.09
Ruelle -1146.51 58.59 20420.62 6 0.5 12.58 -153.4 5.96
Ruelle -1152.34 57.33 20410.23 6 0.5 12.61 -148.02 6.07
Ruelle -1159 56.4 20400.33 6 0.5 12.55 -144.09 2.82
Ruelle -1166 55.81 20390.67 6 0.5 12.55 -144.09 2.88
Ruelle -1171.54 55.23 20382.48 6 0.5 8.48 -148.67 4
Ruelle -1175.35 54.68 20373.47 6 0.5 12.45 -162.65 2.66
Ruelle -1178.27 54.08 20362.15 6 0.5 12.2 -168.53 3.21
Ruelle -1180.21 53.38 20351.74 6 0.5 10.24 -170.54 4.58
Ruelle -1218.57 59.1 20494.7 6 0.5 12.41 -37.18 -0.85
Ruelle -1225.7 59.13 20504.11 6 0.5 12.41 -37.18 0.58
Ruelle -1232.84 58.87 20513.51 6 0.5 12.41 -37.18 1.97
Ruelle -1239.45 58.61 20523.31 6 0.5 12.47 -30.91 0.48
Ruelle -1245.5 58.7 20533.52 6 0.5 12.48 -30.34 -1.33
Ruelle -1251.5 58.94 20543.77 6 0.5 12.48 -30.34 -0.96
Ruelle -1257.5 59.21 20554.02 6 0.5 12.48 -30.34 -1.69
Ruelle -1260.75 59.38 20559.57 6 0.5 1.59 -30.34 1.45
Ruelle -1382.22 56.12 20738.44 6 0.5 12.21 85.6 -3.03
Ruelle -1370.67 56.93 20739.33 6 0.5 12.23 85.6 -4.93
Ruelle -1359.16 58.02 20740.99 6 0.5 12.36 78.08 -5.79
Ruelle -1347.73 59.26 20743.66 6 0.5 12.45 75.62 -6.18
Ruelle -1336.32 60.53 20746.59 6 0.5 12.45 75.62 -6.18
Ruelle -1325.8 61.57 20749.02 6 0.5 10.44 78.52 -4.66
Ruelle -1318.56 62.12 20749.81 6 0.5 5.5 94.4 -3.51
Ruelle -1310.88 62.52 20747.38 6 0.5 12.03 113.2 -2.51
Ruelle -1300.51 62.89 20742.22 6 0.5 12.37 119.61 -1.22
Ruelle -1290.32 62.95 20736.18 6 0.5 12.51 121.66 0.69
Ruelle -1280.18 62.98 20729.93 6 0.5 12.52 121.66 -1.05
Ruelle -1270.04 63.43 20723.68 6 0.5 12.53 121.66 -3.24
Ruelle -1259.9 64.02 20717.42 6 0.5 12.52 121.66 -2.4
Ruelle -1249.76 64.72 20711.17 6 0.5 12.55 121.66 -4.32
Ruelle -1239.4 65.39 20705.85 6 0.5 12.06 112.47 -2.25
Ruelle -1229.1 65.81 20702.12 6 0.5 11.1 107.09 -2.05
Ruelle -1218.25 66.22 20699.75 6 0.5 12.39 98.13 -2.19
Ruelle -1206.58 66.69 20698.08 6 0.5 12.4 98.13 -2.4
Ruelle -1196.38 67.08 20696.62 6 0.5 9.44 98.13 -1.82
Ruelle -1539.97 45.97 20675.84 6 0.5 12.44 -9.46 -0
Ruelle -1541.92 45.96 20687.51 6 0.5 12.44 -9.46 0.12
Ruelle -1543.86 45.96 20699.19 6 0.5 12.44 -9.46 -0.12
Ruelle -1547 45.93 20710.57 6 0.5 12.5 -21.32 0.42
Ruelle -1551.43 45.82 20721.62 6 0.5 12.53 -22.38 0.66
Ruelle -1555.97 45.78 20732.65 6 0.5 12.53 -22.38 -0.36
Ruelle -1558.62 45.78 20739.08 6 0.5 2.59 -22.38 2.16
Ruelle -1505.38 48.98 20717.25 6 0.5 12.35 26.57 -2.93
Ruelle -1500.12 49.63 20727.75 6 0.5 12.36 26.57 -3.41
Ruelle -1495.06 50.23 20737.19 6 0.5 10.3 30.2 -2.95
Ruelle -1488.5 50.93 20745.5 6 0.5 12.3 45 -4.41
Ruelle -1479.72 51.79 20752.34 6 0.5 11.42 59.75 -4.37
Ruelle -1469.41 52.39 20755.41 6 0.5 11.92 86.42 -1.9
Ruelle -1460.93 52.7 20755.6 6 0.5 6.29 93.26 -2.52
Ruelle -1452.37 53.09 20753.77 6 0.5 12.53 106.31 -2.52
Ruelle -1440.93 53.61 20750.42 6 0.5 12.53 106.31 -2.49
Ruelle -1429.49 54.12 20747.07 6 0.5 12.53 106.31 -2.43
Ruelle -1420.42 54.49 20744.74 6 0.5 7.42 101.15 -1.89
Ruelle -1411.31 54.84 20744.31 6 0.5 12.16 87.71 -2.36
Ruelle -1399.77 55.39 20744.77 6 0.5 12.16 87.71 -3.1
Ruelle -1716.92 41.44 20704.77 6 0.5 12.17 61.39 -2.1
Ruelle -1706.77 41.83 20710.31 6 0.5 12.17 61.39 -1.73
Ruelle -1696.08 42.3 20714.93 6 0.5 12.44 71.7 -2.9
Ruelle -1684.74 42.84 20718.47 6 0.5 12.53 73.69 -2.28
Ruelle -1673.3 43.18 20721.81 6 0.5 12.52 73.69 -0.96
Ruelle -1662.45 43.48 20725.26 6 0.5 11.47 71.01 -2.08
Ruelle -1652.24 43.79 20730.09 6 0.5 12.45 58.82 -1.12
Ruelle -1642.11 44.07 20736.22 6 0.5 12.45 58.82 -1.57
Ruelle -1631.98 44.27 20742.36 6 0.5 12.45 58.82 -0.39
Ruelle -1622.18 44.33 20747.88 6 0.5 11.26 62.58 -0.24
Ruelle -1612.11 44.38 20752.33 6 0.5 11.99 69.44 -0.25
Ruelle -1601.17 44.59 20754.94 6 0.5 11.89 83.78 -1.9
Ruelle -1591.31 44.85 20755.62 6 0.5 9.1 89.11 -1.01
Ruelle -1581.44 45.01 20753.81 6 0.5 12.46 108.43 -0.72
Ruelle -1570.19 45.24 20750.06 6 0.5 12.46 108.43 -1.51
Ruelle -1561.28 45.61 20747.09 6 0.5 7.53 108.43 -3.62
Ruelle -1339.89 35.58 20132.89 6 0.5 12.35 60.52 2.26
Ruelle -1329.67 35.18 20138.67 6 0.5 12.35 60.52 1.65
Ruelle -1319.86 34.86 20145.07 6 0.5 12.33 53.16 1.44
Ruelle -1310.62 34.87 20152.31 6 0.5 12.37 50.71 -1.55
Ruelle -1301.46 35.22 20159.52 6 0.5 12.15 52.91 -1.86
Ruelle -1292.71 35.7 20165.93 6 0.5 10.76 54.74 -3.24
Ruelle -1286 36.35 20174 6 0.5 12.12 26.57 -3.61
Ruelle -1281.56 37.07 20184.74 6 0.5 12.42 18.42 -3.52
Ruelle -1277.9 37.91 20195.98 6 0.5 12.48 17.7 -4.59
Ruelle -1274.3 38.67 20207.26 6 0.5 12.45 17.7 -2.78
Ruelle -1270.7 39.22 20218.54 6 0.5 12.45 17.7 -2.48
Ruelle -1268.45 39.57 20225.59 6 0.5 3.57 17.7 -3.62
Ruelle -1262.46 39.66 20220.27 6 0.5 12.35 129.4 -1.04
Ruelle -1253.38 39.7 20212.81 6 0.5 12.35 129.4 0.61
Ruelle -1244.3 39.76 20205.35 6 0.5 12.35 129.4 -1.22
Ruelle -1235.1 39.96 20197.95 6 0.5 12.46 128.26 -0.72
Ruelle -1225.96 40.04 20191.2 6 0.5 11.48 124.47 -0.07
Ruelle -1216.62 40.09 20185.53 6 0.5 11.6 118.07 -0.46
Ruelle -1206.35 40.09 20180.44 6 0.5 12.53 114.8 0.48
Ruelle -1195.5 40 20175.5 6 0.5 12.52 114.15 0.36
Ruelle -1184.62 40.1 20170.62 6 0.5 12.52 114.15 -1.32
Ruelle -1173.75 40.41 20165.75 6 0.5 12.52 114.15 -1.68
Ruelle -1162.88 40.8 20160.88 6 0.5 12.53 114.15 -2.04
Ruelle -1152.16 41.13 20155.66 6 0.5 12.52 117.74 -1.08
Ruelle -1141.78 41.11 20149.78 6 0.5 12.57 121.33 1.2
Ruelle -1131.62 40.81 20143.48 6 0.5 12.55 122.24 1.68
Ruelle -1121.7 40.59 20136.89 6 0.5 12.48 124.99 0.48
Ruelle -1111.97 40.51 20130.08 6 0.5 12.48 124.99 0.24
Ruelle -1103.05 40.32 20123.84 6 0.5 10.5 124.99 1.92
Ruelle -1336.33 38.4 20032.4 6 0.5 12.39 127.65 -0.97
Ruelle -1327 38.57 20025.2 6 0.5 12.39 127.65 -0.67
Ruelle -1317.67 38.74 20018 6 0.5 12.39 127.65 -0.97
Ruelle -1308.61 38.84 20011.37 6 0.5 11.27 124.65 -0
Ruelle -1298.89 38.89 20006.33 6 0.5 11.99 110.56 -0.5
Ruelle -1287.99 38.99 20003.04 6 0.5 12.03 103.13 -0.5
Ruelle -1276.74 38.98 20000.89 6 0.5 12.09 98.43 0.62
Ruelle -1265.37 38.79 20000.37 6 0.5 11.99 86.82 1.26
Ruelle -1253.91 38.48 20001.23 6 0.5 12.21 84.57 1.85
Ruelle -1242.26 38.05 20002.57 6 0.5 12.45 82.41 2.36
Ruelle -1230.52 37.48 20004.13 6 0.5 12.46 82.41 3.14
Ruelle -1218.78 36.76 20005.7 6 0.5 12.47 82.41 3.8
Ruelle -1210.96 36.45 20006.74 6 0.5 4.55 82.41 -2.36
Ruelle -1339.29 38.27 20049.82 6 0.5 12.6 -61.93 0.45
Ruelle -1349.57 38.25 20054.71 6 0.5 11.39 -67.49 -0.23
Ruelle -1360.11 38.23 20058.56 6 0.5 12.27 -72.26 0.37
Ruelle -1371 38.25 20062.33 6 0.5 11.99 -69.44 -0.5
Ruelle -1379.37 38.25 20066.37 6 0.5 7.92 -56.14 0.78
Ruelle -1386.65 38.18 20072.65 6 0.5 12.58 -45 0.12
Ruelle -1392.09 38.11 20078.41 6 0.5 4.5 -38.25 1.84
Ruelle -1395.06 37.83 20085.59 6 0.5 12.44 -17.35 2.06
Ruelle -1397.62 37.56 20095.56 6 0.5 9.41 -10.48 0.81
Ruelle -1398.94 37.39 20105.77 6 0.5 12.39 -4.97 1.03
Ruelle -1399.96 37.03 20117.51 6 0.5 12.4 -4.97 2.43
Ruelle -1400.98 36.49 20129.26 6 0.5 12.4 -4.97 2.88
Ruelle -1402.28 36.11 20139.99 6 0.5 10.45 -9.28 0.98
Ruelle -1404.69 35.88 20150.62 6 0.5 12.59 -15.64 1.31
Ruelle -1407.65 35.58 20161.19 6 0.5 10.59 -15.64 1.86
Ruelle -1862.6 36.29 20327.2 6 0.5 12.37 144.69 -1.83
Ruelle -1855.8 36.67 20317.6 6 0.5 12.37 144.69 -1.89
Ruelle -1850.15 37.12 20309.05 6 0.5 9.36 149.04 -3.35
Ruelle -1845.7 37.59 20299.9 6 0.5 12.27 157.83 -2.09
Ruelle -1841.3 38.11 20289.1 6 0.5 12.28 157.83 -3.07
Ruelle -1838.55 38.49 20282.35 6 0.5 3.52 157.83 -2.46
Ruelle -1424.17 34.67 20234 6 0.5 12.44 80.27 1.81
Ruelle -1412.5 34.62 20236 6 0.5 12.44 80.27 -1.36
Ruelle -1400.83 34.88 20238 6 0.5 12.44 80.27 -1.18
Ruelle -1389.08 35.06 20239.24 6 0.5 12.45 87.65 -0.57
Ruelle -1377.24 35.39 20239.73 6 0.5 12.46 87.65 -2.57
Ruelle -1365.41 35.92 20240.22 6 0.5 12.46 87.65 -2.54
Ruelle -1353.57 36.47 20240.7 6 0.5 12.46 87.65 -2.84
Ruelle -1341.73 37.01 20241.19 6 0.5 12.46 87.65 -2.36
Ruelle -1329.89 37.58 20241.68 6 0.5 12.47 87.65 -3.14
Ruelle -1318.13 38.42 20242.93 6 0.5 12.51 80.17 -4.94
Ruelle -1306.44 39.33 20245.11 6 0.5 12.52 78.69 -3.85
Ruelle -1294.78 40.16 20247.44 6 0.5 12.53 78.69 -4.18
Ruelle -1287.97 40.67 20248.81 6 0.5 2.59 78.69 -3.97
Ruelle -1262.44 40.32 20231.6 6 0.5 12.28 51.71 -5.77
Ruelle -1253.32 41.49 20238.8 6 0.5 12.28 51.71 -5.65
Ruelle -1245.15 42.51 20246.99 6 0.5 12.31 38.2 -4.41
Ruelle -1238.63 43.43 20256.71 6 0.5 12.46 29.54 -4.59
Ruelle -1232.8 44.33 20267 6 0.5 12.45 29.54 -4.11
Ruelle -1227.72 45.11 20276.52 6 0.5 10.38 26.34 -4.1
Ruelle -1224.22 45.93 20286.56 6 0.5 12.28 13.24 -4.6
Ruelle -1222.1 46.87 20298.03 6 0.5 12.35 7.7 -4.58
Ruelle -1220.81 47.86 20309.7 6 0.5 12.44 4.97 -5.09
Ruelle -1219.79 48.85 20321.45 6 0.5 12.43 4.97 -4.49
Ruelle -1218.77 49.86 20333.19 6 0.5 12.44 4.97 -5.33
Ruelle -1218.13 50.56 20340.53 6 0.5 3.56 4.97 -5.81
Ruelle -1844 34.79 20464.67 6 0.5 12.4 137.29 0.97
Ruelle -1836.18 34.73 20455.8 6 0.5 12.45 139.88 -0.42
Ruelle -1828.73 34.76 20446.55 6 0.5 12.53 142.43 0.18
Ruelle -1821.45 34.68 20437.09 6 0.5 12.53 142.43 0.6
Ruelle -1813.91 34.56 20428.68 6 0.5 11.34 133.29 0.53
Ruelle -1804.4 34.53 20423.4 6 0.5 12.25 105.95 -0.12
Ruelle -1793.03 34.36 20420.9 6 0.5 12.29 98.86 1.72
Ruelle -1781.42 34.14 20419.33 6 0.5 12.34 96.52 0.49
Ruelle -1769.75 34.18 20418 6 0.5 12.34 96.52 -0.85
Ruelle -1762.46 34.25 20417.17 6 0.5 3.54 96.52 0.37
Ruelle -1201.48 64.02 20579.83 6 0.5 12.15 -71.57 1.49
Ruelle -1212.39 63.69 20583.58 6 0.5 12.14 -70.52 1.74
Ruelle -1222.83 63.46 20588.5 6 0.5 12.26 -59.04 0.61
Ruelle -1230.98 63.31 20593.81 6 0.5 8.4 -53.69 1.29
Ruelle -1238.35 63.19 20600.35 6 0.5 12.58 -45 0.24
Ruelle -1245.63 63.24 20609.63 6 0.5 12.37 -31.09 -0.73
Ruelle -1249.83 63.34 20617.33 6 0.5 6.42 -23.63 -0.37
Ruelle -1251 63.51 20626 6 0.5 12.6 0 -1.43
Ruelle -1250.56 63.69 20634.89 6 0.5 6.45 8.75 -0.61
Ruelle -1248.33 63.98 20643.33 6 0.5 12.28 17.74 -2.58
Ruelle -1244.78 64.39 20654.44 6 0.5 12.27 17.74 -1.47
Ruelle -1242 64.82 20665.67 6 0.5 12.12 10.01 -2.74
Ruelle -1240.5 65.28 20676.67 6 0.5 11.32 5.36 -2
Ruelle -1240 65.47 20688 6 0.5 12.6 0 -0
Ruelle -1240 65.42 20698.5 6 0.5 9.6 0 0.56
Ruelle -1895.6 36.17 20344.4 6 0.5 12.29 -128.05 -2.21
Ruelle -1904.8 36.57 20337.2 6 0.5 12.29 -128.05 -1.72
Ruelle -1913.86 36.83 20330.68 6 0.5 11.26 -123.25 -0.94
Ruelle -1923.48 37.07 20325.07 6 0.5 12.26 -117.47 -1.47
Ruelle -1933.83 37.33 20319.69 6 0.5 12.26 -117.47 -1.11
Ruelle -1241.57 55.79 20466.29 6 0.5 12.26 143.97 0.61
Ruelle -1234.71 55.73 20456.86 6 0.5 12.26 143.97 -0
Ruelle -1228.28 55.7 20447.1 6 0.5 12.34 149.15 0.24
Ruelle -1222.47 55.68 20436.87 6 0.5 12.41 151.7 -0
Ruelle -1216.87 55.58 20426.47 6 0.5 12.41 151.7 0.97
Ruelle -1211.27 55.39 20416.07 6 0.5 12.41 151.7 0.79
Ruelle -1204.41 55.24 20406.49 6 0.5 12.54 137.17 0.66
Ruelle -1196.17 55.03 20397.8 6 0.5 12.6 135.88 1.43
Ruelle -1187.83 54.84 20389.2 6 0.5 12.59 135.88 0.36
Ruelle -1179.83 54.81 20380.95 6 0.5 11.59 135.88 -0.13
Ruelle -1936.22 33.45 20481.44 6 0.5 12.57 -158.2 0.72
Ruelle -1940.67 33.3 20470.33 6 0.5 12.57 -158.2 0.75
Ruelle -1945.78 33.18 20459.56 6 0.5 12.54 -151.05 0.45
Ruelle -1951.78 33 20449.22 6 0.5 12.57 -148.67 1.26
Ruelle -1956.44 32.85 20441.56 6 0.5 6.58 -148.67 0.36
Ruelle -1392.83 42.22 20366.5 6 0.5 12.44 -139.57 3.27
Ruelle -1400.5 41.47 20357.5 6 0.5 12.45 -139.57 4.05
Ruelle -1408.17 40.69 20348.5 6 0.5 12.44 -139.57 3.45
Ruelle -1414.54 39.85 20338.69 6 0.5 12.41 -154.44 4.74
Ruelle -1419.62 38.92 20328.08 6 0.5 12.4 -154.44 4.25
Ruelle -1422.58 38.4 20321.88 6 0.5 2.57 -154.44 5.1
Ruelle -1817.44 34.45 20423.22 6 0.5 12.27 -130.36 0.86
Ruelle -1826.33 34.35 20415.67 6 0.5 12.27 -130.36 0.12
Ruelle -1835.75 34.29 20408.69 6 0.5 12.41 -122.74 0.49
Ruelle -1845.86 34.23 20402.5 6 0.5 12.51 -120.26 0.12
Ruelle -1856.14 34.36 20396.5 6 0.5 12.51 -120.26 -1.44
Ruelle -1866.24 34.58 20390.25 6 0.5 12.46 -123.25 -0.6
Ruelle -1875.6 34.68 20383 6 0.5 12.49 -132.27 -0.42
Ruelle -1884.4 34.73 20375 6 0.5 12.49 -132.27 -0.06
Ruelle -1893.2 35.01 20367 6 0.5 12.51 -132.27 -2.65
Ruelle -1899.8 35.44 20361 6 0.5 6.55 -132.27 -2.89
Ruelle -1497.16 34.57 20268.95 6 0.5 12.53 -147.99 2.64
Ruelle -1503.47 34.43 20258.84 6 0.5 12.52 -147.99 -1.32
Ruelle -1509.79 34.73 20248.74 6 0.5 12.52 -147.99 -1.56
Ruelle -1515.37 34.97 20238.25 6 0.5 12.5 -156.02 -0.72
Ruelle -1520.05 35.09 20227.3 6 0.5 12.53 -157.62 -0.48
Ruelle -1524.59 35.47 20216.27 6 0.5 12.54 -157.62 -3.12
Ruelle -1529.33 36.14 20205.35 6 0.5 12.5 -155.51 -3.37
Ruelle -1534.47 36.82 20194.68 6 0.5 12.43 -152.98 -3.15
Ruelle -1540.63 37.27 20184.68 6 0.5 12.35 -143.75 -1.22
Ruelle -1547.85 37.55 20175.44 6 0.5 12.32 -140.32 -1.59
Ruelle -1555.52 37.79 20166.59 6 0.5 12.32 -137.86 -0.73
Ruelle -1562.72 37.95 20158.62 6 0.5 10.37 -137.86 -1.03
Ruelle -1334.67 54.4 20575.67 6 0.5 12.02 -6.71 -2.51
Ruelle -1335.47 54.88 20585.13 6 0.5 8.22 -2.01 -3.57
Ruelle -1334.4 55.48 20594.73 6 0.5 12.47 11.69 -3.5
Ruelle -1332 56.17 20606.33 6 0.5 12.46 11.69 -3.14
Ruelle -1330.4 56.82 20617.07 6 0.5 10.52 4.64 -3.76
Ruelle -1332.57 57.31 20627.27 6 0.5 12.32 -25.98 -1.59
Ruelle -1338.47 57.36 20637.35 6 0.5 12.32 -34.67 1.1
Ruelle -1345.4 57.15 20646.8 6 0.5 12.33 -37.87 0.98
Ruelle -1352.6 56.89 20656.06 6 0.5 12.33 -37.87 1.53
Ruelle -1357.1 56.69 20661.84 6 0.5 3.53 -37.87 1.71
Ruelle -1702.33 41.9 20706.33 6 0.5 12.47 141.84 -0.24
Ruelle -1695 41.97 20697 6 0.5 12.47 141.84 -0.48
Ruelle -1687.67 42.08 20687.67 6 0.5 12.47 141.84 -0.48
Ruelle -1680.87 42.14 20677.91 6 0.5 12.55 148.39 -0.12
Ruelle -1674.61 42.24 20667.74 6 0.5 12.55 148.39 -0.84
Ruelle -1668.35 42.33 20657.57 6 0.5 12.55 148.39 -0.06
Ruelle -1662 42.38 20647.46 6 0.5 12.52 147.31 -0.42
Ruelle -1655.11 42.52 20637.78 6 0.5 12.47 141.84 -0.97
Ruelle -1647.38 42.64 20628.76 6 0.5 12.51 137 -0.18
Ruelle -1639.06 42.63 20620.2 6 0.5 12.56 134.59 0.36
Ruelle -1630.54 42.59 20611.8 6 0.5 12.56 134.59 -0.06
Ruelle -1622.02 42.59 20603.4 6 0.5 12.56 134.59 0.12
Ruelle -1613.5 42.68 20595 6 0.5 12.57 134.59 -0.96
Ruelle -1604.98 42.79 20586.6 6 0.5 12.56 134.59 -0.12
Ruelle -1596.46 42.77 20578.2 6 0.5 12.56 134.59 0.24
Ruelle -1587.94 42.72 20569.8 6 0.5 12.56 134.59 0.24
Ruelle -1580.84 42.7 20562.8 6 0.5 8.58 134.59 -0
Ruelle -1606.11 42.84 20596.33 6 0.5 12.44 55.71 -1.12
Ruelle -1596.33 43 20603 6 0.5 12.43 55.71 -0.48
Ruelle -1586.22 43.16 20609.17 6 0.5 12.48 61.52 -1.02
Ruelle -1576.06 43.35 20614.17 6 0.5 11.4 66.34 -0.86
Ruelle -1565.44 43.57 20617.33 6 0.5 12.11 79.99 -1.37
Ruelle -1553.97 43.87 20618.84 6 0.5 12.26 85.04 -1.6
Ruelle -1542.3 44.28 20619.6 6 0.5 12.37 87.51 -2.44
Ruelle -1530.55 44.64 20620.11 6 0.5 12.36 87.51 -1.1
Ruelle -1518.81 45.13 20620.62 6 0.5 12.38 87.51 -3.65
Ruelle -1511.47 45.62 20620.94 6 0.5 3.55 87.51 -4.38
Ruelle -1339.15 53.31 20558.77 6 0.5 12.25 123.69 -0
Ruelle -1329.46 53.36 20552.31 6 0.5 12.25 123.69 -0.52
Ruelle -1319.36 53.8 20546.87 6 0.5 12.02 112.78 -3.86
Ruelle -1309.61 54.49 20543.28 6 0.5 10.04 107.11 -3.64
Ruelle -1299.42 55.12 20541.58 6 0.5 12.01 93.18 -3.39
Ruelle -1287.96 55.96 20541.23 6 0.5 12.19 90.37 -4.95
Ruelle -1276.35 56.85 20541.35 6 0.5 12.31 88.41 -3.8
Ruelle -1264.68 57.68 20541.68 6 0.5 12.31 88.41 -4.41
Ruelle -1255.92 58.37 20541.92 6 0.5 6.46 88.41 -4.65
Ruelle -1726.87 40.45 20662.49 6 0.5 12.41 -94.97 3.03
Ruelle -1738.62 40.04 20661.47 6 0.5 12.39 -94.97 0.97
Ruelle -1750.36 39.61 20660.45 6 0.5 12.41 -94.97 3.16
Ruelle -1762.1 38.98 20659.34 6 0.5 12.41 -95.77 3.03
Ruelle -1773.75 38.55 20657.25 6 0.5 12.56 -104.53 1.08
Ruelle -1785.32 38.36 20654.25 6 0.5 12.55 -104.53 0.72
Ruelle -1794.27 38.25 20651.38 6 0.5 7.49 -113.51 0.62
Ruelle -1802.57 38.21 20647 6 0.5 12.51 -120.26 -0
Ruelle -1812.86 38.11 20641 6 0.5 12.51 -120.26 0.96
Ruelle -1822.53 37.9 20634.21 6 0.5 12.41 -129.94 1.09
Ruelle -1831.58 37.76 20626.63 6 0.5 12.41 -129.94 0.24
Ruelle -1840.63 37.61 20619.05 6 0.5 12.41 -129.94 1.24
Ruelle -1849.68 37.35 20611.47 6 0.5 12.41 -129.94 1.3
Ruelle -1857.61 37.08 20604.84 6 0.5 9.46 -129.94 1.78
Ruelle -1683.34 39.28 20525.46 6 0.5 12.33 105.26 -0.85
Ruelle -1672.03 39.37 20522.37 6 0.5 12.33 105.26 -0
Ruelle -1660.8 39.43 20519.19 6 0.5 12.22 106.36 -0.62
Ruelle -1650.24 39.52 20514.53 6 0.5 12.27 121.27 -0.25
Ruelle -1643.56 39.56 20509.95 6 0.5 5.18 132.39 -0.31
Ruelle -1638.45 39.46 20503.64 6 0.5 12.33 144.46 1.1
Ruelle -1631.64 39.19 20494.09 6 0.5 12.33 144.46 1.53
Ruelle -1624.82 38.96 20484.55 6 0.5 12.33 144.46 0.73
Ruelle -1619.7 38.85 20477.39 6 0.5 6.47 144.46 0.61
Ruelle -1347.22 42.27 20331.56 6 0.5 12.57 74.93 -1.2
Ruelle -1335.67 42.71 20334.67 6 0.5 12.58 74.93 -2.99
Ruelle -1324.11 43.32 20337.25 6 0.5 12.37 79.89 -2.92
Ruelle -1312.54 43.98 20339.14 6 0.5 12.32 81.57 -3.49
Ruelle -1303.38 44.63 20340.5 6 0.5 7.45 81.57 -5.03
Ruelle -1923.89 35.35 20376.84 6 0.5 12.51 10.71 2.92
Ruelle -1921.68 34.69 20388.53 6 0.5 12.51 10.71 3.49
Ruelle -1919.47 34.13 20400.21 6 0.5 12.5 10.71 1.93
Ruelle -1916.34 33.79 20411.59 6 0.5 12.4 20.15 1.34
Ruelle -1912.09 33.69 20422.61 6 0.5 12.42 22.04 -0.36
Ruelle -1907.65 33.74 20433.57 6 0.5 12.42 22.04 -0.12
Ruelle -1903.22 33.89 20444.52 6 0.5 12.42 22.04 -1.33
Ruelle -1899.11 34.08 20455.37 6 0.5 11.99 19.44 -0.5
Ruelle -1896.11 34.13 20463.87 6 0.5 7.24 19.44 -0
Ruelle -1945.24 37.38 20321.24 6 0.5 12.58 -45 0.69
Ruelle -1953.86 37.32 20329.42 6 0.5 12.41 -48 -0.09
Ruelle -1962.75 37.24 20337.12 6 0.5 12.32 -50.19 0.89
Ruelle -1969.88 37.11 20343.56 6 0.5 8.11 -44.33 0.52
Ruelle -1975.06 36.98 20351.19 6 0.5 11.73 -27.43 1.03
Ruelle -1978.69 36.72 20361.84 6 0.5 12.24 -10.58 1.6
Ruelle -1980.72 36.16 20373.32 6 0.5 12.31 -9.46 3.92
Ruelle -1981.84 35.68 20380.04 6 0.5 2.55 -9.46 4.41
Ruelle -1162.53 55.67 20386.87 6 0.5 12.34 111.32 0.64
Ruelle -1151.6 55.59 20382.6 6 0.5 12.34 111.32 0.09
Ruelle -1140.67 55.81 20378.33 6 0.5 12.34 111.32 -2.2
Ruelle -1129.86 56.1 20373.81 6 0.5 12.3 114.17 -0.64
Ruelle -1119.59 56.17 20368.24 6 0.5 12.35 122.74 -0.09
Ruelle -1112.98 56.1 20363.31 6 0.5 5.43 136.36 2.07
Ruelle -1107.94 55.73 20356.69 6 0.5 12.47 145.3 2.72
Ruelle -1102.95 55.28 20346.24 6 0.5 12.21 163.84 1.67
Ruelle -1099.88 54.78 20335.03 6 0.5 12.26 165.53 3.2
Ruelle -1097.21 54.25 20324.7 6 0.5 10.31 165.53 2.51
Ruelle -1078 50.19 20257.33 6 0.5 12.47 42.71 -6.29
Ruelle -1069.75 51.19 20265.8 6 0.5 12.48 45.78 -3.38
Ruelle -1061 51.96 20273.88 6 0.5 12.59 48.81 -4.07
Ruelle -1052 52.81 20281.75 6 0.5 12.59 48.81 -4.07
Ruelle -1046.38 53.31 20287.22 6 0.5 4.4 36.3 -2.17
Ruelle -1043.4 53.76 20294.25 6 0.5 12.24 18.53 -3.73
Ruelle -1040.12 54.43 20305.52 6 0.5 12.49 14.04 -2.77
Ruelle -1037.84 54.88 20314.64 6 0.5 7.53 14.04 -2.69
Ruelle -1479 51.62 20743.92 6 0.5 12.4 149.42 -0.97
Ruelle -1473 51.7 20733.77 6 0.5 12.39 149.42 0.12
Ruelle -1468.32 51.44 20723.14 6 0.5 12.21 163.2 2.47
Ruelle -1465.88 51.04 20713.85 6 0.5 8.24 168.39 2.25
Ruelle -1466.06 50.65 20705.18 6 0.5 10.65 -169.16 2.71
Ruelle -1469 50.13 20694.75 6 0.5 12.32 -160.02 2.81
Ruelle -1473 49.57 20683.75 6 0.5 12.32 -160.02 2.69
Ruelle -1476.67 49.17 20672.71 6 0.5 12.18 -163.26 1.24
Ruelle -1479 48.94 20661.5 6 0.5 12.01 -173.29 1
Ruelle -1479.83 48.82 20654.42 6 0.5 3.45 -173.29 1
Ruelle -1417 38.63 20317.67 6 0.5 12.4 137.29 -1.09
Ruelle -1409 38.69 20309 6 0.5 12.4 137.29 0.52
Ruelle -1401 38.48 20300.33 6 0.5 12.4 137.29 1.55
Ruelle -1393.67 38.26 20291.33 6 0.5 12.07 144.46 0.62
Ruelle -1388.37 38.1 20283.39 6 0.5 8.24 149.09 1.5
Ruelle -1384.65 37.61 20274.47 6 0.5 12.46 162.65 3.72
Ruelle -1381.58 36.87 20263.08 6 0.5 12.39 167.17 3.43
Ruelle -1379.12 36.13 20251.58 6 0.5 12.39 168.69 3.77
Ruelle -1377.48 35.58 20243.4 6 0.5 5.51 168.69 3.79
Ruelle -1218.22 45.77 20278.67 6 0.5 12.25 83.42 -3.14
Ruelle -1206.67 46.47 20280 6 0.5 12.26 83.42 -3.75
Ruelle -1195.19 47.3 20282.08 6 0.5 12.37 76.03 -4.39
Ruelle -1184.42 48.01 20285.25 6 0.5 11.37 71 -2.8
Ruelle -1174.33 48.59 20290 6 0.5 12.28 59.04 -3.07
Ruelle -1165.89 49.22 20295.72 6 0.5 9.4 51.68 -4.23
Ruelle -1158.18 50.09 20302.58 6 0.5 12.53 45.91 -5.17
Ruelle -1149.64 51.04 20310.84 6 0.5 12.51 45.91 -3.97
Ruelle -1141.11 51.85 20319.11 6 0.5 12.51 45.91 -3.85
Ruelle -1135.42 52.4 20324.62 6 0.5 4.57 45.91 -4.33
Ruelle -1358.93 46.31 20425.21 6 0.5 12.39 169.51 3.71
Ruelle -1356.79 45.58 20413.64 6 0.5 12.39 169.51 3.4
Ruelle -1354.71 45.13 20404.59 6 0.5 7.44 162.99 1.68
Ruelle -1351.14 44.94 20395.96 6 0.5 12.49 154.36 0.81
Ruelle -1346 44.7 20385.25 6 0.5 12.49 154.36 1.54
Ruelle -1343.21 44.51 20379.45 6 0.5 1.59 154.36 3.97
Ruelle -1053 65.97 20520 6 0.5 12.6 90 -1.07
Ruelle -1041 66.14 20520 6 0.5 12.6 90 -0.54
Ruelle -1029 66.39 20520 6 0.5 12.61 90 -1.85
Ruelle -1021.5 66.6 20520 6 0.5 3.6 90 -0.48
Ruelle -1852.29 35 20477 6 0.5 12.57 -33.31 -0.66
Ruelle -1858.86 35.21 20487 6 0.5 12.57 -33.31 -1.44
Ruelle -1865.43 35.26 20497 6 0.5 12.57 -33.31 0.96
Ruelle -1870.36 35.16 20504.5 6 0.5 6.58 -33.31 -0
Ruelle -1779.31 37.23 20497.15 6 0.5 12.32 -176.99 2.6
Ruelle -1779.92 36.72 20485.46 6 0.5 12.32 -176.99 2.45
Ruelle -1780.54 36.26 20473.77 6 0.5 12.32 -176.99 2.02
Ruelle -1780.92 35.98 20466.46 6 0.5 3.53 -176.99 2.81
Ruelle -1712.62 33.96 20366.95 6 0.5 12.54 132.8 -1.32
Ruelle -1703.86 34.1 20358.84 6 0.5 12.53 132.8 -0.03
Ruelle -1695.11 34.03 20350.73 6 0.5 12.54 132.8 0.75
Ruelle -1690.36 33.93 20346.34 6 0.5 1.59 132.8 1.44
Ruelle -1085.67 44.91 20196.33 6 0.5 12.5 -128.16 4.16
Ruelle -1095 44.16 20189 6 0.5 12.49 -128.16 3.01
Ruelle -1104.33 43.59 20181.67 6 0.5 12.48 -128.16 2.53
Ruelle -1255.51 62.87 20615.89 6 0.5 12.44 -110.92 4.48
Ruelle -1266.54 61.84 20611.68 6 0.5 12.46 -110.92 5.44
Ruelle -1277.57 60.68 20607.46 6 0.5 12.47 -110.92 5.77
Ruelle -1283.54 60.04 20605.18 6 0.5 1.59 -110.92 5.44
Ruelle -1573.46 42.87 20563.89 6 0.5 12.57 49.4 -1.74
Ruelle -1564.38 43.18 20571.68 6 0.5 12.56 49.4 -1.26
Ruelle -1555.3 43.47 20579.46 6 0.5 12.56 49.4 -1.56
Ruelle -1550.38 43.66 20583.68 6 0.5 1.6 49.4 -2.87
Ruelle -1076.48 48.92 20243.12 6 0.5 12.44 -175.33 4.99
Ruelle -1077.44 47.92 20231.36 6 0.5 12.44 -175.33 4.69
Ruelle -1078.4 46.96 20219.6 6 0.5 12.44 -175.33 4.6
Ruelle -1079.36 46.01 20207.84 6 0.5 12.44 -175.33 4.6
Ruelle -1079.92 45.48 20200.98 6 0.5 2.57 -175.33 3.64
Ruelle -1554.67 37.93 20137.33 6 0.5 12.53 116.57 -0.36
Ruelle -1544 38 20132 6 0.5 12.53 116.57 -0.36
Ruelle -1533.33 38.12 20126.67 6 0.5 12.53 116.57 -0.72
Ruelle -1524 38.24 20122 6 0.5 9.54 116.57 -0.64
Place -1568 39.3 20444 8.1 0.5 8.1 0 -1.79 0.9
Place -1568 39.52 20452 8.1 0.5 8.1 0 -1.07 1.79
Place -1568 40.13 20476 8.1 0.5 8.1 0 -3.04 1.97
Place -1568 40.55 20484 8.1 0.5 8.1 0 -2.86 2.68
Place -1560 39.15 20436 8.1 0.5 8.1 0 -1.61 1.07
Place -1560 39.42 20444 8.1 0.5 8.1 0 -2.15 1.25
Place -1560 39.72 20452 8.1 0.5 8.1 0 -1.79 1.61
Place -1560 39.9 20460 8.1 0.5 8.1 0 -1.25 2.15
Place -1560 40.1 20468 8.1 0.5 8.1 0 -1.79 2.51
Place -1560 40.45 20476 8.1 0.5 8.1 0 -3.04 2.68
Place -1560 40.92 20484 8.1 0.5 8.1 0 -3.4 2.51
Place -1560 41.35 20492 8.1 0.5 8.1 0 -2.51 2.86
Place -1552 38.7 20420 8.1 0.5 8.1 0 -2.68 1.43
Place -1552 39.1 20428 8.1 0.5 8.1 0 -2.51 1.43
Place -1552 39.38 20436 8.1 0.5 8.1 0 -1.97 2.33
Place -1552 39.65 20444 8.1 0.5 8.1 0 -1.97 1.97
Place -1552 39.95 20452 8.1 0.5 8.1 0 -1.79 1.43
Place -1552 40.17 20460 8.1 0.5 8.1 0 -1.97 1.97
Place -1552 40.47 20468 8.1 0.5 8.1 0 -2.33 2.51
Place -1552 40.85 20476 8.1 0.5 8.1 0 -3.04 3.22
Place -1552 41.33 20484 8.1 0.5 8.1 0 -3.4 3.22
Place -1552 41.7 20492 8.1 0.5 8.1 0 -1.79 2.68
Place -1544 37.5 20396 8.1 0.5 8.1 0 -4.47 0.18
Place -1544 39.42 20428 8.1 0.5 8.1 0 -3.22 3.04
Place -1544 39.8 20436 8.1 0.5 8.1 0 -1.79 3.04
Place -1544 39.97 20444 8.1 0.5 8.1 0 -1.07 2.51
Place -1544 40.15 20452 8.1 0.5 8.1 0 -1.79 1.79
Place -1544 40.47 20460 8.1 0.5 8.1 0 -2.68 2.33
Place -1544 40.9 20468 8.1 0.5 8.1 0 -3.22 3.58
Place -1544 41.35 20476 8.1 0.5 8.1 0 -3.04 2.86
Place -1536 39.85 20428 8.1 0.5 8.1 0 -2.86 2.51
Place -1536 40.2 20436 8.1 0.5 8.1 0 -1.61 2.33
Place -1536 40.3 20444 8.1 0.5 8.1 0 -0.54 1.97
Place -1536 40.47 20452 8.1 0.5 8.1 0 -2.15 2.51
Place -1536 40.85 20460 8.1 0.5 8.1 0 -3.04 2.68
Place -1536 41.3 20468 8.1 0.5 8.1 0 -2.68 1.79
Place -1536 41.6 20476 8.1 0.5 8.1 0 -2.51 1.43
Place -1536 41.97 20484 8.1 0.5 8.1 0 -2.33 0.9
Place -1536 42.3 20492 8.1 0.5 8.1 0 -1.97 1.61
Place -1528 39.17 20412 8.1 0.5 8.1 0 -3.75 1.61
Place -1528 39.65 20420 8.1 0.5 8.1 0 -3.58 1.25
Place -1528 40.1 20428 8.1 0.5 8.1 0 -2.68 1.43
Place -1528 40.38 20436 8.1 0.5 8.1 0 -1.25 0.9
Place -1528 40.55 20444 8.1 0.5 8.1 0 -1.61 1.79
Place -1528 40.83 20452 8.1 0.5 8.1 0 -2.33 2.33
Place -1528 41.15 20460 8.1 0.5 8.1 0 -2.15 1.61
Place -1528 41.47 20468 8.1 0.5 8.1 0 -2.33 1.07
Place -1528 41.8 20476 8.1 0.5 8.1 0 -2.51 1.61
Place -1528 42.13 20484 8.1 0.5 8.1 0 -2.33 1.79
Place -1528 42.47 20492 8.1 0.5 8.1 0 -2.15 1.07
Place -1520 37.35 20388 8.1 0.5 8.1 0 -2.86 0.72
Place -1520 37.9 20396 8.1 0.5 8.1 0 -5.18 1.07
Place -1520 38.67 20404 8.1 0.5 8.1 0 -5.18 0.9
Place -1520 39.33 20412 8.1 0.5 8.1 0 -3.93 0.72
Place -1520 39.8 20420 8.1 0.5 8.1 0 -3.4 1.25
Place -1520 40.3 20428 8.1 0.5 8.1 0 -2.86 1.43
Place -1520 40.55 20436 8.1 0.5 8.1 0 -1.43 1.43
Place -1520 40.8 20444 8.1 0.5 8.1 0 -2.33 1.79
Place -1520 41.13 20452 8.1 0.5 8.1 0 -1.97 2.15
Place -1520 41.35 20460 8.1 0.5 8.1 0 -1.79 1.79
Place -1520 41.67 20468 8.1 0.5 8.1 0 -2.51 1.79
Place -1520 42.08 20476 8.1 0.5 8.1 0 -3.04 1.97
Place -1520 42.42 20484 8.1 0.5 8.1 0 -1.97 1.97
Place -1520 42.65 20492 8.1 0.5 8.1 0 -1.25 1.43
Place -1512 37.5 20388 8.1 0.5 8.1 0 -3.22 1.79
Place -1512 38.05 20396 8.1 0.5 8.1 0 -4.47 1.25
Place -1512 38.75 20404 8.1 0.5 8.1 0 -5.36 0.9
Place -1512 40.45 20428 8.1 0.5 8.1 0 -2.86 1.07
Place -1512 40.75 20436 8.1 0.5 8.1 0 -1.97 1.61
Place -1512 41.08 20444 8.1 0.5 8.1 0 -2.51 2.15
Place -1512 41.42 20452 8.1 0.5 8.1 0 -2.15 2.15
Place -1512 41.65 20460 8.1 0.5 8.1 0 -1.61 2.15
Place -1512 41.92 20468 8.1 0.5 8.1 0 -2.33 2.15
Place -1512 42.3 20476 8.1 0.5 8.1 0 -2.86 1.43
Place -1512 42.65 20484 8.1 0.5 8.1 0 -1.79 1.25
Place -1512 42.85 20492 8.1 0.5 8.1 0 -1.25 1.43
Place -1504 37.85 20388 8.1 0.5 8.1 0 -3.04 3.22
Place -1504 38.35 20396 8.1 0.5 8.1 0 -4.47 3.58
Place -1504 39.1 20404 8.1 0.5 8.1 0 -5.53 3.93
Place -1504 40.72 20428 8.1 0.5 8.1 0 -3.04 2.68
Place -1504 41.02 20436 8.1 0.5 8.1 0 -1.97 2.33
Place -1504 41.38 20444 8.1 0.5 8.1 0 -2.86 2.33
Place -1504 41.75 20452 8.1 0.5 8.1 0 -2.33 2.86
Place -1504 42.02 20460 8.1 0.5 8.1 0 -1.97 3.4
Place -1504 42.3 20468 8.1 0.5 8.1 0 -1.61 2.86
Place -1504 42.52 20476 8.1 0.5 8.1 0 -1.79 1.79
Place -1504 42.8 20484 8.1 0.5 8.1 0 -2.15 1.43
Place -1496 38.4 20388 8.1 0.5 8.1 0 -3.22 4.11
Place -1496 38.95 20396 8.1 0.5 8.1 0 -4.65 4.11
Place -1496 39.7 20404 8.1 0.5 8.1 0 -5.36 4.29
Place -1496 40.3 20412 8.1 0.5 8.1 0 -3.04 3.75
Place -1496 40.65 20420 8.1 0.5 8.1 0 -2.86 2.86
Place -1496 41.13 20428 8.1 0.5 8.1 0 -3.04 2.51
Place -1496 41.4 20436 8.1 0.5 8.1 0 -1.79 3.04
Place -1496 41.75 20444 8.1 0.5 8.1 0 -3.04 2.86
Place -1496 42.17 20452 8.1 0.5 8.1 0 -2.68 2.68
Place -1488 38.92 20388 8.1 0.5 8.1 0 -3.4 3.75
Place -1488 39.47 20396 8.1 0.5 8.1 0 -4.82 3.4
Place -1488 40.22 20404 8.1 0.5 8.1 0 -4.82 2.86
Place -1488 40.75 20412 8.1 0.5 8.1 0 -2.68 2.86
Place -1488 41.05 20420 8.1 0.5 8.1 0 -2.51 3.04
Place -1488 41.47 20428 8.1 0.5 8.1 0 -3.22 3.22
Place -1488 41.9 20436 8.1 0.5 8.1 0 -2.51 3.75
Place -1488 42.17 20444 8.1 0.5 8.1 0 -1.97 3.22
Place -1488 42.5 20452 8.1 0.5 8.1 0 -2.33 1.97
Place -1480 38.97 20380 8.1 0.5 8.1 0 -4.11 3.75
Place -1480 39.5 20388 8.1 0.5 8.1 0 -3.22 4.29
Place -1480 39.95 20396 8.1 0.5 8.1 0 -4.11 4.11
Place -1480 40.6 20404 8.1 0.5 8.1 0 -4.47 3.22
Place -1480 41.15 20412 8.1 0.5 8.1 0 -3.22 3.04
Place -1480 41.52 20420 8.1 0.5 8.1 0 -2.86 3.75
Place -1480 42 20428 8.1 0.5 8.1 0 -3.22 3.75
Place -1480 42.38 20436 8.1 0.5 8.1 0 -2.15 3.22
Place -1480 42.6 20444 8.1 0.5 8.1 0 -1.43 2.86
Place -1480 42.8 20452 8.1 0.5 8.1 0 -1.43 2.33
Place -1480 44.17 20508 8.1 0.5 8.1 0 -2.33 2.15
Place -1472 38.95 20372 8.1 0.5 8.1 0 -4.29 3.93
Place -1472 39.55 20380 8.1 0.5 8.1 0 -4.29 4.11
Place -1472 40.13 20388 8.1 0.5 8.1 0 -3.93 4.29
Place -1472 40.65 20396 8.1 0.5 8.1 0 -3.58 5.36
Place -1472 41.17 20404 8.1 0.5 8.1 0 -3.58 4.65
Place -1472 41.65 20412 8.1 0.5 8.1 0 -3.58 3.93
Place -1472 42.1 20420 8.1 0.5 8.1 0 -2.68 3.93
Place -1472 42.45 20428 8.1 0.5 8.1 0 -2.51 2.68
Place -1472 42.77 20436 8.1 0.5 8.1 0 -1.97 2.33
Place -1472 43 20444 8.1 0.5 8.1 0 -1.07 2.51
Place -1472 43.08 20452 8.1 0.5 8.1 0 -0.72 1.79
Place -1472 44.5 20508 8.1 0.5 8.1 0 -1.97 2.51
Place -1464 40.02 20380 8.1 0.5 8.1 0 -4.47 2.68
Place -1464 40.6 20388 8.1 0.5 8.1 0 -4.47 2.86
Place -1464 41.3 20396 8.1 0.5 8.1 0 -4.47 3.4
Place -1464 41.8 20404 8.1 0.5 8.1 0 -2.86 3.93
Place -1464 42.15 20412 8.1 0.5 8.1 0 -2.68 3.4
Place -1464 42.55 20420 8.1 0.5 8.1 0 -2.51 2.68
Place -1464 42.8 20428 8.1 0.5 8.1 0 -1.61 2.33
Place -1464 43.05 20436 8.1 0.5 8.1 0 -1.61 1.61
Place -1464 43.25 20444 8.1 0.5 8.1 0 -1.07 1.43
Place -1464 43.33 20452 8.1 0.5 8.1 0 -0.72 1.79
Place -1456 41.65 20396 8.1 0.5 8.1 0 -4.47 2.15
Place -1456 42.22 20404 8.1 0.5 8.1 0 -3.58 2.15
Place -1456 42.63 20412 8.1 0.5 8.1 0 -2.33 2.86
Place -1456 42.9 20420 8.1 0.5 8.1 0 -1.43 2.33
Place -1456 43.05 20428 8.1 0.5 8.1 0 -1.43 1.79
Place -1456 43.3 20436 8.1 0.5 8.1 0 -1.43 2.15
Place -1456 43.45 20444 8.1 0.5 8.1 0 -1.07 1.79
Place -1456 43.6 20452 8.1 0.5 8.1 0 -1.61 2.15
Place -1448 41.95 20396 8.1 0.5 8.1 0 -3.93 1.79
Place -1448 42.5 20404 8.1 0.5 8.1 0 -3.93 2.15
Place -1448 42.97 20412 8.1 0.5 8.1 0 -2.33 2.51
Place -1448 43.2 20420 8.1 0.5 8.1 0 -1.43 2.51
Place -1448 43.4 20428 8.1 0.5 8.1 0 -1.43 2.86
Place -1448 43.6 20436 8.1 0.5 8.1 0 -1.43 2.51
Place -1448 43.77 20444 8.1 0.5 8.1 0 -0.9 2.33
Place -1448 43.9 20452 8.1 0.5 8.1 0 -1.61 2.51
Place -1448 44.25 20460 8.1 0.5 8.1 0 -2.86 2.51
Place -1448 44.55 20468 8.1 0.5 8.1 0 -0.9 3.04
Place -1448 44.63 20476 8.1 0.5 8.1 0 -0.9 3.4
Place -1448 44.83 20484 8.1 0.5 8.1 0 -1.79 3.4
Place -1448 45.02 20492 8.1 0.5 8.1 0 -1.07 3.4
Place -1448 45.25 20500 8.1 0.5 8.1 0 -2.15 3.22
Place -1440 41.65 20388 8.1 0.5 8.1 0 -3.93 1.43
Place -1440 42.15 20396 8.1 0.5 8.1 0 -4.11 1.61
Place -1440 42.8 20404 8.1 0.5 8.1 0 -4.29 2.15
Place -1440 43.3 20412 8.1 0.5 8.1 0 -2.86 1.97
Place -1440 43.58 20420 8.1 0.5 8.1 0 -1.43 2.33
Place -1440 43.8 20428 8.1 0.5 8.1 0 -1.43 2.51
Place -1440 43.95 20436 8.1 0.5 8.1 0 -1.07 1.97
Place -1440 44.1 20444 8.1 0.5 8.1 0 -1.25 2.33
Place -1440 44.3 20452 8.1 0.5 8.1 0 -1.97 3.04
Place -1440 44.7 20460 8.1 0.5 8.1 0 -2.86 3.58
Place -1440 45 20468 8.1 0.5 8.1 0 -1.43 3.04
Place -1440 45.13 20476 8.1 0.5 8.1 0 -1.07 3.4
Place -1440 45.35 20484 8.1 0.5 8.1 0 -1.43 3.75
Place -1440 45.47 20492 8.1 0.5 8.1 0 -0.9 3.4
Place -1432 41.92 20388 8.1 0.5 8.1 0 -3.4 2.86
Place -1432 42.42 20396 8.1 0.5 8.1 0 -4.29 1.97
Place -1432 43.05 20404 8.1 0.5 8.1 0 -4.29 1.25
Place -1432 43.55 20412 8.1 0.5 8.1 0 -2.33 1.25
Place -1432 43.8 20420 8.1 0.5 8.1 0 -1.79 0.54
Place -1432 44.05 20428 8.1 0.5 8.1 0 -1.61 1.25
Place -1432 44.2 20436 8.1 0.5 8.1 0 -0.72 1.43
Place -1432 44.38 20444 8.1 0.5 8.1 0 -2.15 1.97
Place -1432 44.75 20452 8.1 0.5 8.1 0 -2.68 2.68
Place -1432 45.1 20460 8.1 0.5 8.1 0 -2.33 1.61
Place -1432 45.35 20468 8.1 0.5 8.1 0 -1.43 1.43
Place -1432 45.52 20476 8.1 0.5 8.1 0 -1.25 1.97
Place -1432 45.77 20484 8.1 0.5 8.1 0 -1.97 2.15
Place -1424 43.15 20404 8.1 0.5 8.1 0 -3.4 0.18
Place -1424 43.58 20412 8.1 0.5 8.1 0 -2.33 -0.36
Place -1424 43.83 20420 8.1 0.5 8.1 0 -2.15 0.36
Place -1424 44.17 20428 8.1 0.5 8.1 0 -2.15 1.07
Place -1424 44.4 20436 8.1 0.5 8.1 0 -1.61 2.15
Place -1424 44.67 20444 8.1 0.5 8.1 0 -2.33 2.15
Place -1424 45.02 20452 8.1 0.5 8.1 0 -1.97 1.61
Place -1424 45.22 20460 8.1 0.5 8.1 0 -1.61 0.72
Place -1424 45.45 20468 8.1 0.5 8.1 0 -1.43 0.72
Place -1424 45.7 20476 8.1 0.5 8.1 0 -2.15 1.25
Place -1416 42.88 20396 8.1 0.5 8.1 0 -2.15 1.79
Place -1416 43.2 20404 8.1 0.5 8.1 0 -2.51 0.9
Place -1416 43.55 20412 8.1 0.5 8.1 0 -2.51 0
Place -1416 43.9 20420 8.1 0.5 8.1 0 -3.04 0.9
Place -1416 44.4 20428 8.1 0.5 8.1 0 -3.04 1.79
Place -1416 44.75 20436 8.1 0.5 8.1 0 -2.33 2.68
Place -1416 45 20444 8.1 0.5 8.1 0 -1.61 2.51
Place -1416 45.22 20452 8.1 0.5 8.1 0 -1.07 1.61
Place -1416 45.35 20460 8.1 0.5 8.1 0 -1.25 1.61
Place -1416 45.55 20468 8.1 0.5 8.1 0 -1.79 1.43
Place -1416 45.92 20476 8.1 0.5 8.1 0 -3.22 2.15
Place -1416 46.35 20484 8.1 0.5 8.1 0 -3.04 3.22
Place -1408 43.35 20404 8.1 0.5 8.1 0 -1.43 0.9
Place -1408 43.58 20412 8.1 0.5 8.1 0 -2.33 0.54
Place -1408 44.05 20420 8.1 0.5 8.1 0 -4.11 0.9
Place -1408 44.65 20428 8.1 0.5 8.1 0 -4.11 1.25
Place -1408 45.13 20436 8.1 0.5 8.1 0 -2.33 2.15
Place -1408 45.33 20444 8.1 0.5 8.1 0 -1.07 2.33
Place -1408 45.5 20452 8.1 0.5 8.1 0 -1.61 2.51
Place -1408 45.72 20460 8.1 0.5 8.1 0 -1.25 3.4
Place -1408 45.9 20468 8.1 0.5 8.1 0 -1.97 3.22
Place -1408 46.33 20476 8.1 0.5 8.1 0 -3.75 3.4
Place -1408 47.27 20492 8.1 0.5 8.1 0 -2.15 3.58
Place -1400 43.7 20412 8.1 0.5 8.1 0 -2.51 1.25
Place -1400 44.15 20420 8.1 0.5 8.1 0 -3.93 1.43
Place -1400 45.92 20452 8.1 0.5 8.1 0 -1.97 3.58
Place -1400 46.2 20460 8.1 0.5 8.1 0 -1.61 3.4
Place -1400 46.4 20468 8.1 0.5 8.1 0 -1.79 3.58
Place -1400 46.8 20476 8.1 0.5 8.1 0 -3.58 3.04
Place -1400 47.75 20492 8.1 0.5 8.1 0 -2.33 3.22
Place -1392 45.55 20436 8.1 0.5 8.1 0 -3.93 1.79
Place -1392 46.05 20444 8.1 0.5 8.1 0 -3.04 2.86
Place -1392 46.45 20452 8.1 0.5 8.1 0 -2.51 3.22
Place -1392 46.7 20460 8.1 0.5 8.1 0 -1.43 3.22
Place -1392 46.9 20468 8.1 0.5 8.1 0 -1.61 3.4
Place -1384 46.85 20452 8.1 0.5 8.1 0 -2.51 2.51
Place -1384 47.1 20460 8.1 0.5 8.1 0 -1.43 2.51
Trait -1501.95 42.98 20479.11 1 0.2 8 -88.41 1.63
Trait -1509.84 42.78 20479.33 1 0.2 8 -88.41 1.27
Trait -1517.73 42.59 20479.55 1 0.2 8 -88.41 1.45
Trait -1525.62 42.34 20479.77 1 0.2 8 -88.41 2.18
Trait -1533.51 42.13 20479.99 1 0.2 7.99 -88.41 0.91
Trait -1541.4 41.93 20480.21 1 0.2 8 -88.41 2
Trait -1549.29 41.57 20480.42 1 0.2 8.01 -88.41 3.13
Trait -1557.18 41.18 20480.64 1 0.2 8 -88.41 2.63
Trait -1565.07 40.82 20480.86 1 0.2 8 -88.41 2.58
Trait -1569.51 40.61 20480.99 1 0.2 1.09 -88.41 2.9
Trait -1500.72 42.78 20469.56 1 0.2 8.09 -111.21 2.69
Trait -1508.17 42.35 20466.67 1 0.2 8.1 -111.21 3.49
Trait -1515.61 41.91 20463.78 1 0.2 8.09 -111.21 2.78
Trait -1523.06 41.58 20460.89 1 0.2 8.09 -111.21 1.97
Trait -1530.5 41.26 20458 1 0.2 8.09 -111.21 2.51
Trait -1537.94 40.82 20455.11 1 0.2 8.1 -111.21 3.94
Trait -1545.39 40.42 20452.22 1 0.2 8.09 -111.21 1.79
Trait -1552.83 40.13 20449.33 1 0.2 8.09 -111.21 2.33
Trait -1560.28 39.82 20446.44 1 0.2 8.09 -111.21 2.15
Trait -1487.59 42.95 20456.38 1 0.2 8.01 -156.28 1.99
Trait -1490.77 42.58 20449.15 1 0.2 8.01 -156.28 3.44
Trait -1493.95 42.04 20441.92 1 0.2 8.02 -156.28 4.34
Trait -1497.12 41.58 20434.68 1 0.2 8.01 -156.28 2.36
Trait -1500.3 41.13 20427.45 1 0.2 8.02 -156.28 4.16
Trait -1503.48 40.59 20420.22 1 0.2 8.02 -156.28 3.62
Trait -1506.66 39.99 20412.99 1 0.2 8.03 -156.28 5.06
Trait -1509.84 39.24 20405.75 1 0.2 8.04 -156.28 5.78
Trait -1513.01 38.52 20398.52 1 0.2 8.03 -156.28 4.66
Trait -1514.8 38.16 20394.45 1 0.2 1.09 -156.28 4.7
Trait -1476.89 43.27 20454.05 1 0.2 8 178.41 1.45
Trait -1476.67 43.08 20446.16 1 0.2 8 178.41 1.27
Trait -1476.45 42.92 20438.27 1 0.2 7.99 178.41 1.09
Trait -1476.23 42.64 20430.38 1 0.2 8 178.41 2.9
Trait -1476.01 42.24 20422.49 1 0.2 8 178.41 2.9
Trait -1475.79 41.82 20414.6 1 0.2 8.01 178.41 3.17
Trait -1475.58 41.37 20406.71 1 0.2 8.01 178.41 3.35
Trait -1475.36 40.87 20398.82 1 0.2 8.01 178.41 3.94
Trait -1475.14 40.36 20390.93 1 0.2 8.01 178.41 3.49
Trait -1475.01 40.09 20386.49 1 0.2 1.09 178.41 2.9
Trait -1459.89 43.91 20456.89 1 0.2 8.07 140.09 0.36
Trait -1454.78 43.93 20450.78 1 0.2 8.07 140.09 -0.54
Trait -1449.67 44.03 20444.67 1 0.2 8.07 140.09 -0.9
Trait -1444.56 44.14 20438.56 1 0.2 8.07 140.09 -0.72
Trait -1439.44 44.21 20432.44 1 0.2 8.07 140.09 -0.36
Trait -1434.33 44.21 20426.33 1 0.2 8.07 140.09 0.45
Trait -1429.22 44.1 20420.22 1 0.2 8.07 140.09 1.17
Trait -1424.11 43.9 20414.11 1 0.2 8.07 140.09 1.62
Trait -1420.28 43.71 20409.53 1 0.2 4.09 140.09 2.16
Trait -1455.48 44.5 20468.01 1 0.2 8.01 113.72 -1.99
Trait -1448.25 44.74 20464.84 1 0.2 8 113.72 -1.45
Trait -1441.01 45.01 20461.66 1 0.2 8.01 113.72 -2.54
Trait -1433.78 45.25 20458.48 1 0.2 8 113.72 -0.91
Trait -1426.55 45.36 20455.3 1 0.2 8 113.72 -0.73
Trait -1419.32 45.46 20452.12 1 0.2 8 113.72 -0.63
Trait -1412.08 45.58 20448.95 1 0.2 8 113.72 -1.18
Trait -1404.85 45.8 20445.77 1 0.2 8 113.72 -1.9
Trait -1397.62 46.01 20442.59 1 0.2 8 113.72 -1.18
Trait -1454.05 44.67 20479.11 1 0.2 8 88.41 -2.9
Trait -1446.16 45.12 20479.33 1 0.2 8.01 88.41 -3.62
Trait -1438.27 45.6 20479.55 1 0.2 8.01 88.41 -3.44
Trait -1430.38 45.96 20479.77 1 0.2 8 88.41 -1.81
Trait -1422.49 46.2 20479.99 1 0.2 8 88.41 -1.54
Trait -1414.6 46.52 20480.21 1 0.2 8 88.41 -3.08
Trait -1406.71 46.98 20480.42 1 0.2 8.01 88.41 -3.67
Trait -1398.82 47.46 20480.64 1 0.2 8.01 88.41 -3.35
Trait -1390.93 47.99 20480.86 1 0.2 8.02 88.41 -4.3
Trait -1386.49 48.33 20480.99 1 0.2 1.09 88.41 -4.35
Trait -1454.75 45.03 20496.29 1 0.2 8.08 54.82 -4.13
Trait -1448.24 45.57 20500.88 1 0.2 8.08 54.82 -3.64
Trait -1441.73 46.11 20505.47 1 0.2 8.08 54.82 -4.09
Trait -1435.23 46.6 20510.05 1 0.2 8.07 54.82 -3.06
Trait -1428.72 47.1 20514.64 1 0.2 8.08 54.82 -4.13
Trait -1423.84 47.53 20518.08 1 0.2 4.09 54.82 -3.95
Trait -1416.52 48.24 20523.24 1 0.2 8.1 54.82 -5.38
Trait -1410.01 48.95 20527.83 1 0.2 8.09 54.82 -4.85
Trait -1406.35 49.34 20530.41 1 0.2 1.1 54.82 -5.74
Trait -1389.88 50.81 20540.51 1 0.2 8.07 63.79 -4.72
Trait -1382.75 51.38 20544.01 1 0.2 8.05 63.79 -3.42
Trait -1375.63 51.81 20547.52 1 0.2 8.05 63.79 -2.79
Trait -1368.51 52.21 20551.03 1 0.2 8.05 63.79 -2.97
Trait -1361.38 52.58 20554.53 1 0.2 8.05 63.79 -2.34
Trait -1354.26 53.02 20558.04 1 0.2 8.06 63.79 -4.05
Trait -1347.14 53.55 20561.55 1 0.2 8.06 63.79 -3.6
Trait -1340.01 54.07 20565.05 1 0.2 8.06 63.79 -3.78
Trait -1334.23 54.45 20567.9 1 0.2 5.07 63.79 -2.88
Voile1 -1579.13 54.88 20441.08 18.8 0.2 6 -100.78 0
Voile2 -1644.69 52.78 20428.94 18.8 0.2 6 -115.35 0
Voile3 -1674.75 51.29 20407.81 22.8 0.2 6 -119.17 0
Voile1 -1688.4 50.89 20400.2 20.8 0.2 6 -127.12 0
Voile2 -1786.06 49.75 20354.71 16.8 0.2 6 -78.47 0
Voile3 -1801.14 49.97 20359.31 21.8 0.2 6 -78.47 0
Voile1 -1816.44 50.28 20358.72 14.8 0.2 6 -85.6 0
Voile2 -1844.98 50.78 20345.23 14.8 0.2 6 -122.86 0
Voile3 -1858.23 51.53 20336.68 14.8 0.2 6 -122.86 0
Voile1 -1524.27 51.73 20358.46 13.8 0.2 6 -169.88 0
Voile2 -1530.84 50.75 20340.54 16.8 0.2 6 -147.53 0
Voile3 -1558.84 49.3 20320.97 22.8 0.2 6 -147.53 0
Voile1 -1409.99 65.25 20540.29 21.8 0.2 6 51.34 0
Voile2 -1397 66.4 20546.5 17.8 0.2 6 90 0
Voile3 -1474.38 65.3 20651.12 15.8 0.2 6 94.6 0
Voile1 -1242.79 51.98 20062.42 18.8 0.2 6 49.12 0
Voile2 -1230.09 51.45 20072.09 16.8 0.2 6 49.12 0
Voile3 -1194.68 51.78 20098.12 19.8 0.2 6 49.12 0
Voile1 -1787 54.45 20578 22.8 0.2 6 0 0
Voile2 -1723.17 56.25 20622.72 6.8 0.2 6 10.01 0
Voile3 -1721 56.25 20638 6.8 0.2 6 0 0
Voile1 -1722 56.92 20672 12.8 0.2 6 0 0
Voile2 -1723.5 57.04 20688 9.8 0.2 6 0 0
Voile3 -1906.43 51.7 20359.14 13.8 0.2 6 -55.71 0
Voile1 -1936.09 51.65 20376.64 11.8 0.2 6 -69.44 0
Voile2 -1951.78 51.29 20379.11 12.8 0.2 6 -81.87 0
Voile3 -1378.14 71.44 20709.16 11.8 0.2 6 -18.43 0
Voile1 -1778.25 50.4 20342.13 16.8 0.2 6 -178.78 0
Voile2 -1779.09 51.58 20326.31 19.8 0.2 6 -178.78 0
Voile3 -1779.93 53.2 20310.48 8.8 0.2 6 -178.78 0
Voile1 -1783.78 54.28 20293.74 13.8 0.2 6 -178.78 0
Voile2 -1779.62 54.35 20277.81 8.8 0.2 6 -178.78 0
Voile3 -1116.93 54.53 20105.04 8.8 0.2 6 45.44 0
Voile1 -1301.16 52.65 20075.69 16.8 0.2 6 -136.25 0
Voile2 -1580.55 53.62 20191.17 12.8 0.2 6 159.08 0
Voile3 -1715.23 51.53 20315.91 16.8 0.2 6 151.56 0
Voile1 -1705.84 52.58 20283.37 16.8 0.2 6 161.57 0
Voile2 -1702.42 53.2 20268.22 13.8 0.2 6 173.66 0
Voile3 -1686.29 54.2 20207.64 4.8 0.2 6 143.97 0
Voile1 -1677.14 54.84 20195.07 4.8 0.2 6 143.97 0
Voile2 -1075.08 70.67 20321.02 8.8 0.2 6 88.08 0
Voile3 -1059.33 71.01 20320.8 7.8 0.2 6 88.98 0
Voile1 -1568.38 57.4 20506.5 19.8 0.2 6 4.76 0
Voile2 -1565.14 58.1 20521.95 10.8 0.2 6 -13.24 0
Voile3 -1220.75 75.26 20496.75 19.8 0.2 6 -37.18 0
Voile1 -1229.86 75.1 20509.59 14.8 0.2 6 -37.18 0
Voile2 -1250.38 74.78 20532.96 15.8 0.2 6 -30.34 0
Voile3 -1376.29 72.51 20736.89 18.8 0.2 6 85.6 0
Voile1 -1353.56 74.7 20742.68 13.8 0.2 6 75.62 0
Voile2 -1291.64 79 20734.06 19.8 0.2 6 121.66 0
Voile3 -1274.79 79.2 20725.43 20.8 0.2 6 121.66 0
Voile1 -1259.96 80.03 20719.22 7.8 0.2 6 121.66 0
Voile2 -1214.36 82.43 20699.19 18.8 0.2 6 98.13 0
Voile3 -1461.66 68.75 20752.39 17.8 0.2 6 86.42 0
Voile1 -1446.51 69.42 20752.57 9.8 0.2 6 106.31 0
Voile2 -1206.7 56.17 20177.23 12.8 0.2 6 114.15 0
Voile3 -1189.86 56.03 20173.52 13.8 0.2 6 114.15 0
Voile1 -1176.99 56.41 20163.37 13.8 0.2 6 114.15 0
Voile2 -1161.88 56.91 20158.24 8.8 0.2 6 114.15 0
Voile3 -1129.67 56.78 20137.59 16.8 0.2 6 124.99 0
Voile1 -1329.06 54.56 20030.58 12.8 0.2 6 127.65 0
Voile2 -1262.8 54.81 20005.52 14.8 0.2 6 86.82 0
Voile3 -1858.47 52.55 20320.51 11.8 0.2 6 144.69 0
Voile1 -1400.16 50.9 20234.06 16.8 0.2 6 80.27 0
Voile2 -1364.3 52.05 20237.26 16.8 0.2 6 87.65 0
Voile3 -1348.7 52.76 20242.4 7.8 0.2 6 87.65 0
Voile1 -1831.17 50.86 20452.19 21.8 0.2 6 142.43 0
Voile2 -1780.05 50.14 20422.7 15.8 0.2 6 96.52 0
Voile3 -1244.79 80.95 20667.13 18.8 0.2 6 10.01 0
Voile1 -1936.68 49.47 20476.26 15.8 0.2 6 -158.2 0
Voile2 -1943.11 49.25 20461.55 14.8 0.2 6 -153.43 0
Voile3 -1883.97 50.8 20368.63 14.8 0.2 6 -132.27 0
Voile1 -1692.77 58.03 20694.98 23.8 0.2 6 141.84 0
Voile2 -1572.42 59.45 20617.62 11.8 0.2 6 75.76 0
Voile3 -1731.55 56.25 20659.57 19.8 0.2 6 -94.97 0
Voile1 -1747.38 55.92 20660.2 17.8 0.2 6 -94.97 0
Voile2 -1642.11 55.66 20507.03 14.8 0.2 6 144.46 0
Voile3 -1965.33 53.22 20343.18 16.8 0.2 6 -50.19 0
Voile1 -1472.15 67.75 20727.42 17.8 0.2 6 149.42 0
Voile2 -1466.68 67.1 20713.58 14.8 0.2 6 165.96 0
Voile3 -1350.13 61.12 20401.94 15.8 0.2 6 154.36 0
Voile1 -1076.04 64.41 20236.18 22.8 0.2 6 -175.33 0
Socle -1478 42.75 20478 25.8 1.1 25.8 2 0
Socle -1672 38.42 20192 17 0.75 21 -129 0
Marche -1468.67 34.74 20217.37 6 1.91 1.3 40 0
Marche -1467.9 34.21 20218.29 6 0.98 1.3 40 0
Socle -1491.72 35.35 20189.91 23.3 0.9 6.8 40 0
Marche -1566.93 37.75 20412.47 6 0.9 1.3 62 0
Marche -1562.23 37.59 20403.64 6 1.23 1.3 62 0
Marche -1557.54 37.43 20394.81 6 1.55 1.3 62 0
Marche -1552.84 37.15 20385.99 6 2.1 1.3 62 0
Marche -1551.78 36.66 20386.55 6 1.07 1.3 62 0
Marche -1548.15 36.92 20377.16 6 2.56 1.3 62 0
Marche -1547.09 36.43 20377.72 6 1.55 1.3 62 0
Socle -1578.74 36.15 20394.87 69.8 3.7 36 62 0
Marche -1387.89 49.14 20496.65 6 2.52 1.3 -169 0
Marche -1388.12 48.6 20495.47 6 1.6 1.3 -169 0
Socle -1384.28 48.76 20515.2 40 3.47 35.8 -169 0
Marche -1460.77 37.72 20343.68 6 1.35 1.3 -71 0
Socle -1446.06 37.6 20338.62 19.6 1.8 24.1 -71 0
Marche -1273.18 48.3 20357.83 6 1.2 1.3 54 0
Socle -1259.09 48.15 20346.43 23 1.7 12 54 0
Socle -1284.25 34.85 20119.14 61.39 0.9 40.71 -148 0
Marche -1694.88 35.35 20412.13 6 1.3 1.3 147 0
Socle -1702.25 35.13 20423.47 37 1.95 30.85 147 0
Marche -1501.06 50.65 20769.51 6 1.7 1.3 -174 0
Socle -1499.8 50.2 20769.67 37.45 2.6 23.33 -174 0
Marche -1323.54 55.73 20572 6 2.95 1.3 -117 0
Marche -1324.61 55.16 20571.45 6 2.08 1.3 -117 0
Marche -1325.68 54.64 20570.91 6 1.12 1.3 -117 0
Socle -1310.57 55.65 20578.18 26.87 2.9 23.76 -117 0
Socle -1439.23 50.15 20627.97 20 1.7 22.8 44 0
Marche -1404.82 52.79 20628.68 6 1.63 1.3 -46 0
Socle -1395.49 52.8 20623.41 17.52 1.8 17.15 -46 0
Marche -1411.62 53.08 20663.3 6 1.25 1.3 -158 0
Socle -1407.24 52.99 20677.14 23.74 1.63 24.3 -158 0
Socle -1675.1 40.5 20604.84 23.93 1 21.42 163 0
Socle -1653.09 40.18 20552.37 28.5 1.05 23.55 -33 0
Socle -1175.57 43.16 20218.14 15.3 1.29 16.83 55 0
Socle -1132.52 43.57 20205.87 27.1 1.65 22.76 -34 0
Socle -1171.61 65.77 20602.94 23.87 2.05 26.31 96 0
Socle -1119.5 66.94 20581.7 30.3 1.93 19.3 -58 0
Socle -1485.59 37.33 20137.14 21.3 0.75 22.55 125 0
Socle -1467.2 37.58 20091.1 30.3 1.25 19.3 10 0
Socle -1429.02 36.88 20118.14 20 0.85 22.8 -80 0
Marche -1175.9 38.55 20128.71 6 2.5 1.3 -173 0
Marche -1176.05 37.98 20127.52 6 1.65 1.3 -173 0
Marche -1176.2 37.4 20126.33 6 0.8 1.3 -173 0
Socle -1174.39 38.32 20141.41 23.87 3.15 26.31 -173 0
Socle -1211.61 35.7 20118.34 28.5 1.2 23.55 96 0
Marche -1073.79 60.92 20415.61 6 1.15 1.3 131 0
Socle -1079.3 60.59 20420.4 30.3 2.02 19.3 131 0
Socle -1064.78 57.74 20376.15 17.52 1.53 17.15 22 0
Socle -1027.76 58.64 20381.92 21.3 2.33 22.55 -48 0
Socle -1581.14 43.81 20698.1 23.93 0.97 21.42 -136 0
Socle -1815.46 37.15 20586.37 28.5 0.7 23.55 68 0
Socle -1302.05 61.25 20712.7 20 1.3 22.8 168 0
Socle -1312.78 59.2 20652.07 27.1 3 22.76 27 0
Marche -1281.97 63.08 20673.65 6 1.65 1.3 -62 0
Socle -1270.65 62.96 20667.68 23.87 2.09 26.31 -62 0
Socle -1883.43 34.71 20526.37 20.86 0.77 20.04 153 0
Socle -1773.34 34.44 20439.81 17.52 0.93 17.15 -16 0
Marche -1692.92 34.32 20329.61 6 0.95 1.3 11 0
Socle -1694.93 34.32 20319.14 23.93 1.15 21.42 11 0
Socle -1119.8 41.25 20155.06 23.93 1.1 21.42 27 0
Marche -1290.44 59.54 20610.99 6 1.13 1.3 146 0
Socle -1296.67 59.04 20621.18 20.86 2.33 20.04 146 0
Marche -1277.08 59.65 20586.9 6 1.3 1.3 -19 0
Socle -1274.7 58.8 20580 30.3 3.2 19.3 -19 0
Socle -1547.43 42.69 20554.55 23.74 0.82 24.3 -8 0
Socle -1590.5 39.5 20492.9 14.7 0.8 12.7 171 0
Socle -1751.91 37.66 20522.48 39.91 0.88 25.21 -175 0
Socle -1620.57 37.6 20453.07 23.87 1.2 26.31 -12 0
Socle -1663.8 37.11 20455.31 39.91 1.17 25.21 17 0
Socle -1735.94 36.8 20482.79 23.87 1 26.31 6 0
Socle -1764.85 36.54 20486.21 20.86 0.92 20.04 5 0
Socle -1861.78 34.47 20358.58 28.5 0.86 23.55 145 0
Socle -1641.34 35.19 20405.77 28.5 1.62 23.55 -25 0
Marche -1755.16 34.74 20344.5 6 1.92 1.3 -1 0
Marche -1755.18 34.2 20345.7 6 1 1.3 -1 0
Socle -1757.3 34.88 20329.66 20 1.83 22.8 -1 0
Marche -1802.73 34.35 20345.59 6 1.1 1.3 10 0
Socle -1804 34.33 20338.4 30.3 1.35 19.3 10 0
Marche -1850.72 35.4 20333.54 6 1 1.3 -33 0
Socle -1842.81 35.25 20326.3 17.52 1.5 17.15 -33 0
Socle -1541.2 34.6 20354.4 14.7 0.8 12.7 100 0
Marche -1536.83 33.83 20315.47 6 0.75 1.3 51 0
Socle -1530.38 33.55 20313.51 39.91 1.5 25.21 -39 0
Marche -1465.99 35.01 20296.15 6 0.97 1.3 -120 0
Socle -1456.86 35.1 20301.42 15.3 1 16.83 -120 0
Marche -1451.21 34.56 20269.17 6 1.68 1.3 -119 0
Socle -1439.25 34.64 20275.8 21.3 1.72 22.55 -119 0
Marche -1324.16 47.73 20405.07 6 1.54 1.3 117 0
Marche -1318.3 47.81 20399.84 6 1.38 1.3 -63 0
Socle -1323.33 46.72 20398.38 39.91 3.76 25.21 27 0
Socle -1289.07 47.65 20377.26 21.3 3.1 22.55 43 0
Socle -1194.79 49.84 20321.16 30.89 3.91 32.17 -5 0
Marche -1325.69 49.76 20426.85 6 2.88 1.3 -158 0
Marche -1326.14 49.18 20425.74 6 2.05 1.3 -158 0
Marche -1326.59 48.59 20424.63 6 1.22 1.3 -158 0
Socle -1321.95 49.59 20440.63 28.5 3.41 23.55 -158 0
Marche -1293.54 51.51 20411.9 6 2.97 1.3 -154 0
Marche -1294.07 50.98 20410.82 6 2.05 1.3 -154 0
Marche -1294.59 50.39 20409.75 6 1.22 1.3 -154 0
Socle -1285.98 51.39 20428.09 30.89 3.43 32.17 -154 0
Marche -1264.01 51.78 20389.74 6 2.25 1.3 -131 0
Marche -1264.92 51.24 20388.95 6 1.31 1.3 -131 0
Socle -1253.83 51.92 20400.07 23.74 2.15 24.3 -131 0
Marche -1208.69 52.64 20358.58 6 1.51 1.3 -94 0
Marche -1216.41 52.43 20360.04 6 1.95 1.3 86 0
Marche -1215.21 51.96 20360.13 6 0.87 1.3 86 0
Socle -1212.85 51.73 20363.89 39.91 3.55 25.21 176 0
Marche -1161.83 53.67 20348.35 6 1.65 1.3 -163 0
Marche -1162.18 53.1 20347.2 6 0.8 1.3 -163 0
Socle -1158.13 53.62 20360.59 23.87 1.97 26.31 -163 0
Marche -1135.66 53.48 20335.39 6 2.05 1.3 -147 0
Marche -1136.31 52.92 20334.38 6 1.15 1.3 -147 0
Socle -1125.59 53.63 20346.49 20 1.95 22.8 -147 0
Socle -1312.5 51.38 20466.1 14.7 1.45 12.7 12 0
Marche -1213.25 58.64 20484.8 6 1.12 1.3 -32 0
Socle -1205 58.44 20478.4 14.7 1.72 12.7 -32 0
Socle -1176.66 60.26 20482.95 23.74 2.08 24.3 -13 0
Socle -1123.62 63.12 20489.56 15.3 0.75 16.83 6 0
Socle -1072.65 63.2 20479.36 20.86 1 20.04 11 0
Marche -1334.33 51.54 20490.67 6 1.33 1.3 177 0
Socle -1336.2 51.21 20505.06 23.74 2.18 24.3 177 0
Marche -1304.05 52.97 20487.85 6 0.85 1.3 -168 0
Socle -1304.53 52.88 20498.56 17.52 1.25 17.15 -168 0
Socle -1279.97 54.11 20490.85 15.3 1.17 16.83 -167 0
Marche -1239.88 56.7 20482.91 6 1.2 1.3 153 0
Socle -1245.73 56.41 20494.29 23.87 1.98 26.31 153 0
Marche -1157.31 63.56 20515.76 6 1.09 1.3 177 0
Socle -1160.54 63.44 20525.98 17.52 1.52 17.15 177 0
Socle -1613.5 35.66 20244.6 14.7 1.27 12.7 147 0
Socle -1637.8 36.31 20235.85 21.3 1.78 22.55 151 0
Socle -1534.8 34.2 20254 30.3 0.8 19.3 -36 0
Socle -1565.04 35.25 20233.83 20 0.9 22.8 -32 0
Socle -1607.54 37.08 20206 23.93 0.85 21.42 -34 0
Socle -1434.99 33.7 20207.33 23.93 0.8 21.42 53 0
Marche -1366.15 35.4 20142.1 6 1.2 1.3 46 0
Socle -1375.78 35.43 20131.25 23.74 1.34 24.3 46 0
Marche -1340.42 35.8 20116.4 6 1.4 1.3 40 0
Socle -1351.67 35.87 20102.53 30.89 1.46 32.17 40 0
Marche -1279.67 36.3 20073.62 6 1.8 1.3 30 0
Marche -1279.07 35.8 20074.66 6 0.8 1.3 30 0
Socle -1285.93 36.38 20060.53 23.74 1.85 24.3 30 0
Marche -1245.09 36.8 20043.87 6 2.4 1.3 52 0
Marche -1244.14 36.3 20044.61 6 1.4 1.3 52 0
Socle -1258.98 36.86 20032.64 30.89 2.48 32.17 52 0
Socle -1248.76 34.85 20082.82 23.93 0.9 21.42 -142 0
Marche -1481.22 44.87 20528.54 6 1.05 1.3 -109 0
Socle -1468.29 44.9 20533 21.3 1.2 22.55 -109 0
Marche -1488.25 45.4 20556.56 6 1.2 1.3 -107 0
Socle -1478.06 45.37 20559.7 23.93 1.46 21.42 -107 0
Marche -1500.35 46.29 20590.81 6 2.42 1.3 -101 0
Marche -1501.53 45.75 20590.58 6 1.5 1.3 -101 0
Socle -1482.87 46.31 20594.51 30.89 2.57 32.17 -101 0
Marche -1500.72 47.44 20632.35 6 1.93 1.3 -84 0
Marche -1501.91 46.9 20632.47 6 1 1.3 -84 0
Socle -1487.99 47.27 20631.06 23.87 2.45 26.31 -84 0
Socle -1505.41 43.11 20518.18 23.87 1.38 26.31 69 0
Socle -1527.39 45.13 20643.19 27.1 1.95 22.76 92 0
Socle -1522.57 46.69 20686.07 17.52 1.21 17.15 96 0
Socle -1434.6 46.19 20529.5 14.7 1.22 12.7 131 0
Marche -1402.84 50.5 20556.26 6 1.41 1.3 162 0
Socle -1405.1 49.91 20563.2 30.3 2.77 19.3 162 0
Marche -1353.77 53.11 20566.12 6 0.98 1.3 158 0
Socle -1357.71 53.06 20575.89 15.3 1.28 16.83 158 0
Marche -1172.61 64.73 20556.08 6 1.14 1.3 -15 0
Marche -1172.65 64.75 20563.94 6 1.11 1.3 165 0
Socle -1168.2 64.5 20561.17 39.91 1.8 25.21 -105 0
Marche -1196.04 65.45 20626.03 6 0.9 1.3 -91 0
Socle -1186.3 65.58 20629.8 14.7 0.85 12.7 -91 0
Marche -1196.08 66.33 20658.67 6 1.55 1.3 -87 0
Socle -1181.43 66.34 20655.5 20 1.73 22.8 -87 0
Socle -1201.71 62.88 20556.95 20.86 1.25 20.04 74 0
Socle -1219.87 64.36 20638.67 23.74 0.89 24.3 92 0
Socle -1200.5 66.75 20715.4 20.86 1.1 20.04 110 0
Socle -1709.36 39.71 20607.19 20 0.77 22.8 -74 0
Marche -1708.29 40.69 20645.82 6 1.03 1.3 3 0
Socle -1702.52 40.63 20649.3 39.91 1.35 25.21 -87 0
Socle -1739.62 39.05 20637.08 23.87 1.1 26.31 98 0
Socle -1742.06 39.6 20682.29 23.74 1 24.3 89 0
Socle -1942.89 33.62 20397.6 23.74 1.55 24.3 -167 0
Marche -1948.86 35.65 20373.52 6 1.1 1.3 9 0
Socle -1951 35.82 20360.02 21.3 0.95 22.55 9 0
Socle -1121.09 47.57 20255.67 17.52 2.45 17.15 35 0
Socle -1097.08 47.29 20242.82 20.86 2.01 20.04 27 0
Socle -1058.55 47.56 20226.42 15.3 1.07 16.83 19 0
Marche -1104.41 51.12 20270.11 6 2.75 1.3 -146 0
Marche -1105.08 50.52 20269.12 6 1.95 1.3 -146 0
Marche -1105.75 49.98 20268.12 6 1.05 1.3 -146 0
Socle -1094.67 51.14 20285.09 30.89 2.93 32.17 -146 0
Marche -1050.48 50.11 20246.04 6 2.38 1.3 -166 0
Marche -1050.77 49.57 20244.88 6 1.45 1.3 -166 0
Socle -1047.43 50.16 20258.46 23.87 2.48 26.31 -166 0
Marche -1367.11 56.93 20684.02 6 2.55 1.3 -113 0
Marche -1368.21 56.39 20683.55 6 1.62 1.3 -113 0
Socle -1354.72 56.97 20691.11 28.5 2.66 23.55 -113 0
Marche -1376.38 56.12 20718.02 6 1.75 1.3 -109 0
Marche -1377.52 55.59 20717.63 6 0.83 1.3 -109 0
Socle -1366.42 56.24 20721.45 15.3 1.73 16.83 -109 0
Socle -1398.83 53.85 20712.38 23.93 1.1 21.42 69 0
Socle -1797.68 36.65 20306.96 21.3 1.5 22.55 94 0
Socle -1761.6 36.95 20299.09 23.87 1.5 26.31 -86 0
Marche -1042.18 67.75 20546.38 6 0.9 1.3 15 0
Socle -1035.81 67.2 20548.58 39.91 2.2 25.21 -75 0
Socle -1084.05 70.02 20646.07 39.91 1.17 25.21 -139 0
Socle -1117.72 69.31 20670.66 27.1 0.98 22.76 -147 0
Marche -1154.58 68.62 20680.81 6 1.35 1.3 -139 0
Socle -1145.61 68.66 20691.13 21.3 1.48 22.55 -139 0
Socle -1067.69 68.45 20576.74 17.52 0.7 17.15 77 0
Socle -1085.16 69 20601.44 15.3 0.8 16.83 45 0
Socle -1107.34 68.9 20621.18 23.93 1 21.42 37 0
Socle -1098.7 38 20100.61 20.86 2 20.04 -47 0
Socle -1149.01 36.1 20094 17.52 1.4 17.15 136 0
Marche -1121.33 38.55 20106.43 6 1.3 1.3 135 0
Socle -1130.1 38.54 20118.6 20 1.52 22.8 135 0
Socle -1325.91 36.46 20079.34 28.5 1.68 23.55 132 0
Socle -1888 35.09 20567.5 30.3 0.82 19.3 161 0
Socle -1567.21 36.36 20201.47 17.52 0.88 17.15 -111 0
Marche -1716.74 35.85 20304.08 6 0.9 1.3 58 0
Socle -1727.14 35.82 20298.21 20.86 1.15 20.04 58 0
Marche -1708.14 37.23 20266.67 6 0.95 1.3 75 0
Socle -1725.32 37.07 20261.76 30.89 1.45 32.17 75 0
Socle -1683.96 35.79 20277.48 27.1 1.82 22.76 -99 0
Socle -1674.2 33.95 20387.3 14.7 0.71 12.7 71 0
Marche -1645.81 34.02 20362.15 6 0.95 1.3 -113 0
Socle -1629.48 33.9 20369.41 30.89 1.4 32.17 -113 0
Socle -1067.7 53.55 20306.8 14.7 0.9 12.7 0 0
Marche -1079.66 55.02 20324.29 6 1.35 1.3 174 0
Socle -1082.28 54.9 20338.56 23.74 1.8 24.3 174 0
Marche -1048.42 55.4 20326.2 6 1.2 1.3 179 0
Socle -1048.63 55.45 20336.86 23.93 1.3 21.42 179 0
Socle -1584.92 40.63 20520.36 20 1.35 22.8 80 0
Socle -1158.34 59.27 20449.33 28.5 3.45 23.55 93 0
Socle -1174.71 55.91 20411.42 21.3 1.38 22.55 128 0
Marche -1137.88 60.21 20433.59 6 1.58 1.3 -77 0
Socle -1124.35 59.81 20428.72 27.1 2.57 22.76 -77 0
Marche -1246.12 60.04 20539.86 6 2.92 1.3 -118 0
Marche -1247.18 59.46 20539.3 6 2.08 1.3 -118 0
Marche -1248.24 58.89 20538.74 6 1.21 1.3 -118 0
Socle -1234.4 60.14 20548.01 28.5 2.93 23.55 -118 0
Marche -1341.73 59.7 20741.2 6 1.2 1.3 -16 0
Socle -1338.95 59.24 20729.59 20.86 2.32 20.04 -16 0
Socle -1274.8 62.7 20711.7 14.7 1 12.7 35 0
Marche -1362.31 58.34 20752.15 6 2.12 1.3 173 0
Marche -1362.16 57.81 20750.96 6 1.18 1.3 173 0
Socle -1363.2 57.77 20759.4 30.3 3.45 19.3 173 0
Marche -1273.94 63.7 20745.73 6 1.4 1.3 -63 0
Marche -1279.8 63.71 20750.96 6 1.38 1.3 117 0
Socle -1274.77 63.62 20752.42 39.91 1.75 25.21 -153 0
Marche -1249.54 64.54 20719.2 6 1.13 1.3 -151 0
Socle -1244.4 64.39 20728.54 23.93 1.61 21.42 -151 0
Marche -1539.56 46.92 20720.1 6 1.35 1.3 -110 0
Socle -1532.7 46.83 20722.6 30.3 1.75 19.3 -110 0
Socle -1452.29 52.24 20737.88 20.86 1.32 20.04 15 0
Marche -1439.05 54.13 20764.5 6 1.35 1.3 -77 0
Marche -1446 53.98 20768.16 6 1.65 1.3 103 0
Socle -1441.47 53.64 20770.79 39.91 2.52 25.21 -167 0
Socle -1667 42.5 20704.5 30.3 1.2 19.3 -16 0
Socle -1631.83 43.33 20721.75 28.5 0.74 23.55 -30 0
Socle -1297.69 35.65 20184.97 20.86 2.1 20.04 112 0
Socle -1203.54 38.1 20158.47 21.3 1.6 22.55 25 0
Marche -1199.74 40.55 20182.33 6 1.3 1.3 -153 0
Socle -1198.5 40.75 20192.7 14.7 1.1 12.7 -153 0
Marche -1163.29 41.4 20173.16 6 1.4 1.3 -65 0
Marche -1169.33 41.41 20178.18 6 1.39 1.3 115 0
Socle -1164.35 41.09 20179.81 39.91 2.23 25.21 -155 0
Socle -1333.04 37.66 20008.31 20 1.08 22.8 36 0
Marche -1856.98 37.02 20308.27 6 0.95 1.3 60 0
Socle -1868.95 36.96 20300.06 23.74 1.27 24.3 60 0
Marche -1348.3 36.26 20230 6 1.27 1.3 90 0
Marche -1340.7 36.39 20228 6 1.02 1.3 -90 0
Socle -1344.53 35.81 20224.42 39.91 2.38 25.21 0 0
Marche -1410.44 34.84 20239.58 6 1.12 1.3 168 0
Socle -1412.4 34.77 20251.36 20.86 1.46 20.04 168 0
Marche -1357.74 37.51 20244.32 6 2.97 1.3 177 0
Marche -1357.68 36.97 20243.12 6 2.06 1.3 177 0
Marche -1357.62 36.42 20241.92 6 1.15 1.3 177 0
Socle -1356.79 37.44 20258.67 27.1 3.32 22.76 177 0
Marche -1240.39 42.77 20248.58 6 1.05 1.3 -51 0
Socle -1228.31 42.37 20240.97 28.5 2.05 23.55 -51 0
Socle -1255.39 42.52 20264.53 21.3 1.56 22.55 126 0
Socle -1234.4 46.01 20302.3 14.7 1.37 12.7 96 0
Socle -1232.89 48.08 20326.65 20.86 2.24 20.04 95 0
Socle -1267.17 62.1 20635.07 17.52 1.4 17.15 95 0
Marche -1909.88 37.25 20320.22 6 0.9 1.3 -33 0
Socle -1905.9 37.2 20314.1 30.3 1.2 19.3 -33 0
Socle -1248.1 54.14 20443.58 20 1.12 22.8 60 0
Marche -1217.7 56.07 20432.89 6 1.45 1.3 -115 0
Socle -1206.66 56.13 20437.45 20.86 1.54 20.04 -115 0
Socle -1416.1 40.15 20359.8 14.7 1.3 12.7 128 0
Marche -1410.79 39.96 20337.62 6 1.09 1.3 -59 0
Socle -1399.34 39.67 20327.94 20 1.85 22.8 -59 0
Socle -1528.24 36.94 20170.66 23.87 0.93 26.31 -56 0
Socle -1616.7 41.53 20570.98 27.1 0.75 22.76 44 0
Socle -1300.92 54.03 20524.34 23.93 1.75 21.42 9 0
Socle -1266.45 56.05 20522.52 17.52 2.1 17.15 -4 0
Socle -1622.9 39.55 20510.19 17.52 0.9 17.15 -125 0
Marche -1326.28 43.28 20343.76 6 0.83 1.3 165 0
Socle -1331.56 43.2 20353.09 17.52 1.2 17.15 165 0
Marche -1139.61 56.85 20385.21 6 2.1 1.3 -162 0
Marche -1139.98 56.33 20384.07 6 1.15 1.3 -162 0
Socle -1136.34 56.75 20395.35 23.93 2.5 21.42 -162 0
Socle -1026.18 52.8 20289.11 28.5 2.2 23.55 -66 0
Socle -1484.06 49.51 20713.89 15.3 1.37 16.83 76 0
Marche -1460.98 51.34 20705.95 6 1.73 1.3 -87 0
Marche -1462.18 50.81 20706.01 6 0.78 1.3 -87 0
Socle -1447.32 51.4 20705.23 21.3 1.79 22.55 -87 0
Marche -1471.95 50.14 20673.35 6 2.31 1.3 -74 0
Marche -1473.1 49.6 20673.68 6 1.4 1.3 -74 0
Socle -1457.86 50.2 20671.06 28.5 2.41 23.55 -74 0
Marche -1386.41 39.35 20291.29 6 2.3 1.3 -124 0
Marche -1387.41 38.77 20290.62 6 1.45 1.3 -124 0
Socle -1375.04 39.4 20300.31 23.74 2.4 24.3 -124 0
Marche -1190.64 46.56 20272.11 6 0.88 1.3 -13 0
Socle -1189 45.67 20265 30.3 2.85 19.3 -13 0
Socle -1370.64 44.07 20404.57 20.86 1.86 20.04 72 0
Socle -1035.2 65 20501.66 20 1.2 22.8 -1 0
]], function(v)
	local s = STYLES[v[1]]
	local n = {}
	for i = 2, 10 do
		n[i] = tonumber(v[i]) or 0
	end
	local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		* CFrame.Angles(math.rad(n[9]), 0, math.rad(n[10]))
	local p = piece(ouvrages, "cnt_" .. v[1], Vector3.new(n[5], n[6], n[7]), cadre, s[1], s[2])
	p.CanCollide = s[3]
	if not s[3] then
		p.CanQuery, p.CastShadow = false, string.sub(v[1], 1, 5) == "Voile"
	end
end)
-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = game.ServerStorage.ModelesCantelame, dossier("cnt_arbres")
local absents = {}
lire([[
cactus_candelabre -2084.8 33.0 20793.6 185 0.9 1.80
cactus_candelabre -2300.2 33.6 19853.7 220 1.17 2.34
cactus_candelabre -2018.2 24.6 19815.9 140 0.9 1.80
cactus_candelabre -1897.3 35.0 20807.8 200 0.89 1.78
cactus_candelabre -795.8 61.3 20605.2 5 0.97 1.94
cactus_candelabre -787.3 33.1 20084.3 155 0.87 1.74
cactus_candelabre -892.1 66.4 20741.6 85 0.9 1.80
cactus_candelabre -837.7 58.3 20454.9 270 0.89 1.78
cactus_candelabre -2139.1 35.0 21031.4 60 1.07 2.14
cactus_candelabre -2354.0 33.1 20845.5 265 1.04 2.08
cactus_candelabre -933.1 63.1 20944.5 255 1.03 2.06
cactus_candelabre -1298.5 64.3 20850.9 160 1.19 2.38
cactus_candelabre -610.1 45.9 20883.0 185 0.9 1.80
cactus_candelabre -2180.7 31.6 19721.7 195 1.08 2.16
cactus_candelabre -872.8 28.4 19935.0 50 1.19 2.38
cactus_candelabre -2359.1 36.1 21048.1 145 0.94 1.88
cactus_raquettes -1915.9 37.1 21013.5 235 1.14 2.85
cactus_raquettes -635.1 37.7 21035.6 260 0.88 2.20
cactus_raquettes -676.6 44.0 20405.0 30 1.14 2.85
cactus_raquettes -1723.3 42.4 20954.1 180 0.99 2.48
cactus_raquettes -721.5 23.5 19871.3 325 0.92 2.30
cactus_raquettes -2067.9 32.5 20564.3 30 1.03 2.58
cactus_raquettes -1503.3 53.2 20892.8 30 1.13 2.82
cactus_raquettes -616.7 23.6 19985.5 100 1.08 2.70
cactus_raquettes -605.2 30.3 20214.5 0 1.17 2.92
cactus_raquettes -783.7 41.1 20236.9 10 0.94 2.35
cactus_raquettes -1799.7 22.0 19705.9 355 0.99 2.48
cactus_raquettes -2397.4 39.4 19723.4 285 0.91 2.27
cactus_raquettes -939.2 50.4 20269.9 25 0.92 2.30
cactus_raquettes -2217.8 29.8 20628.5 105 1.09 2.73
palmier_bouquet -2039.0 37.9 20332.3 265 1 1.40
palmier_bouquet -1840.2 38.1 20244.9 180 1.1 1.54
palmier_bouquet -2160.2 38.5 20324.9 355 1.02 1.43
palmier_bouquet -973.0 38.2 19754.5 320 1.12 1.57
palmier_bouquet -913.1 37.7 19687.5 5 1.12 1.57
palmier_bouquet -1098.7 38.0 19825.6 130 1.09 1.53
palmier_bouquet -972.4 38.0 19713.1 300 1.09 1.53
palmier_bouquet -1213.1 37.8 19944.4 60 0.93 1.30
palmier_bouquet -1269.3 35.9 19948.1 155 1.13 1.58
palmier_bouquet -2208.1 36.9 20176.4 175 1.19 1.67
palmier_bouquet -1375.2 35.3 19862.5 5 1.16 1.62
palmier_bouquet -1864.3 37.2 20021.0 65 0.98 1.37
palmier_bouquet -1194.9 36.0 19719.2 330 0.88 1.23
palmier_bouquet -2245.1 37.0 20113.0 85 1.05 1.47
palmier_droit -1802.2 38.2 20236.2 60 1.08 1.51
palmier_droit -2073.7 34.7 20289.7 245 0.85 1.19
palmier_droit -1938.9 37.8 20270.8 285 0.94 1.32
palmier_droit -2015.9 37.5 20322.9 260 0.94 1.32
palmier_droit -1770.6 38.2 20231.5 280 1.13 1.58
palmier_droit -1868.5 38.1 20253.8 145 1.02 1.43
palmier_droit -2085.6 38.2 20336.3 290 0.98 1.37
palmier_droit -2295.2 38.1 20363.8 155 0.92 1.29
palmier_droit -2016.1 36.4 20279.9 115 1.11 1.55
palmier_droit -2219.7 38.4 20352.3 15 1.07 1.50
palmier_droit -2289.4 37.2 20336.6 355 1.04 1.46
palmier_droit -2150.0 37.5 20361.3 155 1.2 1.68
palmier_droit -2112.6 38.2 20307.6 120 1.16 1.62
palmier_droit -2129.6 38.6 20327.2 230 1.05 1.47
palmier_droit -2259.6 38.1 20346.7 90 1.09 1.53
palmier_droit -2272.0 37.8 20374.2 210 0.93 1.30
palmier_droit -2230.4 36.1 20321.2 205 1.18 1.65
palmier_droit -2115.4 37.7 20351.9 15 1.07 1.50
palmier_droit -1928.4 37.9 20294.6 75 1.02 1.43
palmier_droit -1751.0 35.9 20203.4 170 0.94 1.32
palmier_droit -1031.5 36.0 19756.0 55 1.09 1.53
palmier_droit -1178.1 38.5 19897.7 290 0.92 1.29
palmier_droit -1024.7 38.2 19780.8 100 0.91 1.27
palmier_droit -1199.3 38.4 19921.0 35 1.02 1.43
palmier_droit -1118.8 37.7 19880.5 170 0.87 1.22
palmier_droit -1128.3 36.1 19839.8 205 1.17 1.64
palmier_droit -1247.6 38.0 19966.1 30 1.19 1.67
palmier_droit -1153.6 38.2 19895.9 0 1.12 1.57
palmier_droit -1090.0 35.7 19801.4 65 1.16 1.62
palmier_droit -1084.3 37.8 19847.0 185 1.12 1.57
palmier_droit -883.6 38.4 19642.3 155 1.09 1.53
palmier_droit -946.6 35.2 19677.6 150 1.01 1.41
palmier_droit -1108.7 37.7 19855.6 295 0.95 1.33
palmier_droit -1226.2 36.2 19913.7 50 0.91 1.27
palmier_droit -1299.1 35.6 19960.2 110 1.07 1.50
palmier_droit -998.6 38.0 19777.0 135 1.16 1.62
palmier_droit -1173.0 38.0 19921.5 305 0.88 1.23
palmier_droit -876.7 37.9 19673.2 5 1.13 1.58
palmier_droit -2145.8 36.2 20166.8 115 1.02 1.43
palmier_droit -1930.1 37.8 20069.4 65 1.04 1.46
palmier_droit -1330.3 37.2 19752.2 325 0.89 1.25
palmier_droit -1045.0 35.6 19512.5 275 0.98 1.37
palmier_droit -2016.2 35.8 20143.5 100 0.9 1.26
palmier_droit -2121.0 36.0 20081.7 165 0.88 1.23
palmier_droit -1238.3 37.8 19747.7 170 0.97 1.36
palmier_droit -1806.3 38.4 20054.5 0 1.04 1.46
palmier_droit -1289.4 38.1 19784.5 35 0.86 1.20
palmier_droit -1898.1 38.3 20098.0 320 1.01 1.41
palmier_droit -1989.9 38.1 20102.8 185 1.12 1.57
palmier_droit -1757.2 36.3 20066.0 215 1.13 1.58
palmier_droit -1697.9 36.1 19955.3 75 1.07 1.50
palmier_droit -1127.7 35.5 19676.2 300 1.09 1.53
palmier_droit -1210.3 37.7 19658.9 55 0.92 1.29
palmier_droit -2207.0 36.0 20095.7 55 0.89 1.25
palmier_mort -1533.7 23.6 19743.9 10 0.97 1.36
palmier_mort -1189.7 69.6 20959.0 230 0.93 1.30
palmier_mort -987.1 36.8 20069.3 15 1.09 1.53
palmier_mort -1068.7 71.3 20826.3 55 0.99 1.39
palmier_mort -1676.2 21.9 19801.9 240 0.94 1.32
palmier_mort -2369.8 33.8 20642.7 80 1.16 1.62
palmier_mort -778.0 50.4 20964.8 55 1.17 1.64
palmier_mort -645.3 22.0 19700.8 50 1.09 1.53
palmier_mort -636.1 49.9 20617.4 130 1.19 1.67
palmier_mort -725.7 56.2 20781.1 0 0.89 1.25
palmier_mort -1352.4 67.9 21041.0 10 1.06 1.48
palmier_mort -2396.0 33.2 20006.7 335 0.92 1.29
palmier_penche -1963.5 37.7 20300.4 220 0.98 1.37
palmier_penche -2185.8 37.8 20356.7 105 1.16 1.62
palmier_penche -1891.9 38.4 20277.5 160 1 1.40
palmier_penche -2242.3 38.1 20363.7 270 0.86 1.20
palmier_penche -2051.9 38.7 20299.8 305 1.12 1.57
palmier_penche -2194.9 38.0 20333.8 200 0.99 1.39
palmier_penche -1982.8 38.1 20280.1 335 1.15 1.61
palmier_penche -1700.8 35.0 20183.1 85 0.94 1.32
palmier_penche -1988.2 37.5 20317.2 40 0.92 1.29
palmier_penche -1902.0 36.0 20249.6 340 0.9 1.26
palmier_penche -1722.4 35.9 20197.8 35 1.07 1.50
palmier_penche -1002.9 37.9 19748.9 115 0.91 1.27
palmier_penche -1153.6 35.9 19858.1 280 0.95 1.33
palmier_penche -900.4 37.9 19660.4 105 1 1.40
palmier_penche -1049.1 37.8 19819.3 60 1.03 1.44
palmier_penche -945.9 38.4 19717.5 350 0.93 1.30
palmier_penche -1063.2 37.8 19787.1 115 0.86 1.20
palmier_penche -1236.3 38.2 19937.4 350 0.86 1.20
palmier_penche -1168.1 36.1 19873.4 325 1.01 1.41
palmier_penche -2062.8 37.0 20076.9 315 0.98 1.37
palmier_penche -1092.9 35.8 19639.1 20 1.03 1.44
palmier_penche -1742.5 36.9 19984.9 105 1.15 1.61
palmier_penche -1844.5 36.5 20089.8 115 0.9 1.26
palmier_penche -2250.9 35.4 20188.9 200 1.03 1.44
palmier_penche -2020.7 36.9 20067.2 300 0.9 1.26
palmier_penche -2292.0 38.7 20177.6 325 1.15 1.61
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
local reperes = dossier("cnt_reperes")
lire([[
service_coffre -1539.02 39 20415.07 161.27
service_marche -1548.18 38.45 20410.94 161.27
service_passeur -1310.82 35.95 20098.31 -43.17
service_poste -1668.34 38.38 20216.07 63.64
porte_garde -1681.33 39.95 20184.45 -129
porte_halle -1574.55 39.2 20431.07 62
porte_auberge -1575.36 33.3 20292.48 101
porte_maitre -1388.12 51.4 20495.47 -169
porte_forge -1272.21 49.9 20358.53 54
porte_ecurie -1296.25 36.4 20099.94 -148
porte_hospice -1694.23 37 20411.12 147
porte_porte_fermee -1324.26 58 20571.64 -117
habitant_Archiviste_Mina -1389.8 48.05 20486.6 0
habitant_Négociant_Sef_Alir -1468 37.6 20346.2 0
habitant_aubergiste -1569 32.97 20291.2 0
habitant_tailleuse_de_lentilles -1550.5 38.3 20409.8 0
habitant_forgeron_de_nuit -1250.9 50.39 20359.8 0
habitant_chamelier -1299.3 36.06 20095.1 0
habitant_guérisseuse -1688.2 34.95 20401.9 0
habitant_garde_du_péage -1671.5 38.4 20216.5 0
habitant_porteuse_d_eau -1466.5 34.2 20220 0
habitant_enfant_à_l_ombre -1508 39.9 20418 0
marches_de_la_citerne -1455 33.9 20215 0
dune_fine -1300 63.55 20760 0
etabli_de_mina -1403 47.1 20484 0
comptoir_de_l_eau -1470 38.05 20357 0
cantelame_habitant -1390 48.05 20487 0
cantelame_donneur -1468 37.6 20346 0
cantelame_passeur -1314 35.8 20098 0
arrivee -1661 39.01 20197 0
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
