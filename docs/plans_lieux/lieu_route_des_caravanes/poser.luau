-- Écrit par tools/carte/lieux.py : ne pas retoucher à la main. Petits lieux « lieu_route_des_caravanes ». Le terrain ne change jamais.
-- En Edit, après la Fabrique (bib = "ModelesLieux"). À relancer tant que la réponse commence par « à suivre ».
-- Pour tout retirer : VIDER = true et lancer une fois. Rien hors de Workspace.Carte.Lieux.lieu_route_des_caravanes n'est effacé.
local VIDER = false
local SECONDES = 90
local GROUPE = "lieu_route_des_caravanes"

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
rocher_moyen_a -3300.8 2252.3 76 y=72.78 sol=garder cle=lieu_r41_0
banc_pierre -3284.7 2246.3 236 y=75.69 sol=garder cle=lieu_r41_1
lanterne_pierre -3284.4 2236.9 56 y=74.47 sol=garder cle=lieu_r41_2
foyer_marmite -3756.4 2769.9 43.4 y=65.30 sol=garder cle=lieu_r42_0
couchage_feutre -3759.8 2764.9 113.4 y=63.10 sol=garder cle=lieu_r42_1
couchage_feutre -3765.7 2774.6 323.4 y=63.12 sol=garder cle=lieu_r42_2
charrette -3784.2 2776.9 103.4 y=59.85 sol=garder cle=lieu_r42_4
autel_route -4803.3 3568.4 39 y=70.66 sol=garder cle=lieu_r43_0
lanterne_bois -4795.1 3565.7 39 y=71.14 sol=garder cle=lieu_r43_1
lanterne_bois -4807.6 3575.8 39 y=71.44 sol=garder cle=lieu_r43_2
Buisson_rosier_sauvage_01 -4802.4 3560.0 39 y=70.01 sol=garder cle=lieu_r43_3
Buisson_aubepine_01 -4813.1 3567.4 39 y=69.32 sol=garder cle=lieu_r43_4
mur_eboule -5329.4 4070.6 204 y=61.92 sol=garder cle=lieu_r44_0
coffre_ferre -5329.6 4055.4 214 y=65.33 sol=garder cle=lieu_r44_1
colonne_tombee -5358.1 4102.0 234 y=61.98 sol=garder cle=lieu_r44_2
lueurs_pierre_levee -6265.0 5098.1 49 y=82.46 sol=garder cle=lieu_r45_0
banc_bois -6253.9 5094.4 89 y=81.97 sol=garder cle=lieu_r45_1
Buisson_aubepine_01 -6270.8 5106.3 49 y=80.83 sol=garder cle=lieu_r45_2
epouvantail_a -6630.5 5720.3 235.7 y=63.95 sol=garder cle=lieu_r46_0
gerbes_ble -6640.6 5724.4 255.7 y=63.36 sol=garder cle=lieu_r46_1
gerbes_ble -6629.4 5711.5 205.7 y=63.82 sol=garder cle=lieu_r46_2
bottes_foin -6617.1 5707.7 235.7 y=63.07 sol=garder cle=lieu_r46_3
charrette_foin -6642.9 5738.5 305.7 y=63.07 sol=garder cle=lieu_r46_4
foyer_marmite -7453.0 6876.2 37.3 y=86.52 sol=garder cle=lieu_r47_0
couchage_feutre -7447.4 6867.0 107.3 y=86.93 sol=garder cle=lieu_r47_1
couchage_feutre -7462.8 6879.9 317.3 y=86.40 sol=garder cle=lieu_r47_2
ruine_mur_sable -7961.5 7366.4 229.4 y=75.94 sol=garder cle=lieu_r48_0
coffre_peint -7974.0 7350.3 229.4 y=78.56 sol=garder cle=lieu_r48_1
obelisque_balise -9234.7 7730.0 137.9 y=67.55 sol=garder cle=lieu_r49_0
lanterne_bois -9231.3 7714.3 137.9 y=68.54 sol=garder cle=lieu_r49_1
lanterne_bois -9219.4 7725.0 137.9 y=67.81 sol=garder cle=lieu_r49_2
menhir_grave -9852.2 7378.3 139 y=72.60 sol=garder cle=lieu_r50_0
banc_bois -9863.0 7375.5 179 y=73.95 sol=garder cle=lieu_r50_1
cactus_colonne -9851.2 7401.6 139 y=73.94 sol=garder cle=lieu_r50_2
rocher_gres_bloc -11246.7 7185.2 20.8 y=64.80 sol=garder cle=lieu_r51_0
banc_pierre -11232.6 7195.0 180.8 y=66.15 sol=garder cle=lieu_r51_1
lanterne_pierre -11224.6 7194.9 0.8 y=65.71 sol=garder cle=lieu_r51_2
foyer_marmite -11936.0 7277.8 215.6 y=61.53 sol=garder cle=lieu_r52_0
couchage_feutre -11941.8 7286.9 285.6 y=61.02 sol=garder cle=lieu_r52_1
couchage_feutre -11926.2 7274.4 135.6 y=59.74 sol=garder cle=lieu_r52_2
abreuvoir_steppe -11907.8 7276.0 305.6 y=60.30 sol=garder cle=lieu_r52_4
ruine_mur_sable -13191.9 7977.3 35.2 y=59.42 sol=garder cle=lieu_r53_0
coffre_peint -13183.6 7995.9 35.2 y=60.59 sol=garder cle=lieu_r53_1
squelette_bete -13159.6 7969.2 75.2 y=61.66 sol=garder cle=lieu_r53_2
obelisque_balise -13667.1 8513.9 241.6 y=53.48 sol=garder cle=lieu_r54_0
lanterne_bois -13678.7 8527.0 241.6 y=53.50 sol=garder cle=lieu_r54_1
lanterne_bois -13662.5 8497.1 241.6 y=54.40 sol=garder cle=lieu_r54_2
menhir_grave -14594.3 9607.0 80.1 y=49.61 sol=garder cle=lieu_r55_0
banc_bois -14597.5 9596.3 120.1 y=48.87 sol=garder cle=lieu_r55_1
cactus_colonne -14602.9 9621.7 80.1 y=47.85 sol=garder cle=lieu_r55_2
rocher_gres_bloc -14656.4 10314.9 266 y=46.90 sol=garder cle=lieu_r56_0
banc_pierre -14675.8 10321.6 66 y=45.22 sol=garder cle=lieu_r56_1
lanterne_pierre -14669.0 10333.4 246 y=46.83 sol=garder cle=lieu_r56_2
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
r41 belvedere vue -3289 72.8 2249
r42 campement feu -3757 65.3 2783
r43 sanctuaire feu -4799 70.7 3573
r44 ruine coffre -5335 61.9 4058
r45 pierre vue -6258 82.5 5104
r46 champ récolte -6642 64.0 5712
r47 campement habitant -7453 86.5 6876
r48 ruine coffre -7977 75.9 7353
r49 sanctuaire feu -9223 67.5 7717
r50 pierre vue -9850 72.6 7375
r51 belvedere vue -11237 64.8 7193
r52 campement habitant -11936 61.5 7278
r53 ruine coffre -13180 59.4 7994
r54 sanctuaire feu -13677 53.5 8509
r55 pierre vue -14590 49.6 9608
r56 belvedere vue -14672 46.9 10319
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
