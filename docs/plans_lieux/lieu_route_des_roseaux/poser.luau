-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_des_roseaux ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_des_roseaux n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_des_roseaux"

local depart = os.clock()
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")

local function enfant(parent, nom)
	local e = parent:FindFirstChild(nom)
	if not e then
		e = Instance.new("Folder")
		e.Name, e.Parent = nom, parent
	end
	return e
end
local lieux = enfant(enfant(Workspace, "Carte"), "Lieux")
if VIDER then
	local d = lieux:FindFirstChild(GROUPE)
	if d then
		d:Destroy()
	end
	return GROUPE .. " retiré"
end

local POSES = [[
foyer_marmite 790.6 8322.9 316.7 y=204.59 sol=garder cle=lieu_r19_0
couchage_feutre 800.6 8326.9 26.7 y=203.04 sol=garder cle=lieu_r19_1
jarres_provisions 809.0 8323.8 316.7 y=203.92 sol=garder cle=lieu_r19_4
mur_eboule 731.2 9045.5 75.6 y=312.74 sol=garder cle=lieu_r20_0
coffre_ferre 746.7 9049.5 75.6 y=315.45 sol=garder cle=lieu_r20_1
obsidienne_dalle 559.3 10359.7 133.8 y=495.87 sol=garder cle=lieu_r21_0
banc_bois 553.4 10332.0 173.8 y=493.90 sol=garder cle=lieu_r21_1
autel_route 1034.1 10816.0 343 y=561.28 sol=garder cle=lieu_r22_0
brasero 1041.5 10819.3 343 y=559.84 sol=garder cle=lieu_r22_1
brasero 1026.2 10814.6 343 y=561.56 sol=garder cle=lieu_r22_2
rocher_basalte_bloc 1034.6 10797.3 343 y=561.55 sol=garder cle=lieu_r22_3
rocher_basalte_bloc 1637.8 12019.8 114.8 y=409.87 sol=garder cle=lieu_r23_0
banc_pierre 1641.9 11996.4 274.8 y=413.24 sol=garder cle=lieu_r23_1
lanterne_pierre 1650.5 11991.7 94.8 y=413.95 sol=garder cle=lieu_r23_2
foyer_marmite 2101.4 12550.0 341.3 y=331.55 sol=garder cle=lieu_r24_0
couchage_feutre 2112.2 12549.4 51.3 y=331.74 sol=garder cle=lieu_r24_1
couchage_feutre 2092.9 12544.0 261.3 y=331.64 sol=garder cle=lieu_r24_2
jarres_provisions 2118.5 12543.1 341.3 y=333.76 sol=garder cle=lieu_r24_4
mur_eboule 3156.8 13366.7 168.9 y=185.81 sol=garder cle=lieu_r25_0
coffre_ferre 3169.7 13352.9 168.9 y=186.58 sol=garder cle=lieu_r25_1
tronc_calcine_a 3189.0 13363.8 168.9 y=184.30 sol=garder cle=lieu_r25_2
ruine_arche_sable 3807.7 13626.2 343.4 y=142.19 sol=garder cle=lieu_r26_0
ruine_escalier_sable 3780.0 13600.2 313.4 y=145.55 sol=garder cle=lieu_r26_1
banc_pierre 3811.6 13640.9 163.4 y=140.40 sol=garder cle=lieu_r26_2
foyer_marmite 4815.1 14568.0 323.5 y=128.46 sol=garder cle=lieu_r27_0
couchage_feutre 4821.9 14575.6 33.5 y=127.37 sol=garder cle=lieu_r27_1
couchage_feutre 4808.8 14559.6 243.5 y=128.25 sol=garder cle=lieu_r27_2
jarres_provisions 4810.5 14565.8 323.5 y=128.04 sol=garder cle=lieu_r27_4
carcasse_chariot_a 5349.1 15018.0 333.5 y=82.06 sol=garder cle=lieu_r28_0
coffre_peint 5343.5 15030.2 293.5 y=82.53 sol=garder cle=lieu_r28_1
jarres_provisions 5330.5 15005.3 323.5 y=83.78 sol=garder cle=lieu_r28_2
ruine_arche_sable 5975.8 16316.9 104 y=66.22 sol=garder cle=lieu_r29_0
ruine_escalier_sable 5972.4 16352.8 74 y=68.84 sol=garder cle=lieu_r29_1
banc_pierre 5991.3 16304.8 284 y=66.04 sol=garder cle=lieu_r29_2
foyer_marmite 6378.3 16916.1 300.2 y=66.99 sol=garder cle=lieu_r30_0
couchage_feutre 6386.8 16922.7 10.2 y=65.85 sol=garder cle=lieu_r30_1
couchage_feutre 6375.9 16905.9 220.2 y=67.61 sol=garder cle=lieu_r30_2
jarres_provisions 6381.9 16902.4 300.2 y=67.88 sol=garder cle=lieu_r30_4
ruine_arche_sable 7483.5 17722.0 183.8 y=63.67 sol=garder cle=lieu_r31_0
ruine_escalier_sable 7518.2 17731.7 153.8 y=61.23 sol=garder cle=lieu_r31_1
banc_pierre 7474.3 17704.6 3.8 y=67.56 sol=garder cle=lieu_r31_2
foyer_marmite 8148.2 17898.2 309.2 y=73.01 sol=garder cle=lieu_r32_0
couchage_feutre 8157.6 17903.4 19.2 y=72.87 sol=garder cle=lieu_r32_1
couchage_feutre 8144.2 17888.5 229.2 y=71.53 sol=garder cle=lieu_r32_2
cabane_marais_pilotis 8166.8 17883.0 309.2 y=71.70 sol=garder cle=lieu_r32_3
canoe_8 8141.4 17880.4 19.2 y=70.98 sol=garder cle=lieu_r32_4
epave_mangrove 9198.1 18570.0 36.7 y=66.69 sol=garder cle=lieu_r33_0
coffre_ferre 9211.0 18589.7 356.7 y=68.19 sol=garder cle=lieu_r33_1
tonneaux_port 9170.3 18583.4 356.7 y=70.64 sol=garder cle=lieu_r33_2
sanctuaire_bambou 9888.8 18440.2 0.8 y=42.84 sol=garder cle=lieu_r34_0
lanterne_bois 9899.1 18462.1 0.8 y=44.27 sol=garder cle=lieu_r34_1
lanterne_bois 9879.1 18462.4 0.8 y=44.77 sol=garder cle=lieu_r34_2
menhir_incline 11190.2 17923.8 194 y=53.82 sol=garder cle=lieu_r35_0
banc_bois 11171.5 17910.9 234 y=52.73 sol=garder cle=lieu_r35_1
champi_petit_amas 11204.5 17915.1 194 y=54.92 sol=garder cle=lieu_r35_2
ponton_mangrove 11842.8 17617.7 16.4 y=54.29 sol=garder cle=lieu_r36_0
lanterne_bois 11862.8 17622.2 16.4 y=53.89 sol=garder cle=lieu_r36_1
banc_bois 11832.7 17633.2 196.4 y=54.33 sol=garder cle=lieu_r36_2
foyer_marmite 13190.5 17231.3 183.7 y=56.74 sol=garder cle=lieu_r37_0
couchage_feutre 13180.5 17231.0 253.7 y=55.60 sol=garder cle=lieu_r37_1
couchage_feutre 13200.4 17228.7 103.7 y=55.91 sol=garder cle=lieu_r37_2
canoe_8 13208.5 17231.2 253.7 y=57.35 sol=garder cle=lieu_r37_4
epave_mangrove 13897.6 17186.3 45.5 y=32.76 sol=garder cle=lieu_r38_0
coffre_ferre 13912.9 17198.9 5.5 y=34.09 sol=garder cle=lieu_r38_1
tonneaux_port 13871.7 17198.9 5.5 y=34.21 sol=garder cle=lieu_r38_2
sanctuaire_bambou 15152.8 17193.9 191.2 y=151.07 sol=garder cle=lieu_r39_0
lanterne_bois 15138.7 17174.3 191.2 y=148.73 sol=garder cle=lieu_r39_1
lanterne_bois 15158.3 17170.4 191.2 y=148.62 sol=garder cle=lieu_r39_2
menhir_incline 15801.1 17310.5 30.6 y=96.48 sol=garder cle=lieu_r40_0
banc_bois 15812.7 17310.5 70.6 y=97.13 sol=garder cle=lieu_r40_1
champi_petit_amas 15784.2 17313.4 30.6 y=96.51 sol=garder cle=lieu_r40_2
]]

