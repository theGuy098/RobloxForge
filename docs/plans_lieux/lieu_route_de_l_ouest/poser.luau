-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_de_l_ouest ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_de_l_ouest n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_de_l_ouest"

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
rocher_moyen_a -4958.3 -660.9 17.5 y=95.57 sol=garder cle=lieu_r63_0
banc_pierre -4944.7 -650.3 177.5 y=99.10 sol=garder cle=lieu_r63_1
lanterne_pierre -4936.3 -660.9 357.5 y=94.58 sol=garder cle=lieu_r63_2
foyer_marmite -5618.4 -634.0 166 y=105.36 sol=garder cle=lieu_r64_0
couchage_feutre -5629.1 -632.6 236 y=105.34 sol=garder cle=lieu_r64_1
couchage_feutre -5609.5 -628.7 86 y=104.30 sol=garder cle=lieu_r64_2
tas_de_bois -5623.8 -620.9 166 y=104.31 sol=garder cle=lieu_r64_3
autel_route -6686.2 -1452.2 319.9 y=102.82 sol=garder cle=lieu_r65_0
lanterne_bois -6682.0 -1444.7 319.9 y=101.67 sol=garder cle=lieu_r65_1
lanterne_bois -6694.3 -1455.0 319.9 y=102.84 sol=garder cle=lieu_r65_2
Buisson_rosier_sauvage_01 -6677.8 -1452.9 319.9 y=102.77 sol=garder cle=lieu_r65_3
Buisson_aubepine_01 -6687.1 -1462.1 319.9 y=103.70 sol=garder cle=lieu_r65_4
mur_eboule -7303.5 -1734.2 153.6 y=88.03 sol=garder cle=lieu_r66_0
coffre_ferre -7291.9 -1744.1 163.6 y=87.91 sol=garder cle=lieu_r66_1
colonne_tombee -7346.0 -1736.3 183.6 y=83.62 sol=garder cle=lieu_r66_2
foyer_marmite -8613.5 -1959.5 327.2 y=67.03 sol=garder cle=lieu_r67_0
couchage_feutre -8605.7 -1953.3 37.2 y=67.53 sol=garder cle=lieu_r67_1
couchage_feutre -8620.3 -1967.5 247.2 y=66.42 sol=garder cle=lieu_r67_2
yourte_nomade_a -8599.5 -1981.4 327.2 y=66.07 sol=garder cle=lieu_r67_3
ruine_mur_sable -9247.2 -2194.8 169.5 y=67.27 sol=garder cle=lieu_r68_0
coffre_peint -9239.6 -2213.7 169.5 y=67.56 sol=garder cle=lieu_r68_1
squelette_bete -9275.5 -2212.3 209.5 y=67.21 sol=garder cle=lieu_r68_2
obelisque_balise -10447.3 -2837.6 332.3 y=57.55 sol=garder cle=lieu_r69_0
lanterne_bois -10434.1 -2826.2 332.3 y=57.14 sol=garder cle=lieu_r69_1
lanterne_bois -10464.2 -2841.9 332.3 y=58.16 sol=garder cle=lieu_r69_2
tertre_cairn -10461.2 -2858.4 332.3 y=57.89 sol=garder cle=lieu_r69_3
menhir_grave -11114.6 -2961.8 160 y=61.45 sol=garder cle=lieu_r70_0
banc_bois -11123.6 -2966.1 200 y=61.84 sol=garder cle=lieu_r70_1
cactus_colonne -11101.6 -2950.7 160 y=60.90 sol=garder cle=lieu_r70_2
rocher_gres_bloc -12444.3 -3216.0 17.1 y=54.20 sol=garder cle=lieu_r71_0
banc_pierre -12430.8 -3205.3 177.1 y=54.08 sol=garder cle=lieu_r71_1
lanterne_pierre -12422.8 -3204.9 357.1 y=53.65 sol=garder cle=lieu_r71_2
foyer_marmite -13113.8 -3166.2 174.7 y=52.56 sol=garder cle=lieu_r72_0
couchage_feutre -13124.1 -3163.2 244.7 y=52.41 sol=garder cle=lieu_r72_1
couchage_feutre -13104.1 -3162.3 94.7 y=51.80 sol=garder cle=lieu_r72_2
yourte_nomade_a -13115.6 -3146.3 174.7 y=52.23 sol=garder cle=lieu_r72_3
abreuvoir_steppe -13090.8 -3154.0 264.7 y=51.24 sol=garder cle=lieu_r72_4
ruine_mur_sable -14433.4 -3468.7 18.8 y=58.27 sol=garder cle=lieu_r73_0
coffre_peint -14430.8 -3448.4 18.8 y=57.91 sol=garder cle=lieu_r73_1
obelisque_balise -15101.3 -3419.2 181.2 y=63.23 sol=garder cle=lieu_r74_0
lanterne_bois -15118.3 -3417.8 181.2 y=63.17 sol=garder cle=lieu_r74_1
lanterne_bois -15088.4 -3427.5 181.2 y=62.88 sol=garder cle=lieu_r74_2
tertre_cairn -15079.0 -3407.6 181.2 y=62.56 sol=garder cle=lieu_r74_3
menhir_grave -16462.2 -3435.5 4.1 y=73.60 sol=garder cle=lieu_r75_0
banc_bois -16451.8 -3430.3 44.1 y=74.74 sol=garder cle=lieu_r75_1
cactus_colonne -16478.6 -3440.3 4.1 y=73.55 sol=garder cle=lieu_r75_2
foyer_marmite -17095.3 -3576.9 334.2 y=107.57 sol=garder cle=lieu_r76_0
couchage_feutre -17084.5 -3576.2 44.2 y=105.87 sol=garder cle=lieu_r76_1
couchage_feutre -17103.0 -3584.0 254.2 y=106.62 sol=garder cle=lieu_r76_2
etendard_dechire -17093.7 -3591.7 334.2 y=107.72 sol=garder cle=lieu_r76_3
tas_de_bois -17075.7 -3580.8 34.2 y=105.11 sol=garder cle=lieu_r76_4
tombe_soldat_b -17934.2 -4580.3 322 y=107.07 sol=garder cle=lieu_r77_0
tombe_soldat_a -17938.4 -4591.1 314 y=105.53 sol=garder cle=lieu_r77_2
autel_corrompu -18168.2 -5169.2 78.4 y=132.16 sol=garder cle=lieu_r78_0
brasier_corrompu -18154.4 -5186.8 78.4 y=132.46 sol=garder cle=lieu_r78_1
arbre_tordu_a -18168.3 -5148.8 78.4 y=131.36 sol=garder cle=lieu_r78_2
chariot_renverse -18832.6 -6102.0 359.6 y=274.35 sol=garder cle=lieu_r79_0
coffre_ferre -18825.6 -6086.2 329.6 y=273.35 sol=garder cle=lieu_r79_1
arbre_tordu_a -18844.5 -6117.1 329.6 y=272.57 sol=garder cle=lieu_r79_2
monolithe_runique -19500.6 -6264.1 137.8 y=281.45 sol=garder cle=lieu_r80_0
banc_bois -19507.4 -6271.6 177.8 y=282.58 sol=garder cle=lieu_r80_1
arbre_tordu_a -19494.3 -6250.3 227.8 y=281.33 sol=garder cle=lieu_r80_2
statue_sans_tete -20776.5 -6586.1 14 y=222.90 sol=garder cle=lieu_r81_0
banc_pierre -20762.0 -6560.8 194 y=223.44 sol=garder cle=lieu_r81_1
epee_plantee_a -20783.5 -6564.7 14 y=221.68 sol=garder cle=lieu_r81_2
foyer_marmite -21193.9 -6093.6 242.9 y=115.15 sol=garder cle=lieu_r82_0
couchage_feutre -21199.3 -6085.2 312.9 y=115.10 sol=garder cle=lieu_r82_1
couchage_feutre -21186.6 -6101.1 162.9 y=115.13 sol=garder cle=lieu_r82_2
monolithe_runique -22250.3 -5192.8 48.8 y=90.64 sol=garder cle=lieu_r83_0
banc_bois -22247.5 -5203.6 88.8 y=90.80 sol=garder cle=lieu_r83_1
foyer_marmite -22589.1 -4498.8 75.4 y=45.65 sol=garder cle=lieu_r84_0
couchage_feutre -22590.5 -4509.5 145.4 y=42.51 sol=garder cle=lieu_r84_1
couchage_feutre -22594.5 -4489.9 355.4 y=44.24 sol=garder cle=lieu_r84_2
monolithe_runique -23083.3 -3283.5 44.7 y=50.71 sol=garder cle=lieu_r85_0
banc_bois -23075.5 -3289.9 84.7 y=51.71 sol=garder cle=lieu_r85_1
foyer_marmite -23676.1 -2985.9 18.6 y=49.43 sol=garder cle=lieu_r86_0
couchage_feutre -23666.3 -2988.1 88.6 y=49.43 sol=garder cle=lieu_r86_1
tombe_soldat_b -24594.7 -2090.1 71.5 y=20.73 sol=garder cle=lieu_r87_0
tombe_soldat_a -24604.5 -2063.9 63.5 y=22.90 sol=garder cle=lieu_r87_2
epee_plantee_a -24591.8 -2098.6 101.5 y=21.28 sol=garder cle=lieu_r87_3
bouclier_plante -24592.8 -2061.0 51.5 y=23.83 sol=garder cle=lieu_r87_4
autel_corrompu -24687.8 -1453.4 238.1 y=34.65 sol=garder cle=lieu_r88_0
brasier_corrompu -24702.6 -1439.1 238.1 y=33.47 sol=garder cle=lieu_r88_1
arbre_tordu_a -24680.6 -1472.5 238.1 y=33.15 sol=garder cle=lieu_r88_2
monolithe_runique -25703.7 -729.9 346 y=31.46 sol=garder cle=lieu_r89_0
banc_bois -25692.8 -732.3 26 y=31.00 sol=garder cle=lieu_r89_1
arbre_tordu_a -25711.0 -737.9 76 y=30.35 sol=garder cle=lieu_r89_2
statue_sans_tete -26347.8 -454.6 188.2 y=20.05 sol=garder cle=lieu_r90_0
banc_pierre -26359.8 -481.2 8.2 y=18.62 sol=garder cle=lieu_r90_1
epee_plantee_a -26339.4 -480.1 188.2 y=18.54 sol=garder cle=lieu_r90_2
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
r63 belvedere vue -4949 95.6 -652
r64 campement feu -5618 105.4 -634
r65 sanctuaire feu -6690 102.8 -1448
r66 ruine coffre -7297 88.0 -1747
r67 campement habitant -8616 67.0 -1955
r68 ruine coffre -9244 67.3 -2214
r69 sanctuaire feu -10452 57.5 -2828
r70 pierre vue -11113 61.5 -2966
r71 belvedere vue -12435 54.2 -3207
r72 campement habitant -13114 52.6 -3166
r73 ruine coffre -14427 58.3 -3450
r74 sanctuaire feu -15101 63.2 -3425
r75 pierre vue -16462 73.6 -3432
r76 campement feu -17095 107.6 -3577
r77 champ vue -17937 107.1 -4577
r78 sanctuaire feu -18153 132.2 -5166
r79 ruine coffre -18839 274.4 -6092
r80 pierre vue -19498 281.4 -6267
r81 ruine vue -20770 222.9 -6561
r82 campement feu -21198 115.2 -6096
r83 pierre vue -22247 90.6 -5190
r84 campement feu -22584 45.6 -4498
r85 pierre vue -23080 50.7 -3281
r86 campement feu -23676 49.4 -2986
r87 champ vue -24585 20.7 -2077
r88 sanctuaire feu -24701 34.6 -1462
r89 pierre vue -25705 31.5 -726
r90 ruine vue -26352 20.1 -480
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