local sonde = RaycastParams.new()
sonde.FilterType, sonde.IgnoreWater = Enum.RaycastFilterType.Include, true
sonde.FilterDescendantsInstances = { Workspace.Terrain }

local groupe = enfant(lieux, GROUPE)
local poser = require(ServerStorage._Outils_carte.Poseur:Clone())
local restent, sans_sol = {}, 0
for ligne in string.gmatch(POSES, "[^\n]+") do
	local _, x, z = table.unpack(string.split(ligne, " "))
	local point = Vector3.new(tonumber(x), 2500, tonumber(z))
	if not Workspace:Raycast(point, Vector3.yAxis * -5000, sonde) then
		sans_sol += 1 -- terrain pas encore écrit ici : relancer le script après l'avoir écrit
	elseif not groupe:FindFirstChild(string.match(ligne, "cle=(%S+)")) then
		table.insert(restent, ligne)
	end
end
local paquet, faits = {}, 0
for i, ligne in restent do
	table.insert(paquet, ligne)
	if #paquet == 10 or i == #restent then
		poser({ dossier = "Lieux." .. GROUPE, bib = "ModelesLieux", poses = table.concat(paquet, "\n") })
		faits += #paquet
		table.clear(paquet)
		if os.clock() - depart > SECONDES and i < #restent then
			return string.format("à suivre : relancer (%d posés, %d restent)", faits, #restent - faits)
		end
	end
end

-- Repères invisibles : un par lieu, avec sa raison de s'arrêter (à brancher : coffre, habitant, récolte).
local reperes = enfant(groupe, "Reperes")
reperes:ClearAllChildren()
for ligne in string.gmatch([[
r19 campement feu 783 204.6 8331
r20 ruine coffre 748 312.7 9045
r21 pierre vue 562 495.9 10344
r22 sanctuaire feu 1032 561.3 10822
r23 belvedere vue 1650 409.9 12009
r24 campement feu 2101 331.6 12550
r25 ruine coffre 3165 185.8 13352
r26 ruine vue 3805 142.2 13637
r27 campement feu 4809 128.5 14577
r28 epave coffre 5334 82.1 15019
r29 ruine vue 5991 66.2 16313
r30 campement feu 6378 67.0 16916
r31 ruine vue 7482 63.7 17706
r32 campement habitant 8148 73.0 17898
r33 epave coffre 9197 66.7 18591
r34 sanctuaire feu 9889 42.8 18462
r35 pierre vue 11187 53.8 17909
r36 belvedere vue 11846 54.3 17629
r37 campement habitant 13190 56.7 17226
r38 epave coffre 13899 32.8 17202
r39 sanctuaire feu 15149 151.1 17172
r40 pierre vue 15803 96.5 17314
]], "[^\n]+") do
	local v = string.split(ligne, " ")
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.Transparency = "lieu_" .. v[1], true, false, false, 1
	p.Size, p.Position = Vector3.one, Vector3.new(tonumber(v[4]), tonumber(v[5]) + 2, tonumber(v[6]))
	p:SetAttribute("Genre", v[2])
	p:SetAttribute("Raison", v[3])
	p.Parent = reperes
end

return string.format(
	"%s posé : %d modèles neufs, %d en attente de terrain, %d s",
	GROUPE,
	faits,
	sans_sol,
	os.clock() - depart
)
